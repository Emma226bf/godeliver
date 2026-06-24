import 'package:flutter/material.dart';
import '../services/supabase_service.dart';
import 'page_connexion/welcome_screen.dart';

/// Dashboard Admin Niveau 2
/// Accès : Tableau de bord, Utilisateurs, Documents, Transactions
/// Support, Paramètres, Déconnexion
class Admin2DashboardScreen extends StatefulWidget {
  const Admin2DashboardScreen({super.key});

  @override
  State<Admin2DashboardScreen> createState() => _Admin2DashboardScreenState();
}

class _Admin2DashboardScreenState extends State<Admin2DashboardScreen> {
  static const Color sidebarTop = Color(0xFF00695C);
  static const Color sidebarBottom = Color(0xFF00897B);
  static const Color sidebarInactiveText = Color(0xFFB2DFDB);
  static const Color primaryText = Color(0xFF004D40);

  int _selectedIndex = 0;
  Future<Map<String, dynamic>?>? _profileFuture;
  Future<List<Map<String, dynamic>>>? _usersFuture;
  Future<List<Map<String, dynamic>>>? _documentsFuture;
  Future<List<Map<String, dynamic>>>? _transactionsFuture;

  String _usersSearch = '';
  String _usersRoleFilter = 'Tous';
  String _transactionsSearch = '';
  String _documentsSearch = '';

  final List<Map<String, dynamic>> _menuItems = [
    {'title': 'Tableau de bord', 'icon': Icons.dashboard_customize_outlined},
    {'title': 'Utilisateurs', 'icon': Icons.person_outline},
    {'title': 'Documents', 'icon': Icons.folder_shared_outlined},
    {'title': 'Transactions', 'icon': Icons.payment_outlined},
    {'title': 'Support', 'icon': Icons.build_outlined},
    {'title': 'Paramètres', 'icon': Icons.settings_outlined},
  ];

  @override
  void initState() {
    super.initState();
    _profileFuture = SupabaseService.getProfile();
    _usersFuture = SupabaseService.fetchUsersWithRoles();
    _documentsFuture = SupabaseService.fetchUsersWithDocuments();
    _transactionsFuture = SupabaseService.fetchTransactions();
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
              child: ClipRRect(
                borderRadius: isDesktop
                    ? const BorderRadius.only(topLeft: Radius.circular(30), bottomLeft: Radius.circular(30))
                    : BorderRadius.zero,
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
          const SizedBox(height: 40),
          FutureBuilder<Map<String, dynamic>?>(
            future: _profileFuture,
            builder: (context, snapshot) {
              final profile = snapshot.data;
              final nom = profile != null ? '${profile['first_name'] ?? ''} ${profile['last_name'] ?? ''}'.trim() : 'Admin 2';
              final email = SupabaseService.client.auth.currentUser?.email ?? '';
              final avatarUrl = profile?['avatar_url'];
              return Column(
                children: [
                  CircleAvatar(
                    radius: 35,
                    backgroundImage: avatarUrl != null ? NetworkImage(avatarUrl) : const NetworkImage('https://i.pravatar.cc/150?img=13'),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text('Admin Niveau 2', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(height: 8),
                  Text(nom.isEmpty ? 'Administrateur' : nom, style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(email, style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 11)),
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
                      color: isActive ? Colors.white.withValues(alpha: 0.2) : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(item['icon'], color: isActive ? Colors.white : sidebarInactiveText, size: 20),
                        const SizedBox(width: 16),
                        Text(item['title'], style: TextStyle(color: isActive ? Colors.white : sidebarInactiveText, fontWeight: isActive ? FontWeight.bold : FontWeight.w500, fontSize: 14)),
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
              if (mounted) Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const WelcomeScreen()), (r) => false);
            },
            child: Padding(
              padding: const EdgeInsets.all(24),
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

  Widget _buildContent(bool isDesktop) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildTopBar(isDesktop),
        const SizedBox(height: 24),
        if (_selectedIndex == 0) _buildDashboard()
        else if (_selectedIndex == 1) _buildUtilisateurs()
        else if (_selectedIndex == 2) _buildDocuments()
        else if (_selectedIndex == 3) _buildTransactions()
        else _buildSimpleCard(_menuItems[_selectedIndex]['title'], _menuItems[_selectedIndex]['icon']),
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
              builder: (context, snapshot) => Text('Bienvenue ${snapshot.data?['first_name'] ?? 'Admin'} !', style: const TextStyle(color: primaryText, fontSize: 22, fontWeight: FontWeight.bold)),
            ),
            const Text('Gestion utilisateurs & transactions', style: TextStyle(color: Colors.grey, fontSize: 12)),
          ],
        ),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF00695C), Color(0xFF00897B)]),
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Row(
            children: [
              Icon(Icons.shield_outlined, color: Colors.white, size: 14),
              SizedBox(width: 6),
              Text('Admin 2', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDashboard() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(Icons.dashboard_customize_rounded, color: Color(0xFF00695C), size: 24),
            SizedBox(width: 10),
            Text('Tableau de bord', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: primaryText)),
          ],
        ),
        const SizedBox(height: 20),
        FutureBuilder<List<List<Map<String, dynamic>>>>(
          future: Future.wait([_usersFuture ?? Future.value([]), _transactionsFuture ?? Future.value([])]),
          builder: (context, snapshot) {
            final users = snapshot.data?[0] ?? [];
            final transactions = snapshot.data?[1] ?? [];
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _statCard('Utilisateurs', '${users.length}', Icons.people_alt_rounded, const LinearGradient(colors: [Color(0xFF00695C), Color(0xFF26A69A)])),
                  const SizedBox(width: 14),
                  _statCard('Transactions', '${transactions.length}', Icons.payment_rounded, const LinearGradient(colors: [Color(0xFF1565C0), Color(0xFF42A5F5)])),
                  const SizedBox(width: 14),
                  _statCard('Livreurs', '${users.where((u) => u['role'] == 'livreur').length}', Icons.delivery_dining_rounded, const LinearGradient(colors: [Color(0xFF6A1B9A), Color(0xFFAB74FF)])),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: const Color(0xFFE0F2F1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFF00695C).withValues(alpha: 0.2)),
          ),
          child: const Row(
            children: [
              Icon(Icons.info_outline, color: Color(0xFF00695C)),
              SizedBox(width: 12),
              Expanded(child: Text('Vous avez accès à la gestion des Utilisateurs, Documents et Transactions. Utilisez le menu latéral pour naviguer.', style: TextStyle(color: Color(0xFF00695C), fontSize: 13))),
            ],
          ),
        ),
      ],
    );
  }

  Widget _statCard(String label, String value, IconData icon, LinearGradient gradient) {
    return Container(
      width: 150, padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(gradient: gradient, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.12), blurRadius: 10, offset: const Offset(0, 4))]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.25), borderRadius: BorderRadius.circular(10)), child: Icon(icon, color: Colors.white, size: 20)),
        const SizedBox(height: 12),
        Text(value, style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text(label, style: TextStyle(color: Colors.white.withValues(alpha: 0.88), fontSize: 12)),
      ]),
    );
  }

  Widget _buildUtilisateurs() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(children: [
          Icon(Icons.people_alt_rounded, color: Color(0xFF00695C), size: 24),
          SizedBox(width: 10),
          Text('Utilisateurs', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: primaryText)),
        ]),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: TextField(
                onChanged: (v) => setState(() => _usersSearch = v),
                decoration: InputDecoration(hintText: 'Rechercher...', prefixIcon: const Icon(Icons.search), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), filled: true, fillColor: Colors.white),
              ),
            ),
            const SizedBox(width: 10),
            DropdownButton<String>(
              value: _usersRoleFilter,
              items: ['Tous', 'livreur', 'acheteur', 'client_vendeur']
                  .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                  .toList(),
              onChanged: (v) => setState(() => _usersRoleFilter = v ?? 'Tous'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        FutureBuilder<List<Map<String, dynamic>>>(
          future: _usersFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
            var users = snapshot.data ?? [];
            if (_usersSearch.isNotEmpty) users = users.where((u) => '${u['first_name']} ${u['last_name']} ${u['email']}'.toLowerCase().contains(_usersSearch.toLowerCase())).toList();
            if (_usersRoleFilter != 'Tous') users = users.where((u) => u['role'] == _usersRoleFilter).toList();
            if (users.isEmpty) return const Center(child: Padding(padding: EdgeInsets.all(40), child: Text('Aucun utilisateur trouvé', style: TextStyle(color: Colors.grey))));
            return ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: users.length,
              itemBuilder: (context, i) {
                final u = users[i];
                final roleColors = {'livreur': Colors.blue, 'client_vendeur': Colors.orange, 'acheteur': Colors.green, 'admin': Colors.purple};
                final roleColor = roleColors[u['role']] ?? Colors.grey;
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 6)]),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 22,
                        backgroundColor: roleColor.withValues(alpha: 0.15),
                        backgroundImage: u['avatar_url'] != null ? NetworkImage(u['avatar_url']) : null,
                        child: u['avatar_url'] == null ? Text('${u['first_name']?[0] ?? '?'}', style: TextStyle(color: roleColor, fontWeight: FontWeight.bold)) : null,
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${u['first_name'] ?? ''} ${u['last_name'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.bold)),
                          Text(u['email'] ?? '', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                        ],
                      )),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(color: roleColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20)),
                        child: Text(u['role'] ?? 'N/A', style: TextStyle(color: roleColor, fontSize: 11, fontWeight: FontWeight.bold)),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        width: 10, height: 10,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: u['is_active'] == true ? Colors.green : Colors.grey,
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

  Widget _buildDocuments() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(children: [
          Icon(Icons.folder_shared_rounded, color: Color(0xFF00695C), size: 24),
          SizedBox(width: 10),
          Text('Documents', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: primaryText)),
        ]),
        const SizedBox(height: 16),
        TextField(
          onChanged: (v) => setState(() => _documentsSearch = v),
          decoration: InputDecoration(hintText: 'Rechercher un utilisateur...', prefixIcon: const Icon(Icons.search), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), filled: true, fillColor: Colors.white),
        ),
        const SizedBox(height: 16),
        FutureBuilder<List<Map<String, dynamic>>>(
          future: _documentsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
            var users = snapshot.data ?? [];
            if (_documentsSearch.isNotEmpty) users = users.where((u) => '${u['first_name']} ${u['last_name']}'.toLowerCase().contains(_documentsSearch.toLowerCase())).toList();
            if (users.isEmpty) return const Center(child: Padding(padding: EdgeInsets.all(40), child: Text('Aucun document', style: TextStyle(color: Colors.grey))));
            return ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: users.length,
              itemBuilder: (context, i) {
                final u = users[i];
                final hasCNIB = u['document_url'] != null;
                final hasPermis = u['permis_url'] != null;
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 6)]),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${u['first_name'] ?? ''} ${u['last_name'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      Text(u['email'] ?? '', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          _docBadge('CNIB', hasCNIB),
                          const SizedBox(width: 8),
                          _docBadge('Permis', hasPermis),
                        ],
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

  Widget _docBadge(String label, bool hasDoc) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: hasDoc ? Colors.green.shade50 : Colors.red.shade50,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: hasDoc ? Colors.green.shade300 : Colors.red.shade300),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(hasDoc ? Icons.check_circle_outline : Icons.cancel_outlined, size: 14, color: hasDoc ? Colors.green : Colors.red),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(color: hasDoc ? Colors.green.shade700 : Colors.red.shade700, fontSize: 11, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildTransactions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(children: [
          Icon(Icons.payment_rounded, color: Color(0xFF00695C), size: 24),
          SizedBox(width: 10),
          Text('Transactions', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: primaryText)),
        ]),
        const SizedBox(height: 16),
        TextField(
          onChanged: (v) => setState(() => _transactionsSearch = v),
          decoration: InputDecoration(hintText: 'Rechercher une transaction...', prefixIcon: const Icon(Icons.search), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), filled: true, fillColor: Colors.white),
        ),
        const SizedBox(height: 16),
        FutureBuilder<List<Map<String, dynamic>>>(
          future: _transactionsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
            var transactions = snapshot.data ?? [];
            if (_transactionsSearch.isNotEmpty) {
              transactions = transactions.where((t) {
                final profile = t['profiles'];
                final nom = '${profile?['first_name'] ?? ''} ${profile?['last_name'] ?? ''}'.toLowerCase();
                return nom.contains(_transactionsSearch.toLowerCase());
              }).toList();
            }
            if (transactions.isEmpty) return const Center(child: Padding(padding: EdgeInsets.all(40), child: Text('Aucune transaction', style: TextStyle(color: Colors.grey))));
            return ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: transactions.length,
              itemBuilder: (context, i) {
                final t = transactions[i];
                final profile = t['profiles'];
                final status = t['status'] ?? 'Pending';
                final statusColor = {'completed': Colors.green, 'pending': Colors.orange, 'failed': Colors.red}[status.toLowerCase()] ?? Colors.grey;
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 6)]),
                  child: Row(
                    children: [
                      Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: const Color(0xFFE0F2F1), borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.swap_horiz, color: Color(0xFF00695C), size: 20)),
                      const SizedBox(width: 12),
                      Expanded(child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(profile != null ? '${profile['first_name'] ?? ''} ${profile['last_name'] ?? ''}' : 'Inconnu', style: const TextStyle(fontWeight: FontWeight.bold)),
                          Text('${t['type'] ?? t['transaction_type'] ?? 'Dépôt'} • ${t['amount'] ?? 0} FCFA', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                        ],
                      )),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(color: statusColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20)),
                        child: Text(status, style: TextStyle(color: statusColor, fontSize: 11, fontWeight: FontWeight.bold)),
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

  Widget _buildSimpleCard(String title, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10)]),
      child: Column(children: [
        Icon(icon, size: 48, color: Colors.grey),
        const SizedBox(height: 12),
        Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      ]),
    );
  }
}
