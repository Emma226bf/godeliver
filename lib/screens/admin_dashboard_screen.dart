import 'dart:async';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/supabase_service.dart';
import 'page_connexion/welcome_screen.dart';
import 'page_admin/admin_recompenses_tab.dart';

part 'page_admin/admin_boutiques_tab.dart';
part 'page_admin/admin_transactions_tab.dart';
part 'page_admin/admin_messages_tab.dart';
part 'page_admin/admin_documents_tab.dart';
part 'page_admin/admin_permis_tab.dart';
part 'page_admin/admin_galerie_articles_tab.dart';
part 'page_admin/admin_commandes_tab.dart';
part 'page_admin/admin_inventaire_tab.dart';
part 'page_admin/admin_utilisateurs_tab.dart';
part 'page_admin/admin_annonces_promo_tab.dart';
part 'page_admin/admin_annonces_instit_tab.dart';
part 'page_admin/admin_parametres_tab.dart';
part 'page_admin/admin_support_tab.dart';

const Color _bleu = Color(0xFF2196F3);
const Color _vert = Color(0xFF00BFA5);
const Color _orange = Color(0xFFFF9800);
const Color _rouge = Color(0xFFEF4444);
const Color _violet = Color(0xFF7C4DFF);
const Color _darkText = Color(0xFF1A1A2E);
const Color _greyText = Color(0xFF6B7280);

class AdminDashboardScreen extends StatefulWidget {
  /// Niveau d'accès : 'admin1', 'admin2', 'admin3', 'super_admin'
  final String adminLevel;

  const AdminDashboardScreen({super.key, this.adminLevel = 'admin1'});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  // ─── Couleurs principales ───
  // Dégradé sidebar : bleu → vert (référence image)
  static const Color sidebarTop = Color(0xFF1A9CD8); // bleu clair
  static const Color sidebarBottom = Color(0xFF1DC97A); // vert

  static const Color sidebarActiveBg = Color(0xFFDAE9F1);
  static const Color sidebarActiveText = Color(0xFF1A7FC4);
  static const Color sidebarInactiveText = Color(0xFFB8E0F7);
  static const Color bodyBg = Colors.white;
  static const Color primaryText = Color(0xFF254761);
  static const Color cardBg = Colors.white;

  int _selectedIndex = 0;
  Future<Map<String, dynamic>?>? _profileFuture;
  Timer? _heartbeatTimer;

  void _mutate(VoidCallback fn) => setState(fn);

  // ─── Items communs à TOUS les niveaux d'admin ───
  // Affichés pour admin1, admin2, admin3 et super_admin
  static const List<Map<String, dynamic>> _commonMenuItems = [
    {'title': 'Tableau de bord', 'icon': Icons.dashboard_customize_outlined},
    {'title': 'Support', 'icon': Icons.build_outlined},
    {'title': 'Paramètres', 'icon': Icons.settings_outlined},
  ];

  // ─── Items EXCLUSIFS par niveau (non cumulatifs) ───
  // Chaque niveau ne voit QUE ses propres items exclusifs, pas ceux des autres.
  static const Map<String, List<Map<String, dynamic>>> _exclusiveMenuItems = {
    'admin1': [
      {'title': 'Boutiques', 'icon': Icons.storefront_outlined},
      {'title': 'Inventaire', 'icon': Icons.inventory_2_outlined},
      {'title': 'Galerie Articles', 'icon': Icons.image_outlined},
      {'title': 'Commandes', 'icon': Icons.layers_outlined},
    ],
    'admin2': [
      {'title': 'Utilisateurs', 'icon': Icons.person_outline},
      {'title': 'Documents', 'icon': Icons.folder_shared_outlined},
      {'title': 'Permis Chauffeurs', 'icon': Icons.drive_eta_rounded},
      {'title': 'Transactions', 'icon': Icons.payment_outlined},
      {'title': 'Récompenses', 'icon': Icons.card_giftcard_outlined},
    ],
    'admin3': [
      {'title': 'Annonces Promo', 'icon': Icons.campaign_outlined},
      {'title': 'Annonces Instit.', 'icon': Icons.account_balance_outlined},
      {'title': 'Messages', 'icon': Icons.message_outlined},
    ],
    // 'super_admin' n'a plus d'entrée ici : il utilise désormais
    // l'écran dédié SuperAdminDashboardScreen (page_admin/super_admin_dashboard_screen.dart).
  };

  /// Retourne les items visibles pour le niveau courant :
  /// items communs + items exclusifs du rôle de l'utilisateur (pas de cumul entre niveaux).
  List<Map<String, dynamic>> get _menuItems {
    final exclusive = _exclusiveMenuItems[widget.adminLevel] ?? const [];
    return [..._commonMenuItems, ...exclusive];
  }

  /// Badge du niveau affiché dans la sidebar
  String get _levelBadge {
    switch (widget.adminLevel) {
      case 'super_admin':
        return 'Super Admin';
      case 'admin3':
        return 'Admin 3';
      case 'admin2':
        return 'Admin 2';
      default:
        return 'Admin 1';
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isDesktop = MediaQuery.of(context).size.width >= 1000;

    return Scaffold(
      backgroundColor: Colors.white,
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

  // ─── SIDEBAR avec dégradé bleu → vert ───
  Widget _buildSidebar() {
    return Container(
      // ← Seul changement : on remplace color: sidebarBg par ce dégradé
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
          // ── Profil ──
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
                      color: Colors.white.withValues(alpha: 0.6),
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.20),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      _levelBadge,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 30),
          // ── Menu ──
          Expanded(
            child: ListView.builder(
              itemCount: _menuItems.length,
              itemBuilder: (context, index) {
                final item = _menuItems[index];
                final isActive = _selectedIndex == index;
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
                      // Item actif : fond blanc translucide pour contraster sur le dégradé
                      color: isActive
                          ? Colors.white.withValues(alpha: 0.20)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          item['icon'],
                          color: isActive ? Colors.white : sidebarInactiveText,
                          size: 20,
                        ),
                        const SizedBox(width: 16),
                        Text(
                          item['title'],
                          style: TextStyle(
                            color: isActive
                                ? Colors.white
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
          // ── Déconnexion ──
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
                  Icon(
                    Icons.power_settings_new,
                    color: sidebarInactiveText,
                    size: 20,
                  ),
                  const SizedBox(width: 16),
                  Text(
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

  // ─── Le reste du fichier est identique à l'original ───

  Widget _buildMainContent(bool isDesktop) {
    final items = _menuItems;
    final title = _selectedIndex < items.length
        ? items[_selectedIndex]['title'] as String
        : 'Tableau de bord';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTopBar(isDesktop),
          const SizedBox(height: 30),
          if (title == 'Inventaire')
            _buildInventaireView()
          else if (title == 'Commandes')
            _buildCommandesView()
          else if (title == 'Utilisateurs')
            _buildUtilisateursView()
          else if (title == 'Messages')
            _buildMessagesView()
          else if (title == 'Transactions')
            _buildTransactionsView()
          else if (title == 'Récompenses')
            const AdminRecompensesTab()
          else if (title == 'Support')
            _buildSupportView(isDesktop)
          else if (title == 'Paramètres')
            _buildParametresView(isDesktop)
          else if (title == 'Galerie Articles')
            _buildGalerieArticlesView(isDesktop)
          else if (title == 'Documents')
            _buildDocumentsView(isDesktop)
          else if (title == 'Permis Chauffeurs')
            buildPermisTab() // avant : menu présent mais écran jamais affiché
          else if (title == 'Boutiques')
            _buildBoutiquesView(isDesktop)
          else if (title == 'Annonces Promo')
            _buildAnnoncesPromoView(isDesktop)
          else if (title == 'Annonces Instit.')
            _buildAnnoncesInstitView(isDesktop)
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
  Future<List<Map<String, dynamic>>>? _permisFuture;
  String _galerieSearchQuery = '';
  String _documentsSearchQuery = '';
  // Onglet Documents : 'en_attente' | 'refuse' | 'valide' | 'tous'
  String _documentsFiltre = 'en_attente';

  String? _productImageUrl(Map<String, dynamic> product) {
    final url = product['image_url'] ?? product['photo_url'];
    if (url == null) return null;
    final value = url.toString().trim();
    return value.isEmpty ? null : value;
  }

  String? _shopPhotoUrl(Map<String, dynamic>? shop) {
    if (shop == null) return null;
    final url = shop['photo_url'] ?? shop['logo_url'];
    if (url == null) return null;
    final value = url.toString().trim();
    return value.isEmpty ? null : value;
  }

  String _shopDisplayName(Map<String, dynamic>? shop) {
    if (shop == null) return 'Inconnue';
    return (shop['name'] ?? 'Inconnue').toString();
  }

  String _shopDisplayCity(Map<String, dynamic>? shop) {
    if (shop == null) return '-';
    final city = (shop['city'] ?? '').toString().trim();
    if (city.isNotEmpty) return city;
    final owner = shop['profiles'];
    if (owner is Map<String, dynamic>) {
      final ownerCity = (owner['city'] ?? '').toString().trim();
      if (ownerCity.isNotEmpty) return ownerCity;
    }
    final address = (shop['address'] ?? '').toString().trim();
    return address.isNotEmpty ? address : '-';
  }

  List<Map<String, dynamic>> _userShops(Map<String, dynamic> user) {
    final shops = user['shops'];
    if (shops is List) {
      return shops.whereType<Map<String, dynamic>>().toList();
    }
    if (shops is Map<String, dynamic>) return [shops];
    return [];
  }

  List<Map<String, dynamic>> _userVehicles(Map<String, dynamic> user) {
    final vehicles = user['vehicles'];
    if (vehicles is List) {
      return vehicles.whereType<Map<String, dynamic>>().toList();
    }
    if (vehicles is Map<String, dynamic>) return [vehicles];
    return [];
  }

  List<Map<String, String>> _registrationDetailsForUser(
    Map<String, dynamic> user,
  ) {
    final details = <Map<String, String>>[];
    void add(String label, dynamic value) {
      final text = (value ?? '').toString().trim();
      if (text.isNotEmpty) details.add({'label': label, 'value': text});
    }

    add('Date de naissance', user['birth_date']);
    add('Profession', user['profession']);
    add('Pays', user['country']);
    add('Ville', user['city']);
    add('Email', user['email']);
    add('Téléphone', user['phone']);

    final role = user['role']?.toString() ?? '';
    if (role == 'livreur') {
      add('Pièce d\'identité', user['document_type']);
      for (final v in _userVehicles(user)) {
        add('Type véhicule', v['type']);
        add('Immatriculation', v['license_plate']);
      }
    } else if (role == 'client_vendeur') {
      for (final shop in _userShops(user)) {
        add('Boutique', shop['name']);
        add('Catégorie boutique', shop['category']);
        add('Adresse boutique', shop['address']);
        add('Description boutique', shop['description']);
      }
    }

    return details;
  }

  Widget _registrationInfoPanel(Map<String, dynamic> user) {
    final details = _registrationDetailsForUser(user);
    if (details.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFEDF6FB),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _bleu.withValues(alpha: 0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.assignment_ind_outlined, color: _bleu, size: 18),
              SizedBox(width: 8),
              Text(
                'Informations d\'inscription',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: _darkText,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: details.map((item) {
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: RichText(
                  text: TextSpan(
                    style: const TextStyle(fontSize: 12, color: _darkText),
                    children: [
                      TextSpan(
                        text: '${item['label']} : ',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      TextSpan(text: item['value']),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _adminStatCard(
    String label,
    String value,
    IconData icon,
    LinearGradient gradient,
  ) {
    return Container(
      width: 155,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 12,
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
              color: Colors.white.withValues(alpha: 0.25),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: Colors.white, size: 20),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.88),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _adminSearchBar({
    required String hint,
    required ValueChanged<String> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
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
              onChanged: onChanged,
              decoration: InputDecoration(
                hintText: hint,
                border: InputBorder.none,
                isDense: true,
                hintStyle: const TextStyle(fontSize: 13, color: _greyText),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _adminEmptyState({
    required IconData icon,
    required String title,
    String? subtitle,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(40),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(icon, size: 48, color: _greyText),
          const SizedBox(height: 12),
          Text(title, style: const TextStyle(color: _greyText, fontSize: 15)),
          if (subtitle != null) ...[
            const SizedBox(height: 8),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(color: _greyText, fontSize: 13),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDashboardView(bool isDesktop) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [_bleu, _vert]),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.dashboard_customize_rounded,
                color: Colors.white,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tableau de bord',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: _darkText,
                  ),
                ),
                Text(
                  'Vue d\'ensemble de la plateforme',
                  style: TextStyle(fontSize: 12, color: _greyText),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 20),
        _buildOverviewCards(),
        const SizedBox(height: 24),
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
        _buildExpenseVsProfit(),
      ],
    );
  }

  int _commandesFiltreIndex = 0;
  final List<String> _commandesFiltres = [
    'Tout',
    'En attente',
    'En cours',
    'Livré',
    'Annulé',
  ];
  Future<List<Map<String, dynamic>>>? _commandesFuture;
  String _usersSearchQuery = '';
  String _usersRoleFilter = 'Tous';
  Future<List<Map<String, dynamic>>>? _usersFuture;
  String _inventorySearchQuery = '';
  Future<List<Map<String, dynamic>>>? _inventoryFuture;
  String _boutiquesSearchQuery = '';
  Future<List<Map<String, dynamic>>>? _boutiquesFuture;

  Future<List<Map<String, dynamic>>> _fetchProductsSafely() async {
    try {
      return await SupabaseService.fetchProducts();
    } catch (e) {
      debugPrint('Fallback products: $e');
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> _fetchBoutiquesSafely() async {
    try {
      return await SupabaseService.fetchShopsWithDetails();
    } catch (e) {
      debugPrint('Fallback boutiques: $e');
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> _fetchOrdersSafely() async {
    try {
      return await SupabaseService.fetchOrders();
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
            : (t['user_id']?.toString() ?? 'Inconnu');
        final role = profile != null ? (profile['role'] ?? 'Client') : 'Client';

        // Récupérer le nom de la boutique depuis la jointure imbriquée
        String boutique = '';
        if (profile != null) {
          final shops = profile['shops'];
          if (shops is List && shops.isNotEmpty) {
            boutique = shops.first['name']?.toString() ?? '';
          } else if (shops is Map) {
            boutique = shops['name']?.toString() ?? '';
          }
        }

        DateTime? createdAt;
        if (t['created_at'] != null)
          createdAt = DateTime.tryParse(t['created_at'].toString());
        final dateStr = createdAt != null
            ? '${createdAt.day.toString().padLeft(2, '0')}/${createdAt.month.toString().padLeft(2, '0')}/${createdAt.year}'
            : '--/--/----';

        // Date d'exécution : si champ dédié existe, sinon même date
        DateTime? executedAt;
        if (t['executed_at'] != null)
          executedAt = DateTime.tryParse(t['executed_at'].toString());
        final dateExecStr = executedAt != null
            ? '${executedAt.day.toString().padLeft(2, '0')}/${executedAt.month.toString().padLeft(2, '0')}/${executedAt.year}'
            : dateStr;

        return {
          'id': t['id'].toString().substring(
            0,
            t['id'].toString().length > 8 ? 8 : t['id'].toString().length,
          ),
          'Nom': nom.isEmpty ? 'Inconnu' : nom,
          'role': role,
          'boutique': boutique,
          // Gère les deux noms de colonnes possibles : type ou transaction_type
          'type': t['type'] ?? t['transaction_type'] ?? 'Dépôt',
          'dateDemande': dateStr,
          'dateExecution': dateExecStr,
          'montant': '${t['amount'] ?? 0} FCFA',
          // Gère payment_method ou method
          'methode': t['payment_method'] ?? t['method'] ?? 'Mobile Money',
          // Normalise le statut (Pending / Approved / Rejected)
          'status': t['status'] ?? t['statut'] ?? 'Pending',
        };
      }).toList();
    } catch (e) {
      debugPrint('Fallback transactions: $e');
      return [];
    }
  }

  String _normalizeRole(String rawRole) {
    final r = rawRole.toLowerCase().trim();
    if (r.contains('livreur')) return 'Livreur';
    if (r.contains('vendeur') || r.contains('client_vendeur')) return 'Vendeur';
    if (r.contains('acheteur') || r.contains('client') || r.contains('buyer'))
      return 'Acheteur';
    if (r.contains('admin')) return 'Admin';
    return 'Acheteur';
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
          final role = _normalizeRole(
            (sender['role'] ?? '').toString().toLowerCase(),
          );
          return {
            'id': msg['id'],
            'sender_id': msg['sender_id'],
            'Nom': nom.isEmpty ? 'Utilisateur Anonyme' : nom,
            'role': role,
            'email': email,
            'avatarColor': const Color(0xFF1A9CD8),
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
      return [];
    } catch (e) {
      debugPrint('Fallback messages: $e');
      return [];
    }
  }

  @override
  void initState() {
    super.initState();
    _profileFuture = SupabaseService.getProfile();
    _usersFuture = SupabaseService.fetchUsersWithRoles();
    _inventoryFuture = _fetchProductsSafely();
    _boutiquesFuture = _fetchBoutiquesSafely();
    _commandesFuture = _fetchOrdersSafely();
    _transactionsFuture = _fetchTransactionsSafely();
    _messagesFuture = _fetchMessagesSafely();

    // Heartbeat : met à jour last_seen immédiatement puis toutes les 2 minutes,
    // pour que "Suivi du trafic" (côté Super Admin) reflète une présence à jour.
    SupabaseService.updateLastSeen();
    _heartbeatTimer = Timer.periodic(const Duration(minutes: 2), (_) {
      SupabaseService.updateLastSeen();
    });
  }

  @override
  void dispose() {
    _heartbeatTimer?.cancel();
    _institutTitreCtrl.dispose();
    _institutNomCtrl.dispose();
    _institutDescCtrl.dispose();
    _institutImageCtrl.dispose();
    _institutLienCtrl.dispose();
    _institutMontantCtrl.dispose();
    super.dispose();
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Impossible d'ouvrir le lien")),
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
            final nom = snapshot.data?['first_name'] ?? 'Admin';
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
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Image.asset(
              'assets/logo_scooter.png',
              height: 50,
              fit: BoxFit.contain,
            ),
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: ShaderMask(
                shaderCallback: (bounds) => const LinearGradient(
                  colors: [Color(0xFF2196F3), Color(0xFF00BFA5)],
                ).createShader(bounds),
                child: const Text(
                  'GoDeliver',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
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
        _boutiquesFuture ?? Future.value([]),
      ]),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 30),
              child: CircularProgressIndicator(),
            ),
          );
        }

        int totalProducts = 0;
        int totalOrders = 0;
        int totalUsers = 0;
        int totalShops = 0;

        if (snapshot.hasData) {
          final products = snapshot.data![0];
          final orders = snapshot.data![1];
          final users = snapshot.data![2];
          final shops = snapshot.data![3];
          totalProducts = products.length;
          totalOrders = orders.length;
          totalUsers = users.length;
          totalShops = shops.isNotEmpty
              ? shops.length
              : products
                    .map((p) => p['shops']?['name'])
                    .whereType<String>()
                    .toSet()
                    .length;
        }

        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _dashboardStatCard(
                'Total Produits',
                '$totalProducts',
                Icons.inventory_2_rounded,
                const LinearGradient(colors: [_bleu, Color(0xFF42A5F5)]),
              ),
              const SizedBox(width: 14),
              _dashboardStatCard(
                'Commandes',
                '$totalOrders',
                Icons.layers_rounded,
                const LinearGradient(colors: [_vert, Color(0xFF4DB6AC)]),
              ),
              const SizedBox(width: 14),
              _dashboardStatCard(
                'Utilisateurs',
                '$totalUsers',
                Icons.people_alt_rounded,
                const LinearGradient(colors: [_violet, Color(0xFFAB74FF)]),
              ),
              const SizedBox(width: 14),
              _dashboardStatCard(
                'Boutiques',
                '$totalShops',
                Icons.storefront_rounded,
                const LinearGradient(colors: [_orange, Color(0xFFFFB74D)]),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _dashboardStatCard(
    String label,
    String value,
    IconData icon,
    LinearGradient gradient,
  ) {
    return Container(
      width: 155,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 12,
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
              color: Colors.white.withValues(alpha: 0.25),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: Colors.white, size: 20),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.88),
              fontSize: 12,
            ),
          ),
        ],
      ),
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

  Widget _buildNoOfUsers() {
    return Container(
      height: 250,
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            decoration: const BoxDecoration(
              gradient: LinearGradient(colors: [_bleu, _vert]),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
            ),
            child: const Row(
              children: [
                Icon(Icons.people_alt_rounded, color: Colors.white, size: 18),
                SizedBox(width: 8),
                Text(
                  'Utilisateurs',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: FutureBuilder<List<Map<String, dynamic>>>(
                future: _usersFuture,
                builder: (context, snapshot) {
                  final users = snapshot.data ?? [];
                  final livreurs = users
                      .where((u) => u['role'] == 'livreur')
                      .length;
                  final vendeurs = users
                      .where((u) => u['role'] == 'client_vendeur')
                      .length;
                  final acheteurs = users
                      .where((u) => u['role'] == 'acheteur')
                      .length;
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '${users.length}',
                          style: const TextStyle(
                            color: primaryText,
                            fontSize: 36,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '$vendeurs vendeurs • $livreurs livreurs • $acheteurs acheteurs',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInventoryValues() {
    return Container(
      height: 250,
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            decoration: const BoxDecoration(
              gradient: LinearGradient(colors: [_bleu, _vert]),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
            ),
            child: const Row(
              children: [
                Icon(Icons.inventory_2_rounded, color: Colors.white, size: 18),
                SizedBox(width: 8),
                Text(
                  'Inventaire',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(16),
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
                  return Row(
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
                                    value: unpublished > 0
                                        ? unpublished.toDouble()
                                        : (total == 0 ? 1 : 0),
                                    title: '',
                                    radius: 35,
                                  ),
                                  PieChartSectionData(
                                    color: _bleu,
                                    value: published > 0
                                        ? published.toDouble()
                                        : (total == 0 ? 0 : 0.001),
                                    title: '',
                                    radius: 35,
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              '$pubPercent%',
                              style: const TextStyle(
                                color: _darkText,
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
                                  width: 12,
                                  height: 12,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFA7C5D7),
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    'Brouillon ($unpublished)',
                                    style: const TextStyle(
                                      color: primaryText,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Container(
                                  width: 12,
                                  height: 12,
                                  decoration: BoxDecoration(
                                    color: _bleu,
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    'Publiés ($published)',
                                    style: const TextStyle(
                                      color: primaryText,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTop10Stores() {
    return Container(
      height: 250,
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            decoration: const BoxDecoration(
              gradient: LinearGradient(colors: [_bleu, _vert]),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
            ),
            child: const Row(
              children: [
                Icon(Icons.storefront_rounded, color: Colors.white, size: 18),
                SizedBox(width: 8),
                Text(
                  'Top Boutiques',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(16),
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
                  if (topShops.isEmpty) {
                    return const Center(
                      child: Text(
                        'Aucune boutique',
                        style: TextStyle(color: _greyText, fontSize: 13),
                      ),
                    );
                  }
                  return ListView.builder(
                    itemCount: topShops.length,
                    itemBuilder: (context, index) {
                      final s = topShops[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 80,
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
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                  ),
                                  FractionallySizedBox(
                                    widthFactor: s.value / maxVal,
                                    child: Container(
                                      height: 8,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(4),
                                        gradient: const LinearGradient(
                                          colors: [_bleu, _vert],
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            SizedBox(
                              width: 24,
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
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExpenseVsProfit() {
    return Container(
      height: 350,
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            decoration: const BoxDecoration(
              gradient: LinearGradient(colors: [_bleu, _vert]),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.show_chart_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Activité Mensuelle',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
                Text(
                  '7 derniers mois',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: FutureBuilder<List<List<Map<String, dynamic>>>>(
                future: Future.wait([
                  _commandesFuture ?? Future.value([]),
                  _transactionsFuture ?? Future.value([]),
                ]),
                builder: (context, snapshot) {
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
                          return d != null &&
                              d.year == m.year &&
                              d.month == m.month;
                        }).length,
                      );
                      txCounts.add(
                        txs.where((t) {
                          final d = DateTime.tryParse(t['created_at'] ?? '');
                          return d != null &&
                              d.year == m.year &&
                              d.month == m.month;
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
                      Expanded(
                        child: LineChart(
                          LineChartData(
                            gridData: FlGridData(
                              show: true,
                              drawVerticalLine: false,
                              horizontalInterval: maxY > 10
                                  ? (maxY / 5).ceilToDouble()
                                  : 2,
                              getDrawingHorizontalLine: (v) => FlLine(
                                color: Colors.grey.shade200,
                                strokeWidth: 1,
                                dashArray: [5, 5],
                              ),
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
                                  interval: maxY > 10
                                      ? (maxY / 5).ceilToDouble()
                                      : 2,
                                  reservedSize: 42,
                                  getTitlesWidget: (value, meta) {
                                    if (value == 0)
                                      return const SizedBox.shrink();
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
                              // Commandes — vert (couleur bas du dégradé)
                              LineChartBarData(
                                spots: List.generate(
                                  7,
                                  (i) => FlSpot(
                                    i.toDouble(),
                                    orderCounts[i].toDouble(),
                                  ),
                                ),
                                isCurved: true,
                                color: const Color(0xFF1DC97A),
                                barWidth: 3,
                                isStrokeCapRound: true,
                                dotData: const FlDotData(show: false),
                                belowBarData: BarAreaData(
                                  show: true,
                                  color: const Color(
                                    0xFF1DC97A,
                                  ).withValues(alpha: 0.1),
                                ),
                              ),
                              // Transactions — bleu (couleur haut du dégradé)
                              LineChartBarData(
                                spots: List.generate(
                                  7,
                                  (i) => FlSpot(
                                    i.toDouble(),
                                    txCounts[i].toDouble(),
                                  ),
                                ),
                                isCurved: true,
                                color: const Color(0xFF1A9CD8),
                                barWidth: 3,
                                isStrokeCapRound: true,
                                dotData: const FlDotData(show: false),
                                belowBarData: BarAreaData(
                                  show: true,
                                  color: const Color(
                                    0xFF1A9CD8,
                                  ).withValues(alpha: 0.1),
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
                              color: _vert,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Text(
                            'Commandes',
                            style: TextStyle(fontSize: 12),
                          ),
                          const SizedBox(width: 20),
                          Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                              color: _bleu,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Text(
                            'Transactions',
                            style: TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ],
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

  int _selectedMessageIndex = 0;
  String _messageSearchQuery = '';
  String _messageRoleFilter = 'Tous';
  Future<List<Map<String, dynamic>>>? _messagesFuture;
  final TextEditingController _adminReplyController = TextEditingController();

  String _transactionsSearchQuery = '';
  Future<List<Map<String, dynamic>>>? _transactionsFuture;

  Future<List<Map<String, dynamic>>>? _annoncesFuture;

  // ── State variables for Institutional Announcements ──
  Future<List<Map<String, dynamic>>>? _institutFuture;
  String _institutSearch = '';
  final _institutTitreCtrl = TextEditingController();
  final _institutNomCtrl = TextEditingController();
  final _institutDescCtrl = TextEditingController();
  final _institutImageCtrl = TextEditingController();
  final _institutLienCtrl = TextEditingController();
  final _institutMontantCtrl = TextEditingController();
  String _institutType = 'autre';
  String _institutCouleurDebut = '#1A56DB';
  String _institutCouleurFin = '#00BFA5';
  DateTime? _institutDateDebut;
  DateTime? _institutDateFin;
  bool _isSendingInstit = false;
}
