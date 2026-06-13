import 'package:flutter/material.dart';
import '../services/godeliver_state.dart';
import '../services/supabase_service.dart';
import 'chat_screen.dart';
import 'chekete/livraison_screen.dart';

class DemandesLivraisonScreen extends StatefulWidget {
  const DemandesLivraisonScreen({super.key});

  @override
  State<DemandesLivraisonScreen> createState() =>
      _DemandesLivraisonScreenState();
}

class _DemandesLivraisonScreenState extends State<DemandesLivraisonScreen> {
  static const _blue     = Color(0xFF2196F3);
  static const _teal     = Color(0xFF00BFA5);
  static const _textDark = Color(0xFF1A1A2E);
  static const _textGrey = Color(0xFF6B7280);
  static const _bgLight  = Color(0xFFF4F7FB);

  List<Map<String, dynamic>> _livraisons = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _chargerLivraisons();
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

  // ─── Chargement des livraisons effectuées ─────────────────────────────────
  Future<void> _chargerLivraisons() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final data = await SupabaseService.fetchDemandesLivreur();
      // Filtrer uniquement les livraisons complétées/livrées
      var livraisons = data.where((d) {
        final statut = (d['statut'] ?? 'en_attente').toString();
        return statut == 'livre' || statut == 'terminee' || statut == 'completed';
      }).toList();
      
      // ─── Ajouter des données d'exemple si vide ───────────────────────────
      if (livraisons.isEmpty) {
        livraisons = [
          {
            'id': 'CMD-001',
            'statut': 'livre',
            'client': 'Aminata Ouédraogo',
            'acheteur': {'first_name': 'Aminata', 'last_name': 'Ouédraogo'},
            'articles': 'Pizza Royale x1, Coca 33cl x2',
            'nature_colis': 'Pizza Royale x1, Coca 33cl x2',
            'montant': 8500,
            'frais_livraison': 1500,
            'adresse_arrivee': 'Secteur 15, Ouagadougou',
            'adresse': 'Secteur 15, Ouagadougou',
            'delivery_address': 'Secteur 15, Ouagadougou',
          },
          {
            'id': 'CMD-002',
            'statut': 'livre',
            'client': 'Boureima Sawadogo',
            'acheteur': {'first_name': 'Boureima', 'last_name': 'Sawadogo'},
            'articles': 'Burger Spécial x2, Frites Familiales x1',
            'nature_colis': 'Burger Spécial x2, Frites Familiales x1',
            'montant': 12500,
            'frais_livraison': 1500,
            'adresse_arrivee': 'Ouaga 2000, Villa 45',
            'adresse': 'Ouaga 2000, Villa 45',
            'delivery_address': 'Ouaga 2000, Villa 45',
          },
          {
            'id': 'CMD-003',
            'statut': 'terminee',
            'client': 'Fatimata Kaboré',
            'acheteur': {'first_name': 'Fatimata', 'last_name': 'Kaboré'},
            'articles': 'Poulet rôti complet + Attiéké',
            'nature_colis': 'Poulet rôti complet + Attiéké',
            'montant': 6000,
            'frais_livraison': 1000,
            'adresse_arrivee': 'Gounghin, Ouagadougou',
            'adresse': 'Gounghin, Ouagadougou',
            'delivery_address': 'Gounghin, Ouagadougou',
          },
          {
            'id': 'CMD-004',
            'statut': 'livre',
            'client': 'Issouf Traoré',
            'acheteur': {'first_name': 'Issouf', 'last_name': 'Traoré'},
            'articles': 'Riz gras x2, Jus de gingembre x3',
            'nature_colis': 'Riz gras x2, Jus de gingembre x3',
            'montant': 9500,
            'frais_livraison': 2000,
            'adresse_arrivee': 'Wemtenga, Ouagadougou',
            'adresse': 'Wemtenga, Ouagadougou',
            'delivery_address': 'Wemtenga, Ouagadougou',
          },
          {
            'id': 'CMD-005',
            'statut': 'livre',
            'client': 'Mariam Traoré',
            'acheteur': {'first_name': 'Mariam', 'last_name': 'Traoré'},
            'articles': 'Placard de pain x4, Beurre x2',
            'nature_colis': 'Placard de pain x4, Beurre x2',
            'montant': 5500,
            'frais_livraison': 800,
            'adresse_arrivee': 'Pissy, Ouagadougou',
            'adresse': 'Pissy, Ouagadougou',
            'delivery_address': 'Pissy, Ouagadougou',
          },
        ];
      }
      
      if (mounted) {
        setState(() {
          _livraisons = livraisons;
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

  String _formatPrice(dynamic amount) {
    if (amount == null) return '- FCFA';
    final val = (amount is num) ? amount.toInt() : int.tryParse(amount.toString()) ?? 0;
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
      final nom    = buyer['last_name']  ?? '';
      final full   = '$prenom $nom'.trim();
      if (full.isNotEmpty) return full;
    }
    return cmd['client'] ?? 'Client';
  }

  String _statutCmd(Map<String, dynamic> cmd) {
    return (cmd['statut'] ?? 'livre').toString();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgLight,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: _textDark, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Livraisons effectuées',
                style: TextStyle(
                    color: _textDark,
                    fontWeight: FontWeight.bold,
                    fontSize: 16)),
            if (_livraisons.isNotEmpty)
              Text('${_livraisons.length} livrées',
                  style: const TextStyle(
                      fontSize: 11, color: Color(0xFF00BFA5))),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: _blue),
            onPressed: _chargerLivraisons,
            tooltip: 'Actualiser',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? _buildErreur()
              : _livraisons.isEmpty
                  ? _buildVide()
                  : RefreshIndicator(
                      onRefresh: _chargerLivraisons,
                      color: _blue,
                      child: ListView(
                        padding: const EdgeInsets.all(16),
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: [
                          // ── Livraisons effectuées ────────────────────
                          _sectionLabel('✅ Historique de vos livraisons'),
                          ..._livraisons.map((d) => _buildCarteLivraison(d)),
                        ],
                      ),
                    ),
    );
  }

  // ─── Carte de livraison effectuée ────────────────────────────────────────
  Widget _buildCarteLivraison(Map<String, dynamic> d) {
    final acheteur  = _nomAcheteur(d);
    final articles  = (d['nature_colis'] ?? d['articles'] ?? 'Commande').toString();
    final montant   = d['montant'];
    final frais     = d['frais_livraison'] ?? 1500;
    final adresse   = d['adresse_arrivee'] ?? d['adresse'] ?? d['delivery_address'] ?? 'Adresse';
    final orderId   = d['id'].toString();
    final statut    = _statutCmd(d);
    final couleur   = _couleurStatut(statut);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _teal.withOpacity(0.3)),
        boxShadow: [
          BoxShadow(
              color: _teal.withOpacity(0.08),
              blurRadius: 12,
              offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        children: [
          // Header avec badge "Livrée"
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: _teal.withOpacity(0.08),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: Row(children: [
              Container(
                width: 8, height: 8,
                decoration: const BoxDecoration(
                    color: _teal, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
              const Text('Livraison effectuée',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: _teal)),
              const Spacer(),
              Text('#${orderId.length > 8 ? orderId.substring(0, 8).toUpperCase() : orderId}',
                  style: const TextStyle(
                      fontSize: 11, color: _teal)),
            ]),
          ),
          // Corps
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Acheteur
                Row(children: [
                  const Icon(Icons.person_outline_rounded,
                      size: 16, color: _textGrey),
                  const SizedBox(width: 6),
                  Text(acheteur,
                      style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: _textDark)),
                ]),
                const SizedBox(height: 6),
                // Adresse
                Row(children: [
                  const Icon(Icons.location_on_outlined,
                      size: 16, color: _textGrey),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(adresse,
                        style: const TextStyle(
                            fontSize: 12, color: _textGrey)),
                  ),
                ]),
                const SizedBox(height: 8),
                // Articles
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                      color: _bgLight,
                      borderRadius: BorderRadius.circular(8)),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.shopping_bag_outlined,
                          size: 14, color: _textGrey),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(articles,
                            style: const TextStyle(
                                fontSize: 12, color: _textDark)),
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
                          const Text('Vos gains',
                              style: TextStyle(
                                  fontSize: 11, color: _textGrey)),
                          Text(_formatPrice(frais),
                              style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF16A34A))),
                        ]),
                    Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Text('Total commande',
                              style: TextStyle(
                                  fontSize: 11, color: _textGrey)),
                          Text(_formatPrice(montant),
                              style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: _textDark)),
                        ]),
                  ],
                ),
                const SizedBox(height: 12),
                // Bouton Chat
                GestureDetector(
                  onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => ChatScreen(
                                nomInterlocuteur: acheteur,
                                interlocuteurDisponible: true,
                              ))),
                  child: Container(
                    width: double.infinity,
                    height: 40,
                    decoration: BoxDecoration(
                        border: Border.all(color: _blue),
                        borderRadius: BorderRadius.circular(10)),
                    child: const Center(
                      child: Text('Contacter le client',
                          style: TextStyle(
                              color: _blue,
                              fontWeight: FontWeight.bold,
                              fontSize: 13)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _couleurStatut(String statut) {
    switch (statut) {
      case 'en_attente': return const Color(0xFFF59E0B);
      case 'en_cours':   return const Color(0xFF2196F3);
      case 'livre':      return const Color(0xFF00BFA5);
      case 'terminee':   return const Color(0xFF00BFA5);
      case 'refuse':
      case 'annule':     return const Color(0xFFDC2626);
      default:           return Colors.grey;
    }
  }

  String _labelStatut(String statut) {
    switch (statut) {
      case 'en_attente': return 'En attente';
      case 'en_cours':   return 'En cours 🛵';
      case 'livre':      return 'Livré ✓';
      case 'terminee':   return 'Livré ✓';
      case 'refuse':     return 'Refusé ✗';
      case 'annule':     return 'Annulé';
      default:           return statut;
    }
  }

  Widget _sectionLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(text,
          style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: _textGrey)),
    );
  }

  Widget _buildVide() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.delivery_dining_rounded,
              size: 64,
              color: const Color(0xFF6B7280).withOpacity(0.3)),
          const SizedBox(height: 16),
          const Text('Aucune livraison effectuée',
              style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A1A2E))),
          const SizedBox(height: 6),
          const Text('Vos livraisons complétées apparaîtront ici',
              style: TextStyle(fontSize: 13, color: Color(0xFF6B7280))),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: _chargerLivraisons,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Actualiser'),
            style: ElevatedButton.styleFrom(
              backgroundColor: _blue,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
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
            const Icon(Icons.wifi_off_rounded,
                size: 64, color: Color(0xFFDC2626)),
            const SizedBox(height: 16),
            const Text('Impossible de charger les livraisons',
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1A1A2E))),
            const SizedBox(height: 6),
            Text(_errorMessage ?? 'Erreur inconnue',
                style: const TextStyle(
                    fontSize: 12, color: Color(0xFF6B7280)),
                textAlign: TextAlign.center),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _chargerLivraisons,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Réessayer'),
              style: ElevatedButton.styleFrom(
                backgroundColor: _blue,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
