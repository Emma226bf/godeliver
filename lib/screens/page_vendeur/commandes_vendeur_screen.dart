import 'dart:async';
import 'package:flutter/material.dart';

import '../../services/supabase_service.dart';

// ─── Modèle ───────────────────────────────────────────────────────────────────
class CommandeVendeur {
  final String id;
  final String nomAcheteur;
  final String produit;
  final int quantite;
  final int montantTotal;
  final String heure;
  final String date;
  String statut; // 'en_attente' | 'acceptee' | 'refusee'

  CommandeVendeur({
    required this.id,
    required this.nomAcheteur,
    required this.produit,
    required this.quantite,
    required this.montantTotal,
    required this.heure,
    required this.date,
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

  final List<CommandeVendeur> _commandes = [
    CommandeVendeur(
      id: 'CMD-001',
      nomAcheteur: 'Aminata Ouédraogo',
      produit: 'Faso Danfani × 2m',
      quantite: 1,
      montantTotal: 9000,
      heure: '10:32',
      date: "Aujourd'hui",
    ),
    CommandeVendeur(
      id: 'CMD-002',
      nomAcheteur: 'Boureima Sawadogo',
      produit: 'Robe en laine',
      quantite: 2,
      montantTotal: 6000,
      heure: '09:15',
      date: "Aujourd'hui",
    ),
    CommandeVendeur(
      id: 'CMD-003',
      nomAcheteur: 'Fatimata Kaboré',
      produit: 'Foutou banane × 3',
      quantite: 3,
      montantTotal: 6000,
      heure: '08:45',
      date: "Aujourd'hui",
    ),
    CommandeVendeur(
      id: 'CMD-004',
      nomAcheteur: 'Issouf Traoré',
      produit: 'Fauteuil 3 places',
      quantite: 1,
      montantTotal: 90000,
      heure: '14:30',
      date: "Hier",
      statut: 'acceptee',
    ),
    CommandeVendeur(
      id: 'CMD-005',
      nomAcheteur: 'Mariam Compaoré',
      produit: 'Robe en laine',
      quantite: 1,
      montantTotal: 3000,
      heure: '16:00',
      date: "Hier",
      statut: 'refusee',
    ),
  ];

  List<CommandeVendeur> get _enAttente =>
      _commandes.where((c) => c.statut == 'en_attente').toList();
  List<CommandeVendeur> get _acceptees =>
      _commandes.where((c) => c.statut == 'acceptee').toList();
  List<CommandeVendeur> get _refusees =>
      _commandes.where((c) => c.statut == 'refusee').toList();

  // Stream subscription for real‑time orders
  StreamSubscription<List<Map<String, dynamic>>>? _orderSubscription;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() => setState(() {}));
    _subscribeToOrders();
  }

  @override
  void dispose() {
    _orderSubscription?.cancel();
    _tabController.dispose();
    super.dispose();
  }

  void _subscribeToOrders() {
    // Listen to orders with status 'en_attente' (new orders)
    _orderSubscription = SupabaseService.client
        .from('orders')
        .stream(primaryKey: ['id'])
        .eq('statut', 'en_attente')
        .order('created_at', ascending: true)
        .listen((List<Map<String, dynamic>> data) {
          final List<CommandeVendeur> loaded = data.map((row) {
            String produit = 'Produit';
            final articles = row['articles'] as List<dynamic>?;
            if (articles != null && articles.isNotEmpty) {
              final first = articles[0] as Map<String, dynamic>;
              produit = first['name']?.toString() ?? produit;
            }
            return CommandeVendeur(
              id: row['id']?.toString() ?? '',
              nomAcheteur: row['acheteur_nom']?.toString() ?? '',
              produit: produit,
              quantite: row['quantite'] as int? ?? 1,
              montantTotal: row['montant_total'] as int? ?? 0,
              heure: '', // could derive from created_at if needed
              date: '', // could derive from created_at if needed
              statut: row['statut']?.toString() ?? 'en_attente',
            );
          }).toList();

          setState(() {
            // Replace only pending orders, keep existing accepted/refused
            _commandes.removeWhere((c) => c.statut == 'en_attente');
            _commandes.addAll(loaded);
          });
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
          'Voulez-vous accepter la commande ${cmd.id} de ${cmd.nomAcheteur} ?\n\nProduit : ${cmd.produit}\nMontant : ${cmd.montantTotal} FCFA',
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
                    .from('orders')
                    .update({
                      'statut': 'acceptee',
                    })
                    .eq('id', cmd.id);
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Erreur lors de la mise à jour du statut: $e'),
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
                      Text('Commande ${cmd.id} acceptée ! 🎉'),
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
                await SupabaseService.client.from('orders').update({'statut': 'refusee', 'note_refus': raisonCtrl.text}).eq('id', cmd.id);
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Erreur lors de la mise à jour du statut: $e'),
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
                _buildListeCommandes(_acceptees),
                _buildListeCommandes(_refusees),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsBanniere() {
    final totalRevenu = _acceptees.fold(0, (sum, c) => sum + c.montantTotal);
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
      itemBuilder: (_, i) =>
          _buildCarteCommande(liste[i], afficherActions: afficherActions),
    );
  }

  Widget _buildCarteCommande(
    CommandeVendeur cmd, {
    bool afficherActions = false,
  }) {
    final isAcceptee = cmd.statut == 'acceptee';
    final isRefusee = cmd.statut == 'refusee';
    final couleurStatut = isAcceptee
        ? _vert
        : isRefusee
        ? Colors.red
        : Colors.orange;
    final libelleStatut = isAcceptee
        ? 'Acceptée'
        : isRefusee
        ? 'Refusée'
        : 'En attente';
    final iconeStatut = isAcceptee
        ? Icons.check_circle
        : isRefusee
        ? Icons.cancel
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
                  cmd.id,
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
              ],
            ),
          ),
        ],
      ),
    );
  }
}
