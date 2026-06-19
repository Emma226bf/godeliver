import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/supabase_service.dart';
import 'package:godeliver_2026/screens/alerte_screen.dart';
import 'page_connexion/welcome_screen.dart';

part 'page_admin/admin_boutiques_tab.dart';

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
  Future<Map<String, dynamic>?>? _profileFuture;

  final List<Map<String, dynamic>> _menuItems = [
    {'title': 'Tableau de bord', 'icon': Icons.dashboard_customize_outlined},
    {'title': 'Inventaire', 'icon': Icons.inventory_2_outlined},
    {'title': 'Commandes', 'icon': Icons.layers_outlined},
    {'title': 'Utilisateurs', 'icon': Icons.person_outline},
    {'title': 'Messages', 'icon': Icons.message_outlined},
    {'title': 'Transactions', 'icon': Icons.payment_outlined},
    {'title': 'Support', 'icon': Icons.build_outlined},
    {'title': 'Paramètres', 'icon': Icons.settings_outlined},
    {'title': 'Galerie Articles', 'icon': Icons.image_outlined},
    {'title': 'Documents', 'icon': Icons.folder_shared_outlined},
    {'title': 'Boutiques', 'icon': Icons.storefront_outlined},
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
          FutureBuilder<Map<String, dynamic>?>(
            future: _profileFuture,
            builder: (context, snapshot) {
              final profile = snapshot.data;
              final nom = profile != null
                  ? '${profile['first_name'] ?? ''} ${profile['last_name'] ?? ''}'
                        .trim()
                  : 'Administrateur';
              final email =
                  SupabaseService.client.auth.currentUser?.email ?? '';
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
                          : const NetworkImage(
                              'https://i.pravatar.cc/150?img=11',
                            ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    nom.isEmpty ? 'Administrateur' : nom,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    email,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.6),
                      fontSize: 11,
                    ),
                  ),
                ],
              );
            },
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
                    margin: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: isActive ? sidebarActiveBg : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          item['icon'],
                          color: isActive
                              ? sidebarActiveText
                              : sidebarInactiveText,
                          size: 20,
                        ),
                        const SizedBox(width: 16),
                        Text(
                          item['title'],
                          style: TextStyle(
                            color: isActive
                                ? sidebarActiveText
                                : sidebarInactiveText,
                            fontWeight: isActive
                                ? FontWeight.bold
                                : FontWeight.w500,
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
          InkWell(
            onTap: () async {
              try {
                await SupabaseService.signOut();
                if (mounted) {
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (_) => const WelcomeScreen()),
                    (route) => false,
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Erreur déconnexion: $e')),
                  );
                }
              }
            },
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Row(
                children: [
                  const Icon(
                    Icons.power_settings_new,
                    color: sidebarInactiveText,
                    size: 20,
                  ),
                  const SizedBox(width: 16),
                  const Text(
                    'Deconnexion',
                    style: TextStyle(
                      color: sidebarInactiveText,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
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
          else if (_selectedIndex == 4)
            _buildMessagesView()
          else if (_selectedIndex == 5)
            _buildTransactionsView()
          else if (_selectedIndex == 8)
            _buildGalerieArticlesView(isDesktop)
          else if (_selectedIndex == 9)
            _buildDocumentsView(isDesktop)
          else if (_selectedIndex == 10)
            _buildBoutiquesView(isDesktop)
          else
            _buildDashboardView(isDesktop),
        ],
      ),
    );
  }

  void _showImageDialog(BuildContext context, String imageUrl) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(10),
        child: Stack(
          alignment: Alignment.center,
          children: [
            InteractiveViewer(
              panEnabled: true,
              boundaryMargin: const EdgeInsets.all(20),
              minScale: 0.5,
              maxScale: 4.0,
              child: Image.network(imageUrl, fit: BoxFit.contain),
            ),
            Positioned(
              top: 10,
              right: 10,
              child: IconButton(
                icon: const Icon(Icons.close, color: Colors.white, size: 30),
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<List<Map<String, dynamic>>>? _documentsFuture;

  Widget _buildDocumentsView(bool isDesktop) {
    _documentsFuture ??= SupabaseService.fetchUsersWithDocuments();
    final int crossAxisCount = isDesktop ? 4 : 2;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF2196F3), Color(0xFF00BFA5)],
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.folder_shared_rounded,
                color: Colors.white,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Documents Utilisateurs',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1A1A2E),
                  ),
                ),
                Text(
                  'Pièces d\'identité et justificatifs',
                  style: TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
                ),
              ],
            ),
            const Spacer(),
            GestureDetector(
              onTap: () => setState(
                () => _documentsFuture =
                    SupabaseService.fetchUsersWithDocuments(),
              ),
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFEDF6FB),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.refresh_rounded,
                  color: Color(0xFF2196F3),
                  size: 20,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        FutureBuilder<List<Map<String, dynamic>>>(
          future: _documentsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(40),
                  child: CircularProgressIndicator(),
                ),
              );
            }
            if (snapshot.hasError) {
              return Center(
                child: Text(
                  'Erreur: ${snapshot.error}',
                  style: const TextStyle(color: Colors.red),
                ),
              );
            }
            final users = snapshot.data ?? [];
            if (users.isEmpty) {
              return const Center(child: Text('Aucun document trouvé.'));
            }

            final List<Map<String, dynamic>> allDocs = [];
            for (var u in users) {
              if (u['document_url'] != null) {
                allDocs.add({
                  'user': u,
                  'url': u['document_url'],
                  'type': 'Pièce Identité',
                });
              }
              if (u['permis_url'] != null) {
                allDocs.add({
                  'user': u,
                  'url': u['permis_url'],
                  'type': 'Permis Conduire',
                });
              }
              if (u['vehicles'] != null && (u['vehicles'] as List).isNotEmpty) {
                for (var v in u['vehicles']) {
                  if (v['photo_url'] != null) {
                    allDocs.add({
                      'user': u,
                      'url': v['photo_url'],
                      'type': 'Véhicule (${v['type'] ?? 'Inconnu'})',
                      'vehicle_id': v['id'],
                    });
                  }
                }
              }
            }

            if (allDocs.isEmpty) {
              return const Center(child: Text('Aucun document trouvé.'));
            }

            // Grouper par rôle puis par utilisateur
            final Map<String, Map<String, List<Map<String, dynamic>>>>
            groupedByRoleAndUser = {};

            for (var docItem in allDocs) {
              final user = docItem['user'];
              final roleRaw = user['role'] ?? 'Autre';
              String roleName = 'Dossier: Acheteurs / Autres';
              if (roleRaw == 'livreur') roleName = 'Dossier: Livreurs';
              if (roleRaw == 'client_vendeur') roleName = 'Dossier: Vendeurs';

              final userName =
                  '${user['first_name'] ?? ''} ${user['last_name'] ?? ''}'
                      .trim();
              final finalUserName = userName.isEmpty
                  ? 'Utilisateur sans nom'
                  : userName;

              if (!groupedByRoleAndUser.containsKey(roleName)) {
                groupedByRoleAndUser[roleName] = {};
              }
              if (!groupedByRoleAndUser[roleName]!.containsKey(finalUserName)) {
                groupedByRoleAndUser[roleName]![finalUserName] = [];
              }
              groupedByRoleAndUser[roleName]![finalUserName]!.add(docItem);
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: groupedByRoleAndUser.entries.map((roleEntry) {
                final roleName = roleEntry.key;
                final usersMap = roleEntry.value;

                return Theme(
                  data: Theme.of(
                    context,
                  ).copyWith(dividerColor: Colors.transparent),
                  child: ExpansionTile(
                    initiallyExpanded: true,
                    title: Text(
                      roleName,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2196F3),
                      ),
                    ),
                    leading: const Icon(
                      Icons.folder,
                      color: Color(0xFF2196F3),
                      size: 28,
                    ),
                    children: usersMap.entries.map((userEntry) {
                      final userName = userEntry.key;
                      final userDocs = userEntry.value;
                      final userProfile = userDocs.first['user'];
                      final avatarUrl = userProfile['avatar_url'];

                      return Padding(
                        padding: const EdgeInsets.only(
                          left: 16.0,
                          right: 16.0,
                          bottom: 8.0,
                        ),
                        child: Card(
                          elevation: 2,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Theme(
                            data: Theme.of(
                              context,
                            ).copyWith(dividerColor: Colors.transparent),
                            child: ExpansionTile(
                              title: Text(
                                userName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              subtitle: Text(
                                '${userDocs.length} document(s)',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey,
                                ),
                              ),
                              leading: CircleAvatar(
                                backgroundImage: avatarUrl != null
                                    ? NetworkImage(avatarUrl)
                                    : null,
                                child: avatarUrl == null
                                    ? const Icon(Icons.person)
                                    : null,
                              ),
                              children: [
                                Padding(
                                  padding: const EdgeInsets.all(16.0),
                                  child: GridView.builder(
                                    shrinkWrap: true,
                                    physics:
                                        const NeverScrollableScrollPhysics(),
                                    gridDelegate:
                                        SliverGridDelegateWithFixedCrossAxisCount(
                                          crossAxisCount: crossAxisCount,
                                          crossAxisSpacing: 16,
                                          mainAxisSpacing: 16,
                                          childAspectRatio: 0.8,
                                        ),
                                    itemCount: userDocs.length,
                                    itemBuilder: (context, index) {
                                      final docItem = userDocs[index];
                                      final user = docItem['user'];
                                      final docUrl = docItem['url'];
                                      final docType = docItem['type'];

                                      return Container(
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                          boxShadow: const [
                                            BoxShadow(
                                              color: Colors.black12,
                                              blurRadius: 4,
                                            ),
                                          ],
                                        ),
                                        child: Column(
                                          children: [
                                            Expanded(
                                              child: GestureDetector(
                                                onTap: () {
                                                  if (docUrl != null)
                                                    _showImageDialog(
                                                      context,
                                                      docUrl,
                                                    );
                                                },
                                                child: ClipRRect(
                                                  borderRadius:
                                                      const BorderRadius.vertical(
                                                        top: Radius.circular(
                                                          12,
                                                        ),
                                                      ),
                                                  child: docUrl != null
                                                      ? Image.network(
                                                          docUrl,
                                                          fit: BoxFit.cover,
                                                          width:
                                                              double.infinity,
                                                        )
                                                      : const Icon(
                                                          Icons
                                                              .insert_drive_file,
                                                          size: 50,
                                                          color: Colors.grey,
                                                        ),
                                                ),
                                              ),
                                            ),
                                            Padding(
                                              padding: const EdgeInsets.all(
                                                8.0,
                                              ),
                                              child: Column(
                                                children: [
                                                  Container(
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          horizontal: 6,
                                                          vertical: 2,
                                                        ),
                                                    decoration: BoxDecoration(
                                                      color:
                                                          Colors.blue.shade50,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            4,
                                                          ),
                                                      border: Border.all(
                                                        color: Colors
                                                            .blue
                                                            .shade200,
                                                      ),
                                                    ),
                                                    child: Text(
                                                      docType,
                                                      style: TextStyle(
                                                        fontSize: 10,
                                                        fontWeight:
                                                            FontWeight.bold,
                                                        color: Colors
                                                            .blue
                                                            .shade800,
                                                      ),
                                                    ),
                                                  ),
                                                  const SizedBox(height: 8),
                                                  Row(
                                                    mainAxisAlignment:
                                                        MainAxisAlignment
                                                            .spaceEvenly,
                                                    children: [
                                                      GestureDetector(
                                                        onTap: () =>
                                                            _approuverDocument(
                                                              user,
                                                            ),
                                                        child: Container(
                                                          padding:
                                                              const EdgeInsets.all(
                                                                4,
                                                              ),
                                                          decoration: BoxDecoration(
                                                            color: const Color(
                                                              0xFFECFCCB,
                                                            ),
                                                            borderRadius:
                                                                BorderRadius.circular(
                                                                  8,
                                                                ),
                                                          ),
                                                          child: const Icon(
                                                            Icons.check,
                                                            color: Color(
                                                              0xFF4D7C0F,
                                                            ),
                                                            size: 18,
                                                          ),
                                                        ),
                                                      ),
                                                      GestureDetector(
                                                        onTap: () =>
                                                            _rejeterDocument(
                                                              user,
                                                            ),
                                                        child: Container(
                                                          padding:
                                                              const EdgeInsets.all(
                                                                4,
                                                              ),
                                                          decoration: BoxDecoration(
                                                            color: const Color(
                                                              0xFFFEF2F2,
                                                            ),
                                                            borderRadius:
                                                                BorderRadius.circular(
                                                                  8,
                                                                ),
                                                          ),
                                                          child: const Icon(
                                                            Icons.close,
                                                            color: Color(
                                                              0xFFB91C1C,
                                                            ),
                                                            size: 18,
                                                          ),
                                                        ),
                                                      ),
                                                      GestureDetector(
                                                        onTap: () =>
                                                            _supprimerDocument(
                                                              docItem,
                                                            ),
                                                        child: Container(
                                                          padding:
                                                              const EdgeInsets.all(
                                                                4,
                                                              ),
                                                          decoration: BoxDecoration(
                                                            color: Colors
                                                                .grey
                                                                .shade100,
                                                            borderRadius:
                                                                BorderRadius.circular(
                                                                  8,
                                                                ),
                                                          ),
                                                          child: const Icon(
                                                            Icons
                                                                .delete_outline,
                                                            color: Colors.grey,
                                                            size: 18,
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
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }

  Widget _buildGalerieArticlesView(bool isDesktop) {
    _inventoryFuture ??= SupabaseService.fetchProducts();
    final int crossAxisCount = isDesktop ? 6 : 3;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF2196F3), Color(0xFF00BFA5)],
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.image_rounded,
                color: Colors.white,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Galerie des Articles',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1A1A2E),
                  ),
                ),
                Text(
                  'Images des produits par boutique',
                  style: TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
                ),
              ],
            ),
            const Spacer(),
            GestureDetector(
              onTap: () => setState(
                () => _inventoryFuture = SupabaseService.fetchProducts(),
              ),
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFEDF6FB),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.refresh_rounded,
                  color: Color(0xFF2196F3),
                  size: 20,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        FutureBuilder<List<Map<String, dynamic>>>(
          future: _inventoryFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(40),
                  child: CircularProgressIndicator(),
                ),
              );
            }
            if (snapshot.hasError) {
              return Center(
                child: Text(
                  'Erreur: ${snapshot.error}',
                  style: const TextStyle(color: Colors.red),
                ),
              );
            }
            final products = snapshot.data ?? [];
            if (products.isEmpty) {
              return const Center(child: Text('Aucun produit trouvé.'));
            }

            final Map<String, List<Map<String, dynamic>>> groupedByShop = {};
            for (var p in products) {
              final shopName = p['shops']?['name'] ?? 'Boutique Inconnue';
              if (!groupedByShop.containsKey(shopName)) {
                groupedByShop[shopName] = [];
              }
              groupedByShop[shopName]!.add(p);
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: groupedByShop.entries.map((entry) {
                final shopName = entry.key;
                final shopProducts = entry.value;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Text(
                        shopName,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF2196F3),
                        ),
                      ),
                    ),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: crossAxisCount,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                      ),
                      itemCount: shopProducts.length,
                      itemBuilder: (context, index) {
                        final p = shopProducts[index];
                        final imageUrl = p['image_url'] ?? p['photo_url'];
                        return Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            boxShadow: const [
                              BoxShadow(color: Colors.black12, blurRadius: 2),
                            ],
                          ),
                          child: GestureDetector(
                            onTap: () {
                              if (imageUrl != null)
                                _showImageDialog(context, imageUrl);
                            },
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: imageUrl != null
                                  ? Image.network(imageUrl, fit: BoxFit.cover)
                                  : const Center(
                                      child: Icon(
                                        Icons.image_not_supported,
                                        color: Colors.grey,
                                      ),
                                    ),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }

  // ─── BOUTIQUES VIEW ─────────────────────────────────────────────────────────
  // _buildBoutiquesView est maintenant dans admin_tabs/admin_boutiques_tab.dart

  Widget _buildDashboardView(bool isDesktop) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Over View',
          style: TextStyle(
            color: primaryText,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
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
              child: const Icon(
                Icons.inventory_2_rounded,
                color: Colors.white,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Inventaire Global',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: _darkText,
                  ),
                ),
                Text(
                  'Tous les produits des vendeurs',
                  style: TextStyle(fontSize: 12, color: _greyText),
                ),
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
                child: const Icon(
                  Icons.refresh_rounded,
                  color: _bleu,
                  size: 20,
                ),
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
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              const Icon(Icons.search_rounded, color: _greyText, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  onChanged: (v) =>
                      setState(() => _inventorySearchQuery = v.toLowerCase()),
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
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(40),
                  child: CircularProgressIndicator(),
                ),
              );
            }
            if (snapshot.hasError) {
              return Center(
                child: Text(
                  'Erreur: ${snapshot.error}',
                  style: const TextStyle(color: _rouge),
                ),
              );
            }

            var products = snapshot.data ?? [];

            // Filtrage
            if (_inventorySearchQuery.isNotEmpty) {
              products = products.where((p) {
                final name = (p['name'] ?? '').toString().toLowerCase();
                final shop = (p['shops']?['name'] ?? '')
                    .toString()
                    .toLowerCase();
                return name.contains(_inventorySearchQuery) ||
                    shop.contains(_inventorySearchQuery);
              }).toList();
            }

            if (products.isEmpty) {
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.all(40),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Column(
                  children: [
                    Icon(
                      Icons.inventory_2_outlined,
                      size: 48,
                      color: _greyText,
                    ),
                    SizedBox(height: 12),
                    Text(
                      'Aucun produit trouvé',
                      style: TextStyle(color: _greyText),
                    ),
                  ],
                ),
              );
            }

            return Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  headingRowColor: WidgetStateProperty.all(
                    const Color(0xFFF9FAFB),
                  ),
                  columnSpacing: 24,
                  columns: const [
                    DataColumn(
                      label: Text(
                        'PRODUIT',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    DataColumn(
                      label: Text(
                        'PRIX',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    DataColumn(
                      label: Text(
                        'STOCK',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    DataColumn(
                      label: Text(
                        'BOUTIQUE',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    DataColumn(
                      label: Text(
                        'VILLE',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    DataColumn(
                      label: Text(
                        'STATUT',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    DataColumn(
                      label: Text(
                        'ACTIONS',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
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
                              Text(
                                p['name'] ?? 'Sans nom',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                              Text(
                                'Ref: ${p['id'].toString().substring(0, 8)}',
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: _greyText,
                                ),
                              ),
                            ],
                          ),
                        ),
                        DataCell(
                          Text(
                            '${p['price'] ?? 0} FCFA',
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        DataCell(
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: stock > 0
                                  ? _vert.withOpacity(0.1)
                                  : _rouge.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              '$stock',
                              style: TextStyle(
                                color: stock > 0 ? _vert : _rouge,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ),
                        DataCell(
                          Text(
                            p['shops']?['name'] ?? 'Inconnue',
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                        DataCell(
                          Text(
                            p['shops']?['city'] ?? '-',
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                        DataCell(
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: _bleu.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text(
                              'En vente',
                              style: TextStyle(
                                color: _bleu,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                        DataCell(
                          Row(
                            children: [
                              IconButton(
                                icon: const Icon(
                                  Icons.edit_outlined,
                                  color: _bleu,
                                  size: 18,
                                ),
                                onPressed: () {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'La modification sera disponible dans la v2',
                                      ),
                                    ),
                                  );
                                },
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  color: _rouge,
                                  size: 18,
                                ),
                                onPressed: () =>
                                    _deleteProduct(p['id'].toString()),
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
  final List<String> _commandesFiltres = [
    'Tout',
    'En attente',
    'En cours',
    'Livré',
    'Annulé',
  ];

  static const Color _bleu = Color(0xFF2196F3);
  static const Color _vert = Color(0xFF00BFA5);
  static const Color _orange = Color(0xFFFF9800);
  static const Color _rouge = Color(0xFFEF4444);
  static const Color _violet = Color(0xFF7C4DFF);
  static const Color _darkText = Color(0xFF1A1A2E);
  static const Color _greyText = Color(0xFF6B7280);

  Future<List<Map<String, dynamic>>>? _commandesFuture;

  Color _statutCouleur(String statut) {
    switch (statut) {
      case 'En cours':
        return _bleu;
      case 'En attente':
        return _orange;
      case 'Livré':
        return _vert;
      case 'Annulé':
        return _rouge;
      default:
        return _greyText;
    }
  }

  Widget _buildCommandesView() {
    _commandesFuture ??= _fetchOrdersSafely();
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _commandesFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(40),
              child: CircularProgressIndicator(),
            ),
          );
        }
        final _commandes = snapshot.data ?? [];

        String getStatut(Map<String, dynamic> c) {
          final s = c['statut'] as String? ?? 'enAttente';
          if (s == 'enAttente') return 'En attente';
          if (s == 'en_cours') return 'En cours';
          if (s == 'livre') return 'Livré';
          if (s == 'annule') return 'Annulé';
          return s;
        }

        final filtrees = _commandesFiltreIndex == 0
            ? _commandes
            : _commandes
                  .where(
                    (c) =>
                        getStatut(c) == _commandesFiltres[_commandesFiltreIndex],
                  )
                  .toList();

        final enAttente = _commandes
            .where((c) => getStatut(c) == 'En attente')
            .length;
        final enCours = _commandes
            .where((c) => getStatut(c) == 'En cours')
            .length;
        final livrees = _commandes.where((c) => getStatut(c) == 'Livré').length;
        final annulees = _commandes
            .where((c) => getStatut(c) == 'Annulé')
            .length;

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
                  child: const Icon(
                    Icons.layers_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Gestion des Commandes',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: _darkText,
                      ),
                    ),
                    Text(
                      'Suivi en temps réel',
                      style: TextStyle(fontSize: 12, color: _greyText),
                    ),
                  ],
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [_bleu, _vert]),
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: [
                      BoxShadow(
                        color: _bleu.withOpacity(0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.add_rounded, color: Colors.white, size: 16),
                      SizedBox(width: 4),
                      Text(
                        'Nouvelle',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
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
                  _cmdStatCard(
                    'Total',
                    '${_commandes.length}',
                    Icons.receipt_long_rounded,
                    const LinearGradient(colors: [_bleu, _vert]),
                  ),
                  const SizedBox(width: 12),
                  _cmdStatCard(
                    'En attente',
                    '$enAttente',
                    Icons.hourglass_top_rounded,
                    const LinearGradient(
                      colors: [Color(0xFFFF9800), Color(0xFFFFB74D)],
                    ),
                  ),
                  const SizedBox(width: 12),
                  _cmdStatCard(
                    'En cours',
                    '$enCours',
                    Icons.delivery_dining_rounded,
                    const LinearGradient(colors: [_bleu, Color(0xFF42A5F5)]),
                  ),
                  const SizedBox(width: 12),
                  _cmdStatCard(
                    'Livrées',
                    '$livrees',
                    Icons.check_circle_rounded,
                    const LinearGradient(colors: [_vert, Color(0xFF4DB6AC)]),
                  ),
                  const SizedBox(width: 12),
                  _cmdStatCard(
                    'Annulées',
                    '$annulees',
                    Icons.cancel_rounded,
                    const LinearGradient(colors: [_rouge, Color(0xFFF87171)]),
                  ),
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
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  const Icon(Icons.search_rounded, color: _greyText, size: 20),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Rechercher une commande, un client…',
                      style: TextStyle(color: _greyText, fontSize: 13),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEDF6FB),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.tune_rounded,
                      color: _bleu,
                      size: 18,
                    ),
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
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        gradient: actif
                            ? const LinearGradient(colors: [_bleu, _vert])
                            : null,
                        color: actif ? null : Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: actif
                            ? [
                                BoxShadow(
                                  color: _bleu.withOpacity(0.3),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ]
                            : [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.05),
                                  blurRadius: 4,
                                ),
                              ],
                      ),
                      child: Text(
                        _commandesFiltres[i],
                        style: TextStyle(
                          color: actif ? Colors.white : _greyText,
                          fontWeight: actif
                              ? FontWeight.bold
                              : FontWeight.normal,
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
                    Text(
                      'Aucune commande',
                      style: TextStyle(color: _greyText, fontSize: 14),
                    ),
                  ],
                ),
              )
            else
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    showCheckboxColumn: false,
                    headingRowColor: WidgetStateProperty.all(Colors.white),
                    dividerThickness: 0.5,
                    columnSpacing: 40,
                    horizontalMargin: 24,
                    columns: const [
                      DataColumn(
                        label: Text(
                          'ID Commande',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: _darkText,
                          ),
                        ),
                      ),
                      DataColumn(
                        label: Text(
                          'Clients',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: _darkText,
                          ),
                        ),
                      ),
                      DataColumn(
                        label: Text(
                          'Type de Paiement',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: _darkText,
                          ),
                        ),
                      ),
                      DataColumn(
                        label: Text(
                          'Lieu',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: _darkText,
                          ),
                        ),
                      ),
                      DataColumn(
                        label: Text(
                          'Statut',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: _darkText,
                          ),
                        ),
                      ),
                      DataColumn(
                        label: Text(
                          'Contact',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: _darkText,
                          ),
                        ),
                      ),
                    ],
                    rows: filtrees.map((cmd) {
                      final statutNom = getStatut(cmd);
                      final Color couleur = _statutCouleur(statutNom);
                      // Mocking payment and contact for design consistency
                      final bool isOnline = statutNom != 'En attente';
                      final String paymentMethod = isOnline
                          ? 'Online'
                          : 'Especes';
                      final montant = cmd['montant_total'] ?? cmd['montant'] ?? 0;
                      final String contact =
                          '+226 70 ${montant.toString().padLeft(2, '0').substring(0, 2)} 45 62';

                      return DataRow(
                        onSelectChanged: (selected) {
                          if (selected == true) {
                            _showCommandeDetails(cmd);
                          }
                        },
                        cells: [
                          DataCell(
                            Text(
                              cmd['id'].toString().replaceAll('#CMD-00', '#'),
                              style: const TextStyle(
                                fontWeight: FontWeight.w500,
                                color: _greyText,
                              ),
                            ),
                          ),
                          DataCell(
                            Row(
                              children: [
                                CircleAvatar(
                                  radius: 14,
                                  backgroundImage: NetworkImage(
                                    'https://i.pravatar.cc/150?u=${cmd['id']}',
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  cmd['acheteur_nom']?.toString() ?? cmd['client']?.toString() ?? 'Inconnu',
                                  style: const TextStyle(
                                    color: _darkText,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          DataCell(
                            Text(
                              paymentMethod,
                              style: const TextStyle(color: _greyText),
                            ),
                          ),
                          DataCell(
                            Text(
                              cmd['adresse_livraison']?.toString() ?? cmd['adresse']?.toString() ?? 'Non renseigné',
                              style: const TextStyle(color: _greyText),
                            ),
                          ),
                          DataCell(
                            DropdownButton<String>(
                              value:
                                  [
                                    'En attente',
                                    'En cours',
                                    'Livré',
                                    'Annulé',
                                  ].contains(statutNom)
                                  ? statutNom
                                  : 'En attente',
                              underline: const SizedBox(),
                              icon: const Icon(
                                Icons.arrow_drop_down,
                                color: _greyText,
                                size: 16,
                              ),
                              items:
                                  [
                                    'En attente',
                                    'En cours',
                                    'Livré',
                                    'Annulé',
                                  ].map((String s) {
                                    final sColor = _statutCouleur(s);
                                    return DropdownMenuItem<String>(
                                      value: s,
                                      child: Row(
                                        children: [
                                          Container(
                                            width: 8,
                                            height: 8,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: sColor,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            s,
                                            style: TextStyle(
                                              color: sColor,
                                              fontWeight: FontWeight.w500,
                                              fontSize: 13,
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  }).toList(),
                              onChanged: (newStatus) {
                                if (newStatus != null &&
                                    newStatus != statutNom) {
                                  _updateOrderStatus(
                                    cmd['id'].toString(),
                                    newStatus,
                                  );
                                }
                              },
                            ),
                          ),
                          DataCell(
                            Text(
                              contact,
                              style: const TextStyle(color: _greyText),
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
    );
  }

  void _showCommandeDetails(Map<String, dynamic> cmd) {
    showDialog(
      context: context,
      builder: (context) {
        final articlesRaw = cmd['articles'];
        List<dynamic> articlesList = [];
        if (articlesRaw is List) {
          articlesList = articlesRaw;
        }

        final montant = cmd['montant_total'] ?? cmd['montant'] ?? 0;
        final frais = cmd['frais_livraison'] ?? 0;
        final acheteur = cmd['acheteur_nom'] ?? cmd['client'] ?? 'Inconnu';
        final adresse = cmd['adresse_livraison'] ?? cmd['adresse'] ?? 'Non spécifiée';
        final livreur = cmd['livreur_nom'] ?? 'Aucun livreur assigné';

        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(
            'Détails de la Commande ${cmd['id'].toString().replaceAll('#CMD-00', '#')}',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Acheteur: $acheteur', style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text('Adresse de livraison: $adresse'),
                const Divider(height: 24),
                Text('Livreur assigné: $livreur'),
                const Divider(height: 24),
                const Text('Articles:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 8),
                ...articlesList.map((a) {
                  if (a is Map) {
                    final nom = a['name'] ?? a['nom'] ?? 'Article inconnu';
                    final qty = a['quantity'] ?? a['quantite'] ?? 1;
                    final prix = a['price'] ?? a['prix'] ?? 0;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8.0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('${qty}x $nom', style: const TextStyle(fontWeight: FontWeight.w500)),
                          Text('${(prix * qty)} FCFA', style: const TextStyle(color: Colors.grey)),
                        ],
                      ),
                    );
                  } else {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8.0),
                      child: Text(a.toString(), style: const TextStyle(fontWeight: FontWeight.w500)),
                    );
                  }
                }),
                if (articlesList.isEmpty) const Text('Aucun article trouvé'),
                const Divider(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Frais de livraison:'),
                    Text('$frais FCFA'),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Montant Total:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    Text('$montant FCFA', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF2196F3))),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Fermer'),
            ),
          ],
        );
      },
    );
  }

  Widget _cmdStatCard(
    String label,
    String valeur,
    IconData icon,
    LinearGradient gradient,
  ) {
    return Container(
      width: 130,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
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
          Text(
            valeur,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withOpacity(0.85),
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  // ─── UTILISATEURS VIEW ───
  String _usersSearchQuery = '';
  String _usersRoleFilter = 'Tous';
  Future<List<Map<String, dynamic>>>? _usersFuture;

  // ─── INVENTAIRE VIEW ───
  String _inventorySearchQuery = '';
  Future<List<Map<String, dynamic>>>? _inventoryFuture;

  // ─── FETCH HELPERS ───
  Future<List<Map<String, dynamic>>> _fetchOrdersSafely() async {
    try {
      final data = await SupabaseService.fetchOrders();
      return data;
    } catch (e) {
      debugPrint('Fallback orders: $e');
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> _fetchTransactionsSafely() async {
    try {
      final data = await SupabaseService.fetchTransactions();
      return data.map((t) {
        final profile = t['profiles'];
        final nom = profile != null
            ? '${profile['first_name'] ?? ''} ${profile['last_name'] ?? ''}'
                  .trim()
            : 'Inconnu';
        final role = profile != null ? (profile['role'] ?? 'Client') : 'Client';

        DateTime? createdAt;
        if (t['created_at'] != null) {
          createdAt = DateTime.tryParse(t['created_at']);
        }
        final dateStr = createdAt != null
            ? '${createdAt.day.toString().padLeft(2, '0')}/${createdAt.month.toString().padLeft(2, '0')}/${createdAt.year}'
            : '--/--/----';

        return {
          'id': t['id'].toString().substring(
            0,
            t['id'].toString().length > 8 ? 8 : t['id'].toString().length,
          ),
          'Nom': nom.isEmpty ? 'Inconnu' : nom,
          'role': role,
          'boutique': '',
          'type': t['type'] ?? t['transaction_type'] ?? 'Dépôt',
          'dateDemande': dateStr,
          'dateExecution': dateStr,
          'montant': '${t['amount'] ?? 0} FCFA',
          'methode': t['payment_method'] ?? t['method'] ?? 'Mobile Money',
          'status': t['status'] ?? 'Pending',
        };
      }).toList();
    } catch (e) {
      debugPrint('Fallback transactions 1: $e');
      try {
        final data = await SupabaseService.fetchTransactionsPlain();
        return data.map((t) {
          DateTime? createdAt;
          if (t['created_at'] != null) {
            createdAt = DateTime.tryParse(t['created_at']);
          }
          final dateStr = createdAt != null
              ? '${createdAt.day.toString().padLeft(2, '0')}/${createdAt.month.toString().padLeft(2, '0')}/${createdAt.year}'
              : '--/--/----';

          return {
            'id': t['id'].toString().substring(
              0,
              t['id'].toString().length > 8 ? 8 : t['id'].toString().length,
            ),
            'Nom': 'User ${t['user_id']?.toString().substring(0, 4) ?? '?'}',
            'role': 'Inconnu',
            'boutique': '',
            'type': t['type'] ?? t['transaction_type'] ?? 'Dépôt',
            'dateDemande': dateStr,
            'dateExecution': dateStr,
            'montant': '${t['amount'] ?? 0} FCFA',
            'methode': t['payment_method'] ?? t['method'] ?? 'Mobile Money',
            'status': t['status'] ?? 'Pending',
          };
        }).toList();
      } catch (e2) {
        debugPrint('Fallback transactions 2: $e2');
        return [];
      }
    }
  }

  /// Normalise un rôle DB vers un label d'affichage pour le filtre
  String _normalizeRole(String rawRole) {
    final r = rawRole.toLowerCase().trim();
    if (r.contains('livreur')) return 'Livreur';
    if (r.contains('vendeur') || r.contains('client_vendeur')) return 'Vendeur';
    if (r.contains('acheteur') || r.contains('client') || r.contains('buyer'))
      return 'Acheteur';
    if (r.contains('admin')) return 'Admin';
    return 'Acheteur'; // par défaut
  }

  Future<List<Map<String, dynamic>>> _fetchMessagesSafely() async {
    try {
      final data = await SupabaseService.fetchMessages();
      if (data.isNotEmpty) {
        return data.map((msg) {
          final sender = msg['sender'] ?? {};
          final nom =
              '${sender['first_name'] ?? 'Utilisateur'} ${sender['last_name'] ?? ''}'
                  .trim();
          final email = sender['email'] ?? 'Non renseigné';
          final createdAt =
              DateTime.tryParse(msg['created_at'] ?? '') ?? DateTime.now();
          final content = msg['content'] ?? '';
          final rawRole = (sender['role'] ?? '').toString().toLowerCase();
          final role = _normalizeRole(rawRole);

          return {
            'id': msg['id'],
            'sender_id': msg['sender_id'],
            'Nom': nom.isEmpty ? 'Utilisateur Anonyme' : nom,
            'role': role,
            'email': email,
            'avatarColor': const Color(0xFF254761), // Sidebar bg color
            'Heure':
                '${createdAt.hour.toString().padLeft(2, '0')}:${createdAt.minute.toString().padLeft(2, '0')}',
            'date': '${createdAt.day}/${createdAt.month}',
            'Sujet': msg['subject'] ?? 'Message Support',
            'Extrait': content.length > 50
                ? '${content.substring(0, 50)}...'
                : content,
            'Message Complet': content,
            'isRead': msg['is_read'] == true,
            'isStarred': false,
            'tagColor': Colors.blue,
            'isInitials': true,
          };
        }).toList();
      }
      return []; // Si la table existe mais est vide, retourner une liste vide au lieu des mocks
    } catch (e) {
      debugPrint('Fallback messages: $e');

      // Fallback: Si la jointure échoue (ex: pas de relation foreign key), on essaie de récupérer sans la jointure
      try {
        final rawData = await SupabaseService.client
            .from('messages')
            .select('*')
            .order('created_at', ascending: false);
        if (rawData.isNotEmpty) {
          return rawData.map((msg) {
            final createdAt =
                DateTime.tryParse(msg['created_at'] ?? '') ?? DateTime.now();
            final content = msg['content'] ?? '';
            return {
              'id': msg['id'],
              'sender_id': msg['sender_id'],
              'Nom':
                  'Utilisateur (ID: ${msg['sender_id']?.toString() != null && msg['sender_id'].toString().length > 4 ? msg['sender_id'].toString().substring(0, 4) : 'Inconnu'})',
              'role': 'Inconnu',
              'email': 'Inconnu',
              'avatarColor': Colors.grey,
              'Heure':
                  '${createdAt.hour.toString().padLeft(2, '0')}:${createdAt.minute.toString().padLeft(2, '0')}',
              'date': '${createdAt.day}/${createdAt.month}',
              'Sujet': msg['subject'] ?? 'Message Support',
              'Extrait': content.length > 50
                  ? '${content.substring(0, 50)}...'
                  : content,
              'Message Complet': content,
              'isRead': msg['is_read'] == true,
              'isStarred': false,
              'tagColor': Colors.grey,
              'isInitials': true,
            };
          }).toList();
        }
        return []; // Retourne vide si la requête a réussi mais que la table est vide
      } catch (e2) {
        debugPrint('Second fallback failed: $e2');
      }

      return []; // Retourne vide en cas d'ERREUR totale (ex: table inexistante)
    }
  }

  Future<void> _deleteProduct(String productId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmation'),
        content: const Text('Voulez-vous vraiment supprimer ce produit ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler', style: TextStyle(color: _greyText)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: _rouge),
            child: const Text(
              'Supprimer',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await SupabaseService.client
          .from('products')
          .delete()
          .eq('id', productId);
      _refreshInventory();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Produit supprimé avec succès'),
            backgroundColor: _vert,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: $e'), backgroundColor: _rouge),
        );
      }
    }
  }

  Future<void> _updateOrderStatus(String orderId, String newStatus) async {
    try {
      await SupabaseService.client
          .from('orders')
          .update({'status': newStatus})
          .eq('id', orderId);
      setState(() {
        _commandesFuture = _fetchOrdersSafely();
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Statut mis à jour avec succès'),
            backgroundColor: _vert,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: $e'), backgroundColor: _rouge),
        );
      }
    }
  }

  void _showUserDetailsDialog(Map<String, dynamic> user) {
    showDialog(
      context: context,
      builder: (context) {
        final nom = '${user['first_name'] ?? ''} ${user['last_name'] ?? ''}'
            .trim();
        final avatarUrl = user['avatar_url'];
        final role = user['role'] ?? 'Utilisateur';
        String? immatriculation;
        if (user['vehicles'] != null && (user['vehicles'] as List).isNotEmpty) {
          immatriculation = user['vehicles'][0]['license_plate'];
        }

        return AlertDialog(
          title: const Text('Détails de l\'utilisateur'),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: CircleAvatar(
                    radius: 40,
                    backgroundColor: _bleu.withOpacity(0.1),
                    backgroundImage: avatarUrl != null
                        ? NetworkImage(avatarUrl)
                        : null,
                    child: avatarUrl == null
                        ? const Icon(Icons.person, size: 40, color: _bleu)
                        : null,
                  ),
                ),
                const SizedBox(height: 16),
                _detailRow('Nom Complet', nom.isEmpty ? 'Non renseigné' : nom),
                _detailRow('Email', user['email'] ?? 'Non renseigné'),
                _detailRow('Téléphone', user['phone'] ?? 'Non renseigné'),
                _detailRow('Rôle', role),
                _detailRow(
                  'Localisation',
                  '${user['city'] ?? '-'}, ${user['country'] ?? '-'}',
                ),
                _detailRow('Profession', user['profession'] ?? 'Non renseigné'),
                if (immatriculation != null)
                  _detailRow('Immatriculation', immatriculation),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Fermer'),
            ),
          ],
        );
      },
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$label: ',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          ),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 13))),
        ],
      ),
    );
  }

  Future<void> _approuverDocument(Map<String, dynamic> user) async {
    try {
      await SupabaseService.client
          .from('profiles')
          .update({'is_active': true})
          .eq('id', user['id']);
      setState(() {
        _documentsFuture = SupabaseService.fetchUsersWithDocuments();
      });
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Document approuvé, utilisateur activé'),
            backgroundColor: _vert,
          ),
        );
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: $e'), backgroundColor: _rouge),
        );
    }
  }

  Future<void> _rejeterDocument(Map<String, dynamic> user) async {
    try {
      await SupabaseService.client
          .from('profiles')
          .update({'is_active': false})
          .eq('id', user['id']);
      setState(() {
        _documentsFuture = SupabaseService.fetchUsersWithDocuments();
      });
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Document rejeté, utilisateur désactivé'),
            backgroundColor: _orange,
          ),
        );
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: $e'), backgroundColor: _rouge),
        );
    }
  }

  Future<void> _supprimerDocument(Map<String, dynamic> docItem) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer document'),
        content: const Text('Voulez-vous vraiment supprimer ce document ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: _rouge),
            child: const Text(
              'Supprimer',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    final user = docItem['user'];
    final type = docItem['type'] as String;

    try {
      if (type == 'Pièce Identité') {
        await SupabaseService.client
            .from('profiles')
            .update({'document_url': null})
            .eq('id', user['id']);
      } else if (type == 'Permis Conduire') {
        await SupabaseService.client
            .from('profiles')
            .update({'permis_url': null})
            .eq('id', user['id']);
      } else if (type.startsWith('Véhicule')) {
        final vehicleId = docItem['vehicle_id'];
        if (vehicleId != null) {
          await SupabaseService.client
              .from('vehicles')
              .update({'photo_url': null})
              .eq('id', vehicleId);
        }
      }

      setState(() {
        _documentsFuture = SupabaseService.fetchUsersWithDocuments();
      });
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Document supprimé'),
            backgroundColor: _vert,
          ),
        );
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: $e'), backgroundColor: _rouge),
        );
    }
  }

  @override
  void initState() {
    super.initState();
    _profileFuture = SupabaseService.getProfile();
    _usersFuture = SupabaseService.fetchUsersWithRoles();
    _inventoryFuture = SupabaseService.fetchProducts();
    _commandesFuture = _fetchOrdersSafely();
    _transactionsFuture = _fetchTransactionsSafely();
    _messagesFuture = _fetchMessagesSafely();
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
              child: const Icon(
                Icons.people_alt_rounded,
                color: Colors.white,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Gestion des Utilisateurs',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: _darkText,
                  ),
                ),
                Text(
                  'Roles, droits et documents',
                  style: TextStyle(fontSize: 12, color: _greyText),
                ),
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
                child: const Icon(
                  Icons.refresh_rounded,
                  color: _bleu,
                  size: 20,
                ),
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
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              const Icon(Icons.search_rounded, color: _greyText, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  onChanged: (v) =>
                      setState(() => _usersSearchQuery = v.toLowerCase()),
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
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    gradient: actif
                        ? const LinearGradient(colors: [_bleu, _vert])
                        : null,
                    color: actif ? null : Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: actif
                        ? [
                            BoxShadow(
                              color: _bleu.withOpacity(0.3),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ]
                        : [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.05),
                              blurRadius: 4,
                            ),
                          ],
                  ),
                  child: Row(
                    children: [
                      if (r == 'livreur')
                        const Icon(
                          Icons.delivery_dining_rounded,
                          size: 14,
                          color: Colors.white70,
                        ),
                      if (r == 'client_vendeur')
                        const Icon(
                          Icons.storefront_rounded,
                          size: 14,
                          color: Colors.white70,
                        ),
                      if (r == 'admin')
                        const Icon(
                          Icons.shield_rounded,
                          size: 14,
                          color: Colors.white70,
                        ),
                      if (r != 'Tous') const SizedBox(width: 4),
                      Text(
                        r == 'client_vendeur'
                            ? 'Vendeurs'
                            : r == 'livreur'
                            ? 'Livreurs'
                            : r == 'admin'
                            ? 'Admins'
                            : 'Tous',
                        style: TextStyle(
                          color: actif ? Colors.white : _greyText,
                          fontWeight: actif
                              ? FontWeight.bold
                              : FontWeight.normal,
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
              debugPrint(
                'ADMIN_DASHBOARD: Erreur lors du chargement des utilisateurs: ${snapshot.error}',
              );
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
                          const Text(
                            'Erreur de connexion Supabase',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: _rouge,
                            ),
                          ),
                          Text(
                            '${snapshot.error}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: _greyText,
                            ),
                          ),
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
              users = users
                  .where((u) => u['role'] == _usersRoleFilter)
                  .toList();
            }

            // Filtre par recherche
            if (_usersSearchQuery.isNotEmpty) {
              users = users.where((u) {
                final nom = '${u['first_name'] ?? ''} ${u['last_name'] ?? ''}'
                    .toLowerCase();
                final pays = (u['country'] ?? '').toString().toLowerCase();
                final prof = (u['profession'] ?? '').toString().toLowerCase();
                return nom.contains(_usersSearchQuery) ||
                    pays.contains(_usersSearchQuery) ||
                    prof.contains(_usersSearchQuery);
              }).toList();
            }

            // Stats
            final total = (snapshot.data ?? []).length;
            final livreurs = (snapshot.data ?? [])
                .where((u) => u['role'] == 'livreur')
                .length;
            final vendeurs = (snapshot.data ?? [])
                .where((u) => u['role'] == 'client_vendeur')
                .length;
            final admins = (snapshot.data ?? [])
                .where((u) => u['role'] == 'admin')
                .length;

            return Column(
              children: [
                // ── Stats (plus compactes) ──
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _userStatCard(
                        'Total',
                        '$total',
                        Icons.people_rounded,
                        const LinearGradient(colors: [_bleu, _vert]),
                      ),
                      const SizedBox(width: 10),
                      _userStatCard(
                        'Livreurs',
                        '$livreurs',
                        Icons.delivery_dining_rounded,
                        const LinearGradient(
                          colors: [Color(0xFF7C4DFF), Color(0xFF9C6FFF)],
                        ),
                      ),
                      const SizedBox(width: 10),
                      _userStatCard(
                        'Vendeurs',
                        '$vendeurs',
                        Icons.storefront_rounded,
                        const LinearGradient(
                          colors: [_orange, Color(0xFFFFB74D)],
                        ),
                      ),
                      const SizedBox(width: 10),
                      _userStatCard(
                        'Admins',
                        '$admins',
                        Icons.shield_rounded,
                        const LinearGradient(
                          colors: [_rouge, Color(0xFFF87171)],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                if (users.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 48),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Column(
                      children: [
                        Icon(
                          Icons.person_search_rounded,
                          size: 48,
                          color: _greyText,
                        ),
                        SizedBox(height: 12),
                        Text(
                          'Aucun utilisateur trouvé',
                          style: TextStyle(color: _greyText, fontSize: 14),
                        ),
                      ],
                    ),
                  )
                else
                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 10,
                        ),
                      ],
                    ),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: DataTable(
                        headingRowColor: WidgetStateProperty.all(
                          const Color(0xFFF9FAFB),
                        ),
                        columnSpacing: 24,
                        horizontalMargin: 16,
                        columns: const [
                          DataColumn(
                            label: Text(
                              'UTILISATEUR',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              'RÔLE',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              'LOCALISATION',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              'INSCRIPTION',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              'STATUT',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              '',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ), // Actions
                        ],
                        rows: users.map((u) {
                          final bool isActive = u['is_active'] ?? true;
                          final String nom =
                              '${u['first_name'] ?? ''} ${u['last_name'] ?? ''}'
                                  .trim();
                          final String initiale = nom.isNotEmpty
                              ? nom[0].toUpperCase()
                              : '?';
                          final String dateStr = u['created_at'] != null
                              ? u['created_at'].toString().substring(0, 10)
                              : '-';
                          String? immatriculation;
                          if (u['vehicles'] != null &&
                              (u['vehicles'] as List).isNotEmpty) {
                            immatriculation = u['vehicles'][0]['license_plate'];
                          }

                          Color roleColor;
                          String roleLabel;
                          switch (u['role']) {
                            case 'livreur':
                              roleColor = _violet;
                              roleLabel = 'Livreur';
                              break;
                            case 'client_vendeur':
                              roleColor = _orange;
                              roleLabel = 'Vendeur';
                              break;
                            case 'admin':
                              roleColor = _rouge;
                              roleLabel = 'Admin';
                              break;
                            default:
                              roleColor = _greyText;
                              roleLabel = 'Inconnu';
                          }

                          return DataRow(
                            cells: [
                              DataCell(
                                Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 14,
                                      backgroundColor: roleColor.withOpacity(
                                        0.2,
                                      ),
                                      backgroundImage: u['avatar_url'] != null
                                          ? NetworkImage(u['avatar_url'])
                                          : null,
                                      child: u['avatar_url'] == null
                                          ? Text(
                                              initiale,
                                              style: TextStyle(
                                                color: roleColor,
                                                fontSize: 10,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            )
                                          : null,
                                    ),
                                    const SizedBox(width: 10),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          nom.isEmpty ? 'Utilisateur' : nom,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 13,
                                          ),
                                        ),
                                        Text(
                                          u['profession'] ?? 'Non spécifié',
                                          style: const TextStyle(
                                            fontSize: 10,
                                            color: _greyText,
                                          ),
                                        ),
                                        if (immatriculation != null)
                                          Container(
                                            margin: const EdgeInsets.only(
                                              top: 2,
                                            ),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 4,
                                              vertical: 1,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.yellow.shade100,
                                              borderRadius:
                                                  BorderRadius.circular(4),
                                              border: Border.all(
                                                color: Colors.yellow.shade700,
                                                width: 0.5,
                                              ),
                                            ),
                                            child: Text(
                                              immatriculation,
                                              style: TextStyle(
                                                fontSize: 9,
                                                fontWeight: FontWeight.bold,
                                                color: Colors.yellow.shade900,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                    if (u['document_url'] != null) ...[
                                      const SizedBox(width: 6),
                                      GestureDetector(
                                        onTap: () => _showImageDialog(
                                          context,
                                          u['document_url'],
                                        ),
                                        child: const Icon(
                                          Icons.badge_outlined,
                                          size: 14,
                                          color: _bleu,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              DataCell(
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: roleColor.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    roleLabel,
                                    style: TextStyle(
                                      color: roleColor,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                              DataCell(
                                Text(
                                  '${u['city'] ?? '-'}${u['country'] != null ? ', ${u['country']}' : ''}',
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                              DataCell(
                                Text(
                                  dateStr,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: _greyText,
                                  ),
                                ),
                              ),
                              DataCell(
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: isActive ? _vert : _rouge,
                                  ),
                                ),
                              ),
                              DataCell(
                                PopupMenuButton(
                                  icon: const Icon(
                                    Icons.more_vert_rounded,
                                    size: 18,
                                    color: _greyText,
                                  ),
                                  itemBuilder: (context) => [
                                    PopupMenuItem(
                                      onTap: () => _showChangeRoleDialog(u),
                                      child: const Row(
                                        children: [
                                          Icon(
                                            Icons.badge_outlined,
                                            size: 16,
                                            color: _bleu,
                                          ),
                                          SizedBox(width: 8),
                                          Text(
                                            'Changer le rôle',
                                            style: TextStyle(fontSize: 13),
                                          ),
                                        ],
                                      ),
                                    ),
                                    PopupMenuItem(
                                      onTap: () => _toggleUser(u),
                                      child: Row(
                                        children: [
                                          Icon(
                                            isActive
                                                ? Icons.block_flipped
                                                : Icons.check_circle_outline,
                                            size: 16,
                                            color: isActive ? _rouge : _vert,
                                          ),
                                          SizedBox(width: 8),
                                          Text(
                                            isActive ? 'Désactiver' : 'Activer',
                                            style: TextStyle(
                                              fontSize: 13,
                                              color: isActive ? _rouge : _vert,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    PopupMenuItem(
                                      onTap: () => _showUserDetailsDialog(u),
                                      child: const Row(
                                        children: [
                                          Icon(
                                            Icons.visibility_outlined,
                                            size: 16,
                                            color: _greyText,
                                          ),
                                          SizedBox(width: 8),
                                          Text(
                                            'Détails',
                                            style: TextStyle(fontSize: 13),
                                          ),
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

  Widget _userStatCard(
    String label,
    String val,
    IconData icon,
    LinearGradient gradient,
  ) {
    return Container(
      width: 110,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.25),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: Colors.white, size: 16),
          ),
          const SizedBox(height: 8),
          Text(
            val,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withOpacity(0.85),
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  Widget _docBadge(
    String label,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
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
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(width: 4),
            Icon(Icons.open_in_new_rounded, size: 11, color: color),
          ],
        ),
      ),
    );
  }

  void _toggleUser(Map<String, dynamic> u) async {
    final bool current = u['is_active'] ?? true;
    final String nom = '${u['first_name'] ?? ''} ${u['last_name'] ?? ''}'
        .trim();
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(current ? 'Désactiver le compte ?' : 'Activer le compte ?'),
        content: Text(
          '${current ? "Désactiver" : "Activer"} le compte de $nom ?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: current ? _rouge : _vert,
              foregroundColor: Colors.white,
            ),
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
    final String nom = '${u['first_name'] ?? ''} ${u['last_name'] ?? ''}'
        .trim();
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
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, selectedRole),
            style: ElevatedButton.styleFrom(
              backgroundColor: _bleu,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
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
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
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
        FutureBuilder<Map<String, dynamic>?>(
          future: _profileFuture,
          builder: (context, snapshot) {
            final profile = snapshot.data;
            final nom = profile != null && profile['first_name'] != null
                ? profile['first_name']
                : 'Admin';
            return Text(
              'Welcome $nom !',
              style: const TextStyle(
                color: primaryText,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            );
          },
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
                decoration: const BoxDecoration(
                  color: primaryText,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.wb_sunny,
                  color: Colors.white,
                  size: 14,
                ),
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
                decoration: const BoxDecoration(
                  color: Colors.red,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ─── OVERVIEW CARDS ───
  Widget _buildOverviewCards() {
    return FutureBuilder<List<List<Map<String, dynamic>>>>(
      future: Future.wait([
        _inventoryFuture ?? Future.value([]),
        _commandesFuture ?? Future.value([]),
        _usersFuture ?? Future.value([]),
      ]),
      builder: (context, snapshot) {
        int totalProducts = 0;
        int totalOrders = 0;
        int totalUsers = 0;
        int totalShops = 0;

        if (snapshot.hasData) {
          final products = snapshot.data![0];
          final orders = snapshot.data![1];
          final users = snapshot.data![2];
          totalProducts = products.length;
          totalOrders = orders.length;
          totalUsers = users.length;
          final shopNames = <String>{};
          for (var p in products) {
            final sn = p['shops']?['name'];
            if (sn != null) shopNames.add(sn);
          }
          totalShops = shopNames.length;
        }

        return GridView.count(
          crossAxisCount: MediaQuery.of(context).size.width > 1200
              ? 4
              : (MediaQuery.of(context).size.width > 800 ? 2 : 1),
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 24,
          mainAxisSpacing: 24,
          childAspectRatio: 2.5,
          children: [
            _buildStatCard(
              'Total Produits',
              '$totalProducts',
              Icons.inventory_2,
              const Color(0xFFE8F5EE),
              const Color(0xFF277A5B),
            ),
            _buildStatCard(
              'Commandes',
              '$totalOrders',
              Icons.layers,
              const Color(0xFFE8F5EE),
              const Color(0xFF277A5B),
            ),
            _buildStatCard(
              'Utilisateurs',
              '$totalUsers',
              Icons.people_alt,
              const Color(0xFFE8F5EE),
              const Color(0xFF277A5B),
            ),
            _buildStatCard(
              'Boutiques',
              '$totalShops',
              Icons.store,
              const Color(0xFFEDE8F5),
              const Color(0xFF5B277A),
            ),
          ],
        );
      },
    );
  }

  Widget _buildStatCard(
    String title,
    String value,
    IconData icon,
    Color iconBg,
    Color iconColor, {
    bool isAlert = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: isAlert
            ? Border.all(color: const Color(0xFFE4BCB5), width: 1.5)
            : Border.all(color: Colors.grey.shade200),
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
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: primaryText,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          if (isAlert)
            const Align(
              alignment: Alignment.bottomRight,
              child: Icon(
                Icons.info_outline,
                color: Color(0xFFC04F43),
                size: 18,
              ),
            ),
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
      child: FutureBuilder<List<Map<String, dynamic>>>(
        future: _usersFuture,
        builder: (context, snapshot) {
          final users = snapshot.data ?? [];
          final livreurs = users.where((u) => u['role'] == 'livreur').length;
          final vendeurs = users
              .where((u) => u['role'] == 'client_vendeur')
              .length;
          final acheteurs = users.where((u) => u['role'] == 'acheteur').length;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Utilisateurs',
                    style: TextStyle(
                      color: primaryText,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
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
                      child: const Icon(
                        Icons.people_alt,
                        color: primaryText,
                        size: 40,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '${users.length}',
                      style: const TextStyle(
                        color: primaryText,
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$vendeurs vendeurs • $livreurs livreurs • $acheteurs acheteurs',
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
            ],
          );
        },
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
      child: FutureBuilder<List<Map<String, dynamic>>>(
        future: _inventoryFuture,
        builder: (context, snapshot) {
          final products = snapshot.data ?? [];
          final total = products.length;
          final published = products
              .where((p) => p['is_published'] == true)
              .length;
          final unpublished = total - published;
          final pubPercent = total > 0
              ? ((published / total) * 100).round()
              : 0;
          final unpubPercent = total > 0 ? 100 - pubPercent : 0;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Inventaire',
                style: TextStyle(
                  color: primaryText,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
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
                                  value: unpublished.toDouble(),
                                  title: '',
                                  radius: 35,
                                ),
                                PieChartSectionData(
                                  color: const Color(0xFF4C758F),
                                  value: published.toDouble(),
                                  title: '',
                                  radius: 35,
                                ),
                              ],
                            ),
                          ),
                          Text(
                            '$pubPercent%',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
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
                              Container(
                                width: 14,
                                height: 14,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFA7C5D7),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Non publiés ($unpublished)',
                                style: const TextStyle(
                                  color: primaryText,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),
                          Row(
                            children: [
                              Container(
                                width: 14,
                                height: 14,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF4C758F),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Publiés ($published)',
                                style: const TextStyle(
                                  color: primaryText,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  // ─── TOP 10 BOUTIQUES ───
  Widget _buildTop10Stores() {
    return Container(
      height: 250,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: FutureBuilder<List<Map<String, dynamic>>>(
        future: _inventoryFuture,
        builder: (context, snapshot) {
          final products = snapshot.data ?? [];
          final Map<String, int> shopCounts = {};
          for (var p in products) {
            final shopName = p['shops']?['name'] ?? 'Inconnue';
            shopCounts[shopName] = (shopCounts[shopName] ?? 0) + 1;
          }
          final sortedShops = shopCounts.entries.toList()
            ..sort((a, b) => b.value.compareTo(a.value));
          final topShops = sortedShops.take(10).toList();
          final maxVal = topShops.isNotEmpty ? topShops.first.value : 1;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Top Boutiques par produits',
                style: TextStyle(
                  color: primaryText,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: topShops.isEmpty
                    ? const Center(child: Text('Aucune boutique'))
                    : ListView.builder(
                        itemCount: topShops.length,
                        itemBuilder: (context, index) {
                          final s = topShops[index];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8.0),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 100,
                                  child: Text(
                                    s.key,
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Colors.grey.shade700,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                Expanded(
                                  child: Stack(
                                    children: [
                                      Container(
                                        height: 8,
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFF0F4F8),
                                          borderRadius: BorderRadius.circular(
                                            4,
                                          ),
                                        ),
                                      ),
                                      FractionallySizedBox(
                                        widthFactor: s.value / maxVal,
                                        child: Container(
                                          height: 8,
                                          decoration: BoxDecoration(
                                            color: const Color(0xFF4C758F),
                                            borderRadius: BorderRadius.circular(
                                              4,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                SizedBox(
                                  width: 30,
                                  child: Text(
                                    '${s.value}',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Colors.grey.shade700,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    textAlign: TextAlign.right,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  // ─── ACTIVITÉ COMMANDES ───
  Widget _buildExpenseVsProfit() {
    return Container(
      height: 350,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: FutureBuilder<List<List<Map<String, dynamic>>>>(
        future: Future.wait([
          _commandesFuture ?? Future.value([]),
          _transactionsFuture ?? Future.value([]),
        ]),
        builder: (context, snapshot) {
          // Build monthly order counts for last 7 months
          final now = DateTime.now();
          final months = <String>[];
          final orderCounts = <int>[];
          final txCounts = <int>[];

          for (int i = 6; i >= 0; i--) {
            final m = DateTime(now.year, now.month - i, 1);
            months.add(_monthLabel(m.month));
            if (snapshot.hasData) {
              final orders = snapshot.data![0];
              final txs = snapshot.data![1];
              orderCounts.add(
                orders.where((o) {
                  final d = DateTime.tryParse(o['created_at'] ?? '');
                  return d != null && d.year == m.year && d.month == m.month;
                }).length,
              );
              txCounts.add(
                txs.where((t) {
                  final d = DateTime.tryParse(t['created_at'] ?? '');
                  return d != null && d.year == m.year && d.month == m.month;
                }).length,
              );
            } else {
              orderCounts.add(0);
              txCounts.add(0);
            }
          }

          final maxY =
              ([
                        ...orderCounts,
                        ...txCounts,
                      ].fold<int>(0, (a, b) => a > b ? a : b) +
                      2)
                  .toDouble();

          return Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Activité Mensuelle',
                    style: TextStyle(
                      color: primaryText,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  Text(
                    '7 derniers mois',
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Expanded(
                child: LineChart(
                  LineChartData(
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      horizontalInterval: maxY > 10
                          ? (maxY / 5).ceilToDouble()
                          : 2,
                      getDrawingHorizontalLine: (value) {
                        return FlLine(
                          color: Colors.grey.shade200,
                          strokeWidth: 1,
                          dashArray: [5, 5],
                        );
                      },
                    ),
                    titlesData: FlTitlesData(
                      show: true,
                      rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 30,
                          interval: 1,
                          getTitlesWidget: (value, meta) {
                            final idx = value.toInt();
                            if (idx < 0 || idx >= months.length)
                              return const SizedBox.shrink();
                            return SideTitleWidget(
                              meta: meta,
                              child: Text(
                                months[idx],
                                style: const TextStyle(
                                  color: Color(0xFF254761),
                                  fontSize: 12,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          interval: maxY > 10 ? (maxY / 5).ceilToDouble() : 2,
                          reservedSize: 42,
                          getTitlesWidget: (value, meta) {
                            if (value == 0) return const SizedBox.shrink();
                            return Text(
                              '${value.toInt()}',
                              style: TextStyle(
                                color: Colors.grey.shade600,
                                fontSize: 12,
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    borderData: FlBorderData(show: false),
                    minX: 0,
                    maxX: 6,
                    minY: 0,
                    maxY: maxY,
                    lineBarsData: [
                      // Commandes (green)
                      LineChartBarData(
                        spots: List.generate(
                          7,
                          (i) =>
                              FlSpot(i.toDouble(), orderCounts[i].toDouble()),
                        ),
                        isCurved: true,
                        color: const Color(0xFF67B594),
                        barWidth: 3,
                        isStrokeCapRound: true,
                        dotData: const FlDotData(show: false),
                        belowBarData: BarAreaData(
                          show: true,
                          color: const Color(0xFF67B594).withOpacity(0.1),
                        ),
                      ),
                      // Transactions (orange)
                      LineChartBarData(
                        spots: List.generate(
                          7,
                          (i) => FlSpot(i.toDouble(), txCounts[i].toDouble()),
                        ),
                        isCurved: true,
                        color: const Color(0xFFE58774),
                        barWidth: 3,
                        isStrokeCapRound: true,
                        dotData: const FlDotData(show: false),
                        belowBarData: BarAreaData(
                          show: true,
                          color: const Color(0xFFE58774).withOpacity(0.1),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: const Color(0xFF67B594),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Text('Commandes', style: TextStyle(fontSize: 12)),
                  const SizedBox(width: 20),
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE58774),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Text('Transactions', style: TextStyle(fontSize: 12)),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  String _monthLabel(int month) {
    const labels = [
      'Jan',
      'Fév',
      'Mar',
      'Avr',
      'Mai',
      'Jun',
      'Jul',
      'Aoû',
      'Sep',
      'Oct',
      'Nov',
      'Déc',
    ];
    return labels[(month - 1) % 12];
  }

  // ─── MESSAGES VIEW ───
  int _selectedMessageIndex = 0;
  String _messageSearchQuery = '';
  String _messageRoleFilter = 'Tous';
  Future<List<Map<String, dynamic>>>? _messagesFuture;
  final TextEditingController _adminReplyController = TextEditingController();

  Future<void> _sendAdminReply(String receiverId) async {
    final texte = _adminReplyController.text.trim();
    if (texte.isEmpty) return;

    try {
      await SupabaseService.sendMessage(
        content: texte,
        receiverId: receiverId,
        subject: 'Réponse du Support',
      );
      _adminReplyController.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Message envoyé avec succès',
            style: TextStyle(color: Colors.white),
          ),
          backgroundColor: Colors.green,
        ),
      );
      // Recharger les messages
      setState(() {
        _messagesFuture = _fetchMessagesSafely();
      });
    } catch (e) {
      debugPrint('Error sending reply: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Erreur: $e',
            style: const TextStyle(color: Colors.white),
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Widget _buildMessagesView() {
    _messagesFuture ??= _fetchMessagesSafely();
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _messagesFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(40),
              child: CircularProgressIndicator(),
            ),
          );
        }
        final _messages = snapshot.data ?? [];

        final filteredBySearch = _messageSearchQuery.isEmpty
            ? _messages
            : _messages
                  .where(
                    (m) =>
                        m['Nom'].toString().toLowerCase().contains(
                          _messageSearchQuery.toLowerCase(),
                        ) ||
                        m['Sujet'].toString().toLowerCase().contains(
                          _messageSearchQuery.toLowerCase(),
                        ),
                  )
                  .toList();

        final filteredMessages = _messageRoleFilter == 'Tous'
            ? filteredBySearch
            : filteredBySearch
                  .where((m) => m['role'] == _messageRoleFilter)
                  .toList();

        return Container(
          height: 800,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10),
            ],
          ),
          child: Row(
            children: [
              // ─── PANE GAUCHE (Liste des messages) ───
              Container(
                width: 350,
                decoration: const BoxDecoration(
                  border: Border(right: BorderSide(color: Color(0xFFE5E7EB))),
                ),
                child: Column(
                  children: [
                    // Filtres par Rôle
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: ['Tous', 'Acheteur', 'Vendeur', 'Livreur']
                              .map((role) {
                                final isSelected = _messageRoleFilter == role;
                                return Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: ChoiceChip(
                                    label: Text(role),
                                    selected: isSelected,
                                    onSelected: (val) {
                                      if (val) {
                                        setState(() {
                                          _messageRoleFilter = role;
                                          _selectedMessageIndex = 0;
                                        });
                                      }
                                    },
                                    selectedColor: const Color(
                                      0xFF2979FF,
                                    ).withOpacity(0.15),
                                    labelStyle: TextStyle(
                                      color: isSelected
                                          ? const Color(0xFF2979FF)
                                          : Colors.grey.shade700,
                                      fontWeight: isSelected
                                          ? FontWeight.bold
                                          : FontWeight.normal,
                                    ),
                                    showCheckmark: false,
                                  ),
                                );
                              })
                              .toList(),
                        ),
                      ),
                    ),
                    // Search bar
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF3F4F6),
                                borderRadius: BorderRadius.circular(24),
                              ),
                              child: TextField(
                                onChanged: (v) =>
                                    setState(() => _messageSearchQuery = v),
                                decoration: const InputDecoration(
                                  icon: Icon(
                                    Icons.search,
                                    color: _greyText,
                                    size: 20,
                                  ),
                                  hintText: 'Search email',
                                  border: InputBorder.none,
                                  hintStyle: TextStyle(
                                    color: _greyText,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: const Color(
                                0xFFECFCCB,
                              ), // Light green tint from image
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.filter_list,
                              color: Color(0xFF4D7C0F),
                              size: 20,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Message List
                    Expanded(
                      child: ListView.separated(
                        itemCount: filteredMessages.length,
                        separatorBuilder: (context, index) =>
                            const Divider(height: 1, color: Color(0xFFF3F4F6)),
                        itemBuilder: (context, index) {
                          final msg = filteredMessages[index];
                          final msgIndexInAll = _messages.indexOf(msg);
                          final isSelected =
                              _selectedMessageIndex == msgIndexInAll;
                          // Background logic: Light green if unread or selected, based on the image
                          final bgColor = isSelected
                              ? const Color(0xFFF4FBF4)
                              : (msg['isRead'] == false
                                    ? const Color(0xFFFAFAFA)
                                    : Colors.white);

                          return GestureDetector(
                            onTap: () {
                              setState(() {
                                _selectedMessageIndex = _messages.indexOf(msg);
                                msg['isRead'] = true;
                              });
                            },
                            child: Container(
                              color: bgColor,
                              padding: const EdgeInsets.all(16),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  CircleAvatar(
                                    backgroundColor: msg['avatarColor'],
                                    radius: 20,
                                    child: msg['isInitials'] == true
                                        ? Text(
                                            msg['Nom'].substring(0, 2),
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 14,
                                            ),
                                          )
                                        : ClipRRect(
                                            borderRadius: BorderRadius.circular(
                                              20,
                                            ),
                                            child: Image.network(
                                              'https://i.pravatar.cc/150?u=${msg['Nom']}',
                                              fit: BoxFit.cover,
                                            ),
                                          ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Text(
                                              msg['Nom'],
                                              style: TextStyle(
                                                fontWeight: msg['isRead']
                                                    ? FontWeight.w500
                                                    : FontWeight.bold,
                                                fontSize: 14,
                                                color: _darkText,
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 6,
                                                    vertical: 2,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: msg['role'] == 'Livreur'
                                                    ? const Color(0xFFE0F2FE)
                                                    : msg['role'] == 'Vendeur'
                                                    ? const Color(0xFFFEF3C7)
                                                    : const Color(0xFFECFCCB),
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                              child: Text(
                                                msg['role'] ?? '',
                                                style: TextStyle(
                                                  fontSize: 9,
                                                  fontWeight: FontWeight.w600,
                                                  color:
                                                      msg['role'] == 'Livreur'
                                                      ? const Color(0xFF0369A1)
                                                      : msg['role'] == 'Vendeur'
                                                      ? const Color(0xFF92400E)
                                                      : const Color(0xFF4D7C0F),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            if (msg['tagColor'] != Colors.grey)
                                              Container(
                                                width: 12,
                                                height: 6,
                                                decoration: BoxDecoration(
                                                  color: msg['tagColor'],
                                                  borderRadius:
                                                      BorderRadius.circular(4),
                                                ),
                                              ),
                                            const Spacer(),
                                            Text(
                                              msg['Heure'],
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: msg['isRead']
                                                    ? _greyText
                                                    : _darkText,
                                                fontWeight: msg['isRead']
                                                    ? FontWeight.normal
                                                    : FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          msg['Sujet'],
                                          style: TextStyle(
                                            fontWeight: msg['isRead']
                                                ? FontWeight.w500
                                                : FontWeight.bold,
                                            fontSize: 13,
                                            color: _darkText,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          msg['Extrait'],
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: _greyText,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),

              // ─── PANE DROIT (Détail du message) ───
              if (_messages.isNotEmpty &&
                  _selectedMessageIndex >= 0 &&
                  _selectedMessageIndex < _messages.length)
                Expanded(
                  child: Column(
                    children: [
                      // Toolbar top
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 16,
                        ),
                        decoration: const BoxDecoration(
                          border: Border(
                            bottom: BorderSide(color: Color(0xFFF3F4F6)),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.arrow_back,
                              color: _greyText,
                              size: 20,
                            ),
                            const SizedBox(width: 24),
                            const Icon(
                              Icons.archive_outlined,
                              color: _greyText,
                              size: 20,
                            ),
                            const SizedBox(width: 16),
                            const Icon(
                              Icons.delete_outline,
                              color: _greyText,
                              size: 20,
                            ),
                            const SizedBox(width: 16),
                            const Icon(
                              Icons.mark_email_unread_outlined,
                              color: _greyText,
                              size: 20,
                            ),
                            const Spacer(),
                            const Text(
                              '1 from 38',
                              style: TextStyle(color: _greyText, fontSize: 13),
                            ),
                            const SizedBox(width: 16),
                            const Icon(
                              Icons.chevron_left,
                              color: _greyText,
                              size: 22,
                            ),
                            const SizedBox(width: 8),
                            const Icon(
                              Icons.chevron_right,
                              color: _greyText,
                              size: 22,
                            ),
                          ],
                        ),
                      ),

                      // Message Content
                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(32),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Sender info
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  CircleAvatar(
                                    backgroundColor:
                                        _messages[_selectedMessageIndex]['avatarColor'],
                                    radius: 24,
                                    child:
                                        _messages[_selectedMessageIndex]['isInitials'] ==
                                            true
                                        ? Text(
                                            _messages[_selectedMessageIndex]['Nom']
                                                .substring(0, 2),
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 16,
                                            ),
                                          )
                                        : ClipRRect(
                                            borderRadius: BorderRadius.circular(
                                              24,
                                            ),
                                            child: Image.network(
                                              'https://i.pravatar.cc/150?u=${_messages[_selectedMessageIndex]['Nom']}',
                                              fit: BoxFit.cover,
                                            ),
                                          ),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          _messages[_selectedMessageIndex]['Nom'],
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 16,
                                            color: _darkText,
                                          ),
                                        ),
                                        Text(
                                          _messages[_selectedMessageIndex]['email'],
                                          style: const TextStyle(
                                            fontSize: 13,
                                            color: _greyText,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        '${_messages[_selectedMessageIndex]['date']} - ${_messages[_selectedMessageIndex]['Heure']}',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: _greyText,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Row(
                                        children: [
                                          OutlinedButton.icon(
                                            onPressed: () {},
                                            icon: const Icon(
                                              Icons.reply,
                                              size: 16,
                                              color: _darkText,
                                            ),
                                            label: const Text(
                                              'Reply',
                                              style: TextStyle(
                                                color: _darkText,
                                              ),
                                            ),
                                            style: OutlinedButton.styleFrom(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 12,
                                                    vertical: 8,
                                                  ),
                                              side: const BorderSide(
                                                color: Color(0xFFE5E7EB),
                                              ),
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          OutlinedButton.icon(
                                            onPressed: () {},
                                            icon: const Icon(
                                              Icons.forward,
                                              size: 16,
                                              color: _darkText,
                                            ),
                                            label: const Text(
                                              'Forward',
                                              style: TextStyle(
                                                color: _darkText,
                                              ),
                                            ),
                                            style: OutlinedButton.styleFrom(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 12,
                                                    vertical: 8,
                                                  ),
                                              side: const BorderSide(
                                                color: Color(0xFFE5E7EB),
                                              ),
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              const SizedBox(height: 32),
                              // Subject
                              Text(
                                _messages[_selectedMessageIndex]['Sujet'],
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 20,
                                  color: _darkText,
                                ),
                              ),
                              const SizedBox(height: 24),
                              // Body
                              Text(
                                _messages[_selectedMessageIndex]['Message Complet'],
                                style: const TextStyle(
                                  fontSize: 15,
                                  height: 1.6,
                                  color: _darkText,
                                ),
                              ),
                              const SizedBox(height: 48),

                              // Reply Box
                              Container(
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    color: const Color(0xFFE5E7EB),
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Reply Header
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 12,
                                      ),
                                      child: Row(
                                        children: [
                                          const Text(
                                            'To: ',
                                            style: TextStyle(
                                              color: _greyText,
                                              fontSize: 14,
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFF3F4F6),
                                              borderRadius:
                                                  BorderRadius.circular(16),
                                            ),
                                            child: Row(
                                              children: [
                                                Text(
                                                  _messages[_selectedMessageIndex]['Nom'],
                                                  style: const TextStyle(
                                                    fontSize: 13,
                                                    color: _darkText,
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                ),
                                                const SizedBox(width: 4),
                                                const Icon(
                                                  Icons.close,
                                                  size: 14,
                                                  color: _greyText,
                                                ),
                                              ],
                                            ),
                                          ),
                                          const Spacer(),
                                          const Text(
                                            'Cc',
                                            style: TextStyle(
                                              color: _greyText,
                                              fontSize: 13,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                          const SizedBox(width: 16),
                                          const Text(
                                            'Bcc',
                                            style: TextStyle(
                                              color: _greyText,
                                              fontSize: 13,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                          const SizedBox(width: 16),
                                          const Icon(
                                            Icons.open_in_full,
                                            color: _greyText,
                                            size: 16,
                                          ),
                                        ],
                                      ),
                                    ),
                                    const Divider(
                                      height: 1,
                                      color: Color(0xFFE5E7EB),
                                    ),
                                    // Formatting toolbar
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 8,
                                      ),
                                      child: Row(
                                        children: [
                                          const Icon(
                                            Icons.undo,
                                            color: _greyText,
                                            size: 18,
                                          ),
                                          const SizedBox(width: 12),
                                          const Icon(
                                            Icons.redo,
                                            color: _greyText,
                                            size: 18,
                                          ),
                                          const SizedBox(width: 16),
                                          const Text(
                                            'Sans Serif',
                                            style: TextStyle(
                                              color: _darkText,
                                              fontSize: 13,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                          const Icon(
                                            Icons.arrow_drop_down,
                                            color: _greyText,
                                            size: 18,
                                          ),
                                          const SizedBox(width: 16),
                                          const Icon(
                                            Icons.format_bold,
                                            color: _darkText,
                                            size: 18,
                                          ),
                                          const SizedBox(width: 12),
                                          const Icon(
                                            Icons.format_italic,
                                            color: _darkText,
                                            size: 18,
                                          ),
                                          const SizedBox(width: 12),
                                          const Icon(
                                            Icons.format_underlined,
                                            color: _darkText,
                                            size: 18,
                                          ),
                                          const SizedBox(width: 12),
                                          const Icon(
                                            Icons.format_color_text,
                                            color: _darkText,
                                            size: 18,
                                          ),
                                          const SizedBox(width: 16),
                                          const Icon(
                                            Icons.format_list_bulleted,
                                            color: _darkText,
                                            size: 18,
                                          ),
                                        ],
                                      ),
                                    ),
                                    const Divider(
                                      height: 1,
                                      color: Color(0xFFE5E7EB),
                                    ),
                                    // Text area
                                    Padding(
                                      padding: const EdgeInsets.all(16),
                                      child: TextField(
                                        controller: _adminReplyController,
                                        maxLines: 4,
                                        decoration: const InputDecoration(
                                          hintText: 'Type something...',
                                          hintStyle: TextStyle(
                                            color: _greyText,
                                            fontSize: 14,
                                          ),
                                          border: InputBorder.none,
                                        ),
                                      ),
                                    ),
                                    // Bottom actions
                                    Padding(
                                      padding: const EdgeInsets.all(16),
                                      child: Row(
                                        children: [
                                          GestureDetector(
                                            onTap: () {
                                              final senderId =
                                                  _messages[_selectedMessageIndex]['sender_id']
                                                      ?.toString() ??
                                                  '';
                                              if (senderId.isNotEmpty) {
                                                _sendAdminReply(senderId);
                                              } else {
                                                ScaffoldMessenger.of(
                                                  context,
                                                ).showSnackBar(
                                                  const SnackBar(
                                                    content: Text(
                                                      'Impossible de répondre (sender_id manquant)',
                                                    ),
                                                  ),
                                                );
                                              }
                                            },
                                            child: Container(
                                              decoration: BoxDecoration(
                                                color: const Color(
                                                  0xFF2DD4BF,
                                                ), // Teal matching image
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                              child: Row(
                                                children: [
                                                  const Padding(
                                                    padding:
                                                        EdgeInsets.symmetric(
                                                          horizontal: 16,
                                                          vertical: 12,
                                                        ),
                                                    child: Text(
                                                      'Send Message',
                                                      style: TextStyle(
                                                        color: Colors.white,
                                                        fontWeight:
                                                            FontWeight.bold,
                                                        fontSize: 14,
                                                      ),
                                                    ),
                                                  ),
                                                  Container(
                                                    width: 1,
                                                    height: 40,
                                                    color: Colors.white
                                                        .withOpacity(0.3),
                                                  ),
                                                  const Padding(
                                                    padding:
                                                        EdgeInsets.symmetric(
                                                          horizontal: 8,
                                                        ),
                                                    child: Icon(
                                                      Icons.keyboard_arrow_down,
                                                      color: Colors.white,
                                                      size: 20,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                          const Spacer(),
                                          const Icon(
                                            Icons.delete_outline,
                                            color: _greyText,
                                            size: 20,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  // ─── TRANSACTIONS VIEW ───
  String _transactionsSearchQuery = '';
  Future<List<Map<String, dynamic>>>? _transactionsFuture;

  Widget _buildTransactionsView() {
    _transactionsFuture ??= _fetchTransactionsSafely();
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _transactionsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(40),
              child: CircularProgressIndicator(),
            ),
          );
        }
        final _transactionsList = snapshot.data ?? [];

        final filtered = _transactionsList.where((t) {
          final query = _transactionsSearchQuery.toLowerCase();
          return t['Nom'].toString().toLowerCase().contains(query) ||
              t['id'].toString().toLowerCase().contains(query) ||
              t['type'].toString().toLowerCase().contains(query);
        }).toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── En-tête ──
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF14B8A6), // Teal color
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.payment_outlined,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Transactions',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: _darkText,
                      ),
                    ),
                    Text(
                      'Gérez les retraits et dépôts',
                      style: TextStyle(fontSize: 12, color: _greyText),
                    ),
                  ],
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
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  const Icon(Icons.search_rounded, color: _greyText, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      onChanged: (v) =>
                          setState(() => _transactionsSearchQuery = v),
                      decoration: const InputDecoration(
                        hintText:
                            'Rechercher une transaction, un utilisateur...',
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

            // ── Tableau des transactions ──
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  headingRowColor: WidgetStateProperty.all(Colors.white),
                  dividerThickness: 0.5,
                  columnSpacing: 32,
                  horizontalMargin: 24,
                  columns: const [
                    DataColumn(
                      label: Text(
                        'Utilisateur',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: _greyText,
                        ),
                      ),
                    ),
                    DataColumn(
                      label: Text(
                        'Rôle / Info',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: _greyText,
                        ),
                      ),
                    ),
                    DataColumn(
                      label: Text(
                        'Type',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: _greyText,
                        ),
                      ),
                    ),
                    DataColumn(
                      label: Text(
                        'Demande',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: _greyText,
                        ),
                      ),
                    ),
                    DataColumn(
                      label: Text(
                        'Exécution',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: _greyText,
                        ),
                      ),
                    ),
                    DataColumn(
                      label: Text(
                        'Montant',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: _greyText,
                        ),
                      ),
                    ),
                    DataColumn(
                      label: Text(
                        'Méthode',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: _greyText,
                        ),
                      ),
                    ),
                    DataColumn(
                      label: Text(
                        'Action',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: _greyText,
                        ),
                      ),
                    ),
                  ],
                  rows: filtered.map((t) {
                    final isPending = t['status'] == 'Pending';
                    final isApproved = t['status'] == 'Approved';
                    final isRejected = t['status'] == 'Rejected';

                    return DataRow(
                      color: WidgetStateProperty.all(
                        isPending ? const Color(0xFFFDFCF2) : Colors.white,
                      ), // Slightly yellow background for pending like in image
                      cells: [
                        // Utilisateur
                        DataCell(
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 16,
                                backgroundImage: NetworkImage(
                                  'https://i.pravatar.cc/150?u=${t['id']}',
                                ),
                              ),
                              const SizedBox(width: 12),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    t['Nom'],
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: _darkText,
                                      fontSize: 13,
                                    ),
                                  ),
                                  Text(
                                    t['id'],
                                    style: const TextStyle(
                                      color: _greyText,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        // Rôle / Info
                        DataCell(
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                t['role'],
                                style: const TextStyle(
                                  fontWeight: FontWeight.w500,
                                  color: _darkText,
                                  fontSize: 13,
                                ),
                              ),
                              Text(
                                t['boutique'],
                                style: const TextStyle(
                                  color: _greyText,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Type
                        DataCell(
                          Text(
                            t['type'],
                            style: const TextStyle(
                              color: _darkText,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        // Demande
                        DataCell(
                          Text(
                            t['dateDemande'],
                            style: const TextStyle(
                              color: _darkText,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        // Exécution
                        DataCell(
                          Text(
                            t['dateExecution'],
                            style: const TextStyle(
                              color: _darkText,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        // Montant
                        DataCell(
                          Text(
                            t['montant'],
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              color: _darkText,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        // Méthode
                        DataCell(
                          Text(
                            t['methode'],
                            style: const TextStyle(
                              color: _darkText,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        // Action
                        DataCell(
                          isPending
                              ? Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFECFCCB),
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                      child: Row(
                                        children: [
                                          const Icon(
                                            Icons.check_circle_outline,
                                            color: Color(0xFF4D7C0F),
                                            size: 14,
                                          ),
                                          const SizedBox(width: 4),
                                          const Text(
                                            'Approve',
                                            style: TextStyle(
                                              color: Color(0xFF4D7C0F),
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.all(6),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFECFCCB),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.close,
                                        color: Color(0xFF4D7C0F),
                                        size: 14,
                                      ),
                                    ),
                                  ],
                                )
                              : Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isApproved
                                        ? const Color(0xFF2DD4BF)
                                        : const Color(0xFFEF4444),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Text(
                                    isApproved ? 'Approved' : 'Rejected',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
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
    );
  }
}
