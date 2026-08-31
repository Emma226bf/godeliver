import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../services/supabase_service.dart';

// ─── Modèle ───────────────────────────────────────────────────────────────────
class CommandeVendeur {
  final String id;
  final String numeroCommande;
  final String nomAcheteur;
  final String produit;
  final int quantite;
  final int montantTotal;
  final String heure;
  final String date;
  final String codePin;
  String
  statut; // 'en_attente' | 'acceptee' | 'en_attente_recuperation' | 'livreur_present' | 'livre' | 'refusee'

  CommandeVendeur({
    required this.id,
    required this.numeroCommande,
    required this.nomAcheteur,
    required this.produit,
    required this.quantite,
    required this.montantTotal,
    required this.heure,
    required this.date,
    this.codePin = '',
    this.statut = 'en_attente',
  });
}

// ─── Écran ────────────────────────────────────────────────────────────────────
class CommandesVendeurScreen extends StatefulWidget {
  const CommandesVendeurScreen({super.key});

  @override
  State<CommandesVendeurScreen> createState() => _CommandesVendeurScreenState();
}

class _CommandesVendeurScreenState extends State<CommandesVendeurScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  static const _blue = Color(0xFF2196F3);
  static const _teal = Color(0xFF00BFA5);
  static const _vert = Color(0xFF43A047);
  static const _bgLight = Color(0xFFF4F7FB);
  static const _textDark = Color(0xFF1A1A2E);
  static const _textGris = Color(0xFF6B7280);

  final List<CommandeVendeur> _commandes = [];

  List<CommandeVendeur> get _enAttente =>
      _commandes.where((c) => c.statut == 'en_attente').toList();
  List<CommandeVendeur> get _acceptees => _commandes
      .where(
        (c) =>
            c.statut == 'acceptee' ||
            c.statut == 'en_attente_recuperation' ||
            c.statut == 'livreur_present',
      )
      .toList();
  List<CommandeVendeur> get _remises => _commandes
      .where(
        (c) =>
            c.statut == 'en_cours' ||
            c.statut == 'remis_au_livreur' ||
            c.statut == 'livre' ||
            c.statut == 'terminee' ||
            c.statut == 'termine',
      )
      .toList();
  List<CommandeVendeur> get _refusees => _commandes
      .where((c) => c.statut == 'refusee' || c.statut == 'annule')
      .toList();

  // Stream subscription for real‑time orders
  StreamSubscription<List<Map<String, dynamic>>>? _orderSubscription;

  final Set<String> _mesBoutiqueIds = {};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _tabController.addListener(() => setState(() {}));
    _initAndSubscribe();
  }

  @override
  void dispose() {
    _orderSubscription?.cancel();
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _initAndSubscribe() async {
    final userId = SupabaseService.client.auth.currentUser?.id;
    if (userId != null) {
      try {
        final shops = await SupabaseService.client
            .from('shops')
            .select('id, name')
            .eq('owner_id', userId);
        for (final s in shops) {
          if (s['id'] != null) _mesBoutiqueIds.add(s['id'].toString());
          if (s['name'] != null) _mesBoutiqueIds.add(s['name'].toString());
        }
      } catch (e) {
        debugPrint('Erreur chargement boutiques vendeur: $e');
      }
    }
    _subscribeToOrders();
  }

  void _subscribeToOrders() {
    _orderSubscription?.cancel();
    _orderSubscription = SupabaseService.client
        .from('livraisons')
        .stream(primaryKey: ['id'])
        .order('created_at', ascending: false)
        .listen((List<Map<String, dynamic>> data) {
          final List<CommandeVendeur> loaded = [];

          for (final row in data) {
            final boutique = row['nom_boutique']?.toString();
            // Filtrer : garder les commandes de la boutique du vendeur
            if (_mesBoutiqueIds.isNotEmpty &&
                boutique != null &&
                !_mesBoutiqueIds.contains(boutique)) {
              continue;
            }

            String produit = 'Produit';
            final rawArticles = row['articles'];
            List<dynamic>? articles;
            if (rawArticles is List) {
              articles = rawArticles;
            } else if (rawArticles is String &&
                rawArticles.trim().startsWith('[')) {
              try {
                final decoded = jsonDecode(rawArticles.trim());
                if (decoded is List) articles = decoded;
              } catch (_) {}
            }

            if (articles != null && articles.isNotEmpty) {
              final first = articles[0];
              if (first is Map) {
                produit =
                    first['name']?.toString() ??
                    first['nom']?.toString() ??
                    produit;
              } else if (first is String) {
                produit = first;
              }
            } else if (row['nature_colis'] != null &&
                row['nature_colis'].toString().trim().isNotEmpty) {
              produit = row['nature_colis'].toString();
            } else if (rawArticles is String && rawArticles.trim().isNotEmpty) {
              produit = rawArticles.toString();
            }

            String heureStr = '';
            String dateStr = '';
            final createdAt = row['created_at']?.toString();
            if (createdAt != null) {
              final date = DateTime.tryParse(createdAt);
              if (date != null) {
                heureStr =
                    '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
                dateStr =
                    '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
              }
            }

            final String numCmd = row['numero_commande']?.toString() ?? '';
            final String rawId = row['id']?.toString() ?? '';
            final String displayId = numCmd.isNotEmpty
                ? numCmd
                : (rawId.length > 8
                      ? 'GD-${rawId.substring(0, 8).toUpperCase()}'
                      : rawId);

            loaded.add(
              CommandeVendeur(
                id: rawId,
                numeroCommande: displayId,
                nomAcheteur: row['acheteur_nom']?.toString() ?? '',
                produit: produit,
                quantite: row['quantite'] as int? ?? 1,
                montantTotal:
                    (row['montant_total'] ?? row['montant'] ?? 0) as int,
                heure: heureStr,
                date: dateStr,
                codePin:
                    row['code_pin']?.toString() ??
                    row['code_confirmation']?.toString() ??
                    '',
                statut: row['statut']?.toString() ?? 'en_attente',
              ),
            );
          }

          if (mounted) {
            setState(() {
              _commandes.clear();
              _commandes.addAll(loaded);
            });
          }
        });
  }

  void _accepterCommande(CommandeVendeur cmd) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.check_circle_outline, color: _vert),
            SizedBox(width: 8),
            Text(
              'Accepter la commande ?',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
          ],
        ),
        content: Text(
          'Voulez-vous accepter la commande ${cmd.numeroCommande} de ${cmd.nomAcheteur} ?\n\nProduit : ${cmd.produit}\nMontant : ${cmd.montantTotal} FCFA',
          style: const TextStyle(fontSize: 13, height: 1.6),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler', style: TextStyle(color: _textGris)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _vert,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () async {
              Navigator.pop(context);
              try {
                await SupabaseService.client
                    .from('livraisons')
                    .update({'statut': 'acceptee'})
                    .eq('id', cmd.id);
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Erreur lors de la mise à jour du statut: $e',
                    ),
                    backgroundColor: Colors.red,
                  ),
                );
              }
              setState(() => cmd.statut = 'acceptee');
              // Switch to Accepted tab
              _tabController.animateTo(1);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Row(
                    children: [
                      const Icon(
                        Icons.check_circle,
                        color: Colors.white,
                        size: 18,
                      ),
                      const SizedBox(width: 10),
                      Text('Commande ${cmd.numeroCommande} acceptée ! 🎉'),
                    ],
                  ),
                  backgroundColor: _vert,
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              );
            },
            child: const Text(
              'Accepter',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  void _refuserCommande(CommandeVendeur cmd) {
    final raisonCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.cancel_outlined, color: Colors.red),
            SizedBox(width: 8),
            Text(
              'Refuser la commande ?',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Refuser la commande ${cmd.id} de ${cmd.nomAcheteur} ?',
              style: const TextStyle(fontSize: 13, color: _textGris),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: raisonCtrl,
              maxLines: 2,
              decoration: InputDecoration(
                hintText: 'Motif du refus (optionnel)',
                hintStyle: const TextStyle(fontSize: 13, color: _textGris),
                filled: true,
                fillColor: _bgLight,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler', style: TextStyle(color: _textGris)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () async {
              Navigator.pop(context);
              try {
                await SupabaseService.client
                    .from('livraisons')
                    .update({
                      'statut': 'refusee',
                      'note_refus': raisonCtrl.text,
                    })
                    .eq('id', cmd.id);
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Erreur lors de la mise à jour du statut: $e',
                    ),
                    backgroundColor: Colors.red,
                  ),
                );
                return;
              }
              setState(() => cmd.statut = 'refusee');
              // Switch to Refused tab
              _tabController.animateTo(2);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Row(
                    children: [
                      const Icon(Icons.cancel, color: Colors.white, size: 18),
                      const SizedBox(width: 10),
                      Text('Commande ${cmd.id} refusée.'),
                    ],
                  ),
                  backgroundColor: Colors.red,
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              );
            },
            child: const Text(
              'Refuser',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Vérification du code de récupération (Remise au livreur) ──────────────
  void _verifierRemise(CommandeVendeur cmd) {
    final codeCtrl = TextEditingController();
    bool codeVisible = false;
    bool codeErreur = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setLocal) => Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Icône en-tête
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.delivery_dining_rounded,
                    color: Colors.white,
                    size: 32,
                  ),
                ),
                const SizedBox(height: 16),

                // Titre
                const Text(
                  'Le livreur est là !',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1A1A2E),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Le livreur veut récupérer la commande ${cmd.numeroCommande}.\nEntrez le code de récupération pour valider la remise.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF6B7280),
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 20),

                // Champ code
                TextField(
                  controller: codeCtrl,
                  keyboardType: TextInputType.number,
                  obscureText: !codeVisible,
                  maxLength: 6,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 8,
                    color: Color(0xFF1A1A2E),
                  ),
                  decoration: InputDecoration(
                    counterText: '',
                    hintText: '• • • • •',
                    hintStyle: const TextStyle(
                      letterSpacing: 8,
                      color: Color(0xFFCBD5E1),
                      fontSize: 22,
                    ),
                    filled: true,
                    fillColor: codeErreur
                        ? const Color(0xFFFEF2F2)
                        : const Color(0xFFF8FAFF),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: codeErreur
                            ? Colors.red
                            : const Color(0xFFE2E8F0),
                        width: codeErreur ? 2 : 1,
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: codeErreur
                            ? Colors.red
                            : const Color(0xFFE2E8F0),
                        width: codeErreur ? 2 : 1,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: codeErreur
                            ? Colors.red
                            : const Color(0xFF6366F1),
                        width: 2,
                      ),
                    ),
                    suffixIcon: IconButton(
                      icon: Icon(
                        codeVisible ? Icons.visibility_off : Icons.visibility,
                        color: const Color(0xFF6B7280),
                        size: 20,
                      ),
                      onPressed: () =>
                          setLocal(() => codeVisible = !codeVisible),
                    ),
                  ),
                  onChanged: (_) {
                    if (codeErreur) setLocal(() => codeErreur = false);
                  },
                ),

                // Message d'erreur
                if (codeErreur) ...[
                  const SizedBox(height: 8),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.error_outline, color: Colors.red, size: 14),
                      SizedBox(width: 4),
                      Text(
                        'Code incorrect. Réessayez.',
                        style: TextStyle(
                          color: Colors.red,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],

                const SizedBox(height: 24),

                // Boutons
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(ctx),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Color(0xFFE2E8F0)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 13),
                        ),
                        child: const Text(
                          'Annuler',
                          style: TextStyle(
                            color: Color(0xFF6B7280),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        icon: const Icon(
                          Icons.check_circle_rounded,
                          size: 18,
                          color: Colors.white,
                        ),
                        label: const Text(
                          'Confirmer',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF6366F1),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 13),
                        ),
                        onPressed: () async {
                          final saisi = codeCtrl.text.trim();
                          final attendu = cmd.codePin.trim();

                          if (saisi != attendu) {
                            setLocal(() => codeErreur = true);
                            HapticFeedback.vibrate();
                            return;
                          }

                          // Code correct → marquer comme récupéré par le livreur (en_cours d'acheminement)
                          Navigator.pop(ctx);
                          try {
                            await SupabaseService.client
                                .from('livraisons')
                                .update({'statut': 'en_cours'})
                                .eq('id', cmd.id);
                            setState(() => cmd.statut = 'remis_au_livreur');
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: const Row(
                                  children: [
                                    Icon(
                                      Icons.check_circle,
                                      color: Colors.white,
                                      size: 18,
                                    ),
                                    SizedBox(width: 10),
                                    Text(
                                      'Colis remis au livreur ! En cours d\'acheminement 🚴',
                                    ),
                                  ],
                                ),
                                backgroundColor: const Color(0xFF16A34A),
                                behavior: SnackBarBehavior.floating,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            );
                          } catch (e) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Erreur : $e'),
                                backgroundColor: Colors.red,
                              ),
                            );
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgLight,
      appBar: AppBar(
        backgroundColor: _blue,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Colors.white,
            size: 20,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Mes Commandes',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        actions: [
          if (_enAttente.isNotEmpty)
            Container(
              margin: const EdgeInsets.only(right: 16),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.orange,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${_enAttente.length} en attente',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          labelStyle: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
          tabs: [
            Tab(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('En attente'),
                  const SizedBox(width: 4),
                  if (_enAttente.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: const BoxDecoration(
                        color: Colors.orange,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '${_enAttente.length}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const Tab(text: 'Acceptées'),
            Tab(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Remises'),
                  const SizedBox(width: 4),
                  if (_remises.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: const BoxDecoration(
                        color: Color(0xFF16A34A),
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '${_remises.length}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const Tab(text: 'Refusées'),
          ],
        ),
      ),
      body: Column(
        children: [
          _buildStatsBanniere(),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildListeCommandes(_enAttente, afficherActions: true),
                _buildListeCommandes(_acceptees, afficherRemise: true),
                _buildListeCommandes(_remises),
                _buildListeCommandes(_refusees),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsBanniere() {
    final totalRevenu = _remises.fold(0, (sum, c) => sum + c.montantTotal);
    return Container(
      color: _blue,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Row(
        children: [
          _buildStat(
            '${_enAttente.length}',
            'En attente',
            Icons.hourglass_top_rounded,
            Colors.orange,
          ),
          _buildStat(
            '${_acceptees.length}',
            'Acceptées',
            Icons.check_circle_outline,
            Colors.greenAccent,
          ),
          _buildStat(
            '${totalRevenu ~/ 1000}K F',
            'Revenus',
            Icons.payments_outlined,
            Colors.white,
          ),
        ],
      ),
    );
  }

  Widget _buildStat(String valeur, String label, IconData icon, Color couleur) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.15),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(icon, color: couleur, size: 20),
            const SizedBox(height: 4),
            Text(
              valeur,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
            Text(
              label,
              style: const TextStyle(color: Colors.white70, fontSize: 10),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildListeCommandes(
    List<CommandeVendeur> liste, {
    bool afficherActions = false,
    bool afficherRemise = false,
  }) {
    if (liste.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.inbox_rounded, size: 64, color: Colors.grey.shade300),
            const SizedBox(height: 12),
            Text(
              'Aucune commande ici',
              style: TextStyle(
                fontSize: 15,
                color: Colors.grey.shade400,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: liste.length,
      itemBuilder: (_, i) => _buildCarteCommande(
        liste[i],
        afficherActions: afficherActions,
        afficherRemise: afficherRemise,
      ),
    );
  }

  Widget _buildCarteCommande(
    CommandeVendeur cmd, {
    bool afficherActions = false,
    bool afficherRemise = false,
  }) {
    final isAcceptee = cmd.statut == 'acceptee';
    final isEnAttenteRecup = cmd.statut == 'en_attente_recuperation';
    final isEnCours =
        cmd.statut == 'en_cours' || cmd.statut == 'remis_au_livreur';
    final isLivre =
        cmd.statut == 'livre' ||
        cmd.statut == 'terminee' ||
        cmd.statut == 'termine';
    final isRefusee = cmd.statut == 'refusee' || cmd.statut == 'annule';

    final Color couleurStatut = isLivre
        ? _vert
        : isEnCours
        ? const Color(0xFF2979FF)
        : (isAcceptee || isEnAttenteRecup)
        ? const Color(0xFF6366F1)
        : isRefusee
        ? Colors.red
        : Colors.orange;

    final String libelleStatut = isLivre
        ? 'Livré & Terminé'
        : isEnCours
        ? 'En cours de livraison'
        : isEnAttenteRecup
        ? 'Attente récupération'
        : isAcceptee
        ? 'Acceptée'
        : isRefusee
        ? 'Refusée'
        : 'En attente';

    final IconData iconeStatut = isLivre
        ? Icons.check_circle_rounded
        : isEnCours
        ? Icons.delivery_dining_rounded
        : isEnAttenteRecup
        ? Icons.hourglass_bottom_rounded
        : isAcceptee
        ? Icons.check_circle_outline
        : isRefusee
        ? Icons.cancel_outlined
        : Icons.hourglass_top_rounded;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
        border: Border.all(color: couleurStatut.withOpacity(0.2), width: 1),
      ),
      child: Column(
        children: [
          // En-tête
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: couleurStatut.withOpacity(0.07),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(16),
              ),
            ),
            child: Row(
              children: [
                Text(
                  cmd.numeroCommande,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: _textDark,
                  ),
                ),
                const Spacer(),
                Icon(iconeStatut, size: 14, color: couleurStatut),
                const SizedBox(width: 4),
                Text(
                  libelleStatut,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: couleurStatut,
                  ),
                ),
              ],
            ),
          ),

          // Corps
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Infos acheteur
                Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: _blue.withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.person_rounded,
                        color: _blue,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            cmd.nomAcheteur,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: _textDark,
                            ),
                          ),
                          Text(
                            '${cmd.date} à ${cmd.heure}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: _textGris,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [_blue, _teal]),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${cmd.montantTotal} FCFA',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Divider(height: 1),
                const SizedBox(height: 12),

                // Produit
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: _teal.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.inventory_2_outlined,
                        color: _teal,
                        size: 16,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Produit commandé',
                            style: TextStyle(fontSize: 11, color: _textGris),
                          ),
                          Text(
                            cmd.produit,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: _textDark,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: _bgLight,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'Qté : ${cmd.quantite}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: _textDark,
                        ),
                      ),
                    ),
                  ],
                ),

                // Boutons d'action (uniquement pour les commandes en attente)
                if (afficherActions) ...[
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _refuserCommande(cmd),
                          icon: const Icon(
                            Icons.close_rounded,
                            size: 16,
                            color: Colors.red,
                          ),
                          label: const Text(
                            'Refuser',
                            style: TextStyle(
                              color: Colors.red,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Colors.red),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 11),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _accepterCommande(cmd),
                          icon: const Icon(
                            Icons.check_rounded,
                            size: 16,
                            color: Colors.white,
                          ),
                          label: const Text(
                            'Accepter',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _vert,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 11),
                            elevation: 0,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],

                // Section Remise — commande acceptée, livreur vient récupérer
                if (afficherRemise) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0F9FF),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xFF38BDF8).withValues(alpha: 0.4),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(
                              Icons.delivery_dining_rounded,
                              size: 16,
                              color: Color(0xFF0284C7),
                            ),
                            SizedBox(width: 6),
                            Text(
                              'Remise du produit au livreur',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF0284C7),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Lorsque le livreur se présente pour récupérer le produit, appuyez sur le bouton ci-dessous et saisissez le code de récupération qu’il vous présente.',
                          style: TextStyle(
                            fontSize: 11,
                            color: Color(0xFF64748B),
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: () => _verifierRemise(cmd),
                            icon: const Icon(
                              Icons.lock_open_rounded,
                              size: 16,
                              color: Colors.white,
                            ),
                            label: const Text(
                              'Le livreur est là — Valider la remise',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF6366F1),
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
