import 'package:flutter/material.dart';
import '../services/supabase_service.dart';
import 'page_connexion/welcome_screen.dart';

/// Dashboard Admin Niveau 3
/// Accès : Tableau de bord, Annonces Promo, Annonces Institutionnelles, Messages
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
  Future<List<Map<String, dynamic>>>? _institutFuture;

  String _annoncesSearch = '';
  String _messagesSearch = '';
  String _institutSearch = '';
  String _newAnnonceTitre = '';
  String _newAnnonceContenu = '';
  bool _isSendingAnnonce = false;

  // ── Formulaire nouvelle annonce institutionnelle ──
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

  final List<Map<String, dynamic>> _menuItems = [
    {'title': 'Tableau de bord', 'icon': Icons.dashboard_customize_outlined},
    {'title': 'Annonces Promo', 'icon': Icons.campaign_outlined},
    {'title': 'Annonces Instit.', 'icon': Icons.account_balance_outlined},
    {'title': 'Messages', 'icon': Icons.message_outlined},
    {'title': 'Support', 'icon': Icons.build_outlined},
    {'title': 'Paramètres', 'icon': Icons.settings_outlined},
  ];

  final List<Map<String, String>> _typeOptions = [
    {'value': 'ministere', 'label': 'Ministère'},
    {'value': 'banque', 'label': 'Banque'},
    {'value': 'ong', 'label': 'ONG'},
    {'value': 'institution_publique', 'label': 'Institution publique'},
    {'value': 'entreprise', 'label': 'Entreprise'},
    {'value': 'autre', 'label': 'Autre'},
  ];

  final List<Map<String, dynamic>> _gradientPresets = [
    {'label': 'Bleu-Teal', 'debut': '#1A56DB', 'fin': '#00BFA5'},
    {'label': 'Orange-Rouge', 'debut': '#E65100', 'fin': '#EF5350'},
    {'label': 'Vert-Émeraude', 'debut': '#1B5E20', 'fin': '#00BFA5'},
    {'label': 'Violet-Rose', 'debut': '#4A148C', 'fin': '#E91E63'},
    {'label': 'Doré-Ambre', 'debut': '#F57F17', 'fin': '#FF8F00'},
    {'label': 'Ardoise-Gris', 'debut': '#263238', 'fin': '#546E7A'},
  ];

  @override
  void initState() {
    super.initState();
    _profileFuture = SupabaseService.getProfile();
    _annoncesFuture = SupabaseService.fetchAnnonces();
    _messagesFuture = SupabaseService.fetchMessages();
    _institutFuture = SupabaseService.fetchAnnoncesInstitutionnelles();
  }

  @override
  void dispose() {
    _institutTitreCtrl.dispose();
    _institutNomCtrl.dispose();
    _institutDescCtrl.dispose();
    _institutImageCtrl.dispose();
    _institutLienCtrl.dispose();
    _institutMontantCtrl.dispose();
    super.dispose();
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
                    ? const BorderRadius.only(
                        topLeft: Radius.circular(30),
                        bottomLeft: Radius.circular(30))
                    : BorderRadius.zero,
                child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: _buildContent(isDesktop)),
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
            colors: [sidebarTop, sidebarBottom]),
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
                  : 'Admin 3';
              final email =
                  SupabaseService.client.auth.currentUser?.email ?? '';
              final avatarUrl = profile?['avatar_url'];
              return Column(
                children: [
                  CircleAvatar(
                    radius: 35,
                    backgroundImage: avatarUrl != null
                        ? NetworkImage(avatarUrl)
                        : const NetworkImage('https://i.pravatar.cc/150?img=14'),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(20)),
                    child: const Text('Admin Niveau 3',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(height: 8),
                  Text(nom.isEmpty ? 'Administrateur' : nom,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(email,
                      style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.6),
                          fontSize: 11)),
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
                    margin: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 4),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                        color: isActive
                            ? Colors.white.withValues(alpha: 0.2)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(12)),
                    child: Row(
                      children: [
                        Icon(item['icon'],
                            color: isActive
                                ? Colors.white
                                : sidebarInactiveText,
                            size: 20),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Text(item['title'],
                              style: TextStyle(
                                  color: isActive
                                      ? Colors.white
                                      : sidebarInactiveText,
                                  fontWeight: isActive
                                      ? FontWeight.bold
                                      : FontWeight.w500,
                                  fontSize: 14)),
                        ),
                        // Badge spécial pour annonces institutionnelles
                        if (index == 2)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.amber.withValues(alpha: 0.9),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Text(
                              'PAYANT',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 7,
                                fontWeight: FontWeight.bold,
                              ),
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
              if (mounted)
                Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (_) => const WelcomeScreen()),
                    (r) => false);
            },
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Row(
                children: [
                  Icon(Icons.power_settings_new,
                      color: sidebarInactiveText, size: 20),
                  const SizedBox(width: 16),
                  Text('Déconnexion',
                      style: TextStyle(
                          color: sidebarInactiveText,
                          fontSize: 14,
                          fontWeight: FontWeight.w500)),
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
        if (_selectedIndex == 0)
          _buildDashboard()
        else if (_selectedIndex == 1)
          _buildAnnonces()
        else if (_selectedIndex == 2)
          _buildAnnoncesInstitutionnelles()
        else if (_selectedIndex == 3)
          _buildMessages()
        else
          _buildSimpleCard(_menuItems[_selectedIndex]['title'],
              _menuItems[_selectedIndex]['icon']),
      ],
    );
  }

  Widget _buildTopBar(bool isDesktop) {
    return Row(
      children: [
        if (!isDesktop) ...[
          IconButton(
              icon: const Icon(Icons.menu, color: primaryText),
              onPressed: () => Scaffold.of(context).openDrawer()),
          const SizedBox(width: 8),
        ],
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FutureBuilder<Map<String, dynamic>?>(
              future: _profileFuture,
              builder: (context, snapshot) => Text(
                  'Bienvenue ${snapshot.data?['first_name'] ?? 'Admin'} !',
                  style: const TextStyle(
                      color: primaryText,
                      fontSize: 22,
                      fontWeight: FontWeight.bold)),
            ),
            const Text('Annonces & communication',
                style: TextStyle(color: Colors.grey, fontSize: 12)),
          ],
        ),
        const Spacer(),
        Container(
          padding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [Color(0xFFE65100), Color(0xFFF57C00)]),
              borderRadius: BorderRadius.circular(20)),
          child: const Row(children: [
            Icon(Icons.shield_outlined, color: Colors.white, size: 14),
            SizedBox(width: 6),
            Text('Admin 3',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold)),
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
          Icon(Icons.dashboard_customize_rounded,
              color: Color(0xFFE65100), size: 24),
          SizedBox(width: 10),
          Text('Tableau de bord',
              style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: primaryText)),
        ]),
        const SizedBox(height: 20),
        FutureBuilder<List<List<Map<String, dynamic>>>>(
          future: Future.wait([
            _annoncesFuture ?? Future.value([]),
            _messagesFuture ?? Future.value([]),
            _institutFuture ?? Future.value([]),
          ]),
          builder: (context, snapshot) {
            final annonces = snapshot.data?[0] ?? [];
            final messages = snapshot.data?[1] ?? [];
            final instit = snapshot.data?[2] ?? [];
            final institActives =
                instit.where((a) => a['is_active'] == true).length;
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _statCard(
                      'Annonces',
                      '${annonces.length}',
                      Icons.campaign_rounded,
                      const LinearGradient(colors: [
                        Color(0xFFE65100),
                        Color(0xFFFF8A65)
                      ])),
                  const SizedBox(width: 14),
                  _statCard(
                      'Messages',
                      '${messages.length}',
                      Icons.message_rounded,
                      const LinearGradient(colors: [
                        Color(0xFF1565C0),
                        Color(0xFF42A5F5)
                      ])),
                  const SizedBox(width: 14),
                  _statCard(
                      'Non lus',
                      '${messages.where((m) => m['is_read'] == false).length}',
                      Icons.mark_email_unread_rounded,
                      const LinearGradient(colors: [
                        Color(0xFF6A1B9A),
                        Color(0xFFAB74FF)
                      ])),
                  const SizedBox(width: 14),
                  _statCard(
                      'Instit. Actives',
                      '$institActives',
                      Icons.account_balance_rounded,
                      const LinearGradient(colors: [
                        Color(0xFF1B5E20),
                        Color(0xFF00BFA5)
                      ])),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
              color: const Color(0xFFFBE9E7),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                  color: const Color(0xFFE65100).withValues(alpha: 0.2))),
          child: const Row(children: [
            Icon(Icons.info_outline, color: Color(0xFFE65100)),
            SizedBox(width: 12),
            Expanded(
                child: Text(
                    'Vous avez accès aux Annonces Promotionnelles, Annonces Institutionnelles et aux Messages. Utilisez le menu latéral pour naviguer.',
                    style: TextStyle(
                        color: Color(0xFFE65100), fontSize: 13))),
          ]),
        ),
      ],
    );
  }

  Widget _statCard(
      String label, String value, IconData icon, LinearGradient gradient) {
    return Container(
      width: 150,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.12),
                blurRadius: 10,
                offset: const Offset(0, 4))
          ]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.25),
                borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: Colors.white, size: 20)),
        const SizedBox(height: 12),
        Text(value,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text(label,
            style: TextStyle(
                color: Colors.white.withValues(alpha: 0.88), fontSize: 12)),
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
          Text('Annonces Promo',
              style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: primaryText)),
        ]),
        const SizedBox(height: 20),
        // Formulaire de création d'annonce
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
              color: const Color(0xFFFBE9E7),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                  color: const Color(0xFFE65100).withValues(alpha: 0.3))),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Nouvelle annonce',
                  style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: primaryText)),
              const SizedBox(height: 12),
              TextField(
                onChanged: (v) => setState(() => _newAnnonceTitre = v),
                decoration: InputDecoration(
                    hintText: 'Titre de l\'annonce',
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10)),
                    filled: true,
                    fillColor: Colors.white),
              ),
              const SizedBox(height: 10),
              TextField(
                onChanged: (v) => setState(() => _newAnnonceContenu = v),
                maxLines: 3,
                decoration: InputDecoration(
                    hintText: 'Contenu / description...',
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10)),
                    filled: true,
                    fillColor: Colors.white),
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: _isSendingAnnonce
                    ? null
                    : () async {
                        if (_newAnnonceTitre.isEmpty) return;
                        setState(() => _isSendingAnnonce = true);
                        try {
                          await SupabaseService.insertData('annonces', {
                            'titre': _newAnnonceTitre,
                            'contenu': _newAnnonceContenu,
                            'created_at': DateTime.now().toIso8601String()
                          });
                          setState(() {
                            _annoncesFuture = SupabaseService.fetchAnnonces();
                            _newAnnonceTitre = '';
                            _newAnnonceContenu = '';
                          });
                          if (mounted)
                            ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content: Text('Annonce publiée !'),
                                    backgroundColor: Colors.green));
                        } catch (e) {
                          if (mounted)
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                content: Text('Erreur: $e'),
                                backgroundColor: Colors.red));
                        } finally {
                          setState(() => _isSendingAnnonce = false);
                        }
                      },
                icon: const Icon(Icons.send),
                label: Text(_isSendingAnnonce ? 'Publication...' : 'Publier'),
                style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFE65100),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10))),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        TextField(
          onChanged: (v) => setState(() => _annoncesSearch = v),
          decoration: InputDecoration(
              hintText: 'Filtrer les annonces...',
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12)),
              filled: true,
              fillColor: Colors.white),
        ),
        const SizedBox(height: 16),
        FutureBuilder<List<Map<String, dynamic>>>(
          future: _annoncesFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting)
              return const Center(child: CircularProgressIndicator());
            var annonces = snapshot.data ?? [];
            if (_annoncesSearch.isNotEmpty)
              annonces = annonces
                  .where((a) => (a['titre'] ?? '')
                      .toString()
                      .toLowerCase()
                      .contains(_annoncesSearch.toLowerCase()))
                  .toList();
            if (annonces.isEmpty)
              return const Center(
                  child: Padding(
                      padding: EdgeInsets.all(40),
                      child: Text('Aucune annonce',
                          style: TextStyle(color: Colors.grey))));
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
                  decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                            color: Colors.black.withValues(alpha: 0.05),
                            blurRadius: 6)
                      ]),
                  child: Row(
                    children: [
                      Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                              color: const Color(0xFFFBE9E7),
                              borderRadius: BorderRadius.circular(10)),
                          child: const Icon(Icons.campaign,
                              color: Color(0xFFE65100), size: 20)),
                      const SizedBox(width: 12),
                      Expanded(
                          child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(a['titre'] ?? 'Annonce',
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold)),
                          if (a['contenu'] != null)
                            Text(
                                a['contenu'].toString().length > 60
                                    ? '${a['contenu'].toString().substring(0, 60)}...'
                                    : a['contenu'].toString(),
                                style: const TextStyle(
                                    color: Colors.grey, fontSize: 12)),
                        ],
                      )),
                      if (date != null)
                        Text('${date.day}/${date.month}',
                            style: const TextStyle(
                                color: Colors.grey, fontSize: 11)),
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

  // ══════════════════════════════════════════════════════════════════════
  //  ANNONCES INSTITUTIONNELLES
  // ══════════════════════════════════════════════════════════════════════

  Widget _buildAnnoncesInstitutionnelles() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Header ──
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                    colors: [Color(0xFF1A56DB), Color(0xFF00BFA5)]),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.account_balance,
                  color: Colors.white, size: 22),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Annonces Institutionnelles',
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1A1A2E)),
                  ),
                  Text(
                    'Grandes institutions du pays — Annonces payantes',
                    style: TextStyle(fontSize: 11, color: Color(0xFF6B7280)),
                  ),
                ],
              ),
            ),
            GestureDetector(
              onTap: () => setState(() {
                _institutFuture =
                    SupabaseService.fetchAnnoncesInstitutionnelles();
              }),
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                    color: const Color(0xFFEDF6FB),
                    borderRadius: BorderRadius.circular(10)),
                child: const Icon(Icons.refresh_rounded,
                    color: Color(0xFF2196F3), size: 20),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),

        // ── Statistiques ──
        FutureBuilder<List<Map<String, dynamic>>>(
          future: _institutFuture,
          builder: (context, snap) {
            final list = snap.data ?? [];
            final actives = list.where((a) => a['is_active'] == true).length;
            final enAttente =
                list.where((a) => a['is_approved'] != true).length;
            final revenus = list.fold<double>(0, (sum, a) {
              final m = a['montant_paye'];
              if (m == null) return sum;
              return sum + (m as num).toDouble();
            });

            if (snap.connectionState == ConnectionState.waiting) {
              return const Center(
                  child: Padding(
                      padding: EdgeInsets.all(30),
                      child: CircularProgressIndicator()));
            }

            return Column(
              children: [
                // Stat cards
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _institutStatCard('Total', '${list.length}',
                          Icons.account_balance,
                          const [Color(0xFF1A56DB), Color(0xFF00BFA5)]),
                      const SizedBox(width: 12),
                      _institutStatCard(
                          'Actives',
                          '$actives',
                          Icons.check_circle_rounded,
                          const [Color(0xFF1B5E20), Color(0xFF43A047)]),
                      const SizedBox(width: 12),
                      _institutStatCard(
                          'En attente',
                          '$enAttente',
                          Icons.hourglass_top_rounded,
                          const [Color(0xFF7C4DFF), Color(0xFFAB47BC)]),
                      const SizedBox(width: 12),
                      _institutStatCard(
                          'Revenus',
                          '${revenus.toStringAsFixed(0)} F',
                          Icons.attach_money_rounded,
                          const [Color(0xFFE65100), Color(0xFFFF8A65)]),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // ── Formulaire création ──
                _buildFormulaireInstitut(),
                const SizedBox(height: 20),

                // ── Barre de recherche ──
                TextField(
                  onChanged: (v) => setState(() => _institutSearch = v),
                  decoration: InputDecoration(
                    hintText: 'Rechercher une annonce institutionnelle...',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                ),
                const SizedBox(height: 16),

                // ── Liste des annonces ──
                if (list.isEmpty)
                  _buildEmptyInstitut()
                else
                  _buildListeInstitut(list),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _institutStatCard(
      String label, String value, IconData icon, List<Color> gradient) {
    return Container(
      width: 140,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: gradient),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: gradient.first.withValues(alpha: 0.3),
              blurRadius: 10,
              offset: const Offset(0, 4))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.25),
                borderRadius: BorderRadius.circular(8)),
            child: Icon(icon, color: Colors.white, size: 18),
          ),
          const SizedBox(height: 10),
          Text(value,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 3),
          Text(label,
              style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.85), fontSize: 11)),
        ],
      ),
    );
  }

  Widget _buildFormulaireInstitut() {
    Color _parsePreview(String hex, Color fallback) {
      try {
        return Color(int.parse('FF${hex.replaceAll('#', '')}', radix: 16));
      } catch (_) {
        return fallback;
      }
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFEDF6FB),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF1A56DB).withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Titre formulaire
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                      colors: [Color(0xFF1A56DB), Color(0xFF00BFA5)]),
                  borderRadius: BorderRadius.circular(10),
                ),
                child:
                    const Icon(Icons.add_business, color: Colors.white, size: 18),
              ),
              const SizedBox(width: 10),
              const Text(
                'Nouvelle annonce institutionnelle',
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: Color(0xFF1A1A2E)),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Ligne 1 : Titre + Nom institution
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _institutTitreCtrl,
                  decoration: InputDecoration(
                    labelText: 'Titre de l\'annonce *',
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10)),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _institutNomCtrl,
                  decoration: InputDecoration(
                    labelText: 'Nom de l\'institution *',
                    prefixIcon:
                        const Icon(Icons.account_balance, size: 18),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10)),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Ligne 2 : Type + Montant payé
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _institutType,
                  decoration: InputDecoration(
                    labelText: 'Type d\'institution',
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10)),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  items: _typeOptions
                      .map((t) => DropdownMenuItem<String>(
                            value: t['value'],
                            child: Text(t['label']!,
                                style: const TextStyle(fontSize: 13)),
                          ))
                      .toList(),
                  onChanged: (v) => setState(() => _institutType = v ?? 'autre'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _institutMontantCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Montant payé (FCFA)',
                    prefixIcon: const Icon(Icons.attach_money, size: 18),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10)),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Description
          TextField(
            controller: _institutDescCtrl,
            maxLines: 2,
            decoration: InputDecoration(
              labelText: 'Description / message de l\'annonce',
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              filled: true,
              fillColor: Colors.white,
            ),
          ),
          const SizedBox(height: 12),

          // Ligne 3 : Image URL + Lien URL
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _institutImageCtrl,
                  decoration: InputDecoration(
                    labelText: 'URL du logo/image',
                    prefixIcon:
                        const Icon(Icons.image_outlined, size: 18),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10)),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _institutLienCtrl,
                  decoration: InputDecoration(
                    labelText: 'Lien (URL optionnel)',
                    prefixIcon: const Icon(Icons.link, size: 18),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10)),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Ligne 4 : Dates
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () async {
                    final d = await showDatePicker(
                      context: context,
                      initialDate: DateTime.now(),
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 365 * 2)),
                    );
                    if (d != null) setState(() => _institutDateDebut = d);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: Colors.grey.shade400),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.calendar_today,
                            size: 16, color: Color(0xFF6B7280)),
                        const SizedBox(width: 8),
                        Text(
                          _institutDateDebut != null
                              ? 'Début: ${_institutDateDebut!.day}/${_institutDateDebut!.month}/${_institutDateDebut!.year}'
                              : 'Date de début *',
                          style: TextStyle(
                              fontSize: 13,
                              color: _institutDateDebut != null
                                  ? const Color(0xFF1A1A2E)
                                  : Colors.grey),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GestureDetector(
                  onTap: () async {
                    final d = await showDatePicker(
                      context: context,
                      initialDate:
                          _institutDateDebut ?? DateTime.now(),
                      firstDate:
                          _institutDateDebut ?? DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 365 * 2)),
                    );
                    if (d != null) setState(() => _institutDateFin = d);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: Colors.grey.shade400),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.event,
                            size: 16, color: Color(0xFF6B7280)),
                        const SizedBox(width: 8),
                        Text(
                          _institutDateFin != null
                              ? 'Fin: ${_institutDateFin!.day}/${_institutDateFin!.month}/${_institutDateFin!.year}'
                              : 'Date de fin *',
                          style: TextStyle(
                              fontSize: 13,
                              color: _institutDateFin != null
                                  ? const Color(0xFF1A1A2E)
                                  : Colors.grey),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Gradient presets
          const Text('Couleurs du bandeau :',
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF374151))),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _gradientPresets.map((preset) {
                final debut = preset['debut'] as String;
                final fin = preset['fin'] as String;
                final isSelected = _institutCouleurDebut == debut &&
                    _institutCouleurFin == fin;
                return GestureDetector(
                  onTap: () => setState(() {
                    _institutCouleurDebut = debut;
                    _institutCouleurFin = fin;
                  }),
                  child: Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [
                        _parsePreview(debut, const Color(0xFF1A56DB)),
                        _parsePreview(fin, const Color(0xFF00BFA5)),
                      ]),
                      borderRadius: BorderRadius.circular(20),
                      border: isSelected
                          ? Border.all(
                              color: Colors.white, width: 2.5)
                          : null,
                      boxShadow: isSelected
                          ? [
                              BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.2),
                                  blurRadius: 6)
                            ]
                          : null,
                    ),
                    child: Text(
                      preset['label'] as String,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 16),

          // Bouton publier
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _isSendingInstit ? null : _publierAnnonceInstitut,
              icon: _isSendingInstit
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.account_balance),
              label: Text(_isSendingInstit
                  ? 'Publication en cours...'
                  : 'Publier l\'annonce institutionnelle'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1A56DB),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _publierAnnonceInstitut() async {
    if (_institutTitreCtrl.text.trim().isEmpty ||
        _institutNomCtrl.text.trim().isEmpty ||
        _institutDateDebut == null ||
        _institutDateFin == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Veuillez remplir les champs obligatoires (*)'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => _isSendingInstit = true);
    try {
      await SupabaseService.createAnnonceInstitutionnelle({
        'titre': _institutTitreCtrl.text.trim(),
        'institution_nom': _institutNomCtrl.text.trim(),
        'institution_type': _institutType,
        'description': _institutDescCtrl.text.trim(),
        'image_url': _institutImageCtrl.text.trim().isEmpty
            ? null
            : _institutImageCtrl.text.trim(),
        'lien_url': _institutLienCtrl.text.trim().isEmpty
            ? null
            : _institutLienCtrl.text.trim(),
        'montant_paye': _institutMontantCtrl.text.trim().isEmpty
            ? null
            : double.tryParse(_institutMontantCtrl.text.trim()),
        'couleur_debut': _institutCouleurDebut,
        'couleur_fin': _institutCouleurFin,
        'date_debut': _institutDateDebut!.toIso8601String(),
        'date_fin': _institutDateFin!.toIso8601String(),
      });

      // Reset formulaire
      _institutTitreCtrl.clear();
      _institutNomCtrl.clear();
      _institutDescCtrl.clear();
      _institutImageCtrl.clear();
      _institutLienCtrl.clear();
      _institutMontantCtrl.clear();
      setState(() {
        _institutDateDebut = null;
        _institutDateFin = null;
        _institutType = 'autre';
        _institutCouleurDebut = '#1A56DB';
        _institutCouleurFin = '#00BFA5';
        _institutFuture =
            SupabaseService.fetchAnnoncesInstitutionnelles();
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Annonce institutionnelle créée ! En attente d\'activation.'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur : $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSendingInstit = false);
    }
  }

  Widget _buildEmptyInstitut() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(50),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: const Column(
        children: [
          Icon(Icons.account_balance_outlined, size: 56, color: Colors.grey),
          SizedBox(height: 14),
          Text('Aucune annonce institutionnelle',
              style: TextStyle(
                  color: Colors.grey,
                  fontSize: 16,
                  fontWeight: FontWeight.w600)),
          SizedBox(height: 8),
          Text(
              'Les annonces payantes des grandes institutions du pays apparaîtront ici.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey, fontSize: 13)),
        ],
      ),
    );
  }

  Widget _buildListeInstitut(List<Map<String, dynamic>> list) {
    var filtered = list;
    if (_institutSearch.isNotEmpty) {
      filtered = list
          .where((a) =>
              (a['titre'] ?? '')
                  .toString()
                  .toLowerCase()
                  .contains(_institutSearch.toLowerCase()) ||
              (a['institution_nom'] ?? '')
                  .toString()
                  .toLowerCase()
                  .contains(_institutSearch.toLowerCase()))
          .toList();
    }

    if (filtered.isEmpty) {
      return const Center(
          child: Padding(
              padding: EdgeInsets.all(30),
              child: Text('Aucun résultat',
                  style: TextStyle(color: Colors.grey))));
    }

    return Column(
      children: filtered.map((a) => _buildCarteInstit(a)).toList(),
    );
  }

  Widget _buildCarteInstit(Map<String, dynamic> a) {
    final isActive = a['is_active'] == true;
    final isApproved = a['is_approved'] == true;
    final titre = (a['titre'] ?? 'Sans titre').toString();
    final institution = (a['institution_nom'] ?? '').toString();
    final type = (a['institution_type'] ?? 'autre').toString();
    final imageUrl = a['image_url'] as String?;
    final montant = a['montant_paye'];
    final dateDebut = a['date_debut'] != null
        ? DateTime.tryParse(a['date_debut'])
        : null;
    final dateFin =
        a['date_fin'] != null ? DateTime.tryParse(a['date_fin']) : null;
    final bool isExpired =
        dateFin != null && dateFin.isBefore(DateTime.now());

    String statutLabel = 'En attente';
    Color statutColor = const Color(0xFF7C4DFF);
    Color statutBg = const Color(0xFFF3E5F5);

    if (isExpired) {
      statutLabel = 'Expirée';
      statutColor = Colors.grey;
      statutBg = Colors.grey.shade100;
    } else if (isActive && isApproved) {
      statutLabel = 'Active';
      statutColor = const Color(0xFF1B5E20);
      statutBg = const Color(0xFFE8F5E9);
    } else if (isApproved) {
      statutLabel = 'Approuvée';
      statutColor = const Color(0xFF1A56DB);
      statutBg = const Color(0xFFEDF6FB);
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2)),
        ],
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          leading: Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [Color(0xFF1A56DB), Color(0xFF00BFA5)]),
              borderRadius: BorderRadius.circular(10),
            ),
            child: imageUrl != null && imageUrl.isNotEmpty
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.network(imageUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const Icon(
                            Icons.account_balance,
                            color: Colors.white,
                            size: 22)),
                  )
                : const Icon(Icons.account_balance,
                    color: Colors.white, size: 22),
          ),
          title: Text(titre,
              style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: Color(0xFF1A1A2E))),
          subtitle: Row(
            children: [
              Expanded(
                child: Text(
                  institution.isNotEmpty ? '$institution • $type' : type,
                  style: const TextStyle(
                      fontSize: 11, color: Color(0xFF6B7280)),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (montant != null)
                Container(
                  margin: const EdgeInsets.only(left: 6),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                      color: const Color(0xFFFFF8E1),
                      borderRadius: BorderRadius.circular(10)),
                  child: Text(
                    '${(montant as num).toStringAsFixed(0)} FCFA',
                    style: const TextStyle(
                        fontSize: 10,
                        color: Color(0xFFE65100),
                        fontWeight: FontWeight.bold),
                  ),
                ),
            ],
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                    color: statutBg,
                    borderRadius: BorderRadius.circular(20)),
                child: Text(statutLabel,
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: statutColor)),
              ),
              const SizedBox(width: 6),
              const Icon(Icons.keyboard_arrow_down_rounded),
            ],
          ),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Divider(),
                  const SizedBox(height: 8),

                  // Infos dates
                  if (dateDebut != null || dateFin != null)
                    Wrap(
                      spacing: 16,
                      children: [
                        if (dateDebut != null)
                          Row(mainAxisSize: MainAxisSize.min, children: [
                            const Icon(Icons.play_circle_outline,
                                size: 14, color: Color(0xFF6B7280)),
                            const SizedBox(width: 4),
                            Text(
                                'Début : ${dateDebut.day}/${dateDebut.month}/${dateDebut.year}',
                                style: const TextStyle(
                                    fontSize: 12, color: Color(0xFF374151))),
                          ]),
                        if (dateFin != null)
                          Row(mainAxisSize: MainAxisSize.min, children: [
                            Icon(Icons.stop_circle_outlined,
                                size: 14,
                                color: isExpired
                                    ? Colors.red
                                    : const Color(0xFF6B7280)),
                            const SizedBox(width: 4),
                            Text(
                                'Fin : ${dateFin.day}/${dateFin.month}/${dateFin.year}',
                                style: TextStyle(
                                    fontSize: 12,
                                    color: isExpired
                                        ? Colors.red
                                        : const Color(0xFF374151))),
                          ]),
                      ],
                    ),
                  const SizedBox(height: 14),

                  // Actions
                  Row(
                    children: [
                      // Activer/Désactiver
                      Expanded(
                        child: GestureDetector(
                          onTap: () async {
                            try {
                              await SupabaseService
                                  .toggleAnnonceInstitutionnelle(
                                      a['id'].toString(), !isActive);
                              setState(() {
                                _institutFuture = SupabaseService
                                    .fetchAnnoncesInstitutionnelles();
                              });
                              if (mounted) {
                                ScaffoldMessenger.of(context)
                                    .showSnackBar(SnackBar(
                                  content: Text(isActive
                                      ? 'Annonce désactivée'
                                      : 'Annonce activée'),
                                  backgroundColor:
                                      isActive ? Colors.orange : Colors.green,
                                ));
                              }
                            } catch (e) {
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                        content: Text('Erreur : $e'),
                                        backgroundColor: Colors.red));
                              }
                            }
                          },
                          child: Container(
                            padding:
                                const EdgeInsets.symmetric(vertical: 11),
                            decoration: BoxDecoration(
                                color: const Color(0xFFF3F4F6),
                                borderRadius: BorderRadius.circular(10)),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                    isActive
                                        ? Icons.pause_circle_outline
                                        : Icons.play_circle_outline,
                                    size: 16,
                                    color: const Color(0xFF374151)),
                                const SizedBox(width: 6),
                                Text(isActive ? 'Désactiver' : 'Activer',
                                    style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF374151))),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),

                      // Approuver
                      if (!isApproved)
                        Expanded(
                          child: ElevatedButton.icon(
                            icon: const Icon(Icons.check, size: 16),
                            label: const Text('Approuver',
                                style: TextStyle(fontSize: 12)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green,
                              foregroundColor: Colors.white,
                              padding:
                                  const EdgeInsets.symmetric(vertical: 11),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10)),
                            ),
                            onPressed: () async {
                              try {
                                await SupabaseService
                                    .approveAnnonceInstitutionnelle(
                                        a['id'].toString());
                                setState(() {
                                  _institutFuture = SupabaseService
                                      .fetchAnnoncesInstitutionnelles();
                                });
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                          content: Text(
                                              'Annonce approuvée et activée ✅'),
                                          backgroundColor: Colors.green));
                                }
                              } catch (e) {
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                          content: Text('Erreur : $e'),
                                          backgroundColor: Colors.red));
                                }
                              }
                            },
                          ),
                        ),
                      const SizedBox(width: 10),

                      // Supprimer
                      Expanded(
                        child: GestureDetector(
                          onTap: () => _supprimerInstit(a),
                          child: Container(
                            padding:
                                const EdgeInsets.symmetric(vertical: 11),
                            decoration: BoxDecoration(
                                color: const Color(0xFFFEF2F2),
                                borderRadius: BorderRadius.circular(10)),
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.delete_outline,
                                    size: 16,
                                    color: Color(0xFFEF4444)),
                                SizedBox(width: 6),
                                Text('Supprimer',
                                    style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFFEF4444))),
                              ],
                            ),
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
      ),
    );
  }

  Future<void> _supprimerInstit(Map<String, dynamic> a) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer cette annonce ?'),
        content:
            const Text('Cette action est irréversible.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Annuler')),
          ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red),
              child: const Text('Supprimer',
                  style: TextStyle(color: Colors.white))),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      await SupabaseService.deleteAnnonceInstitutionnelle(
          a['id'].toString());
      setState(() {
        _institutFuture =
            SupabaseService.fetchAnnoncesInstitutionnelles();
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Annonce supprimée'),
            backgroundColor: Colors.green));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content: Text('Erreur : $e'),
                backgroundColor: Colors.red));
      }
    }
  }

  // ══════════════════════════════════════════════════════════════════════
  //  MESSAGES
  // ══════════════════════════════════════════════════════════════════════

  Widget _buildMessages() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(children: [
          Icon(Icons.message_rounded, color: Color(0xFFE65100), size: 24),
          SizedBox(width: 10),
          Text('Messages',
              style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: primaryText)),
        ]),
        const SizedBox(height: 16),
        TextField(
          onChanged: (v) => setState(() => _messagesSearch = v),
          decoration: InputDecoration(
              hintText: 'Rechercher un message...',
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12)),
              filled: true,
              fillColor: Colors.white),
        ),
        const SizedBox(height: 16),
        FutureBuilder<List<Map<String, dynamic>>>(
          future: _messagesFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting)
              return const Center(child: CircularProgressIndicator());
            var messages = snapshot.data ?? [];
            if (_messagesSearch.isNotEmpty) {
              messages = messages.where((m) {
                final sender = m['sender'] ?? {};
                final nom =
                    '${sender['first_name'] ?? ''} ${sender['last_name'] ?? ''}'
                        .toLowerCase();
                final content =
                    (m['content'] ?? '').toString().toLowerCase();
                return nom.contains(_messagesSearch.toLowerCase()) ||
                    content.contains(_messagesSearch.toLowerCase());
              }).toList();
            }
            if (messages.isEmpty)
              return const Center(
                  child: Padding(
                      padding: EdgeInsets.all(40),
                      child: Text('Aucun message',
                          style: TextStyle(color: Colors.grey))));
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
                    boxShadow: [
                      BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 6)
                    ],
                    border: Border.all(
                        color: isRead
                            ? Colors.transparent
                            : const Color(0xFFE65100).withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: const Color(0xFFFBE9E7),
                        child: Text(
                            '${sender['first_name']?[0] ?? '?'}',
                            style: const TextStyle(
                                color: Color(0xFFE65100),
                                fontWeight: FontWeight.bold)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                          child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                              '${sender['first_name'] ?? ''} ${sender['last_name'] ?? ''}',
                              style: TextStyle(
                                  fontWeight: isRead
                                      ? FontWeight.normal
                                      : FontWeight.bold)),
                          Text(
                              (m['content'] ?? '').toString().length > 60
                                  ? '${(m['content'] ?? '').toString().substring(0, 60)}...'
                                  : (m['content'] ?? '').toString(),
                              style: const TextStyle(
                                  color: Colors.grey, fontSize: 12)),
                        ],
                      )),
                      Column(
                        children: [
                          if (date != null)
                            Text('${date.day}/${date.month}',
                                style: const TextStyle(
                                    color: Colors.grey, fontSize: 11)),
                          if (!isRead)
                            Container(
                                width: 8,
                                height: 8,
                                margin: const EdgeInsets.only(top: 4),
                                decoration: const BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Color(0xFFE65100))),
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
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 10)
          ]),
      child: Column(children: [
        Icon(icon, size: 48, color: Colors.grey),
        const SizedBox(height: 12),
        Text(title,
            style: const TextStyle(
                fontSize: 18, fontWeight: FontWeight.bold)),
      ]),
    );
  }
}
