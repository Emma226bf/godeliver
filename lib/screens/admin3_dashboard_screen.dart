import 'package:flutter/material.dart';
import '../services/supabase_service.dart';
import 'page_connexion/welcome_screen.dart';

/// Dashboard Admin Niveau 3
/// Accès : Tableau de bord, Annonces Promo, Messages
/// Support, Paramètres, Déconnexion
class Admin3DashboardScreen extends StatefulWidget {
  const Admin3DashboardScreen({super.key});

  @override
  State<Admin3DashboardScreen> createState() => _Admin3DashboardScreenState();
}

class _Admin3DashboardScreenState extends State<Admin3DashboardScreen> {
  static const Color sidebarTop = Color(0xFFE65100);
  static const Color sidebarBottom = Color(0xFFF57C00);
  static const Color sidebarInactiveText = Color(0xFFFFCCBC);
  static const Color primaryText = Color(0xFFBF360C);

  int _selectedIndex = 0;
  Future<Map<String, dynamic>?>? _profileFuture;
  Future<List<Map<String, dynamic>>>? _annoncesFuture;
  Future<List<Map<String, dynamic>>>? _messagesFuture;

  String _annoncesSearch = '';
  String _messagesSearch = '';
  String _newAnnonceTitre = '';
  String _newAnnonceContenu = '';
  bool _isSendingAnnonce = false;

  final List<Map<String, dynamic>> _menuItems = [
    {'title': 'Tableau de bord', 'icon': Icons.dashboard_customize_outlined},
    {'title': 'Annonces Promo', 'icon': Icons.campaign_outlined},
    {'title': 'Messages', 'icon': Icons.message_outlined},
    {'title': 'Support', 'icon': Icons.build_outlined},
    {'title': 'Paramètres', 'icon': Icons.settings_outlined},
  ];

  @override
  void initState() {
    super.initState();
    _profileFuture = SupabaseService.getProfile();
    _annoncesFuture = SupabaseService.fetchAnnonces();
    _messagesFuture = SupabaseService.fetchMessages();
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
                borderRadius: isDesktop ? const BorderRadius.only(topLeft: Radius.circular(30), bottomLeft: Radius.circular(30)) : BorderRadius.zero,
                child: SingleChildScrollView(padding: const EdgeInsets.all(24), child: _buildContent(isDesktop)),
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
              final nom = profile != null ? '${profile['first_name'] ?? ''} ${profile['last_name'] ?? ''}'.trim() : 'Admin 3';
              final email = SupabaseService.client.auth.currentUser?.email ?? '';
              final avatarUrl = profile?['avatar_url'];
              return Column(
                children: [
                  CircleAvatar(
                    radius: 35,
                    backgroundImage: avatarUrl != null ? NetworkImage(avatarUrl) : const NetworkImage('https://i.pravatar.cc/150?img=14'),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(20)),
                    child: const Text('Admin Niveau 3', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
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
                    decoration: BoxDecoration(color: isActive ? Colors.white.withValues(alpha: 0.2) : Colors.transparent, borderRadius: BorderRadius.circular(12)),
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
        else if (_selectedIndex == 1) _buildAnnonces()
        else if (_selectedIndex == 2) _buildMessages()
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
            const Text('Annonces & communication', style: TextStyle(color: Colors.grey, fontSize: 12)),
          ],
        ),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFFE65100), Color(0xFFF57C00)]), borderRadius: BorderRadius.circular(20)),
          child: const Row(children: [
            Icon(Icons.shield_outlined, color: Colors.white, size: 14),
            SizedBox(width: 6),
            Text('Admin 3', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
          ]),
        ),
      ],
    );
  }

  Widget _buildDashboard() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(children: [
          Icon(Icons.dashboard_customize_rounded, color: Color(0xFFE65100), size: 24),
          SizedBox(width: 10),
          Text('Tableau de bord', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: primaryText)),
        ]),
        const SizedBox(height: 20),
        FutureBuilder<List<List<Map<String, dynamic>>>>(
          future: Future.wait([_annoncesFuture ?? Future.value([]), _messagesFuture ?? Future.value([])]),
          builder: (context, snapshot) {
            final annonces = snapshot.data?[0] ?? [];
            final messages = snapshot.data?[1] ?? [];
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _statCard('Annonces', '${annonces.length}', Icons.campaign_rounded, const LinearGradient(colors: [Color(0xFFE65100), Color(0xFFFF8A65)])),
                  const SizedBox(width: 14),
                  _statCard('Messages', '${messages.length}', Icons.message_rounded, const LinearGradient(colors: [Color(0xFF1565C0), Color(0xFF42A5F5)])),
                  const SizedBox(width: 14),
                  _statCard('Non lus', '${messages.where((m) => m['is_read'] == false).length}', Icons.mark_email_unread_rounded, const LinearGradient(colors: [Color(0xFF6A1B9A), Color(0xFFAB74FF)])),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: const Color(0xFFFBE9E7), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFE65100).withValues(alpha: 0.2))),
          child: const Row(children: [
            Icon(Icons.info_outline, color: Color(0xFFE65100)),
            SizedBox(width: 12),
            Expanded(child: Text('Vous avez accès aux Annonces Promotionnelles et aux Messages. Utilisez le menu latéral pour naviguer.', style: TextStyle(color: Color(0xFFE65100), fontSize: 13))),
          ]),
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

  Widget _buildAnnonces() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(children: [
          Icon(Icons.campaign_rounded, color: Color(0xFFE65100), size: 24),
          SizedBox(width: 10),
          Text('Annonces Promo', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: primaryText)),
        ]),
        const SizedBox(height: 20),
        // Formulaire de création d'annonce
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: const Color(0xFFFBE9E7), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFE65100).withValues(alpha: 0.3))),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Nouvelle annonce', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: primaryText)),
              const SizedBox(height: 12),
              TextField(
                onChanged: (v) => setState(() => _newAnnonceTitre = v),
                decoration: InputDecoration(hintText: 'Titre de l\'annonce', border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)), filled: true, fillColor: Colors.white),
              ),
              const SizedBox(height: 10),
              TextField(
                onChanged: (v) => setState(() => _newAnnonceContenu = v),
                maxLines: 3,
                decoration: InputDecoration(hintText: 'Contenu / description...', border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)), filled: true, fillColor: Colors.white),
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: _isSendingAnnonce ? null : () async {
                  if (_newAnnonceTitre.isEmpty) return;
                  setState(() => _isSendingAnnonce = true);
                  try {
                    await SupabaseService.insertData('annonces', {'titre': _newAnnonceTitre, 'contenu': _newAnnonceContenu, 'created_at': DateTime.now().toIso8601String()});
                    setState(() {
                      _annoncesFuture = SupabaseService.fetchAnnonces();
                      _newAnnonceTitre = '';
                      _newAnnonceContenu = '';
                    });
                    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Annonce publiée !'), backgroundColor: Colors.green));
                  } catch (e) {
                    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur: $e'), backgroundColor: Colors.red));
                  } finally {
                    setState(() => _isSendingAnnonce = false);
                  }
                },
                icon: const Icon(Icons.send),
                label: Text(_isSendingAnnonce ? 'Publication...' : 'Publier'),
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFE65100), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        TextField(
          onChanged: (v) => setState(() => _annoncesSearch = v),
          decoration: InputDecoration(hintText: 'Filtrer les annonces...', prefixIcon: const Icon(Icons.search), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), filled: true, fillColor: Colors.white),
        ),
        const SizedBox(height: 16),
        FutureBuilder<List<Map<String, dynamic>>>(
          future: _annoncesFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
            var annonces = snapshot.data ?? [];
            if (_annoncesSearch.isNotEmpty) annonces = annonces.where((a) => (a['titre'] ?? '').toString().toLowerCase().contains(_annoncesSearch.toLowerCase())).toList();
            if (annonces.isEmpty) return const Center(child: Padding(padding: EdgeInsets.all(40), child: Text('Aucune annonce', style: TextStyle(color: Colors.grey))));
            return ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: annonces.length,
              itemBuilder: (context, i) {
                final a = annonces[i];
                final date = DateTime.tryParse(a['created_at'] ?? '');
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 6)]),
                  child: Row(
                    children: [
                      Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: const Color(0xFFFBE9E7), borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.campaign, color: Color(0xFFE65100), size: 20)),
                      const SizedBox(width: 12),
                      Expanded(child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(a['titre'] ?? 'Annonce', style: const TextStyle(fontWeight: FontWeight.bold)),
                          if (a['contenu'] != null) Text(a['contenu'].toString().length > 60 ? '${a['contenu'].toString().substring(0, 60)}...' : a['contenu'].toString(), style: const TextStyle(color: Colors.grey, fontSize: 12)),
                        ],
                      )),
                      if (date != null) Text('${date.day}/${date.month}', style: const TextStyle(color: Colors.grey, fontSize: 11)),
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

  Widget _buildMessages() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(children: [
          Icon(Icons.message_rounded, color: Color(0xFFE65100), size: 24),
          SizedBox(width: 10),
          Text('Messages', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: primaryText)),
        ]),
        const SizedBox(height: 16),
        TextField(
          onChanged: (v) => setState(() => _messagesSearch = v),
          decoration: InputDecoration(hintText: 'Rechercher un message...', prefixIcon: const Icon(Icons.search), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), filled: true, fillColor: Colors.white),
        ),
        const SizedBox(height: 16),
        FutureBuilder<List<Map<String, dynamic>>>(
          future: _messagesFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
            var messages = snapshot.data ?? [];
            if (_messagesSearch.isNotEmpty) {
              messages = messages.where((m) {
                final sender = m['sender'] ?? {};
                final nom = '${sender['first_name'] ?? ''} ${sender['last_name'] ?? ''}'.toLowerCase();
                final content = (m['content'] ?? '').toString().toLowerCase();
                return nom.contains(_messagesSearch.toLowerCase()) || content.contains(_messagesSearch.toLowerCase());
              }).toList();
            }
            if (messages.isEmpty) return const Center(child: Padding(padding: EdgeInsets.all(40), child: Text('Aucun message', style: TextStyle(color: Colors.grey))));
            return ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: messages.length,
              itemBuilder: (context, i) {
                final m = messages[i];
                final sender = m['sender'] ?? {};
                final isRead = m['is_read'] == true;
                final date = DateTime.tryParse(m['created_at'] ?? '');
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: isRead ? Colors.white : const Color(0xFFFFF3E0),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 6)],
                    border: Border.all(color: isRead ? Colors.transparent : const Color(0xFFE65100).withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: const Color(0xFFFBE9E7),
                        child: Text('${sender['first_name']?[0] ?? '?'}', style: const TextStyle(color: Color(0xFFE65100), fontWeight: FontWeight.bold)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${sender['first_name'] ?? ''} ${sender['last_name'] ?? ''}', style: TextStyle(fontWeight: isRead ? FontWeight.normal : FontWeight.bold)),
                          Text((m['content'] ?? '').toString().length > 60 ? '${(m['content'] ?? '').toString().substring(0, 60)}...' : (m['content'] ?? '').toString(), style: const TextStyle(color: Colors.grey, fontSize: 12)),
                        ],
                      )),
                      Column(
                        children: [
                          if (date != null) Text('${date.day}/${date.month}', style: const TextStyle(color: Colors.grey, fontSize: 11)),
                          if (!isRead) Container(width: 8, height: 8, margin: const EdgeInsets.only(top: 4), decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFFE65100))),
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
