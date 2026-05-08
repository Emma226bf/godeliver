import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/supabase_service.dart';
import 'package:godeliver_2026/screens/alerte_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  // ─── Couleurs principales ───
  static const Color sidebarBg = Color(0xFF254761);
  static const Color sidebarActiveBg = Color(0xFFDAE9F1);
  static const Color sidebarActiveText = Color(0xFF254761);
  static const Color sidebarInactiveText = Color(0xFF94A9BA);
  static const Color bodyBg = Color(0xFFEAF1F6);
  static const Color primaryText = Color(0xFF254761);
  static const Color cardBg = Colors.white;

  int _selectedIndex = 0;

  final List<Map<String, dynamic>> _menuItems = [
    {'title': 'Tableau de bord', 'icon': Icons.dashboard_customize_outlined},
    {'title': 'Inventaire', 'icon': Icons.inventory_2_outlined},
    {'title': 'Commandes', 'icon': Icons.layers_outlined},
    {'title': 'Utilisateurs', 'icon': Icons.person_outline},
    {'title': 'Messages', 'icon': Icons.message_outlined},
    {'title': 'Transactions', 'icon': Icons.payment_outlined},
    {'title': 'Support', 'icon': Icons.build_outlined},
    {'title': 'Paramètres', 'icon': Icons.settings_outlined},
 
  ];

  @override
  Widget build(BuildContext context) {
    final bool isDesktop = MediaQuery.of(context).size.width >= 1000;

    return Scaffold(
      backgroundColor: sidebarBg,
      drawer: isDesktop ? null : Drawer(child: _buildSidebar()),
      body: SafeArea(
        child: Row(
          children: [
            if (isDesktop) SizedBox(width: 250, child: _buildSidebar()),
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: bodyBg,
                  borderRadius: isDesktop
                      ? const BorderRadius.only(
                          topLeft: Radius.circular(30),
                          bottomLeft: Radius.circular(30),
                        )
                      : BorderRadius.zero,
                ),
                child: ClipRRect(
                  borderRadius: isDesktop
                      ? const BorderRadius.only(
                          topLeft: Radius.circular(30),
                          bottomLeft: Radius.circular(30),
                        )
                      : BorderRadius.zero,
                  child: _buildMainContent(isDesktop),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── SIDEBAR ───
  Widget _buildSidebar() {
    return Container(
      color: sidebarBg,
      child: Column(
        children: [
          const SizedBox(height: 40),
          // Profil
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white24, width: 2),
            ),
            child: const CircleAvatar(
              radius: 35,
              backgroundImage: NetworkImage('https://i.pravatar.cc/150?img=11'), // Avatar placeholder
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Manuel IDOGO',
            style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            'manuel@gmail.com',
            style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 11),
          ),
          const SizedBox(height: 30),
          // Menu
          Expanded(
            child: ListView.builder(
              itemCount: _menuItems.length,
              itemBuilder: (context, index) {
                final item = _menuItems[index];
                final bool isActive = _selectedIndex == index;
                return GestureDetector(
                  onTap: () => setState(() => _selectedIndex = index),
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: isActive ? sidebarActiveBg : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          item['icon'],
                          color: isActive ? sidebarActiveText : sidebarInactiveText,
                          size: 20,
                        ),
                        const SizedBox(width: 16),
                        Text(
                          item['title'],
                          style: TextStyle(
                            color: isActive ? sidebarActiveText : sidebarInactiveText,
                            fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          // Logout
          Padding(
            padding: const EdgeInsets.all(24.0),
            child: Row(
              children: [
                const Icon(Icons.power_settings_new, color: sidebarInactiveText, size: 20),
                const SizedBox(width: 16),
                const Text('Deconnexion', style: TextStyle(color: sidebarInactiveText, fontSize: 14, fontWeight: FontWeight.w500)),
              ]
            ),
          ),
        ],
      ),
    );
  }

  // ─── MAIN CONTENT ───
  Widget _buildMainContent(bool isDesktop) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTopBar(isDesktop),
          const SizedBox(height: 30),
          if (_selectedIndex == 1)
            _buildInventaireView()
          else if (_selectedIndex == 2)
            _buildCommandesView()
          else if (_selectedIndex == 3)
            _buildUtilisateursView()
          else
            _buildDashboardView(isDesktop),
        ],
      ),
    );
  }

  Widget _buildDashboardView(bool isDesktop) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Over View', style: TextStyle(color: primaryText, fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        _buildOverviewCards(),
        const SizedBox(height: 24),
        // Ligne du milieu
        if (isDesktop)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 2, child: _buildNoOfUsers()),
              const SizedBox(width: 24),
              Expanded(flex: 3, child: _buildInventoryValues()),
              const SizedBox(width: 24),
              Expanded(flex: 3, child: _buildTop10Stores()),
            ],
          )
        else
          Column(
            children: [
              _buildNoOfUsers(),
              const SizedBox(height: 24),
              _buildInventoryValues(),
              const SizedBox(height: 24),
              _buildTop10Stores(),
            ],
          ),
        const SizedBox(height: 24),
        // Graphique du bas
        _buildExpenseVsProfit(),
      ],
    );
  }


  // ─── INVENTAIRE VIEW ───
  void _refreshInventory() {
    setState(() {
      _inventoryFuture = SupabaseService.fetchProducts();
    });
  }

  Widget _buildInventaireView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── En-tête ──
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [_bleu, _vert]),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.inventory_2_rounded, color: Colors.white, size: 22),
            ),
            const SizedBox(width: 12),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Inventaire Global',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: _darkText)),
                Text('Tous les produits des vendeurs',
                    style: TextStyle(fontSize: 12, color: _greyText)),
              ],
            ),
            const Spacer(),
            GestureDetector(
              onTap: _refreshInventory,
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFEDF6FB),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.refresh_rounded, color: _bleu, size: 20),
              ),
            ),
          ],
        ),

        const SizedBox(height: 20),

        // ── Barre de recherche ──
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8, offset: const Offset(0, 2))],
          ),
          child: Row(
            children: [
              const Icon(Icons.search_rounded, color: _greyText, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  onChanged: (v) => setState(() => _inventorySearchQuery = v.toLowerCase()),
                  decoration: const InputDecoration(
                    hintText: 'Rechercher un produit, une boutique...',
                    border: InputBorder.none,
                    isDense: true,
                    hintStyle: TextStyle(fontSize: 13, color: _greyText),
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 20),

        // ── Table de données ──
        FutureBuilder<List<Map<String, dynamic>>>(
          future: _inventoryFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator()));
            }
            if (snapshot.hasError) {
              return Center(child: Text('Erreur: ${snapshot.error}', style: const TextStyle(color: _rouge)));
            }

            var products = snapshot.data ?? [];
            
            // Filtrage
            if (_inventorySearchQuery.isNotEmpty) {
              products = products.where((p) {
                final name = (p['name'] ?? '').toString().toLowerCase();
                final shop = (p['shops']?['name'] ?? '').toString().toLowerCase();
                return name.contains(_inventorySearchQuery) || shop.contains(_inventorySearchQuery);
              }).toList();
            }

            if (products.isEmpty) {
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.all(40),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                child: const Column(
                  children: [
                    Icon(Icons.inventory_2_outlined, size: 48, color: _greyText),
                    SizedBox(height: 12),
                    Text('Aucun produit trouvé', style: TextStyle(color: _greyText)),
                  ],
                ),
              );
            }

            return Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  headingRowColor: WidgetStateProperty.all(const Color(0xFFF9FAFB)),
                  columnSpacing: 24,
                  columns: const [
                    DataColumn(label: Text('PRODUIT', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                    DataColumn(label: Text('PRIX', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                    DataColumn(label: Text('STOCK', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                    DataColumn(label: Text('BOUTIQUE', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                    DataColumn(label: Text('VILLE', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                    DataColumn(label: Text('STATUT', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                    DataColumn(label: Text('ACTIONS', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                  ],
                  rows: products.map((p) {
                    final int stock = p['stock'] ?? 0;
                    return DataRow(
                      cells: [
                        DataCell(
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(p['name'] ?? 'Sans nom', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                              Text('Ref: ${p['id'].toString().substring(0, 8)}', style: const TextStyle(fontSize: 10, color: _greyText)),
                            ],
                          ),
                        ),
                        DataCell(Text('${p['price'] ?? 0} FCFA', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13))),
                        DataCell(
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: stock > 0 ? _vert.withOpacity(0.1) : _rouge.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text('$stock', style: TextStyle(color: stock > 0 ? _vert : _rouge, fontWeight: FontWeight.bold, fontSize: 12)),
                          ),
                        ),
                        DataCell(Text(p['shops']?['name'] ?? 'Inconnue', style: const TextStyle(fontSize: 13))),
                        DataCell(Text(p['shops']?['city'] ?? '-', style: const TextStyle(fontSize: 13))),
                        DataCell(
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: _bleu.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text('En vente', style: TextStyle(color: _bleu, fontSize: 11, fontWeight: FontWeight.bold)),
                          ),
                        ),
                        DataCell(
                          Row(
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit_outlined, color: _bleu, size: 18),
                                onPressed: () {},
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline_rounded, color: _rouge, size: 18),
                                onPressed: () {},
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  }).toList(),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  // ─── COMMANDES VIEW ───
  int _commandesFiltreIndex = 0;
  final List<String> _commandesFiltres = ['Tout', 'En attente', 'En cours', 'Livré', 'Annulé'];

  static const Color _bleu   = Color(0xFF2196F3);
  static const Color _vert   = Color(0xFF00BFA5);
  static const Color _orange = Color(0xFFFF9800);
  static const Color _rouge  = Color(0xFFEF4444);
  static const Color _violet = Color(0xFF7C4DFF);
  static const Color _darkText = Color(0xFF1A1A2E);
  static const Color _greyText = Color(0xFF6B7280);

  final List<Map<String, dynamic>> _commandes = [
    {
      'id': '#CMD-00124',
      'client': 'Aminata Traoré',
      'articles': 'Pizza Margherita x2, Jus Bissap',
      'montant': '12 500 FCFA',
      'date': 'Aujourd\'hui  11:32',
      'statut': 'En cours',
      'livreur': 'Madi Koné',
      'adresse': 'Secteur 15, Ouagadougou',
    },
    {
      'id': '#CMD-00123',
      'client': 'Ibrahim Ouédraogo',
      'articles': 'Thiéboudienne x1',
      'montant': '5 000 FCFA',
      'date': 'Aujourd\'hui  10:15',
      'statut': 'En attente',
      'livreur': 'Non assigné',
      'adresse': 'Gounghin, Ouagadougou',
    },
    {
      'id': '#CMD-00122',
      'client': 'Fatimata Sawadogo',
      'articles': 'Poulet braisé x1, Salade',
      'montant': '8 200 FCFA',
      'date': 'Aujourd\'hui  09:00',
      'statut': 'Livré',
      'livreur': 'Seydou Barro',
      'adresse': 'Karpala, Ouagadougou',
    },
    {
      'id': '#CMD-00121',
      'client': 'Ali Compaoré',
      'articles': 'Riz sauce arachide x3',
      'montant': '9 000 FCFA',
      'date': 'Hier  20:45',
      'statut': 'Annulé',
      'livreur': 'Non assigné',
      'adresse': 'Pissy, Ouagadougou',
    },
    {
      'id': '#CMD-00120',
      'client': 'Salimata Kaboré',
      'articles': 'Brochettes x5, Boisson',
      'montant': '6 800 FCFA',
      'date': 'Hier  18:30',
      'statut': 'Livré',
      'livreur': 'Madi Koné',
      'adresse': 'Patte d\'Oie, Ouagadougou',
    },
    {
      'id': '#CMD-00119',
      'client': 'Boureima Zongo',
      'articles': 'Hamburger x2, Frites',
      'montant': '7 500 FCFA',
      'date': 'Hier  15:10',
      'statut': 'En attente',
      'livreur': 'Non assigné',
      'adresse': 'Dapoya, Ouagadougou',
    },
  ];

  Color _statutCouleur(String statut) {
    switch (statut) {
      case 'En cours':   return _bleu;
      case 'En attente': return _orange;
      case 'Livré':      return _vert;
      case 'Annulé':     return _rouge;
      default:           return _greyText;
    }
  }

  IconData _statutIcone(String statut) {
    switch (statut) {
      case 'En cours':   return Icons.delivery_dining_rounded;
      case 'En attente': return Icons.hourglass_top_rounded;
      case 'Livré':      return Icons.check_circle_rounded;
      case 'Annulé':     return Icons.cancel_rounded;
      default:           return Icons.help_outline_rounded;
    }
  }

  Widget _buildCommandesView() {
    final filtrees = _commandesFiltreIndex == 0
        ? _commandes
        : _commandes.where((c) => c['statut'] == _commandesFiltres[_commandesFiltreIndex]).toList();

    final enAttente = _commandes.where((c) => c['statut'] == 'En attente').length;
    final enCours   = _commandes.where((c) => c['statut'] == 'En cours').length;
    final livrees   = _commandes.where((c) => c['statut'] == 'Livré').length;
    final annulees  = _commandes.where((c) => c['statut'] == 'Annulé').length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Titre ──
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [_bleu, _vert]),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.layers_rounded, color: Colors.white, size: 22),
            ),
            const SizedBox(width: 12),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Gestion des Commandes',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: _darkText)),
                Text('Suivi en temps réel',
                    style: TextStyle(fontSize: 12, color: _greyText)),
              ],
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [_bleu, _vert]),
                borderRadius: BorderRadius.circular(10),
                boxShadow: [BoxShadow(color: _bleu.withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 3))],
              ),
              child: const Row(
                children: [
                  Icon(Icons.add_rounded, color: Colors.white, size: 16),
                  SizedBox(width: 4),
                  Text('Nouvelle', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                ],
              ),
            ),
          ],
        ),

        const SizedBox(height: 20),

        // ── Stats cards ──
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _cmdStatCard('Total', '${_commandes.length}', Icons.receipt_long_rounded, const LinearGradient(colors: [_bleu, _vert])),
              const SizedBox(width: 12),
              _cmdStatCard('En attente', '$enAttente', Icons.hourglass_top_rounded, const LinearGradient(colors: [Color(0xFFFF9800), Color(0xFFFFB74D)])),
              const SizedBox(width: 12),
              _cmdStatCard('En cours', '$enCours', Icons.delivery_dining_rounded, const LinearGradient(colors: [_bleu, Color(0xFF42A5F5)])),
              const SizedBox(width: 12),
              _cmdStatCard('Livrées', '$livrees', Icons.check_circle_rounded, const LinearGradient(colors: [_vert, Color(0xFF4DB6AC)])),
              const SizedBox(width: 12),
              _cmdStatCard('Annulées', '$annulees', Icons.cancel_rounded, const LinearGradient(colors: [_rouge, Color(0xFFF87171)])),
            ],
          ),
        ),

        const SizedBox(height: 20),

        // ── Barre de recherche ──
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8, offset: const Offset(0, 2))],
          ),
          child: Row(
            children: [
              const Icon(Icons.search_rounded, color: _greyText, size: 20),
              const SizedBox(width: 10),
              const Expanded(
                child: Text('Rechercher une commande, un client…',
                    style: TextStyle(color: _greyText, fontSize: 13)),
              ),
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: const Color(0xFFEDF6FB),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.tune_rounded, color: _bleu, size: 18),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // ── Filtres ──
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: List.generate(_commandesFiltres.length, (i) {
              final actif = _commandesFiltreIndex == i;
              return GestureDetector(
                onTap: () => setState(() => _commandesFiltreIndex = i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    gradient: actif ? const LinearGradient(colors: [_bleu, _vert]) : null,
                    color: actif ? null : Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: actif
                        ? [BoxShadow(color: _bleu.withOpacity(0.3), blurRadius: 6, offset: const Offset(0, 2))]
                        : [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 4)],
                  ),
                  child: Text(
                    _commandesFiltres[i],
                    style: TextStyle(
                      color: actif ? Colors.white : _greyText,
                      fontWeight: actif ? FontWeight.bold : FontWeight.normal,
                      fontSize: 13,
                    ),
                  ),
                ),
              );
            }),
          ),
        ),

        const SizedBox(height: 16),

        // ── Liste des commandes ──
        if (filtrees.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 48),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Column(
              children: [
                Icon(Icons.inbox_rounded, size: 48, color: _greyText),
                SizedBox(height: 12),
                Text('Aucune commande', style: TextStyle(color: _greyText, fontSize: 14)),
              ],
            ),
          )
        else
          Column(
            children: filtrees.map((cmd) => _commandeCard(cmd)).toList(),
          ),
      ],
    );
  }

  Widget _cmdStatCard(String label, String valeur, IconData icon, LinearGradient gradient) {
    return Container(
      width: 130,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.25),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: Colors.white, size: 20),
          ),
          const SizedBox(height: 10),
          Text(valeur,
              style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 2),
          Text(label,
              style: TextStyle(color: Colors.white.withOpacity(0.85), fontSize: 11)),
        ],
      ),
    );
  }

  Widget _commandeCard(Map<String, dynamic> cmd) {
    final Color couleur = _statutCouleur(cmd['statut']);
    final IconData icone = _statutIcone(cmd['statut']);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 3))],
        border: Border.all(color: couleur.withOpacity(0.15)),
      ),
      child: Column(
        children: [
          // En-tête de la carte
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: couleur.withOpacity(0.06),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: couleur.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icone, color: couleur, size: 18),
                ),
                const SizedBox(width: 10),
                Text(cmd['id'],
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: _darkText)),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: couleur.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: couleur.withOpacity(0.3)),
                  ),
                  child: Text(cmd['statut'],
                      style: TextStyle(color: couleur, fontSize: 11, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),

          // Corps
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // Client & date
                Row(
                  children: [
                    Container(
                      width: 36, height: 36,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [_bleu, _vert]),
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          cmd['client'].toString().substring(0, 1),
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(cmd['client'],
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: _darkText)),
                          Text(cmd['date'],
                              style: const TextStyle(fontSize: 11, color: _greyText)),
                        ],
                      ),
                    ),
                    Text(cmd['montant'],
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: _darkText)),
                  ],
                ),

                const SizedBox(height: 10),
                const Divider(height: 1, color: Color(0xFFE5E7EB)),
                const SizedBox(height: 10),

                // Articles
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.shopping_bag_outlined, size: 15, color: _greyText),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(cmd['articles'],
                          style: const TextStyle(fontSize: 12, color: _greyText)),
                    ),
                  ],
                ),
                const SizedBox(height: 6),

                // Adresse
                Row(
                  children: [
                    const Icon(Icons.location_on_outlined, size: 15, color: _greyText),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(cmd['adresse'],
                          style: const TextStyle(fontSize: 12, color: _greyText)),
                    ),
                  ],
                ),
                const SizedBox(height: 6),

                // Livreur
                Row(
                  children: [
                    Icon(Icons.delivery_dining_rounded, size: 15,
                        color: cmd['livreur'] == 'Non assigné' ? _orange : _vert),
                    const SizedBox(width: 6),
                    Text(cmd['livreur'],
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: cmd['livreur'] == 'Non assigné' ? _orange : _vert,
                        )),
                  ],
                ),

                const SizedBox(height: 12),

                // Actions
                Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEDF6FB),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.visibility_outlined, size: 15, color: _bleu),
                              SizedBox(width: 4),
                              Text('Détails', style: TextStyle(color: _bleu, fontSize: 12, fontWeight: FontWeight.w600)),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (cmd['statut'] == 'En attente')
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(colors: [_bleu, _vert]),
                            borderRadius: BorderRadius.circular(10),
                            boxShadow: [BoxShadow(color: _bleu.withOpacity(0.3), blurRadius: 6, offset: const Offset(0, 2))],
                          ),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.person_add_outlined, size: 15, color: Colors.white),
                              SizedBox(width: 4),
                              Text('Assigner', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ),
                      ),
                    if (cmd['statut'] == 'En cours')
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: _violet.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: _violet.withOpacity(0.3)),
                          ),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.location_on_rounded, size: 15, color: _violet),
                              SizedBox(width: 4),
                              Text('Suivre', style: TextStyle(color: _violet, fontSize: 12, fontWeight: FontWeight.bold)),
                            ],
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

  // ─── UTILISATEURS VIEW ───
  String _usersSearchQuery = '';
  String _usersRoleFilter  = 'Tous';
  Future<List<Map<String, dynamic>>>? _usersFuture;

  // ─── INVENTAIRE VIEW ───
  String _inventorySearchQuery = '';
  Future<List<Map<String, dynamic>>>? _inventoryFuture;

  @override
  void initState() {
    super.initState();
    _usersFuture = SupabaseService.fetchUsersWithRoles();
    _inventoryFuture = SupabaseService.fetchProducts();
  }

  void _refreshUsers() {
    setState(() {
      _usersFuture = SupabaseService.fetchUsersWithRoles();
    });
  }

  Widget _buildUtilisateursView() {
    _usersFuture ??= SupabaseService.fetchUsersWithRoles();
    final rolesFiltres = ['Tous', 'livreur', 'client_vendeur', 'admin'];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Titre ──
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [_bleu, _vert]),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.people_alt_rounded, color: Colors.white, size: 22),
            ),
            const SizedBox(width: 12),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Gestion des Utilisateurs',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: _darkText)),
                Text('Roles, droits et documents',
                    style: TextStyle(fontSize: 12, color: _greyText)),
              ],
            ),
            const Spacer(),
            GestureDetector(
              onTap: _refreshUsers,
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFEDF6FB),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.refresh_rounded, color: _bleu, size: 20),
              ),
            ),
          ],
        ),

        const SizedBox(height: 20),

        // ── Barre de recherche ──
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8, offset: const Offset(0, 2))],
          ),
          child: Row(
            children: [
              const Icon(Icons.search_rounded, color: _greyText, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  onChanged: (v) => setState(() => _usersSearchQuery = v.toLowerCase()),
                  style: const TextStyle(fontSize: 13, color: _darkText),
                  decoration: const InputDecoration(
                    hintText: 'Rechercher par nom, profession, pays…',
                    hintStyle: TextStyle(color: _greyText, fontSize: 13),
                    border: InputBorder.none,
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),

        // ── Filtres par rôle ──
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: rolesFiltres.map((r) {
              final actif = _usersRoleFilter == r;
              return GestureDetector(
                onTap: () => setState(() => _usersRoleFilter = r),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    gradient: actif ? const LinearGradient(colors: [_bleu, _vert]) : null,
                    color: actif ? null : Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: actif
                        ? [BoxShadow(color: _bleu.withOpacity(0.3), blurRadius: 6, offset: const Offset(0, 2))]
                        : [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 4)],
                  ),
                  child: Row(
                    children: [
                      if (r == 'livreur')        const Icon(Icons.delivery_dining_rounded, size: 14, color: Colors.white70),
                      if (r == 'client_vendeur') const Icon(Icons.storefront_rounded, size: 14, color: Colors.white70),
                      if (r == 'admin')          const Icon(Icons.shield_rounded, size: 14, color: Colors.white70),
                      if (r != 'Tous') const SizedBox(width: 4),
                      Text(
                        r == 'client_vendeur' ? 'Vendeurs' : r == 'livreur' ? 'Livreurs' : r == 'admin' ? 'Admins' : 'Tous',
                        style: TextStyle(
                          color: actif ? Colors.white : _greyText,
                          fontWeight: actif ? FontWeight.bold : FontWeight.normal,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ),

        const SizedBox(height: 16),

        // ── Données Supabase ──
        FutureBuilder<List<Map<String, dynamic>>>(
          future: _usersFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 60),
                  child: CircularProgressIndicator(),
                ),
              );
            }
            if (snapshot.hasError) {
              debugPrint('ADMIN_DASHBOARD: Erreur lors du chargement des utilisateurs: ${snapshot.error}');
              return Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: _rouge.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _rouge.withOpacity(0.2)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline_rounded, color: _rouge),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Erreur de connexion Supabase',
                              style: TextStyle(fontWeight: FontWeight.bold, color: _rouge)),
                          Text('${snapshot.error}', style: const TextStyle(fontSize: 12, color: _greyText)),
                        ],
                      ),
                    ),
                    GestureDetector(
                      onTap: _refreshUsers,
                      child: const Icon(Icons.refresh_rounded, color: _rouge),
                    ),
                  ],
                ),
              );
            }

            var users = snapshot.data ?? [];

            // Filtre par rôle
            if (_usersRoleFilter != 'Tous') {
              users = users.where((u) => u['role'] == _usersRoleFilter).toList();
            }

            // Filtre par recherche
            if (_usersSearchQuery.isNotEmpty) {
              users = users.where((u) {
                final nom = '${u['first_name'] ?? ''} ${u['last_name'] ?? ''}'.toLowerCase();
                final pays = (u['country'] ?? '').toString().toLowerCase();
                final prof = (u['profession'] ?? '').toString().toLowerCase();
                return nom.contains(_usersSearchQuery) ||
                    pays.contains(_usersSearchQuery) ||
                    prof.contains(_usersSearchQuery);
              }).toList();
            }

            // Stats
            final total     = (snapshot.data ?? []).length;
            final livreurs  = (snapshot.data ?? []).where((u) => u['role'] == 'livreur').length;
            final vendeurs  = (snapshot.data ?? []).where((u) => u['role'] == 'client_vendeur').length;
            final admins    = (snapshot.data ?? []).where((u) => u['role'] == 'admin').length;

            return Column(
              children: [
                // ── Stats (plus compactes) ──
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _userStatCard('Total', '$total', Icons.people_rounded, const LinearGradient(colors: [_bleu, _vert])),
                      const SizedBox(width: 10),
                      _userStatCard('Livreurs', '$livreurs', Icons.delivery_dining_rounded, const LinearGradient(colors: [Color(0xFF7C4DFF), Color(0xFF9C6FFF)])),
                      const SizedBox(width: 10),
                      _userStatCard('Vendeurs', '$vendeurs', Icons.storefront_rounded, const LinearGradient(colors: [_orange, Color(0xFFFFB74D)])),
                      const SizedBox(width: 10),
                      _userStatCard('Admins', '$admins', Icons.shield_rounded, const LinearGradient(colors: [_rouge, Color(0xFFF87171)])),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                if (users.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 48),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                    child: const Column(
                      children: [
                        Icon(Icons.person_search_rounded, size: 48, color: _greyText),
                        SizedBox(height: 12),
                        Text('Aucun utilisateur trouvé', style: TextStyle(color: _greyText, fontSize: 14)),
                      ],
                    ),
                  )
                else
                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
                    ),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: DataTable(
                        headingRowColor: WidgetStateProperty.all(const Color(0xFFF9FAFB)),
                        columnSpacing: 24,
                        horizontalMargin: 16,
                        columns: const [
                          DataColumn(label: Text('UTILISATEUR', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                          DataColumn(label: Text('RÔLE', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                          DataColumn(label: Text('LOCALISATION', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                          DataColumn(label: Text('INSCRIPTION', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                          DataColumn(label: Text('STATUT', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                          DataColumn(label: Text('', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))), // Actions
                        ],
                        rows: users.map((u) {
                          final bool isActive = u['is_active'] ?? true;
                          final String nom = '${u['first_name'] ?? ''} ${u['last_name'] ?? ''}'.trim();
                          final String initiale = nom.isNotEmpty ? nom[0].toUpperCase() : '?';
                          final String dateStr = u['created_at'] != null ? u['created_at'].toString().substring(0, 10) : '-';
                          
                          Color roleColor;
                          String roleLabel;
                          switch (u['role']) {
                            case 'livreur': roleColor = _violet; roleLabel = 'Livreur'; break;
                            case 'client_vendeur': roleColor = _orange; roleLabel = 'Vendeur'; break;
                            case 'admin': roleColor = _rouge; roleLabel = 'Admin'; break;
                            default: roleColor = _greyText; roleLabel = 'Inconnu';
                          }

                          return DataRow(
                            cells: [
                              DataCell(
                                Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 14,
                                      backgroundColor: roleColor.withOpacity(0.2),
                                      child: Text(initiale, style: TextStyle(color: roleColor, fontSize: 10, fontWeight: FontWeight.bold)),
                                    ),
                                    const SizedBox(width: 10),
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Text(nom.isEmpty ? 'Utilisateur' : nom, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                        Text(u['profession'] ?? 'Non spécifié', style: const TextStyle(fontSize: 10, color: _greyText)),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              DataCell(
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(color: roleColor.withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
                                  child: Text(roleLabel, style: TextStyle(color: roleColor, fontSize: 11, fontWeight: FontWeight.bold)),
                                ),
                              ),
                              DataCell(Text('${u['city'] ?? '-'}${u['country'] != null ? ', ${u['country']}' : ''}', style: const TextStyle(fontSize: 12))),
                              DataCell(Text(dateStr, style: const TextStyle(fontSize: 12, color: _greyText))),
                              DataCell(
                                Container(
                                  width: 8, height: 8,
                                  decoration: BoxDecoration(shape: BoxShape.circle, color: isActive ? _vert : _rouge),
                                ),
                              ),
                              DataCell(
                                PopupMenuButton(
                                  icon: const Icon(Icons.more_vert_rounded, size: 18, color: _greyText),
                                  itemBuilder: (context) => [
                                    PopupMenuItem(
                                      onTap: () => _showChangeRoleDialog(u),
                                      child: const Row(
                                        children: [
                                          Icon(Icons.badge_outlined, size: 16, color: _bleu),
                                          SizedBox(width: 8),
                                          Text('Changer le rôle', style: TextStyle(fontSize: 13)),
                                        ],
                                      ),
                                    ),
                                    PopupMenuItem(
                                      onTap: () => _toggleUser(u),
                                      child: Row(
                                        children: [
                                          Icon(isActive ? Icons.block_flipped : Icons.check_circle_outline, size: 16, color: isActive ? _rouge : _vert),
                                          SizedBox(width: 8),
                                          Text(isActive ? 'Désactiver' : 'Activer', style: TextStyle(fontSize: 13, color: isActive ? _rouge : _vert)),
                                        ],
                                      ),
                                    ),
                                    const PopupMenuItem(
                                      child: Row(
                                        children: [
                                          Icon(Icons.visibility_outlined, size: 16, color: _greyText),
                                          SizedBox(width: 8),
                                          Text('Détails', style: TextStyle(fontSize: 13)),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          );
                        }).toList(),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _userStatCard(String label, String val, IconData icon, LinearGradient gradient) {
    return Container(
      width: 110,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 8, offset: const Offset(0, 3))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(color: Colors.white.withOpacity(0.25), borderRadius: BorderRadius.circular(8)),
            child: Icon(icon, color: Colors.white, size: 16),
          ),
          const SizedBox(height: 8),
          Text(val, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
          Text(label, style: TextStyle(color: Colors.white.withOpacity(0.85), fontSize: 11)),
        ],
      ),
    );
  }

  Widget _docBadge(String label, IconData icon, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Row(
          children: [
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 4),
            Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: color)),
            const SizedBox(width: 4),
            Icon(Icons.open_in_new_rounded, size: 11, color: color),
          ],
        ),
      ),
    );
  }

  void _toggleUser(Map<String, dynamic> u) async {
    final bool current = u['is_active'] ?? true;
    final String nom = '${u['first_name'] ?? ''} ${u['last_name'] ?? ''}'.trim();
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(current ? 'Désactiver le compte ?' : 'Activer le compte ?'),
        content: Text('${current ? "Désactiver" : "Activer"} le compte de $nom ?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: current ? _rouge : _vert, foregroundColor: Colors.white),
            child: Text(current ? 'Désactiver' : 'Activer'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await SupabaseService.toggleUserActive(u['id'], !current);
      _refreshUsers();
    }
  }

  void _showChangeRoleDialog(Map<String, dynamic> u) async {
    final String nom = '${u['first_name'] ?? ''} ${u['last_name'] ?? ''}'.trim();
    String? selectedRole = u['role'] ?? 'client_vendeur';
    final Map<String, String> rolesLabels = {
      'livreur': 'Livreur',
      'client_vendeur': 'Vendeur',
      'admin': 'Administrateur',
    };

    final String? newRole = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Rôle de $nom'),
        content: StatefulBuilder(
          builder: (context, setStateDialog) => Column(
            mainAxisSize: MainAxisSize.min,
            children: rolesLabels.entries.map((e) {
              return RadioListTile<String>(
                value: e.key,
                groupValue: selectedRole,
                title: Text(e.value),
                activeColor: _bleu,
                onChanged: (v) => setStateDialog(() => selectedRole = v),
              );
            }).toList(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, selectedRole),
            style: ElevatedButton.styleFrom(
              backgroundColor: _bleu, foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Confirmer'),
          ),
        ],
      ),
    );

    if (newRole != null && newRole != u['role']) {
      await SupabaseService.updateUserRole(u['id'], newRole);
      _refreshUsers();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Rôle mis à jour : ${rolesLabels[newRole]}'),
            backgroundColor: _vert,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    }
  }


  Future<void> _openUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Impossible d\'ouvrir le lien')),
      );
    }
  }

  // ─── TOP BAR ───
  Widget _buildTopBar(bool isDesktop) {
    return Row(
      children: [
        if (!isDesktop) ...[
          IconButton(
            icon: const Icon(Icons.menu, color: primaryText),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
          const SizedBox(width: 8),
        ],
        const Text(
          'Welcome Nirmal !',
          style: TextStyle(color: primaryText, fontSize: 24, fontWeight: FontWeight.bold),
        ),
        const Spacer(),
        // Search bar
        Container(
          width: 250,
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: const Row(
            children: [
              Expanded(
                child: TextField(
                  decoration: InputDecoration(
                    hintText: 'Search',
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
              Icon(Icons.search, color: Colors.grey, size: 20),
            ],
          ),
        ),
        const SizedBox(width: 16),
        // Thème toggle
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          decoration: BoxDecoration(
            color: const Color(0xFFDFE9F1),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(color: primaryText, shape: BoxShape.circle),
                child: const Icon(Icons.wb_sunny, color: Colors.white, size: 14),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.nightlight_round, color: primaryText, size: 14),
              const SizedBox(width: 8),
            ],
          ),
        ),
        const SizedBox(width: 16),
        // Notifications
        Stack(
          children: [
            const Icon(Icons.notifications_none, color: primaryText, size: 28),
            Positioned(
              right: 2,
              top: 2,
              child: Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ─── OVERVIEW CARDS ───
  Widget _buildOverviewCards() {
    return GridView.count(
      crossAxisCount: MediaQuery.of(context).size.width > 1200 ? 4 : (MediaQuery.of(context).size.width > 800 ? 2 : 1),
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 24,
      mainAxisSpacing: 24,
      childAspectRatio: 2.5,
      children: [
        _buildStatCard('Total Products', '5483', Icons.inventory_2, const Color(0xFFE8F5EE), const Color(0xFF277A5B)),
        _buildStatCard('Orders', '2859', Icons.layers, const Color(0xFFE8F5EE), const Color(0xFF277A5B)),
        _buildStatCard('Total Stock', '5483', Icons.trending_up, const Color(0xFFE8F5EE), const Color(0xFF277A5B)),
        _buildStatCard('Out of Stock', '38', Icons.remove_shopping_cart, const Color(0xFFFBECEB), const Color(0xFFC04F43), isAlert: true),
      ],
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color iconBg, Color iconColor, {bool isAlert = false}) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: isAlert ? Border.all(color: const Color(0xFFE4BCB5), width: 1.5) : Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: iconColor),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: primaryText)),
                const SizedBox(height: 4),
                Text(title, style: TextStyle(fontSize: 13, color: Colors.grey.shade600, fontWeight: FontWeight.w500)),
              ],
            ),
          ),
          if (isAlert)
            const Align(
              alignment: Alignment.bottomRight,
              child: Icon(Icons.info_outline, color: Color(0xFFC04F43), size: 18),
            )
        ],
      ),
    );
  }

  // ─── NO OF USERS ───
  Widget _buildNoOfUsers() {
    return Container(
      height: 250,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('No of users', style: TextStyle(color: primaryText, fontWeight: FontWeight.bold, fontSize: 16)),
              Icon(Icons.more_vert, color: Colors.grey),
            ],
          ),
          const Spacer(),
          Center(
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE5EFF4),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(Icons.people_alt, color: primaryText, size: 40),
                ),
                const SizedBox(height: 24),
                const Text('583 K', style: TextStyle(color: primaryText, fontSize: 32, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text('Total Customers', style: TextStyle(color: Colors.grey.shade600, fontSize: 14)),
              ],
            ),
          ),
          const Spacer(),
        ],
      ),
    );
  }

  // ─── INVENTORY VALUES ───
  Widget _buildInventoryValues() {
    return Container(
      height: 250,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Inventory Values', style: TextStyle(color: primaryText, fontWeight: FontWeight.bold, fontSize: 16)),
          Expanded(
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      PieChart(
                        PieChartData(
                          sectionsSpace: 0,
                          centerSpaceRadius: 40,
                          startDegreeOffset: -90,
                          sections: [
                            PieChartSectionData(
                              color: const Color(0xFFA7C5D7),
                              value: 32,
                              title: '',
                              radius: 35,
                            ),
                            PieChartSectionData(
                              color: const Color(0xFF4C758F),
                              value: 68,
                              title: '',
                              radius: 35,
                            ),
                          ],
                        ),
                      ),
                      const Text(
                        '68%',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      const Positioned(
                        top: 40,
                        right: 40,
                        child: Text('32%', style: TextStyle(color: primaryText, fontWeight: FontWeight.bold, fontSize: 12)),
                      )
                    ],
                  ),
                ),
                Expanded(
                  flex: 1,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(width: 14, height: 14, decoration: BoxDecoration(color: const Color(0xFFA7C5D7), borderRadius: BorderRadius.circular(4))),
                          const SizedBox(width: 8),
                          const Text('Sold units', style: TextStyle(color: primaryText, fontSize: 13, fontWeight: FontWeight.w500)),
                        ],
                      ),
                      const SizedBox(height: 24),
                      Row(
                        children: [
                          Container(width: 14, height: 14, decoration: BoxDecoration(color: const Color(0xFF4C758F), borderRadius: BorderRadius.circular(4))),
                          const SizedBox(width: 8),
                          const Text('Total units', style: TextStyle(color: primaryText, fontSize: 13, fontWeight: FontWeight.w500)),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── TOP 10 STORES ───
  Widget _buildTop10Stores() {
    final List<Map<String, dynamic>> stores = [
      {'name': 'Gateway str', 'val': 874, 'max': 900},
      {'name': 'The Rustic Fox', 'val': 721, 'max': 900},
      {'name': 'Velvet Vine', 'val': 598, 'max': 900},
      {'name': 'Blue Harbor', 'val': 586, 'max': 900},
      {'name': 'Nebula Novelties', 'val': 395, 'max': 900},
      {'name': 'Crimson Crafters', 'val': 344, 'max': 900},
      {'name': 'Tidal Treasures', 'val': 274, 'max': 900},
      {'name': 'Whimsy Wid', 'val': 213, 'max': 900},
      {'name': 'Mercantile', 'val': 183, 'max': 900},
      {'name': 'Emporium', 'val': 176, 'max': 900},
    ];

    return Container(
      height: 250,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Top 10 Stores by sales', style: TextStyle(color: primaryText, fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 16),
          Expanded(
            child: ListView.builder(
              itemCount: stores.length,
              itemBuilder: (context, index) {
                final s = stores[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8.0),
                  child: Row(
                    children: [
                      SizedBox(width: 100, child: Text(s['name'], style: TextStyle(fontSize: 11, color: Colors.grey.shade700))),
                      Expanded(
                        child: Stack(
                          children: [
                            Container(
                              height: 8,
                              decoration: BoxDecoration(
                                color: const Color(0xFFF0F4F8),
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            FractionallySizedBox(
                              widthFactor: s['val'] / s['max'],
                              child: Container(
                                height: 8,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF4C758F),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(width: 30, child: Text('${s['val']}k', style: TextStyle(fontSize: 11, color: Colors.grey.shade700, fontWeight: FontWeight.bold), textAlign: TextAlign.right)),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ─── EXPENSE VS PROFIT ───
  Widget _buildExpenseVsProfit() {
    return Container(
      height: 350,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Expense vs Profit', style: TextStyle(color: primaryText, fontWeight: FontWeight.bold, fontSize: 16)),
              Text('Last 6 months', style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
            ],
          ),
          const SizedBox(height: 24),
          Expanded(
            child: LineChart(
              LineChartData(
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: 10,
                  getDrawingHorizontalLine: (value) {
                    return FlLine(color: Colors.grey.shade200, strokeWidth: 1, dashArray: [5, 5]);
                  },
                ),
                titlesData: FlTitlesData(
                  show: true,
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 30,
                      interval: 1,
                      getTitlesWidget: (value, meta) {
                        const style = TextStyle(color: Color(0xFF254761), fontSize: 12);
                        Widget text;
                        switch (value.toInt()) {
                          case 0: text = const Text('Dec', style: style); break;
                          case 1: text = const Text('Jan', style: style); break;
                          case 2: text = const Text('Feb', style: style); break;
                          case 3: text = const Text('Mar', style: style); break;
                          case 4: text = const Text('April', style: style); break;
                          case 5: text = const Text('May', style: style); break;
                          case 6: text = const Text('Jun', style: style); break;
                          default: text = const Text('', style: style); break;
                        }
                        return SideTitleWidget(meta: meta, child: text);
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: 10,
                      reservedSize: 42,
                      getTitlesWidget: (value, meta) {
                        if (value == 0) return const SizedBox.shrink();
                        return Text('${value.toInt()}k', style: TextStyle(color: Colors.grey.shade600, fontSize: 12));
                      },
                    ),
                  ),
                ),
                borderData: FlBorderData(show: false),
                minX: 0,
                maxX: 6,
                minY: 0,
                maxY: 45,
                lineBarsData: [
                  // Profit Line (Greenish)
                  LineChartBarData(
                    spots: const [
                      FlSpot(0, 25),
                      FlSpot(1, 15),
                      FlSpot(2, 22),
                      FlSpot(3, 20),
                      FlSpot(4, 30),
                      FlSpot(5, 36),
                      FlSpot(6, 35),
                    ],
                    isCurved: true,
                    color: const Color(0xFF67B594),
                    barWidth: 3,
                    isStrokeCapRound: true,
                    dotData: FlDotData(
                      show: true,
                      checkToShowDot: (spot, barData) => spot.x == 6, // Show Highest Profit dot
                      getDotPainter: (spot, percent, barData, index) => FlDotCirclePainter(
                        radius: 4,
                        color: const Color(0xFF67B594),
                        strokeWidth: 2,
                        strokeColor: Colors.white,
                      ),
                    ),
                    belowBarData: BarAreaData(
                      show: true,
                      color: const Color(0xFF67B594).withOpacity(0.1),
                    ),
                  ),
                  // Expense Line (Reddish)
                  LineChartBarData(
                    spots: const [
                      FlSpot(0, 15),
                      FlSpot(1, 24),
                      FlSpot(2, 20),
                      FlSpot(3, 25),
                      FlSpot(4, 30),
                      FlSpot(5, 18),
                      FlSpot(6, 15),
                    ],
                    isCurved: true,
                    color: const Color(0xFFE58774),
                    barWidth: 3,
                    isStrokeCapRound: true,
                    dotData: FlDotData(
                      show: true,
                      checkToShowDot: (spot, barData) => spot.x == 4, // Show Highest Expense dot
                      getDotPainter: (spot, percent, barData, index) => FlDotCirclePainter(
                        radius: 4,
                        color: const Color(0xFFE58774),
                        strokeWidth: 2,
                        strokeColor: Colors.white,
                      ),
                    ),
                    belowBarData: BarAreaData(
                      show: true,
                      color: const Color(0xFFE58774).withOpacity(0.1),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
