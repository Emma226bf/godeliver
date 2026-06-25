import 'package:flutter/material.dart';
import '../../services/supabase_service.dart';
import '../page_connexion/login_screen.dart';

const Color _bleu = Color(0xFF2196F3);
const Color _vert = Color(0xFF00BFA5);
const Color _orange = Color(0xFFFF9800);
const Color _violet = Color(0xFF7C4DFF);
const Color _darkText = Color(0xFF1A1A2E);
const Color _greyText = Color(0xFF6B7280);

/// ─────────────────────────────────────────────────────────────
/// SUPER ADMIN DASHBOARD
/// Menu fixe : Tableau de bord, Support, Paramètres, Déconnexion,
///             Gestion des admins, Suivi du trafic.
/// Même design (sidebar dégradé bleu → vert) que AdminDashboardScreen,
/// mais écran totalement indépendant : aucune dépendance sur les
/// fichiers `part` de AdminDashboardScreen.
/// ─────────────────────────────────────────────────────────────
class SuperAdminDashboardScreen extends StatefulWidget {
  const SuperAdminDashboardScreen({super.key});

  @override
  State<SuperAdminDashboardScreen> createState() =>
      _SuperAdminDashboardScreenState();
}

class _SuperAdminDashboardScreenState
    extends State<SuperAdminDashboardScreen> {
  // ─── Couleurs principales (identiques à AdminDashboardScreen) ───
  static const Color sidebarTop = Color(0xFF1A9CD8);
  static const Color sidebarBottom = Color(0xFF1DC97A);
  static const Color sidebarInactiveText = Color(0xFFB8E0F7);
  static const Color bodyBg = Colors.white;
  static const Color primaryText = Color(0xFF254761);
  static const Color cardBg = Colors.white;

  int _selectedIndex = 0;
  Future<Map<String, dynamic>?>? _profileFuture;
  Future<List<Map<String, dynamic>>>? _adminsFuture;
  Future<List<Map<String, dynamic>>>? _connectedUsersFuture;

  // ─── Menu fixe du Super Admin (non cumulatif, propre à ce rôle) ───
  static const List<Map<String, dynamic>> _menuItems = [
    {'title': 'Tableau de bord',    'icon': Icons.dashboard_customize_outlined},
    {'title': 'Gestion des admins', 'icon': Icons.admin_panel_settings_outlined},
    {'title': 'Suivi du trafic',    'icon': Icons.insights_outlined},
    {'title': 'Support',            'icon': Icons.build_outlined},
    {'title': 'Paramètres',         'icon': Icons.settings_outlined},
  ];

  @override
  void initState() {
    super.initState();
    _profileFuture = SupabaseService.getProfile();
    _adminsFuture = _fetchAdminsSafely();
    _connectedUsersFuture = _fetchConnectedUsersSafely();
  }

  Future<List<Map<String, dynamic>>> _fetchAdminsSafely() async {
    try {
      // À adapter selon la méthode réelle exposée par SupabaseService,
      // ex: SupabaseService.fetchUsersWithRoles() filtré sur role admin*.
      final users = await SupabaseService.fetchUsersWithRoles();
      return users
          .where((u) => (u['role'] ?? '').toString().contains('admin'))
          .toList();
    } catch (e) {
      debugPrint('Fallback admins: $e');
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> _fetchConnectedUsersSafely() async {
    try {
      // Placeholder : à remplacer par un vrai appel
      // (ex: SupabaseService.fetchConnectedUsers()) quand il existera.
      return [];
    } catch (e) {
      debugPrint('Fallback connected users: $e');
      return [];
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

  // ─── SIDEBAR avec dégradé bleu → vert (identique au design Admin) ───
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
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.20),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'Super Admin',
                      style: TextStyle(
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
                    margin:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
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
                            fontWeight:
                                isActive ? FontWeight.bold : FontWeight.w500,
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
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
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

  // ─── CONTENU PRINCIPAL ───
  Widget _buildMainContent(bool isDesktop) {
    final title = _menuItems[_selectedIndex]['title'] as String;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTopBar(isDesktop),
          const SizedBox(height: 30),
          if (title == 'Gestion des admins')
            _buildGestionAdminsView(isDesktop)
          else if (title == 'Suivi du trafic')
            _buildSuiviTraficView(isDesktop)
          else if (title == 'Support')
            _buildSupportView(isDesktop)
          else if (title == 'Paramètres')
            _buildParametresView(isDesktop)
          else
            _buildDashboardView(isDesktop),
        ],
      ),
    );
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

  // ─── HELPERS UI réutilisables ───
  Widget _sectionHeader(String title, String subtitle, IconData icon) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [_bleu, _vert]),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: Colors.white, size: 22),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: _darkText,
              ),
            ),
            Text(
              subtitle,
              style: const TextStyle(fontSize: 12, color: _greyText),
            ),
          ],
        ),
      ],
    );
  }

  Widget _statCard(
    String label,
    String value,
    IconData icon,
    LinearGradient gradient,
  ) {
    return Container(
      width: 170,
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

  Widget _emptyState({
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
          BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10),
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

  // ─── TABLEAU DE BORD (cartes spécifiques Super Admin) ───
  Widget _buildDashboardView(bool isDesktop) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader(
          'Tableau de bord',
          'Vue d\'ensemble de la supervision',
          Icons.dashboard_customize_rounded,
        ),
        const SizedBox(height: 20),
        FutureBuilder<List<List<Map<String, dynamic>>>>(
          future: Future.wait([
            _adminsFuture ?? Future.value([]),
            _connectedUsersFuture ?? Future.value([]),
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

            final admins = snapshot.hasData ? snapshot.data![0] : [];
            final connected = snapshot.hasData ? snapshot.data![1] : [];

            final admin1Count =
                admins.where((a) => a['role'] == 'admin1').length;
            final admin2Count =
                admins.where((a) => a['role'] == 'admin2').length;
            final admin3Count =
                admins.where((a) => a['role'] == 'admin3').length;
            final superAdminCount =
                admins.where((a) => a['role'] == 'super_admin').length;

            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _statCard(
                    'Total Admins',
                    '${admins.length}',
                    Icons.admin_panel_settings_rounded,
                    const LinearGradient(colors: [_bleu, Color(0xFF42A5F5)]),
                  ),
                  const SizedBox(width: 14),
                  _statCard(
                    'Utilisateurs connectés',
                    '${connected.length}',
                    Icons.sensors_rounded,
                    const LinearGradient(colors: [_vert, Color(0xFF4DB6AC)]),
                  ),
                  const SizedBox(width: 14),
                  _statCard(
                    'Admin1 / Admin2 / Admin3',
                    '$admin1Count / $admin2Count / $admin3Count',
                    Icons.layers_rounded,
                    const LinearGradient(colors: [_violet, Color(0xFFAB74FF)]),
                  ),
                  const SizedBox(width: 14),
                  _statCard(
                    'Super Admins',
                    '$superAdminCount',
                    Icons.shield_rounded,
                    const LinearGradient(colors: [_orange, Color(0xFFFFB74D)]),
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 24),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Row(
            children: [
              const Icon(Icons.info_outline, color: _bleu, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Utilisez "Gestion des admins" pour créer ou modifier les comptes, '
                  'et "Suivi du trafic" pour voir les sessions actives en temps réel.',
                  style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ─── GESTION DES ADMINS ───
  String _adminsSearchQuery = '';

  Widget _buildGestionAdminsView(bool isDesktop) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader(
          'Gestion des admins',
          'Créer, modifier et révoquer les comptes administrateurs',
          Icons.admin_panel_settings_outlined,
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: Container(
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
                        onChanged: (v) =>
                            setState(() => _adminsSearchQuery = v.toLowerCase()),
                        decoration: const InputDecoration(
                          hintText: 'Rechercher un admin...',
                          border: InputBorder.none,
                          isDense: true,
                          hintStyle: TextStyle(fontSize: 13, color: _greyText),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            ElevatedButton.icon(
              onPressed: () {
                // TODO: ouvrir le formulaire de création d'un nouvel admin
              },
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Nouvel admin'),
              style: ElevatedButton.styleFrom(
                backgroundColor: _bleu,
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        FutureBuilder<List<Map<String, dynamic>>>(
          future: _adminsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 30),
                  child: CircularProgressIndicator(),
                ),
              );
            }
            var admins = snapshot.data ?? [];
            if (_adminsSearchQuery.isNotEmpty) {
              admins = admins.where((a) {
                final nom =
                    '${a['first_name'] ?? ''} ${a['last_name'] ?? ''}'
                        .toLowerCase();
                final email = (a['email'] ?? '').toString().toLowerCase();
                return nom.contains(_adminsSearchQuery) ||
                    email.contains(_adminsSearchQuery);
              }).toList();
            }

            if (admins.isEmpty) {
              return _emptyState(
                icon: Icons.admin_panel_settings_outlined,
                title: 'Aucun administrateur trouvé',
                subtitle:
                    'Les comptes administrateurs créés apparaîtront ici.',
              );
            }

            return Container(
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: admins.length,
                separatorBuilder: (_, __) =>
                    Divider(height: 1, color: Colors.grey.shade100),
                itemBuilder: (context, index) {
                  final a = admins[index];
                  final nom =
                      '${a['first_name'] ?? ''} ${a['last_name'] ?? ''}'
                          .trim();
                  final role = (a['role'] ?? '').toString();
                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor: _bleu.withValues(alpha: 0.1),
                      child: Text(
                        nom.isNotEmpty ? nom[0].toUpperCase() : '?',
                        style: const TextStyle(
                          color: _bleu,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    title: Text(
                      nom.isEmpty ? 'Sans nom' : nom,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(a['email'] ?? ''),
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: _bleu.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        role,
                        style: const TextStyle(
                          color: _bleu,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  );
                },
              ),
            );
          },
        ),
      ],
    );
  }

  // ─── SUIVI DU TRAFIC ───
  Widget _buildSuiviTraficView(bool isDesktop) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader(
          'Suivi du trafic',
          'Utilisateurs et administrateurs actuellement connectés',
          Icons.insights_outlined,
        ),
        const SizedBox(height: 20),
        FutureBuilder<List<Map<String, dynamic>>>(
          future: _connectedUsersFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 30),
                  child: CircularProgressIndicator(),
                ),
              );
            }
            final connected = snapshot.data ?? [];
            if (connected.isEmpty) {
              return _emptyState(
                icon: Icons.sensors_off_rounded,
                title: 'Aucune session active pour le moment',
                subtitle:
                    'Cette section affichera la liste des utilisateurs et '
                    'administrateurs connectés en temps réel.',
              );
            }
            return Container(
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: connected.length,
                separatorBuilder: (_, __) =>
                    Divider(height: 1, color: Colors.grey.shade100),
                itemBuilder: (context, index) {
                  final u = connected[index];
                  final nom =
                      '${u['first_name'] ?? ''} ${u['last_name'] ?? ''}'
                          .trim();
                  return ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: Color(0xFFE8F8F0),
                      child: Icon(Icons.circle, color: _vert, size: 12),
                    ),
                    title: Text(nom.isEmpty ? 'Utilisateur' : nom),
                    subtitle: Text(u['role'] ?? ''),
                    trailing: Text(
                      u['last_seen'] ?? 'En ligne',
                      style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                    ),
                  );
                },
              ),
            );
          },
        ),
      ],
    );
  }

  // ─── SUPPORT ───
  Widget _buildSupportView(bool isDesktop) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader(
          'Support',
          'Centre d\'aide et assistance technique',
          Icons.build_outlined,
        ),
        const SizedBox(height: 20),
        _emptyState(
          icon: Icons.support_agent_outlined,
          title: 'Aucune demande de support pour le moment',
          subtitle:
              'Les tickets et demandes d\'assistance apparaîtront ici.',
        ),
      ],
    );
  }

  // ─── PARAMÈTRES ───
  Widget _buildParametresView(bool isDesktop) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader(
          'Paramètres',
          'Préférences générales du compte et de la plateforme',
          Icons.settings_outlined,
        ),
        const SizedBox(height: 20),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Compte',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.lock_outline, color: _bleu),
                title: const Text('Changer le mot de passe'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  // TODO: navigation vers le changement de mot de passe
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.notifications_outlined, color: _bleu),
                title: const Text('Notifications'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  // TODO: navigation vers les préférences de notifications
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}
