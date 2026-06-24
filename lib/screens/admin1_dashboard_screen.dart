import 'package:flutter/material.dart';
import '../services/supabase_service.dart';
import 'page_connexion/welcome_screen.dart';

/// Dashboard Admin Niveau 1
/// Accès : Tableau de bord, Boutiques, Inventaire, Galerie Articles, Commandes
/// Support, Paramètres, Déconnexion
class Admin1DashboardScreen extends StatefulWidget {
  const Admin1DashboardScreen({super.key});

  @override
  State<Admin1DashboardScreen> createState() => _Admin1DashboardScreenState();
}

class _Admin1DashboardScreenState extends State<Admin1DashboardScreen> {
  static const Color sidebarTop = Color(0xFF1565C0);
  static const Color sidebarBottom = Color(0xFF1976D2);
  static const Color sidebarInactiveText = Color(0xFFB3C6F5);
  static const Color bodyBg = Colors.white;
  static const Color primaryText = Color(0xFF1A237E);

  int _selectedIndex = 0;
  Future<Map<String, dynamic>?>? _profileFuture;
  Future<List<Map<String, dynamic>>>? _inventoryFuture;
  Future<List<Map<String, dynamic>>>? _boutiquesFuture;
  Future<List<Map<String, dynamic>>>? _commandesFuture;

  // Variables requises par les tabs (part of admin_dashboard_screen)
  String _inventorySearchQuery = '';
  String _boutiquesSearchQuery = '';
  int _commandesFiltreIndex = 0;
  final List<String> _commandesFiltres = ['Tout', 'En attente', 'En cours', 'Livré', 'Annulé'];
  String _galerieSearchQuery = '';

  final List<Map<String, dynamic>> _menuItems = [
    {'title': 'Tableau de bord', 'icon': Icons.dashboard_customize_outlined},
    {'title': 'Boutiques', 'icon': Icons.storefront_outlined},
    {'title': 'Inventaire', 'icon': Icons.inventory_2_outlined},
    {'title': 'Galerie Articles', 'icon': Icons.image_outlined},
    {'title': 'Commandes', 'icon': Icons.layers_outlined},
    {'title': 'Support', 'icon': Icons.build_outlined},
    {'title': 'Paramètres', 'icon': Icons.settings_outlined},
  ];

  @override
  void initState() {
    super.initState();
    _profileFuture = SupabaseService.getProfile();
    _inventoryFuture = SupabaseService.fetchProducts();
    _boutiquesFuture = SupabaseService.fetchShopsWithDetails();
    _commandesFuture = SupabaseService.fetchOrders();
  }

  @override
  Widget build(BuildContext context) {
    final bool isDesktop = MediaQuery.of(context).size.width >= 1000;
    return Scaffold(
      backgroundColor: bodyBg,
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

  Widget _buildSidebar() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [sidebarTop, sidebarBottom],
        ),
      ),
      child: Column(
        children: [
          const SizedBox(height: 40),
          FutureBuilder<Map<String, dynamic>?>(
            future: _profileFuture,
            builder: (context, snapshot) {
              final profile = snapshot.data;
              final nom = profile != null
                  ? '${profile['first_name'] ?? ''} ${profile['last_name'] ?? ''}'.trim()
                  : 'Admin 1';
              final email = SupabaseService.client.auth.currentUser?.email ?? '';
              final avatarUrl = profile?['avatar_url'];
              return Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white24, width: 2),
                    ),
                    child: CircleAvatar(
                      radius: 35,
                      backgroundImage: avatarUrl != null
                          ? NetworkImage(avatarUrl)
                          : const NetworkImage('https://i.pravatar.cc/150?img=12'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Badge niveau
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1565C0).withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white38),
                    ),
                    child: const Text(
                      'Admin Niveau 1',
                      style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    nom.isEmpty ? 'Administrateur' : nom,
                    style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    email,
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 11),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 24),
          Expanded(
            child: ListView.builder(
              itemCount: _menuItems.length,
              itemBuilder: (context, index) {
                final item = _menuItems[index];
                final isActive = _selectedIndex == index;
                return GestureDetector(
                  onTap: () => setState(() => _selectedIndex = index),
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: isActive ? Colors.white.withValues(alpha: 0.20) : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(item['icon'], color: isActive ? Colors.white : sidebarInactiveText, size: 20),
                        const SizedBox(width: 16),
                        Text(
                          item['title'],
                          style: TextStyle(
                            color: isActive ? Colors.white : sidebarInactiveText,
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
          InkWell(
            onTap: () async {
              await SupabaseService.signOut();
              if (mounted) {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const WelcomeScreen()),
                  (route) => false,
                );
              }
            },
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Row(
                children: [
                  Icon(Icons.power_settings_new, color: sidebarInactiveText, size: 20),
                  const SizedBox(width: 16),
                  Text('Déconnexion', style: TextStyle(color: sidebarInactiveText, fontSize: 14, fontWeight: FontWeight.w500)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMainContent(bool isDesktop) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTopBar(isDesktop),
          const SizedBox(height: 24),
          if (_selectedIndex == 0)
            _buildDashboard1View(isDesktop)
          else if (_selectedIndex == 1)
            _Admin1BoutiquesView(isDesktop: isDesktop, boutiquesFuture: _boutiquesFuture!, search: _boutiquesSearchQuery, onSearchChanged: (v) => setState(() => _boutiquesSearchQuery = v))
          else if (_selectedIndex == 2)
            _Admin1InventaireView(isDesktop: isDesktop, inventoryFuture: _inventoryFuture!, search: _inventorySearchQuery, onSearchChanged: (v) => setState(() => _inventorySearchQuery = v))
          else if (_selectedIndex == 3)
            _Admin1GalerieView(isDesktop: isDesktop, inventoryFuture: _inventoryFuture!, search: _galerieSearchQuery, onSearchChanged: (v) => setState(() => _galerieSearchQuery = v))
          else if (_selectedIndex == 4)
            _Admin1CommandesView(commandesFuture: _commandesFuture!, filtreIndex: _commandesFiltreIndex, filtres: _commandesFiltres, onFiltreChanged: (i) => setState(() => _commandesFiltreIndex = i))
          else if (_selectedIndex == 5)
            _buildSupportCard()
          else
            _buildParametresCard(),
        ],
      ),
    );
  }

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
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FutureBuilder<Map<String, dynamic>?>(
              future: _profileFuture,
              builder: (context, snapshot) {
                final nom = snapshot.data?['first_name'] ?? 'Admin';
                return Text(
                  'Bienvenue $nom !',
                  style: const TextStyle(color: primaryText, fontSize: 22, fontWeight: FontWeight.bold),
                );
              },
            ),
            const Text('Gestion boutiques & inventaire', style: TextStyle(color: Colors.grey, fontSize: 12)),
          ],
        ),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF1565C0), Color(0xFF1976D2)]),
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Row(
            children: [
              Icon(Icons.shield_outlined, color: Colors.white, size: 14),
              SizedBox(width: 6),
              Text('Admin 1', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDashboard1View(bool isDesktop) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(Icons.dashboard_customize_rounded, color: Color(0xFF1565C0), size: 24),
            SizedBox(width: 10),
            Text('Tableau de bord', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: primaryText)),
          ],
        ),
        const SizedBox(height: 20),
        FutureBuilder<List<List<Map<String, dynamic>>>>(
          future: Future.wait([
            _inventoryFuture ?? Future.value([]),
            _boutiquesFuture ?? Future.value([]),
            _commandesFuture ?? Future.value([]),
          ]),
          builder: (context, snapshot) {
            final products = snapshot.data?[0] ?? [];
            final boutiques = snapshot.data?[1] ?? [];
            final commandes = snapshot.data?[2] ?? [];
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _statCard('Produits', '${products.length}', Icons.inventory_2_rounded, const LinearGradient(colors: [Color(0xFF1565C0), Color(0xFF42A5F5)])),
                  const SizedBox(width: 14),
                  _statCard('Boutiques', '${boutiques.length}', Icons.storefront_rounded, const LinearGradient(colors: [Color(0xFF00897B), Color(0xFF4DB6AC)])),
                  const SizedBox(width: 14),
                  _statCard('Commandes', '${commandes.length}', Icons.layers_rounded, const LinearGradient(colors: [Color(0xFFE65100), Color(0xFFFFB74D)])),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: const Color(0xFFE3F2FD),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFF1565C0).withValues(alpha: 0.2)),
          ),
          child: const Row(
            children: [
              Icon(Icons.info_outline, color: Color(0xFF1565C0)),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Vous avez accès à la gestion des Boutiques, Inventaire, Galerie d\'Articles et Commandes. Utilisez le menu latéral pour naviguer.',
                  style: TextStyle(color: Color(0xFF1565C0), fontSize: 13),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _statCard(String label, String value, IconData icon, LinearGradient gradient) {
    return Container(
      width: 150,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.12), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.25), borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: Colors.white, size: 20),
          ),
          const SizedBox(height: 12),
          Text(value, style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(label, style: TextStyle(color: Colors.white.withValues(alpha: 0.88), fontSize: 12)),
        ],
      ),
    );
  }

  Widget _buildSupportCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10)],
      ),
      child: const Column(
        children: [
          Icon(Icons.build_outlined, size: 48, color: Colors.grey),
          SizedBox(height: 12),
          Text('Support', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          SizedBox(height: 8),
          Text('Contactez l\'équipe technique pour toute assistance.', style: TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }

  Widget _buildParametresCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10)],
      ),
      child: const Column(
        children: [
          Icon(Icons.settings_outlined, size: 48, color: Colors.grey),
          SizedBox(height: 12),
          Text('Paramètres', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          SizedBox(height: 8),
          Text('Configuration de votre compte administrateur.', style: TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }
}

// ─── Vues simplifiées pour Admin 1 ───

class _Admin1BoutiquesView extends StatelessWidget {
  final bool isDesktop;
  final Future<List<Map<String, dynamic>>> boutiquesFuture;
  final String search;
  final ValueChanged<String> onSearchChanged;
  const _Admin1BoutiquesView({required this.isDesktop, required this.boutiquesFuture, required this.search, required this.onSearchChanged});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(Icons.storefront_rounded, color: Color(0xFF1565C0), size: 24),
            SizedBox(width: 10),
            Text('Boutiques', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF1A237E))),
          ],
        ),
        const SizedBox(height: 16),
        TextField(
          onChanged: onSearchChanged,
          decoration: InputDecoration(
            hintText: 'Rechercher une boutique...',
            prefixIcon: const Icon(Icons.search),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            filled: true,
            fillColor: Colors.white,
          ),
        ),
        const SizedBox(height: 16),
        FutureBuilder<List<Map<String, dynamic>>>(
          future: boutiquesFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            final boutiques = (snapshot.data ?? []).where((b) {
              if (search.isEmpty) return true;
              final name = (b['name'] ?? '').toString().toLowerCase();
              return name.contains(search.toLowerCase());
            }).toList();
            if (boutiques.isEmpty) {
              return const Center(child: Padding(padding: EdgeInsets.all(40), child: Text('Aucune boutique trouvée', style: TextStyle(color: Colors.grey))));
            }
            return ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: boutiques.length,
              itemBuilder: (context, i) {
                final b = boutiques[i];
                final profile = b['profiles'];
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 8)],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 50, height: 50,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          color: const Color(0xFFE3F2FD),
                          image: b['photo_url'] != null ? DecorationImage(image: NetworkImage(b['photo_url']), fit: BoxFit.cover) : null,
                        ),
                        child: b['photo_url'] == null ? const Icon(Icons.store, color: Color(0xFF1565C0)) : null,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(b['name'] ?? 'Boutique', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                            if (b['city'] != null) Text(b['city'], style: const TextStyle(color: Colors.grey, fontSize: 12)),
                            if (profile != null) Text('${profile['first_name'] ?? ''} ${profile['last_name'] ?? ''}', style: const TextStyle(color: Color(0xFF1565C0), fontSize: 12)),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: const Color(0xFFE3F2FD), borderRadius: BorderRadius.circular(20)),
                        child: Text(b['category'] ?? 'Général', style: const TextStyle(color: Color(0xFF1565C0), fontSize: 11)),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }
}

class _Admin1InventaireView extends StatelessWidget {
  final bool isDesktop;
  final Future<List<Map<String, dynamic>>> inventoryFuture;
  final String search;
  final ValueChanged<String> onSearchChanged;
  const _Admin1InventaireView({required this.isDesktop, required this.inventoryFuture, required this.search, required this.onSearchChanged});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(Icons.inventory_2_rounded, color: Color(0xFF1565C0), size: 24),
            SizedBox(width: 10),
            Text('Inventaire', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF1A237E))),
          ],
        ),
        const SizedBox(height: 16),
        TextField(
          onChanged: onSearchChanged,
          decoration: InputDecoration(
            hintText: 'Rechercher un produit...',
            prefixIcon: const Icon(Icons.search),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            filled: true,
            fillColor: Colors.white,
          ),
        ),
        const SizedBox(height: 16),
        FutureBuilder<List<Map<String, dynamic>>>(
          future: inventoryFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            final products = (snapshot.data ?? []).where((p) {
              if (search.isEmpty) return true;
              return (p['name'] ?? '').toString().toLowerCase().contains(search.toLowerCase());
            }).toList();
            if (products.isEmpty) {
              return const Center(child: Padding(padding: EdgeInsets.all(40), child: Text('Aucun produit trouvé', style: TextStyle(color: Colors.grey))));
            }
            return ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: products.length,
              itemBuilder: (context, i) {
                final p = products[i];
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 6)],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 44, height: 44,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          color: const Color(0xFFE3F2FD),
                          image: p['image_url'] != null ? DecorationImage(image: NetworkImage(p['image_url']), fit: BoxFit.cover) : null,
                        ),
                        child: p['image_url'] == null ? const Icon(Icons.inventory_2, color: Color(0xFF1565C0), size: 20) : null,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(p['name'] ?? 'Produit', style: const TextStyle(fontWeight: FontWeight.bold)),
                            Text('Stock: ${p['stock'] ?? 0} • Prix: ${p['price'] ?? 0} FCFA', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: p['is_published'] == true ? const Color(0xFFE8F5E9) : const Color(0xFFFFF3E0),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          p['is_published'] == true ? 'Publié' : 'Brouillon',
                          style: TextStyle(color: p['is_published'] == true ? Colors.green.shade700 : Colors.orange.shade700, fontSize: 11),
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }
}

class _Admin1GalerieView extends StatelessWidget {
  final bool isDesktop;
  final Future<List<Map<String, dynamic>>> inventoryFuture;
  final String search;
  final ValueChanged<String> onSearchChanged;
  const _Admin1GalerieView({required this.isDesktop, required this.inventoryFuture, required this.search, required this.onSearchChanged});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(Icons.image_rounded, color: Color(0xFF1565C0), size: 24),
            SizedBox(width: 10),
            Text('Galerie Articles', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF1A237E))),
          ],
        ),
        const SizedBox(height: 16),
        TextField(
          onChanged: onSearchChanged,
          decoration: InputDecoration(
            hintText: 'Rechercher...',
            prefixIcon: const Icon(Icons.search),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            filled: true,
            fillColor: Colors.white,
          ),
        ),
        const SizedBox(height: 16),
        FutureBuilder<List<Map<String, dynamic>>>(
          future: inventoryFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            final products = (snapshot.data ?? [])
                .where((p) => p['image_url'] != null && p['image_url'].toString().isNotEmpty)
                .where((p) {
              if (search.isEmpty) return true;
              return (p['name'] ?? '').toString().toLowerCase().contains(search.toLowerCase());
            }).toList();
            if (products.isEmpty) {
              return const Center(child: Padding(padding: EdgeInsets.all(40), child: Text('Aucune image disponible', style: TextStyle(color: Colors.grey))));
            }
            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: isDesktop ? 4 : 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.85,
              ),
              itemCount: products.length,
              itemBuilder: (context, i) {
                final p = products[i];
                return Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 6)],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.network(p['image_url'], fit: BoxFit.cover),
                        Positioned(
                          bottom: 0, left: 0, right: 0,
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [Colors.transparent, Colors.black.withValues(alpha: 0.7)],
                              ),
                            ),
                            child: Text(p['name'] ?? '', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }
}

class _Admin1CommandesView extends StatelessWidget {
  final Future<List<Map<String, dynamic>>> commandesFuture;
  final int filtreIndex;
  final List<String> filtres;
  final ValueChanged<int> onFiltreChanged;
  const _Admin1CommandesView({required this.commandesFuture, required this.filtreIndex, required this.filtres, required this.onFiltreChanged});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(Icons.layers_rounded, color: Color(0xFF1565C0), size: 24),
            SizedBox(width: 10),
            Text('Commandes', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF1A237E))),
          ],
        ),
        const SizedBox(height: 16),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: filtres.asMap().entries.map((e) {
              final isSelected = e.key == filtreIndex;
              return GestureDetector(
                onTap: () => onFiltreChanged(e.key),
                child: Container(
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: isSelected ? const Color(0xFF1565C0) : Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFF1565C0)),
                  ),
                  child: Text(e.value, style: TextStyle(color: isSelected ? Colors.white : const Color(0xFF1565C0), fontWeight: FontWeight.w600, fontSize: 13)),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 16),
        FutureBuilder<List<Map<String, dynamic>>>(
          future: commandesFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            var commandes = snapshot.data ?? [];
            if (filtreIndex > 0) {
              final statutMap = ['', 'en_attente', 'en_cours', 'livre', 'annule'];
              commandes = commandes.where((c) => c['statut'] == statutMap[filtreIndex]).toList();
            }
            if (commandes.isEmpty) {
              return const Center(child: Padding(padding: EdgeInsets.all(40), child: Text('Aucune commande', style: TextStyle(color: Colors.grey))));
            }
            return ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: commandes.length,
              itemBuilder: (context, i) {
                final c = commandes[i];
                final statut = c['statut'] ?? 'en_attente';
                final statutColor = {
                  'en_attente': Colors.orange,
                  'en_cours': Colors.blue,
                  'livre': Colors.green,
                  'annule': Colors.red,
                }[statut] ?? Colors.grey;
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 6)],
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(color: const Color(0xFFE3F2FD), borderRadius: BorderRadius.circular(10)),
                        child: const Icon(Icons.receipt_long, color: Color(0xFF1565C0), size: 20),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Commande #${c['id'].toString().substring(0, 8)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                            Text('Total: ${c['total'] ?? c['montant'] ?? 0} FCFA', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: statutColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20)),
                        child: Text(statut.replaceAll('_', ' '), style: TextStyle(color: statutColor, fontSize: 11, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }
}
