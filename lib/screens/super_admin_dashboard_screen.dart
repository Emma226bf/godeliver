import 'package:flutter/material.dart';
import '../services/supabase_service.dart';
import 'page_connexion/welcome_screen.dart';
import 'admin_dashboard_screen.dart';

/// Dashboard Super Admin
/// Accès : Gestion des Admins, Suivi du trafic (users & admins connectés)
class SuperAdminDashboardScreen extends StatefulWidget {
  const SuperAdminDashboardScreen({super.key});

  @override
  State<SuperAdminDashboardScreen> createState() => _SuperAdminDashboardScreenState();
}

class _SuperAdminDashboardScreenState extends State<SuperAdminDashboardScreen> {
  // ─── Palette Super Admin — violet profond ───
  static const Color sidebarTop = Color(0xFF4A148C);
  static const Color sidebarBottom = Color(0xFF7B1FA2);
  static const Color sidebarInactiveText = Color(0xFFCE93D8);
  static const Color primaryText = Color(0xFF1A0533);
  static const Color accentViolet = Color(0xFF7B1FA2);

  int _selectedIndex = 0;
  Future<Map<String, dynamic>?>? _profileFuture;
  Future<List<Map<String, dynamic>>>? _adminUsersFuture;
  Future<List<Map<String, dynamic>>>? _traficFuture;
  int _traficHeures = 24;
  bool _isCreatingAdmin = false;

  // Création admin
  final _createEmailController = TextEditingController();
  final _createNomController = TextEditingController();
  final _createPrenomController = TextEditingController();
  final _createPasswordController = TextEditingController();
  String _createLevel = 'admin1';

  // Filtres gestion admins
  String _adminSearch = '';
  String _adminLevelFilter = 'Tous';

  final List<Map<String, dynamic>> _menuItems = [
    {'title': 'Vue d\'ensemble', 'icon': Icons.dashboard_customize_outlined},
    {'title': 'Gestion des Admins', 'icon': Icons.admin_panel_settings_outlined},
    {'title': 'Suivi du Trafic', 'icon': Icons.monitor_heart_outlined},
    {'title': 'Accès Complet', 'icon': Icons.grid_view_rounded},
    {'title': 'Déconnexion', 'icon': Icons.power_settings_new},
  ];

  @override
  void initState() {
    super.initState();
    _profileFuture = SupabaseService.getProfile();
    _loadData();
  }

  @override
  void dispose() {
    _createEmailController.dispose();
    _createNomController.dispose();
    _createPrenomController.dispose();
    _createPasswordController.dispose();
    super.dispose();
  }

  void _loadData() {
    _adminUsersFuture = SupabaseService.fetchAdminUsers();
    _traficFuture = SupabaseService.fetchRecentlyConnectedUsers(hours: _traficHeures);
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
            if (isDesktop) SizedBox(width: 260, child: _buildSidebar()),
            Expanded(
              child: ClipRRect(
                borderRadius: isDesktop ? const BorderRadius.only(topLeft: Radius.circular(30), bottomLeft: Radius.circular(30)) : BorderRadius.zero,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: _buildContent(isDesktop),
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
        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [sidebarTop, sidebarBottom]),
      ),
      child: Column(
        children: [
          const SizedBox(height: 36),
          // Logo Super Admin
          Container(
            width: 60, height: 60,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(colors: [Color(0xFFAB47BC), Color(0xFF4A148C)]),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.3), blurRadius: 12)],
            ),
            child: const Icon(Icons.verified_user_rounded, color: Colors.white, size: 28),
          ),
          const SizedBox(height: 12),
          FutureBuilder<Map<String, dynamic>?>(
            future: _profileFuture,
            builder: (context, snapshot) {
              final profile = snapshot.data;
              final nom = profile != null ? '${profile['first_name'] ?? ''} ${profile['last_name'] ?? ''}'.trim() : 'Super Admin';
              final email = SupabaseService.client.auth.currentUser?.email ?? '';
              return Column(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [Color(0xFFFFD700), Color(0xFFFFA000)]),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [BoxShadow(color: Colors.orange.withValues(alpha: 0.4), blurRadius: 8)],
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.star_rounded, color: Colors.white, size: 12),
                        SizedBox(width: 4),
                        Text('SUPER ADMIN', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(nom.isEmpty ? 'Super Administrateur' : nom, style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(email, style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 10)),
                ],
              );
            },
          ),
          const SizedBox(height: 24),
          const Divider(color: Colors.white24, height: 1, indent: 20, endIndent: 20),
          const SizedBox(height: 12),
          Expanded(
            child: ListView.builder(
              itemCount: _menuItems.length - 1, // Exclure Déconnexion
              itemBuilder: (context, index) {
                final item = _menuItems[index];
                final isActive = _selectedIndex == index;
                return GestureDetector(
                  onTap: () {
                    if (index == 3) {
                      // Accès complet → ouvre le dashboard admin complet
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminDashboardScreen()));
                    } else {
                      setState(() => _selectedIndex = index);
                    }
                  },
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: isActive ? Colors.white.withValues(alpha: 0.18) : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                      border: isActive ? Border.all(color: Colors.white.withValues(alpha: 0.2)) : null,
                    ),
                    child: Row(
                      children: [
                        Icon(item['icon'], color: isActive ? Colors.white : sidebarInactiveText, size: 20),
                        const SizedBox(width: 14),
                        Text(item['title'], style: TextStyle(color: isActive ? Colors.white : sidebarInactiveText, fontWeight: isActive ? FontWeight.bold : FontWeight.w500, fontSize: 13)),
                        if (index == 3) ...[
                          const Spacer(),
                          Icon(Icons.open_in_new, color: sidebarInactiveText, size: 14),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const Divider(color: Colors.white24, height: 1, indent: 20, endIndent: 20),
          InkWell(
            onTap: () async {
              await SupabaseService.signOut();
              if (mounted) Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const WelcomeScreen()), (r) => false);
            },
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Icon(Icons.power_settings_new, color: sidebarInactiveText, size: 20),
                  const SizedBox(width: 14),
                  Text('Déconnexion', style: TextStyle(color: sidebarInactiveText, fontSize: 13, fontWeight: FontWeight.w500)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(bool isDesktop) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildTopBar(isDesktop),
        const SizedBox(height: 24),
        if (_selectedIndex == 0) _buildOverview(isDesktop)
        else if (_selectedIndex == 1) _buildGestionAdmins(isDesktop)
        else if (_selectedIndex == 2) _buildSuiviTrafic(isDesktop)
        else _buildOverview(isDesktop),
      ],
    );
  }

  Widget _buildTopBar(bool isDesktop) {
    return Row(
      children: [
        if (!isDesktop) ...[
          IconButton(icon: const Icon(Icons.menu, color: primaryText), onPressed: () => Scaffold.of(context).openDrawer()),
          const SizedBox(width: 8),
        ],
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FutureBuilder<Map<String, dynamic>?>(
              future: _profileFuture,
              builder: (context, snapshot) => Text('Bienvenue ${snapshot.data?['first_name'] ?? 'Super Admin'} !', style: const TextStyle(color: primaryText, fontSize: 22, fontWeight: FontWeight.bold)),
            ),
            const Text('Contrôle total de la plateforme', style: TextStyle(color: Colors.grey, fontSize: 12)),
          ],
        ),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFFFFD700), Color(0xFFFFA000)]),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [BoxShadow(color: Colors.orange.withValues(alpha: 0.3), blurRadius: 8)],
          ),
          child: const Row(children: [
            Icon(Icons.verified_user_rounded, color: Colors.white, size: 14),
            SizedBox(width: 6),
            Text('SUPER ADMIN', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 0.5)),
          ]),
        ),
      ],
    );
  }

  // ═══════════════════════════════════════
  // VUE D'ENSEMBLE
  // ═══════════════════════════════════════

  Widget _buildOverview(bool isDesktop) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(children: [
          Icon(Icons.dashboard_customize_rounded, color: accentViolet, size: 26),
          SizedBox(width: 10),
          Text('Vue d\'ensemble', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: primaryText)),
        ]),
        const SizedBox(height: 20),
        FutureBuilder<List<List<Map<String, dynamic>>>>(
          future: Future.wait([
            _adminUsersFuture ?? Future.value([]),
            _traficFuture ?? Future.value([]),
          ]),
          builder: (context, snapshot) {
            final admins = snapshot.data?[0] ?? [];
            final trafic = snapshot.data?[1] ?? [];
            final superAdmins = admins.where((a) => a['admin_level'] == 'super_admin').length;
            final actifAujourdHui = trafic.length;
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _superStatCard('Total Admins', '${admins.length}', Icons.admin_panel_settings_rounded, const LinearGradient(colors: [Color(0xFF4A148C), Color(0xFFAB47BC)])),
                  const SizedBox(width: 14),
                  _superStatCard('Super Admins', '$superAdmins', Icons.verified_user_rounded, const LinearGradient(colors: [Color(0xFFFFD700), Color(0xFFFFA000)])),
                  const SizedBox(width: 14),
                  _superStatCard('Actifs (${_traficHeures}h)', '$actifAujourdHui', Icons.online_prediction_rounded, const LinearGradient(colors: [Color(0xFF1B5E20), Color(0xFF4CAF50)])),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 28),
        // Accès rapide
        isDesktop
            ? Row(
                children: [
                  Expanded(child: _quickAccessCard('Gestion des Admins', 'Gérer les comptes admin et leurs niveaux', Icons.admin_panel_settings_rounded, const Color(0xFF4A148C), () => setState(() => _selectedIndex = 1))),
                  const SizedBox(width: 16),
                  Expanded(child: _quickAccessCard('Suivi du Trafic', 'Voir les users et admins connectés', Icons.monitor_heart_rounded, const Color(0xFF1B5E20), () => setState(() => _selectedIndex = 2))),
                  const SizedBox(width: 16),
                  Expanded(child: _quickAccessCard('Accès Complet', 'Accéder à tous les modules admin', Icons.grid_view_rounded, const Color(0xFF1565C0), () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminDashboardScreen())))),
                ],
              )
            : Column(
                children: [
                  _quickAccessCard('Gestion des Admins', 'Gérer les comptes admin et leurs niveaux', Icons.admin_panel_settings_rounded, const Color(0xFF4A148C), () => setState(() => _selectedIndex = 1)),
                  const SizedBox(height: 12),
                  _quickAccessCard('Suivi du Trafic', 'Voir les users et admins connectés', Icons.monitor_heart_rounded, const Color(0xFF1B5E20), () => setState(() => _selectedIndex = 2)),
                  const SizedBox(height: 12),
                  _quickAccessCard('Accès Complet', 'Accéder à tous les modules admin', Icons.grid_view_rounded, const Color(0xFF1565C0), () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminDashboardScreen()))),
                ],
              ),
      ],
    );
  }

  Widget _superStatCard(String label, String value, IconData icon, LinearGradient gradient) {
    return Container(
      width: 165, padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(gradient: gradient, borderRadius: BorderRadius.circular(18), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.15), blurRadius: 12, offset: const Offset(0, 4))]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: Colors.white, size: 22)),
        const SizedBox(height: 14),
        Text(value, style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text(label, style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 12)),
      ]),
    );
  }

  Widget _quickAccessCard(String title, String subtitle, IconData icon, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.2)),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 10, offset: const Offset(0, 4))],
        ),
        child: Row(
          children: [
            Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(14)), child: Icon(icon, color: color, size: 26)),
            const SizedBox(width: 16),
            Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: primaryText)),
                const SizedBox(height: 4),
                Text(subtitle, style: const TextStyle(color: Colors.grey, fontSize: 12)),
              ],
            )),
            Icon(Icons.arrow_forward_ios_rounded, color: color, size: 16),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════
  // GESTION DES ADMINS
  // ═══════════════════════════════════════

  Widget _buildGestionAdmins(bool isDesktop) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(children: [
          Icon(Icons.admin_panel_settings_rounded, color: accentViolet, size: 26),
          SizedBox(width: 10),
          Text('Gestion des Admins', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: primaryText)),
        ]),
        const SizedBox(height: 20),

        // ─── Formulaire : Créer / Promouvoir admin ───
        _buildCreateAdminPanel(),
        const SizedBox(height: 24),

        // ─── Filtres ───
        Row(
          children: [
            Expanded(
              child: TextField(
                onChanged: (v) => setState(() => _adminSearch = v),
                decoration: InputDecoration(hintText: 'Rechercher un admin...', prefixIcon: const Icon(Icons.search), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), filled: true, fillColor: Colors.white),
              ),
            ),
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade300)),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _adminLevelFilter,
                  items: ['Tous', 'admin1', 'admin2', 'admin3', 'super_admin']
                      .map((l) => DropdownMenuItem(value: l, child: Text(l, style: const TextStyle(fontSize: 13))))
                      .toList(),
                  onChanged: (v) => setState(() => _adminLevelFilter = v ?? 'Tous'),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // ─── Liste des admins ───
        FutureBuilder<List<Map<String, dynamic>>>(
          future: _adminUsersFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator()));
            var admins = snapshot.data ?? [];
            if (_adminSearch.isNotEmpty) admins = admins.where((a) => '${a['first_name']} ${a['last_name']} ${a['email']}'.toLowerCase().contains(_adminSearch.toLowerCase())).toList();
            if (_adminLevelFilter != 'Tous') admins = admins.where((a) => a['admin_level'] == _adminLevelFilter).toList();
            if (admins.isEmpty) {
              return Container(
                padding: const EdgeInsets.all(40),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 8)]),
                child: const Column(children: [
                  Icon(Icons.admin_panel_settings_outlined, size: 48, color: Colors.grey),
                  SizedBox(height: 12),
                  Text('Aucun admin trouvé', style: TextStyle(color: Colors.grey, fontSize: 15)),
                  SizedBox(height: 8),
                  Text('Utilisez le formulaire ci-dessus pour ajouter des administrateurs.', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey, fontSize: 12)),
                ]),
              );
            }
            return ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: admins.length,
              itemBuilder: (context, i) => _buildAdminCard(admins[i]),
            );
          },
        ),
      ],
    );
  }

  Widget _buildCreateAdminPanel() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFF3E5F5), Color(0xFFEDE7F6)]),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: accentViolet.withValues(alpha: 0.25)),
        boxShadow: [BoxShadow(color: accentViolet.withValues(alpha: 0.1), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(children: [
            Icon(Icons.person_add_rounded, color: accentViolet, size: 20),
            SizedBox(width: 8),
            Text('Créer un nouvel Administrateur', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: primaryText)),
          ]),
          const SizedBox(height: 4),
          const Text('Crée un compte totalement isolé, sans profil public.', style: TextStyle(color: Colors.grey, fontSize: 12)),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _createNomController,
                  decoration: InputDecoration(
                    hintText: 'Nom',
                    prefixIcon: const Icon(Icons.person_outline, size: 18),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    filled: true, fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _createPrenomController,
                  decoration: InputDecoration(
                    hintText: 'Prénom',
                    prefixIcon: const Icon(Icons.person_outline, size: 18),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    filled: true, fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: TextField(
                  controller: _createEmailController,
                  decoration: InputDecoration(
                    hintText: 'Email',
                    prefixIcon: const Icon(Icons.email_outlined, size: 18),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    filled: true, fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 3,
                child: TextField(
                  controller: _createPasswordController,
                  obscureText: true,
                  decoration: InputDecoration(
                    hintText: 'Mot de passe',
                    prefixIcon: const Icon(Icons.lock_outline, size: 18),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    filled: true, fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.grey.shade300)),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _createLevel,
                      isExpanded: true,
                      items: [
                        DropdownMenuItem(value: 'admin1', child: _levelBadgeSmall('Admin 1', const Color(0xFF1565C0))),
                        DropdownMenuItem(value: 'admin2', child: _levelBadgeSmall('Admin 2', const Color(0xFF00695C))),
                        DropdownMenuItem(value: 'admin3', child: _levelBadgeSmall('Admin 3', const Color(0xFFE65100))),
                        DropdownMenuItem(value: 'super_admin', child: _levelBadgeSmall('Super', const Color(0xFF4A148C))),
                      ],
                      onChanged: (v) => setState(() => _createLevel = v ?? 'admin1'),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _isCreatingAdmin ? null : _createAdminUser,
              icon: _isCreatingAdmin ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.check_circle_outline),
              label: Text(_isCreatingAdmin ? 'Création en cours...' : 'Créer l\'administrateur'),
              style: ElevatedButton.styleFrom(
                backgroundColor: accentViolet,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _createAdminUser() async {
    final email = _createEmailController.text.trim();
    final password = _createPasswordController.text.trim();
    final nom = _createNomController.text.trim();
    final prenom = _createPrenomController.text.trim();

    if (email.isEmpty || password.isEmpty || nom.isEmpty || prenom.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Veuillez remplir tous les champs'), backgroundColor: Colors.orange));
      return;
    }
    if (password.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Le mot de passe doit faire au moins 6 caractères'), backgroundColor: Colors.orange));
      return;
    }
    
    setState(() => _isCreatingAdmin = true);
    try {
      await SupabaseService.createAdminUser(email, password, prenom, nom, _createLevel);
      
      setState(() {
        _adminUsersFuture = SupabaseService.fetchAdminUsers();
        _createEmailController.clear();
        _createPasswordController.clear();
        _createNomController.clear();
        _createPrenomController.clear();
      });
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Administrateur $prenom $nom créé ✓'), backgroundColor: Colors.green));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur: $e'), backgroundColor: Colors.red));
    } finally {
      setState(() => _isCreatingAdmin = false);
    }
  }

  Widget _buildAdminCard(Map<String, dynamic> admin) {
    final level = admin['admin_level'] as String? ?? 'admin1';
    final levelConfig = _getLevelConfig(level);
    final isActive = admin['is_active'] == true;
    final lastSeen = admin['last_seen'] != null ? DateTime.tryParse(admin['last_seen']) : null;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 8, offset: const Offset(0, 2))],
        border: Border.all(color: (levelConfig['color'] as Color).withValues(alpha: 0.15)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: (levelConfig['color'] as Color).withValues(alpha: 0.12),
            backgroundImage: admin['avatar_url'] != null ? NetworkImage(admin['avatar_url']) : null,
            child: admin['avatar_url'] == null
                ? Text('${admin['first_name']?[0] ?? '?'}', style: TextStyle(color: levelConfig['color'] as Color, fontWeight: FontWeight.bold, fontSize: 18))
                : null,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text('${admin['first_name'] ?? ''} ${admin['last_name'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    const SizedBox(width: 8),
                    _levelBadge(levelConfig['label'] as String, levelConfig['color'] as Color),
                  ],
                ),
                const SizedBox(height: 2),
                Text(admin['email'] ?? '', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                if (lastSeen != null) ...[
                  const SizedBox(height: 2),
                  Text('Vu: ${_timeAgo(lastSeen)}', style: const TextStyle(color: Colors.grey, fontSize: 11)),
                ],
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8, height: 8,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: isActive ? Colors.green : Colors.grey),
                  ),
                  const SizedBox(width: 4),
                  Text(isActive ? 'Actif' : 'Inactif', style: TextStyle(color: isActive ? Colors.green : Colors.grey, fontSize: 11)),
                ],
              ),
              const SizedBox(height: 8),
              // Bouton changer niveau
              PopupMenuButton<String>(
                tooltip: 'Changer le niveau',
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(color: const Color(0xFFF3E5F5), borderRadius: BorderRadius.circular(8)),
                  child: const Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.edit_outlined, size: 14, color: accentViolet),
                    SizedBox(width: 4),
                    Text('Modifier', style: TextStyle(color: accentViolet, fontSize: 11, fontWeight: FontWeight.bold)),
                  ]),
                ),
                itemBuilder: (context) => [
                  _levelMenuItem('Admin 1', 'admin1', const Color(0xFF1565C0)),
                  _levelMenuItem('Admin 2', 'admin2', const Color(0xFF00695C)),
                  _levelMenuItem('Admin 3', 'admin3', const Color(0xFFE65100)),
                  _levelMenuItem('Super Admin', 'super_admin', const Color(0xFF4A148C)),
                  PopupMenuItem<String>(
                    value: 'revoke',
                    child: const Row(children: [
                      Icon(Icons.person_off_outlined, color: Colors.red, size: 18),
                      SizedBox(width: 8),
                      Text('Révoquer admin', style: TextStyle(color: Colors.red)),
                    ]),
                  ),
                ],
                onSelected: (value) async {
                  try {
                    if (value == 'revoke') {
                      await SupabaseService.updateAdminLevel(admin['id'], null);
                      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Accès admin révoqué'), backgroundColor: Colors.orange));
                    } else {
                      await SupabaseService.updateAdminLevel(admin['id'], value);
                      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Niveau mis à jour → $value'), backgroundColor: Colors.green));
                    }
                    setState(() => _adminUsersFuture = SupabaseService.fetchAdminUsers());
                  } catch (e) {
                    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur: $e'), backgroundColor: Colors.red));
                  }
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  PopupMenuItem<String> _levelMenuItem(String label, String value, Color color) {
    return PopupMenuItem<String>(
      value: value,
      child: Row(children: [
        Container(width: 12, height: 12, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
        const SizedBox(width: 8),
        Text(label),
      ]),
    );
  }

  // ═══════════════════════════════════════
  // SUIVI DU TRAFIC
  // ═══════════════════════════════════════

  Widget _buildSuiviTrafic(bool isDesktop) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.monitor_heart_rounded, color: Color(0xFF1B5E20), size: 26),
            const SizedBox(width: 10),
            const Text('Suivi du Trafic', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: primaryText)),
            const Spacer(),
            IconButton(
              icon: const Icon(Icons.refresh_rounded, color: accentViolet),
              tooltip: 'Actualiser',
              onPressed: () => setState(() => _traficFuture = SupabaseService.fetchRecentlyConnectedUsers(hours: _traficHeures)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        // Filtre fenêtre temporelle
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              const Text('Fenêtre :', style: TextStyle(color: Colors.grey, fontSize: 12)),
              const SizedBox(width: 8),
              ...[1, 6, 24, 48, 168].map((h) {
                final isSelected = _traficHeures == h;
                final label = h == 1 ? '1h' : h == 6 ? '6h' : h == 24 ? '24h' : h == 48 ? '2j' : '7j';
                return GestureDetector(
                  onTap: () => setState(() {
                    _traficHeures = h;
                    _traficFuture = SupabaseService.fetchRecentlyConnectedUsers(hours: h);
                  }),
                  child: Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: isSelected ? accentViolet : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: isSelected ? accentViolet : Colors.grey.shade300),
                    ),
                    child: Text(label, style: TextStyle(color: isSelected ? Colors.white : Colors.grey.shade700, fontWeight: FontWeight.w600, fontSize: 13)),
                  ),
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: 20),
        FutureBuilder<List<Map<String, dynamic>>>(
          future: _traficFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator()));
            }
            final users = snapshot.data ?? [];
            final adminUsers = users.where((u) => u['role'] == 'admin').toList();
            final normalUsers = users.where((u) => u['role'] != 'admin').toList();

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Résumé
                Row(
                  children: [
                    _traficSummaryCard('Total connectés', '${users.length}', Icons.people_alt_rounded, const Color(0xFF4A148C)),
                    const SizedBox(width: 12),
                    _traficSummaryCard('Admins actifs', '${adminUsers.length}', Icons.admin_panel_settings_rounded, const Color(0xFF1B5E20)),
                    const SizedBox(width: 12),
                    _traficSummaryCard('Utilisateurs', '${normalUsers.length}', Icons.person_rounded, const Color(0xFF1565C0)),
                  ],
                ),
                const SizedBox(height: 24),
                if (adminUsers.isNotEmpty) ...[
                  _traficSectionHeader('Admins connectés', Icons.shield_rounded, const Color(0xFF4A148C)),
                  const SizedBox(height: 10),
                  ...adminUsers.map((u) => _traficUserCard(u, isAdmin: true)),
                  const SizedBox(height: 20),
                ],
                if (normalUsers.isNotEmpty) ...[
                  _traficSectionHeader('Utilisateurs actifs', Icons.people_rounded, const Color(0xFF1565C0)),
                  const SizedBox(height: 10),
                  ...normalUsers.map((u) => _traficUserCard(u, isAdmin: false)),
                ],
                if (users.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(40),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 8)]),
                    child: const Column(children: [
                      Icon(Icons.signal_wifi_off_rounded, size: 48, color: Colors.grey),
                      SizedBox(height: 12),
                      Text('Aucune connexion détectée sur cette période', style: TextStyle(color: Colors.grey)),
                      SizedBox(height: 8),
                      Text('Les connexions apparaissent ici après la prochaine connexion d\'un utilisateur.', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey, fontSize: 12)),
                    ]),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _traficSummaryCard(String label, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Column(children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 8),
          Text(value, style: TextStyle(color: color, fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(label, textAlign: TextAlign.center, style: const TextStyle(color: Colors.grey, fontSize: 11)),
        ]),
      ),
    );
  }

  Widget _traficSectionHeader(String title, IconData icon, Color color) {
    return Row(children: [
      Container(padding: const EdgeInsets.all(6), decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)), child: Icon(icon, color: color, size: 16)),
      const SizedBox(width: 10),
      Text(title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: color)),
    ]);
  }

  Widget _traficUserCard(Map<String, dynamic> user, {required bool isAdmin}) {
    final lastSeen = user['last_seen'] != null ? DateTime.tryParse(user['last_seen']) : null;
    final level = user['admin_level'] as String?;
    final levelConfig = level != null ? _getLevelConfig(level) : null;
    final roleColors = {'livreur': const Color(0xFF1565C0), 'client_vendeur': const Color(0xFFE65100), 'acheteur': Colors.green, 'admin': const Color(0xFF4A148C)};
    final roleColor = roleColors[user['role']] ?? Colors.grey;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 6)],
        border: isAdmin ? Border.all(color: accentViolet.withValues(alpha: 0.2)) : Border.all(color: Colors.grey.shade100),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: roleColor.withValues(alpha: 0.1),
            backgroundImage: user['avatar_url'] != null ? NetworkImage(user['avatar_url']) : null,
            child: user['avatar_url'] == null ? Text('${user['first_name']?[0] ?? '?'}', style: TextStyle(color: roleColor, fontWeight: FontWeight.bold)) : null,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Text('${user['first_name'] ?? ''} ${user['last_name'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                  if (levelConfig != null) ...[
                    const SizedBox(width: 6),
                    _levelBadge(levelConfig['label'] as String, levelConfig['color'] as Color),
                  ],
                ]),
                Text(user['email'] ?? '', style: const TextStyle(color: Colors.grey, fontSize: 11)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: roleColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20)),
                child: Text(user['role'] ?? '', style: TextStyle(color: roleColor, fontSize: 10, fontWeight: FontWeight.bold)),
              ),
              if (lastSeen != null) ...[
                const SizedBox(height: 4),
                Text(_timeAgo(lastSeen), style: const TextStyle(color: Colors.grey, fontSize: 10)),
              ],
            ],
          ),
        ],
      ),
    );
  }

  // ─── Helpers ───

  Map<String, dynamic> _getLevelConfig(String level) {
    switch (level) {
      case 'admin1': return {'label': 'Admin 1', 'color': const Color(0xFF1565C0)};
      case 'admin2': return {'label': 'Admin 2', 'color': const Color(0xFF00695C)};
      case 'admin3': return {'label': 'Admin 3', 'color': const Color(0xFFE65100)};
      case 'super_admin': return {'label': 'Super', 'color': const Color(0xFF4A148C)};
      default: return {'label': level, 'color': Colors.grey};
    }
  }

  Widget _levelBadge(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20), border: Border.all(color: color.withValues(alpha: 0.3))),
      child: Text(label, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold)),
    );
  }

  Widget _levelBadgeSmall(String label, Color color) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
      const SizedBox(width: 6),
      Text(label, style: const TextStyle(fontSize: 12)),
    ]);
  }

  String _timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'À l\'instant';
    if (diff.inMinutes < 60) return 'il y a ${diff.inMinutes}min';
    if (diff.inHours < 24) return 'il y a ${diff.inHours}h';
    if (diff.inDays < 7) return 'il y a ${diff.inDays}j';
    return '${dt.day}/${dt.month}/${dt.year}';
  }
}
