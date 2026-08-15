import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import '../../services/godeliver_state.dart';
import '../../services/supabase_service.dart';
import '../../services/facturation_livraison_service.dart';
import '../../Backend/notification_triggers.dart';
import '../chat_screen.dart';
import '../chekete/livraison_screen.dart';

class DemandesLivraisonScreen extends StatefulWidget {
  const DemandesLivraisonScreen({super.key});

  @override
  State<DemandesLivraisonScreen> createState() =>
      _DemandesLivraisonScreenState();
}

class _DemandesLivraisonScreenState extends State<DemandesLivraisonScreen> {
  static const _blue = Color(0xFF2196F3);
  static const _teal = Color(0xFF00BFA5);
  static const _textDark = Color(0xFF1A1A2E);
  static const _textGrey = Color(0xFF6B7280);
  static const _bgLight = Color(0xFFF4F7FB);

  List<Map<String, dynamic>> _commandes = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _chargerDemandes();
    // Écouter aussi le state local pour le badge
    goDeliverState.addListener(_refresh);
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    goDeliverState.removeListener(_refresh);
    super.dispose();
  }

  // ─── Chargement depuis Supabase ───────────────────────────────────────────
  Future<void> _chargerDemandes() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final data = await SupabaseService.fetchDemandesLivreur();
      if (mounted) {
        setState(() {
          _commandes = data;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _createTestOrder() async {
    try {
      final userId = SupabaseService.client.auth.currentUser?.id;
      if (userId == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Vous devez être connecté pour créer un test.')),
        );
        return;
      }
      await SupabaseService.client.from('livraisons').insert({
        'acheteur_id': userId,
        'nature_colis': 'Colis de test généré',
        'montant': 2000,
        'adresse_depart': 'Point de départ',
        'adresse_arrivee': 'Zone de test',
        'statut': 'en_attente',
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Commande test créée avec succès !'), backgroundColor: Colors.green),
      );
      _chargerDemandes();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur test: $e'), backgroundColor: Colors.red),
      );
    }
  }

  // ─── Accepter ─────────────────────────────────────────────────────────────
  Future<void> _accepter(Map<String, dynamic> cmd) async {
    try {
      await SupabaseService.accepterCommande(cmd['id'].toString());
      try {
        await NotificationTriggers.livreurAccepte(cmd['id'].toString());
      } catch (_) {}
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Commande ${cmd['id']} acceptée ! 🛵'),
          backgroundColor: const Color(0xFF16A34A),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          action: SnackBarAction(
            label: 'Voir livraisons',
            textColor: Colors.white,
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const LivraisonScreen(ongletInitial: 2),
              ),
            ),
          ),
        ),
      );
      _chargerDemandes(); // Rafraîchir la liste
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur: $e'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  // ─── Refuser ──────────────────────────────────────────────────────────────
  Future<void> _refuser(Map<String, dynamic> cmd, {String? message}) async {
    try {
      await SupabaseService.refuserCommande(
        cmd['id'].toString(),
        message: message,
      );
      try {
        await NotificationTriggers.livreurRefuse(
          cmd['id'].toString(),
          raison: message,
        );
      } catch (_) {}
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Demande refusée.'),
          backgroundColor: Color(0xFFDC2626),
          behavior: SnackBarBehavior.floating,
        ),
      );
      _chargerDemandes();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur: $e'), backgroundColor: Colors.red),
      );
    }
  }

  String _formatPrice(dynamic amount) {
    if (amount == null) return '- FCFA';
    final val = (amount is num)
        ? amount.toInt()
        : int.tryParse(amount.toString()) ?? 0;
    final str = val.toString();
    final buffer = StringBuffer();
    final mod = str.length % 3;
    for (int i = 0; i < str.length; i++) {
      if (i != 0 && (i - mod) % 3 == 0) buffer.write('\u202F');
      buffer.write(str[i]);
    }
    return '${buffer.toString()} FCFA';
  }

  String _nomAcheteur(Map<String, dynamic> cmd) {
    final buyer = cmd['acheteur'] ?? cmd['buyer'];
    if (buyer != null) {
      final prenom = buyer['first_name'] ?? '';
      final nom = buyer['last_name'] ?? '';
      final full = '$prenom $nom'.trim();
      if (full.isNotEmpty) return full;
    }
    return cmd['client'] ?? 'Acheteur inconnu';
  }

  String _statutCmd(Map<String, dynamic> cmd) {
    return (cmd['statut'] ?? 'en_attente').toString();
  }

  void _afficherModalFacturation(Map<String, dynamic> d) {
    double distKm = double.tryParse(d['distance_km']?.toString() ?? '') ?? 0.0;
    if (distKm <= 0) {
      final double? latDep = double.tryParse(d['lat_depart']?.toString() ?? d['latitude_depart']?.toString() ?? '');
      final double? lngDep = double.tryParse(d['lng_depart']?.toString() ?? d['longitude_depart']?.toString() ?? '');
      final double? latArr = double.tryParse(d['lat_arrivee']?.toString() ?? d['latitude_arrivee']?.toString() ?? '');
      final double? lngArr = double.tryParse(d['lng_arrivee']?.toString() ?? d['longitude_arrivee']?.toString() ?? '');

      if (latDep != null && lngDep != null && latArr != null && lngArr != null) {
        distKm = FacturationLivraisonService.calculerDistanceHaversine(
          LatLng(latDep, lngDep),
          LatLng(latArr, lngArr),
        );
      } else {
        distKm = 4.8;
      }
    }

    final String type = (d['type_livraison'] ?? 'standard').toString();
    final FactureLivraison facture = FacturationLivraisonService.calculerFacture(
      distanceKm: distKm,
      typeLivraison: type,
    );

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.calculate_rounded, color: _blue, size: 22),
                      const SizedBox(width: 8),
                      const Text(
                        'Calculateur de Facturation',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: _textDark,
                        ),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 20),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const Divider(height: 16),
              _ligneDetail('Distance estimée', '${distKm.toStringAsFixed(2)} km'),
              _ligneDetail('Durée estimée', '~${facture.dureeEstimeeMinutes} min'),
              _ligneDetail('Prise en charge de base', '${facture.tarifBase.toStringAsFixed(0)} FCFA'),
              _ligneDetail('Tarif kilométrique (200 FCFA/km)', '${facture.tarifDistance.toStringAsFixed(0)} FCFA'),
              if (facture.supplementType > 0)
                _ligneDetail('Supplément ($type)', '+${facture.supplementType.toStringAsFixed(0)} FCFA'),
              const Divider(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Total facturé client',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: _textDark),
                  ),
                  Text(
                    facture.totalClientFormatted,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: _blue),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Part du livreur (85%)',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF16A34A)),
                  ),
                  Text(
                    facture.gainLivreurFormatted,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF16A34A)),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Commission GoDeliver (15%)',
                    style: TextStyle(fontSize: 12, color: _textGrey),
                  ),
                  Text(
                    facture.commissionFormatted,
                    style: const TextStyle(fontSize: 12, color: _textGrey),
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  Widget _ligneDetail(String label, String val) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, color: _textGrey)),
          Text(val, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _textDark)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final enAttente = _commandes
        .where((c) => _statutCmd(c) == 'en_attente')
        .toList();
    final autres = _commandes
        .where((c) => _statutCmd(c) != 'en_attente')
        .toList();

    return Scaffold(
      backgroundColor: _bgLight,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: _textDark,
            size: 20,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Demandes de livraison',
              style: TextStyle(
                color: _textDark,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            if (enAttente.isNotEmpty)
              Text(
                '${enAttente.length} en attente',
                style: const TextStyle(fontSize: 11, color: Color(0xFFF59E0B)),
              ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.bug_report, color: Colors.red),
            onPressed: _createTestOrder,
            tooltip: 'Créer une commande de test',
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: _blue),
            onPressed: _chargerDemandes,
            tooltip: 'Actualiser',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
          ? _buildErreur()
          : _commandes.isEmpty
          ? _buildVide()
          : RefreshIndicator(
              onRefresh: _chargerDemandes,
              color: _blue,
              child: ListView(
                padding: const EdgeInsets.all(16),
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  // ── Demandes en attente ──────────────────────
                  if (enAttente.isNotEmpty) ...[
                    _sectionLabel('🔔 En attente de votre réponse'),
                    ...enAttente.map((d) => _buildCarteEnAttente(d)),
                    const SizedBox(height: 16),
                  ],
                  // ── Autres ───────────────────────────────────
                  if (autres.isNotEmpty) ...[
                    _sectionLabel('📋 Historique'),
                    ...autres.map((d) => _buildCarteHistorique(d)),
                  ],
                ],
              ),
            ),
    );
  }

  // ─── Carte demande EN ATTENTE ─────────────────────────────────────────────
  Widget _buildCarteEnAttente(Map<String, dynamic> d) {
    final acheteur = _nomAcheteur(d);
    final articles = (d['nature_colis'] ?? d['articles'] ?? 'Commande')
        .toString();
    final montant = d['montant'];
    final frais = d['frais_livraison'] ?? 1500;
    final adresse =
        d['adresse_arrivee'] ??
        d['adresse'] ??
        d['delivery_address'] ??
        'Adresse non précisée';
    final orderId = d['id'].toString();

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFF59E0B).withValues(alpha: 0.4),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFF59E0B).withValues(alpha: 0.1),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: const BoxDecoration(
              color: Color(0xFFFEF3C7),
              borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: Color(0xFFF59E0B),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                const Text(
                  'Nouvelle demande',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF854F0B),
                  ),
                ),
                const Spacer(),
                Text(
                  '#${orderId.length > 8 ? orderId.substring(0, 8).toUpperCase() : orderId}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF854F0B),
                  ),
                ),
              ],
            ),
          ),
          // Corps
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Acheteur
                Row(
                  children: [
                    const Icon(
                      Icons.person_outline_rounded,
                      size: 16,
                      color: _textGrey,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      acheteur,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: _textDark,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                // Adresse
                Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 16,
                      color: _textGrey,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        adresse,
                        style: const TextStyle(fontSize: 12, color: _textGrey),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                // Articles
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: _bgLight,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.shopping_bag_outlined,
                        size: 14,
                        color: _textGrey,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          articles,
                          style: const TextStyle(
                            fontSize: 12,
                            color: _textDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                // Montants
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Vos gains',
                          style: TextStyle(fontSize: 11, color: _textGrey),
                        ),
                        Text(
                          _formatPrice(frais),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF16A34A),
                          ),
                        ),
                      ],
                    ),
                    InkWell(
                      onTap: () => _afficherModalFacturation(d),
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: _blue.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: _blue.withValues(alpha: 0.3)),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.calculate_outlined, size: 14, color: _blue),
                            SizedBox(width: 4),
                            Text(
                              'Détail Facture',
                              style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: _blue),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Text(
                          'Total commande',
                          style: TextStyle(fontSize: 11, color: _textGrey),
                        ),
                        Text(
                          _formatPrice(montant),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: _textDark,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                // Boutons Chat / Refuser / Accepter
                Row(
                  children: [
                    // Chat
                    GestureDetector(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ChatScreen(
                            nomInterlocuteur: acheteur,
                            interlocuteurDisponible: true,
                          ),
                        ),
                      ),
                      child: Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey.shade300),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.chat_bubble_outline_rounded,
                          size: 18,
                          color: _textGrey,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Refuser
                    Expanded(
                      child: GestureDetector(
                        onTap: () => _confirmerRefus(d),
                        child: Container(
                          height: 42,
                          decoration: BoxDecoration(
                            border: Border.all(color: const Color(0xFFDC2626)),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Center(
                            child: Text(
                              'Refuser',
                              style: TextStyle(
                                color: Color(0xFFDC2626),
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Accepter
                    Expanded(
                      flex: 2,
                      child: GestureDetector(
                        onTap: () => _accepter(d),
                        child: Container(
                          height: 42,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [_blue, _teal],
                            ),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Center(
                            child: Text(
                              'Accepter',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── Carte historique ─────────────────────────────────────────────────────
  Widget _buildCarteHistorique(Map<String, dynamic> d) {
    final statut = _statutCmd(d);
    final couleur = _couleurStatut(statut);
    final label = _labelStatut(statut);
    final acheteur = _nomAcheteur(d);
    final frais = d['frais_livraison'] ?? 1500;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: couleur.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              Icons.delivery_dining_rounded,
              color: couleur,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '#${d['id'].toString().substring(0, 8).toUpperCase()}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: _textDark,
                  ),
                ),
                Text(
                  acheteur,
                  style: const TextStyle(fontSize: 11, color: _textGrey),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: couleur.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 10,
                    color: couleur,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 3),
              Text(
                _formatPrice(frais),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: _textDark,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Color _couleurStatut(String statut) {
    switch (statut) {
      case 'en_attente':
        return const Color(0xFFF59E0B);
      case 'en_cours':
        return const Color(0xFF2196F3);
      case 'livre':
        return const Color(0xFF00BFA5);
      case 'refuse':
      case 'annule':
        return const Color(0xFFDC2626);
      default:
        return Colors.grey;
    }
  }

  String _labelStatut(String statut) {
    switch (statut) {
      case 'en_attente':
        return 'En attente';
      case 'en_cours':
        return 'En cours 🛵';
      case 'livre':
        return 'Livré ✓';
      case 'refuse':
        return 'Refusé ✗';
      case 'annule':
        return 'Annulé';
      default:
        return statut;
    }
  }

  // ─── Dialog refus ─────────────────────────────────────────────────────────
  void _confirmerRefus(Map<String, dynamic> d) {
    final msgCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Refuser la demande',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Vous pouvez laisser un message à l\'acheteur :',
              style: TextStyle(fontSize: 13, color: Color(0xFF6B7280)),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: msgCtrl,
              decoration: InputDecoration(
                hintText: 'Raison du refus (optionnel)',
                hintStyle: const TextStyle(
                  color: Color(0xFF9CA3AF),
                  fontSize: 13,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: Color(0xFF2196F3)),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _refuser(
                d,
                message: msgCtrl.text.isNotEmpty ? msgCtrl.text : null,
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
            ),
            child: const Text(
              'Confirmer',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.bold,
          color: _textGrey,
        ),
      ),
    );
  }

  Widget _buildVide() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.delivery_dining_rounded,
            size: 64,
            color: const Color(0xFF6B7280).withValues(alpha: 0.3),
          ),
          const SizedBox(height: 16),
          const Text(
            'Aucune demande pour le moment',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1A1A2E),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Les demandes des acheteurs apparaîtront ici',
            style: TextStyle(fontSize: 13, color: Color(0xFF6B7280)),
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: _chargerDemandes,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Actualiser'),
            style: ElevatedButton.styleFrom(
              backgroundColor: _blue,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErreur() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.wifi_off_rounded,
              size: 64,
              color: Color(0xFFDC2626),
            ),
            const SizedBox(height: 16),
            const Text(
              'Impossible de charger les demandes',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1A1A2E),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _errorMessage ?? 'Erreur inconnue',
              style: const TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _chargerDemandes,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Réessayer'),
              style: ElevatedButton.styleFrom(
                backgroundColor: _blue,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
