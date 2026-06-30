import 'dart:async';
import 'package:flutter/material.dart';
import '../../services/supabase_service.dart';
import '../page_connexion/login_screen.dart';

const Color _bleu = Color(0xFF2196F3);
const Color _vert = Color(0xFF00BFA5);
const Color _orange = Color(0xFFFF9800);
const Color _violet = Color(0xFF7C4DFF);
const Color _rouge = Color(0xFFEF4444);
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
  static const Color sidebarTop = Color(0xFF1A9CD8);
  static const Color sidebarBottom = Color(0xFF1DC97A);
  static const Color sidebarInactiveText = Color(0xFFB8E0F7);
  static const Color bodyBg = Colors.white;
  static const Color primaryText = Color(0xFF254761);
  static const Color cardBg = Colors.white;

  // ─── Couleurs de statut "présence" (style réseau social) ───
  static const Color _statusOnline = Color(0xFF22C55E);
  static const Color _statusRecent = Color(0xFFF59E0B);
  static const Color _statusOffline = Color(0xFF9CA3AF);

  int _selectedIndex = 0;
  Future<Map<String, dynamic>?>? _profileFuture;
  Future<List<Map<String, dynamic>>>? _adminsFuture;
  Future<List<Map<String, dynamic>>>? _connectedUsersFuture;
  Timer? _heartbeatTimer;
  Timer? _traficPollTimer;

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

    SupabaseService.updateLastSeen();
    _heartbeatTimer = Timer.periodic(const Duration(minutes: 2), (_) {
      SupabaseService.updateLastSeen();
    });

    _traficPollTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (_menuItems[_selectedIndex]['title'] == 'Suivi du trafic') {
        _silentRefreshConnectedUsers();
      }
    });
  }

  @override
  void dispose() {
    _heartbeatTimer?.cancel();
    _traficPollTimer?.cancel();
    super.dispose();
  }

  Future<List<Map<String, dynamic>>> _fetchAdminsSafely() async {
    try {
      return await SupabaseService.fetchAdminUsers();
    } catch (e) {
      debugPrint('Fallback admins: $e');
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> _fetchConnectedUsersSafely() async {
    try {
      return await SupabaseService.fetchRecentlyConnectedUsers(
        hours: _traficHours,
      );
    } catch (e) {
      debugPrint('Fallback connected users: $e');
      return [];
    }
  }

  Future<void> _refreshAdmins() async {
    setState(() {
      _adminsFuture = _fetchAdminsSafely();
    });
    await _adminsFuture;
  }

  Future<void> _refreshConnectedUsers() async {
    setState(() {
      _connectedUsersFuture = _fetchConnectedUsersSafely();
    });
    await _connectedUsersFuture;
  }

  Future<void> _silentRefreshConnectedUsers() async {
    try {
      final fresh = await _fetchConnectedUsersSafely();
      if (!mounted) return;
      setState(() {
        _connectedUsersFuture = Future.value(fresh);
      });
    } catch (_) {}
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

            final admin1Count = admins
                .where((a) => a['admin_level'] == 'admin1')
                .length;
            final admin2Count = admins
                .where((a) => a['admin_level'] == 'admin2')
                .length;
            final admin3Count = admins
                .where((a) => a['admin_level'] == 'admin3')
                .length;
            final superAdminCount = admins
                .where((a) => a['admin_level'] == 'super_admin')
                .length;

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
              onPressed: () => _showCreateAdminDialog(),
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
            if (snapshot.hasError) {
              return _emptyState(
                icon: Icons.error_outline,
                title: 'Erreur de chargement',
                subtitle: '${snapshot.error}',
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
                  final level = (a['admin_level'] ?? '').toString();
                  final userId = (a['id'] ?? '').toString();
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
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: _bleu.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            _levelLabel(level),
                            style: const TextStyle(
                              color: _bleu,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        PopupMenuButton<String>(
                          icon: const Icon(
                            Icons.more_vert,
                            color: _greyText,
                            size: 20,
                          ),
                          onSelected: (value) {
                            if (value == 'revoke') {
                              _confirmRevokeAdmin(userId, nom);
                            } else {
                              _changeAdminLevel(userId, value);
                            }
                          },
                          itemBuilder: (context) => [
                            const PopupMenuItem(
                              value: 'admin1',
                              child: Text('Définir Admin 1'),
                            ),
                            const PopupMenuItem(
                              value: 'admin2',
                              child: Text('Définir Admin 2'),
                            ),
                            const PopupMenuItem(
                              value: 'admin3',
                              child: Text('Définir Admin 3'),
                            ),
                            const PopupMenuItem(
                              value: 'super_admin',
                              child: Text('Définir Super Admin'),
                            ),
                            const PopupMenuDivider(),
                            const PopupMenuItem(
                              value: 'revoke',
                              child: Text(
                                'Révoquer l\'accès admin',
                                style: TextStyle(color: _rouge),
                              ),
                            ),
                          ],
                        ),
                      ],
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

  String _levelLabel(String level) {
    switch (level) {
      case 'super_admin':
        return 'Super Admin';
      case 'admin3':
        return 'Admin 3';
      case 'admin2':
        return 'Admin 2';
      case 'admin1':
        return 'Admin 1';
      default:
        return level.isEmpty ? 'Inconnu' : level;
    }
  }

  Future<void> _changeAdminLevel(String userId, String newLevel) async {
    try {
      await SupabaseService.updateAdminLevel(userId, newLevel);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Niveau mis à jour : ${_levelLabel(newLevel)}')),
      );
      await _refreshAdmins();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur: $e'), backgroundColor: _rouge),
      );
    }
  }

  Future<void> _confirmRevokeAdmin(String userId, String nom) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Révoquer l\'accès admin'),
        content: Text(
          'Voulez-vous vraiment révoquer l\'accès administrateur de "$nom" ? '
          'Cette action est irréversible.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Révoquer', style: TextStyle(color: _rouge)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await SupabaseService.updateAdminLevel(userId, null);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Accès admin révoqué.')),
      );
      await _refreshAdmins();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur: $e'), backgroundColor: _rouge),
      );
    }
  }

  Future<void> _showCreateAdminDialog() async {
    final emailCtrl = TextEditingController();
    final passwordCtrl = TextEditingController();
    final firstNameCtrl = TextEditingController();
    final lastNameCtrl = TextEditingController();
    String selectedLevel = 'admin1';
    bool isSubmitting = false;
    final formKey = GlobalKey<FormState>();

    await showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Nouvel administrateur'),
              content: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextFormField(
                        controller: firstNameCtrl,
                        decoration:
                            const InputDecoration(labelText: 'Prénom'),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Requis'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: lastNameCtrl,
                        decoration: const InputDecoration(labelText: 'Nom'),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Requis'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: emailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(labelText: 'Email'),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Requis'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: passwordCtrl,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'Mot de passe',
                        ),
                        validator: (v) => (v == null || v.length < 6)
                            ? 'Au moins 6 caractères'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: selectedLevel,
                        decoration: const InputDecoration(
                          labelText: 'Niveau admin',
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'admin1',
                            child: Text('Admin 1'),
                          ),
                          DropdownMenuItem(
                            value: 'admin2',
                            child: Text('Admin 2'),
                          ),
                          DropdownMenuItem(
                            value: 'admin3',
                            child: Text('Admin 3'),
                          ),
                          DropdownMenuItem(
                            value: 'super_admin',
                            child: Text('Super Admin'),
                          ),
                        ],
                        onChanged: (v) {
                          if (v != null) {
                            setDialogState(() => selectedLevel = v);
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSubmitting
                      ? null
                      : () => Navigator.pop(context),
                  child: const Text('Annuler'),
                ),
                ElevatedButton(
                  onPressed: isSubmitting
                      ? null
                      : () async {
                          if (!formKey.currentState!.validate()) return;
                          setDialogState(() => isSubmitting = true);
                          try {
                            await SupabaseService.createAdminUser(
                              emailCtrl.text.trim(),
                              passwordCtrl.text.trim(),
                              firstNameCtrl.text.trim(),
                              lastNameCtrl.text.trim(),
                              selectedLevel,
                            );
                            if (context.mounted) Navigator.pop(context);
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Administrateur créé.'),
                                ),
                              );
                              await _refreshAdmins();
                            }
                          } catch (e) {
                            setDialogState(() => isSubmitting = false);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Erreur: $e'),
                                  backgroundColor: _rouge,
                                ),
                              );
                            }
                          }
                        },
                  child: isSubmitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Créer'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // ═══════════════════════════════════════════════════════════
  // ─── SUIVI DU TRAFIC (style réseau social : présence live) ───
  // ═══════════════════════════════════════════════════════════
  int _traficHours = 24;
  String _traficSearchQuery = '';
  String _traficRoleFilter = 'Tous';
  static const List<String> _traficRoleOptions = [
    'Tous',
    'admin',
    'acheteur',
    'livreur',
    'client_vendeur',
  ];

  String _roleFilterLabel(String role) {
    switch (role) {
      case 'admin':
        return 'Admins';
      case 'acheteur':
        return 'Acheteurs';
      case 'livreur':
        return 'Livreurs';
      case 'client_vendeur':
        return 'Vendeurs';
      default:
        return 'Tous';
    }
  }

  _PresenceStatus _presenceStatusOf(String? iso) {
    if (iso == null || iso.isEmpty) return _PresenceStatus.offline;
    final dt = DateTime.tryParse(iso);
    if (dt == null) return _PresenceStatus.offline;
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 5) return _PresenceStatus.online;
    if (diff.inHours < 1) return _PresenceStatus.recent;
    return _PresenceStatus.offline;
  }

  String _formatLastSeen(String? iso) {
    if (iso == null || iso.isEmpty) return 'Inconnu';
    final dt = DateTime.tryParse(iso);
    if (dt == null) return 'Inconnu';
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'À l\'instant';
    if (diff.inMinutes < 60) return 'Il y a ${diff.inMinutes} min';
    if (diff.inHours < 24) return 'Il y a ${diff.inHours} h';
    return 'Il y a ${diff.inDays} j';
  }

  Color _presenceColor(_PresenceStatus s) {
    switch (s) {
      case _PresenceStatus.online:
        return _statusOnline;
      case _PresenceStatus.recent:
        return _statusRecent;
      case _PresenceStatus.offline:
        return _statusOffline;
    }
  }

  Widget _presenceAvatar({
    required String initial,
    required bool isAdmin,
    required _PresenceStatus status,
  }) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        CircleAvatar(
          radius: 22,
          backgroundColor:
              isAdmin ? _bleu.withValues(alpha: 0.12) : const Color(0xFFE8F8F0),
          child: isAdmin
              ? const Icon(Icons.admin_panel_settings_outlined,
                  color: _bleu, size: 20)
              : Text(
                  initial,
                  style: const TextStyle(
                    color: _vert,
                    fontWeight: FontWeight.bold,
                  ),
                ),
        ),
        Positioned(
          bottom: -1,
          right: -1,
          child: Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              color: _presenceColor(status),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSuiviTraficView(bool isDesktop) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: _sectionHeader(
                'Suivi du trafic',
                'Présence en direct des utilisateurs et administrateurs',
                Icons.insights_outlined,
              ),
            ),
            DropdownButton<int>(
              value: _traficHours,
              underline: const SizedBox.shrink(),
              items: const [
                DropdownMenuItem(value: 1, child: Text('1 heure')),
                DropdownMenuItem(value: 24, child: Text('24 heures')),
                DropdownMenuItem(value: 168, child: Text('7 jours')),
              ],
              onChanged: (v) {
                if (v == null) return;
                setState(() {
                  _traficHours = v;
                  _connectedUsersFuture =
                      SupabaseService.fetchRecentlyConnectedUsers(hours: v);
                });
              },
            ),
            IconButton(
              icon: const Icon(Icons.refresh, color: _bleu),
              onPressed: _refreshConnectedUsers,
              tooltip: 'Rafraîchir',
            ),
          ],
        ),
        const SizedBox(height: 16),
        // ── Recherche + filtre par rôle ──
        Row(
          children: [
            Expanded(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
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
                    const Icon(Icons.search_rounded,
                        color: _greyText, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        onChanged: (v) => setState(
                            () => _traficSearchQuery = v.toLowerCase()),
                        decoration: const InputDecoration(
                          hintText: 'Rechercher un nom...',
                          border: InputBorder.none,
                          isDense: true,
                          hintStyle:
                              TextStyle(fontSize: 13, color: _greyText),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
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
              child: DropdownButton<String>(
                value: _traficRoleFilter,
                underline: const SizedBox.shrink(),
                items: _traficRoleOptions
                    .map((r) => DropdownMenuItem(
                          value: r,
                          child: Text(
                            r == 'Tous' ? 'Tous' : _roleFilterLabel(r),
                          ),
                        ))
                    .toList(),
                onChanged: (v) {
                  if (v == null) return;
                  setState(() => _traficRoleFilter = v);
                },
              ),
            ),
          ],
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
            if (snapshot.hasError) {
              return _emptyState(
                icon: Icons.error_outline,
                title: 'Erreur de chargement',
                subtitle: '${snapshot.error}',
              );
            }

            var all = snapshot.data ?? [];

            // ── Filtre par rôle ──
            if (_traficRoleFilter != 'Tous') {
              all = all.where((u) => u['role'] == _traficRoleFilter).toList();
            }

            // ── Filtre par recherche de nom ──
            if (_traficSearchQuery.isNotEmpty) {
              all = all.where((u) {
                final nom = '${u['first_name'] ?? ''} ${u['last_name'] ?? ''}'
                    .toLowerCase();
                return nom.contains(_traficSearchQuery);
              }).toList();
            }

            if (all.isEmpty) {
              return _emptyState(
                icon: Icons.sensors_off_rounded,
                title: 'Aucun résultat',
                subtitle:
                    'Aucun utilisateur ne correspond aux filtres sélectionnés.',
              );
            }

            final online = <Map<String, dynamic>>[];
            final recent = <Map<String, dynamic>>[];
            final offline = <Map<String, dynamic>>[];
            for (final u in all) {
              final status = _presenceStatusOf(u['last_seen']?.toString());
              switch (status) {
                case _PresenceStatus.online:
                  online.add(u);
                  break;
                case _PresenceStatus.recent:
                  recent.add(u);
                  break;
                case _PresenceStatus.offline:
                  offline.add(u);
                  break;
              }
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [_vert, Color(0xFF1DC97A)],
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: _statusOnline.withValues(alpha: 0.25),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      const _PulsingDot(color: Colors.white),
                      const SizedBox(width: 12),
                      Text(
                        '${online.length} en ligne maintenant',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${all.length} au total',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.85),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                if (online.isNotEmpty)
                  _presenceGroup(
                    'En ligne',
                    online,
                    _statusOnline,
                    pulsing: true,
                  ),
                if (recent.isNotEmpty)
                  _presenceGroup('Récemment actifs', recent, _statusRecent),
                if (offline.isNotEmpty)
                  _presenceGroup('Hors ligne', offline, _statusOffline),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _presenceGroup(
    String title,
    List<Map<String, dynamic>> users,
    Color dotColor, {
    bool pulsing = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              pulsing
                  ? _PulsingDot(color: dotColor, size: 8)
                  : Container(
                      width: 8,
                      height: 8,
                      decoration:
                          BoxDecoration(color: dotColor, shape: BoxShape.circle),
                    ),
              const SizedBox(width: 8),
              Text(
                '$title (${users.length})',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: _darkText,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: users.length,
              separatorBuilder: (_, __) =>
                  Divider(height: 1, color: Colors.grey.shade100),
              itemBuilder: (context, index) {
                final u = users[index];
                final nom =
                    '${u['first_name'] ?? ''} ${u['last_name'] ?? ''}'.trim();
                final isAdmin = u['role'] == 'admin';
                final status = _presenceStatusOf(u['last_seen']?.toString());
                final subtitleText = isAdmin
                    ? _levelLabel((u['admin_level'] ?? '').toString())
                    : (u['role'] ?? '').toString();
                return ListTile(
                  leading: _presenceAvatar(
                    initial: nom.isNotEmpty ? nom[0].toUpperCase() : '?',
                    isAdmin: isAdmin,
                    status: status,
                  ),
                  title: Text(
                    nom.isEmpty ? 'Utilisateur' : nom,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(subtitleText),
                  trailing: Text(
                    _formatLastSeen(u['last_seen']?.toString()),
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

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
                onTap: () {},
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.notifications_outlined, color: _bleu),
                title: const Text('Notifications'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {},
              ),
            ],
          ),
        ),
      ],
    );
  }
}

enum _PresenceStatus { online, recent, offline }

class _PulsingDot extends StatefulWidget {
  final Color color;
  final double size;
  const _PulsingDot({required this.color, this.size = 10});

  @override
  State<_PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<_PulsingDot>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final scale = 0.85 + (_controller.value * 0.3);
        final opacity = 0.6 + (_controller.value * 0.4);
        return Opacity(
          opacity: opacity,
          child: Transform.scale(
            scale: scale,
            child: Container(
              width: widget.size,
              height: widget.size,
              decoration: BoxDecoration(
                color: widget.color,
                shape: BoxShape.circle,
              ),
            ),
          ),
        );
      },
    );
  }
}