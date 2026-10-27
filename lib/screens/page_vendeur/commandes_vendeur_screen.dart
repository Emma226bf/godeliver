import 'dart:async';
import 'package:flutter/material.dart';

import '../../services/supabase_service.dart';
import 'controle_code_boutique.dart';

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
  /// Le livreur a présenté le bon code de collecte à la boutique.
  final bool collecteVerifiee;
  // 'en_attente' | 'acceptee' | 'en_attente_recuperation' | 'livreur_present'
  // | 'retrait_boutique' | 'en_cours' | 'termine' | 'livre' | 'refusee' | 'annule'
  String statut;

  CommandeVendeur({
    required this.id,
    required this.numeroCommande,
    required this.nomAcheteur,
    required this.produit,
    required this.quantite,
    required this.montantTotal,
    required this.heure,
    required this.date,
    this.collecteVerifiee = false,
    this.statut = 'en_attente',
  });

  /// Commande à retirer en boutique par le client (pas de livreur).
  bool get estRetrait => statut == 'retrait_boutique';

  /// Le livreur a accepté la course et doit venir chercher le colis.
  bool get livreurAttendu => statut == 'en_cours' && !collecteVerifiee;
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
  /// À remettre : retraits en boutique + commandes acceptées dont le livreur
  /// n'a pas encore récupéré le colis.
  List<CommandeVendeur> get _acceptees => _commandes
      .where((c) =>
          c.estRetrait ||
          c.livreurAttendu ||
          const ['acceptee', 'en_attente_recuperation', 'livreur_present'].contains(c.statut))
      .toList();
  List<CommandeVendeur> get _remises => _commandes
      .where((c) =>
          (c.statut == 'en_cours' && c.collecteVerifiee) ||
          const ['remis_au_livreur', 'livre', 'terminee', 'termine'].contains(c.statut))
      .toList();
  List<CommandeVendeur> get _refusees => _commandes
      .where((c) => const ['refusee', 'refuse', 'annule', 'annulee'].contains(c.statut))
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
            // Ne garder QUE les commandes de la boutique du vendeur.
            // (Avant : une ligne sans boutique — ex. demande de service — ou un
            // vendeur sans boutique chargée laissait passer des commandes d'autrui.)
            if (boutique == null || !_mesBoutiqueIds.contains(boutique)) {
              continue;
            }

            String produit = 'Produit';
            final articles = row['articles'] as List<dynamic>?;
            if (articles != null && articles.isNotEmpty) {
              final first = articles[0] as Map<String, dynamic>;
              produit = first['name']?.toString() ?? produit;
            } else if (row['nature_colis'] != null) {
              produit = row['nature_colis'].toString();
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
                : (rawId.length > 8 ? 'GD-${rawId.substring(0, 8).toUpperCase()}' : rawId);

            loaded.add(
              CommandeVendeur(
                id: rawId,
                numeroCommande: displayId,
                nomAcheteur: row['acheteur_nom']?.toString() ?? '',
                produit: produit,
                quantite: (row['quantite'] as num?)?.toInt() ?? 1,
                montantTotal: ((row['montant_total'] ?? row['montant'] ?? 0) as num).toInt(),
                heure: heureStr,
                date: dateStr,
                // Les codes ne sont plus lus ici : la boutique ne doit jamais
                // connaître le code de livraison. Le contrôle se fait côté serveur.
                collecteVerifiee: row['code_collecte_verifie'] == true,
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
                    .update({
                      'statut': 'acceptee',
                    })
                    .eq('id', cmd.id);
              } catch (e) {
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Erreur lors de la mise à jour du statut: $e'),
                    backgroundColor: Colors.red,
                  ),
                );
                return;
              }
              if (!mounted) return;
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
              'Refuser la commande ${cmd.numeroCommande} de ${cmd.nomAcheteur} ?',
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
                await SupabaseService.client.from('livraisons').update({'statut': 'refusee', 'note_refus': raisonCtrl.text}).eq('id', cmd.id);
              } catch (e) {
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Erreur lors de la mise à jour du statut: $e'),
                    backgroundColor: Colors.red,
                  ),
                );
                return;
              }
              if (!mounted) return;
              setState(() => cmd.statut = 'refusee');
              // Onglet « Refusées » (index 3 ; l'index 2 est « Remises »)
              _tabController.animateTo(3);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Row(
                    children: [
                      const Icon(Icons.cancel, color: Colors.white, size: 18),
                      const SizedBox(width: 10),
                      Text('Commande ${cmd.numeroCommande} refusée.'),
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

  // ─── Contrôle du code (retrait client ou collecte livreur) ─────────────────
  // Le code est vérifié par le serveur (verifier_code_boutique) : 5 essais,
  // seul le propriétaire de la boutique peut valider. Le flux temps réel
  // met ensuite la carte à jour toute seule.
  Future<void> _verifierRemise(CommandeVendeur cmd) async {
    final ok = await showControleCodeBoutique(
      context,
      livraisonId: cmd.id,
      numeroCommande: cmd.numeroCommande,
      retrait: cmd.estRetrait,
    );
    if (ok && mounted) _tabController.animateTo(2);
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
          isScrollable: true,
          tabAlignment: TabAlignment.start,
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
            Tab(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('À remettre'),
                  const SizedBox(width: 4),
                  if (_acceptees.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: const BoxDecoration(
                        color: Color(0xFF6366F1),
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '${_acceptees.length}',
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
            'À remettre',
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
    final isRetrait = cmd.estRetrait;
    final isLivreurAttendu = cmd.livreurAttendu;
    final isAcceptee = cmd.statut == 'acceptee';
    final isEnAttenteRecup = cmd.statut == 'en_attente_recuperation' || cmd.statut == 'livreur_present';
    final isEnCours = (cmd.statut == 'en_cours' && cmd.collecteVerifiee) || cmd.statut == 'remis_au_livreur';
    final isLivre = cmd.statut == 'livre' || cmd.statut == 'terminee' || cmd.statut == 'termine';
    final isRefusee = const ['refusee', 'refuse', 'annule', 'annulee'].contains(cmd.statut);

    final Color couleurStatut = isLivre
        ? _vert
        : isRetrait
        ? _teal
        : isEnCours
        ? const Color(0xFF2979FF)
        : (isLivreurAttendu || isAcceptee || isEnAttenteRecup)
        ? const Color(0xFF6366F1)
        : isRefusee
        ? Colors.red
        : Colors.orange;

    final String libelleStatut = isLivre
        ? (cmd.statut == 'termine' ? 'Remis & Terminé' : 'Livré & Terminé')
        : isRetrait
        ? 'À retirer en boutique'
        : isEnCours
        ? 'En cours de livraison'
        : isLivreurAttendu
        ? 'Livreur en route'
        : isEnAttenteRecup
        ? 'Attente récupération'
        : isAcceptee
        ? 'Acceptée'
        : isRefusee
        ? (cmd.statut.startsWith('annul') ? 'Annulée' : 'Refusée')
        : 'En attente';

    final IconData iconeStatut = isLivre
        ? Icons.check_circle_rounded
        : isRetrait
        ? Icons.storefront_rounded
        : isEnCours
        ? Icons.delivery_dining_rounded
        : isLivreurAttendu
        ? Icons.two_wheeler_rounded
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
        border: Border.all(
          color: couleurStatut.withOpacity(0.2),
          width: 1,
        ),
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

                // Section Remise : retrait client ou collecte par le livreur
                if (afficherRemise) ...[
                  const SizedBox(height: 14),
                  _buildSectionRemise(cmd),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionRemise(CommandeVendeur cmd) {
    final retrait = cmd.estRetrait;
    // Le bouton n'a de sens que si quelqu'un peut présenter un code :
    // le client (retrait) ou le livreur qui a accepté la course (en_cours).
    final actif = retrait || cmd.livreurAttendu;
    final couleur = retrait ? _teal : const Color(0xFF6366F1);

    final String titre = retrait ? 'Retrait en boutique par le client' : 'Remise du produit au livreur';
    final String consigne = retrait
        ? 'Le client vient chercher sa commande. Préparez-la, puis saisissez le code de retrait qu’il vous présente.'
        : actif
            ? 'Le livreur a accepté la course. Quand il se présente, saisissez le code de collecte qu’il vous montre.'
            : 'Préparez la commande. Le bouton s’activera dès qu’un livreur aura accepté la course.';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: retrait ? const Color(0xFFECFDF8) : const Color(0xFFF0F9FF),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: couleur.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(retrait ? Icons.storefront_rounded : Icons.delivery_dining_rounded,
                  size: 16, color: couleur),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  titre,
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: couleur),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            consigne,
            style: const TextStyle(fontSize: 11, color: Color(0xFF64748B), height: 1.5),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: actif ? () => _verifierRemise(cmd) : null,
              icon: Icon(actif ? Icons.lock_open_rounded : Icons.hourglass_top_rounded,
                  size: 16, color: Colors.white),
              label: Text(
                retrait
                    ? 'Le client est là — Contrôler le code'
                    : actif
                        ? 'Le livreur est là — Contrôler le code'
                        : 'En attente d’un livreur',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: couleur,
                disabledBackgroundColor: Colors.grey.shade400,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
