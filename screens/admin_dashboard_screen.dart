import 'package:flutter/material.dart';
import '../services/supabase_service.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  static const Color _primary = Color(0xFF1A237E);
  static const Color _green = Color(0xFF00C853);
  static const Color _surface = Color(0xFFF5F5F5);
  static const String _adminNom = 'Ibrahim KOURAOGO';
  static const String _adminInitiales = 'IK';

  int _ongletActif = 0;
  final List<String> _onglets = ['Vue d\'ensemble', 'Commandes', 'Utilisateurs', 'Rapports'];

  // ── Données Supabase ──
  List<Map<String, dynamic>> _commandesSupabase = [];
  List<Map<String, dynamic>> _utilisateursSupabase = [];
  bool _loadingCommandes = false;
  bool _loadingUtilisateurs = false;

  // ── KPIs statiques ──
  final List<Map<String, dynamic>> _kpis = [
    {'label': 'Livraisons du jour', 'valeur': '148', 'sub': '+12 vs hier', 'hausse': true, 'icone': Icons.delivery_dining},
    {'label': 'Revenus du jour', 'valeur': '74 200 F', 'sub': '+8% vs hier', 'hausse': true, 'icone': Icons.payments_outlined},
    {'label': 'Livreurs actifs', 'valeur': '23', 'sub': '5 en livraison', 'hausse': true, 'icone': Icons.people_outline},
    {'label': 'Taux de succès', 'valeur': '94%', 'sub': '-2% vs hier', 'hausse': false, 'icone': Icons.check_circle_outline},
  ];

  bool _vueGraphiqueSemaine = true;
  final List<Map<String, dynamic>> _statsSemaine = [
    {'jour': 'Lun', 'revenus': 4200, 'livraisons': 18},
    {'jour': 'Mar', 'revenus': 6100, 'livraisons': 26},
    {'jour': 'Mer', 'revenus': 5300, 'livraisons': 22},
    {'jour': 'Jeu', 'revenus': 7800, 'livraisons': 34},
    {'jour': 'Ven', 'revenus': 9200, 'livraisons': 41},
    {'jour': 'Sam', 'revenus': 11000, 'livraisons': 52},
    {'jour': 'Dim', 'revenus': 7420, 'livraisons': 35},
  ];
  final List<Map<String, dynamic>> _statsMois = [
    {'jour': 'Sem 1', 'revenus': 32000, 'livraisons': 140},
    {'jour': 'Sem 2', 'revenus': 41000, 'livraisons': 178},
    {'jour': 'Sem 3', 'revenus': 37500, 'livraisons': 162},
    {'jour': 'Sem 4', 'revenus': 52000, 'livraisons': 210},
  ];

  final List<Map<String, dynamic>> _livreursCarte = [
    {'nom': 'Konaté', 'x': 0.20, 'y': 0.20, 'statut': 'actif'},
    {'nom': 'Traoré', 'x': 0.48, 'y': 0.38, 'statut': 'actif'},
    {'nom': 'Ouédraogo', 'x': 0.71, 'y': 0.26, 'statut': 'pause'},
    {'nom': 'Sawadogo', 'x': 0.33, 'y': 0.52, 'statut': 'actif'},
    {'nom': 'Diallo', 'x': 0.82, 'y': 0.42, 'statut': 'probleme'},
    {'nom': 'Kaboré', 'x': 0.58, 'y': 0.62, 'statut': 'actif'},
  ];

  @override
  void initState() {
    super.initState();
    _loadCommandes();
    _loadUtilisateurs();
  }

  // ── Chargement Supabase ──
  Future<void> _loadCommandes() async {
    setState(() => _loadingCommandes = true);
    try {
      final data = await SupabaseService.fetchCommandesDetaillees();
      setState(() => _commandesSupabase = data);
    } catch (e) {
      debugPrint('Erreur commandes admin: $e');
    } finally {
      setState(() => _loadingCommandes = false);
    }
  }

  Future<void> _loadUtilisateurs() async {
    setState(() => _loadingUtilisateurs = true);
    try {
      final data = await SupabaseService.fetchUsersWithRoles();
      setState(() => _utilisateursSupabase = data);
    } catch (e) {
      debugPrint('Erreur utilisateurs admin: $e');
    } finally {
      setState(() => _loadingUtilisateurs = false);
    }
  }

  Future<void> _changerStatutCommande(String orderId, String statut) async {
    try {
      await SupabaseService.updateStatutCommande(orderId, statut);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Statut mis à jour : $statut'), backgroundColor: Colors.green),
      );
      _loadCommandes();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur: $e'), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _toggleUtilisateur(String userId, bool isActive) async {
    try {
      await SupabaseService.toggleUserActive(userId, isActive);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(isActive ? 'Compte activé ✅' : 'Compte suspendu'), backgroundColor: isActive ? Colors.green : Colors.orange),
      );
      _loadUtilisateurs();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur: $e'), backgroundColor: Colors.red),
      );
    }
  }

  // ── Helpers couleurs ──
  Color _couleurStatut(String statut) {
    switch (statut) {
      case 'validee': case 'livre': return const Color(0xFF3B6D11);
      case 'en_cours': case 'en_attente': return const Color(0xFF185FA5);
      case 'annulee': case 'refuse': return const Color(0xFFA32D2D);
      default: return Colors.grey;
    }
  }

  Color _bgStatut(String statut) {
    switch (statut) {
      case 'validee': case 'livre': return const Color(0xFFEAF3DE);
      case 'en_cours': case 'en_attente': return const Color(0xFFE6F1FB);
      case 'annulee': case 'refuse': return const Color(0xFFFCEBEB);
      default: return Colors.grey.shade100;
    }
  }

  Color _couleurRole(String role) {
    switch (role) {
      case 'livreur': return const Color(0xFF0F6E56);
      case 'client_vendeur': return const Color(0xFF854F0B);
      default: return const Color(0xFF3C3489);
    }
  }

  Color _bgRole(String role) {
    switch (role) {
      case 'livreur': return const Color(0xFFE1F5EE);
      case 'client_vendeur': return const Color(0xFFFAEEDA);
      default: return const Color(0xFFEEEDFE);
    }
  }

  Color _couleurDot(String statut) {
    switch (statut) {
      case 'actif': return _green;
      case 'pause': return const Color(0xFFEF9F27);
      case 'probleme': return const Color(0xFFE24B4A);
      default: return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _surface,
      body: Column(
        children: [
          _buildTopBar(),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildWelcome(),
                  const SizedBox(height: 16),
                  _buildKPIs(),
                  const SizedBox(height: 16),
                  _buildCarte(),
                  const SizedBox(height: 16),
                  _buildCommandesSection(),
                  const SizedBox(height: 16),
                  _buildGraphique(),
                  const SizedBox(height: 16),
                  _buildUtilisateursSection(),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: SafeArea(
        child: Row(
          children: [
            Container(
              width: 36, height: 36,
              decoration: BoxDecoration(color: _primary, borderRadius: BorderRadius.circular(8)),
              child: const Center(child: Text('Go', style: TextStyle(color: _green, fontWeight: FontWeight.bold, fontSize: 13))),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: List.generate(_onglets.length, (i) {
                    final actif = _ongletActif == i;
                    return GestureDetector(
                      onTap: () => setState(() => _ongletActif = i),
                      child: Container(
                        margin: const EdgeInsets.only(right: 4),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: actif ? _surface : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(_onglets[i], style: TextStyle(fontSize: 12, fontWeight: actif ? FontWeight.bold : FontWeight.normal, color: actif ? _primary : Colors.grey)),
                      ),
                    );
                  }),
                ),
              ),
            ),
            Row(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_adminNom, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: _primary)),
                    const Text('Administrateur', style: TextStyle(fontSize: 10, color: Colors.grey)),
                  ],
                ),
                const SizedBox(width: 8),
                const CircleAvatar(radius: 18, backgroundColor: _green, child: Text(_adminInitiales, style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold))),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWelcome() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Bienvenue, $_adminNom', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: _primary)),
        const SizedBox(height: 2),
        Text('Aperçu de la plateforme', style: TextStyle(fontSize: 13, color: Colors.grey[600])),
      ],
    );
  }

  Widget _buildKPIs() {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _kpis.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2, crossAxisSpacing: 12, mainAxisSpacing: 12, childAspectRatio: 1.8,
      ),
      itemBuilder: (_, i) {
        final k = _kpis[i];
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade200)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(children: [
                Icon(k['icone'] as IconData, size: 16, color: _primary),
                const SizedBox(width: 6),
                Expanded(child: Text(k['label'] as String, style: TextStyle(fontSize: 11, color: Colors.grey[600]), overflow: TextOverflow.ellipsis)),
              ]),
              Text(k['valeur'] as String, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: _primary)),
              Row(children: [
                Icon((k['hausse'] as bool) ? Icons.arrow_upward : Icons.arrow_downward, size: 12, color: (k['hausse'] as bool) ? _green : const Color(0xFFE24B4A)),
                const SizedBox(width: 2),
                Text(k['sub'] as String, style: TextStyle(fontSize: 11, color: (k['hausse'] as bool) ? _green : const Color(0xFFE24B4A))),
              ]),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCarte() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade200)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Carte en temps réel — Livreurs', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: _primary)),
          const SizedBox(height: 12),
          Container(
            width: double.infinity, height: 200,
            decoration: BoxDecoration(color: const Color(0xFFEEF2F7), borderRadius: BorderRadius.circular(10)),
            child: LayoutBuilder(
              builder: (context, constraints) {
                return Stack(
                  children: [
                    CustomPaint(size: Size(constraints.maxWidth, constraints.maxHeight), painter: _GrillePainter()),
                    CustomPaint(size: Size(constraints.maxWidth, constraints.maxHeight), painter: _RoutesPainter()),
                    ..._livreursCarte.map((l) {
                      final x = (l['x'] as double) * constraints.maxWidth;
                      final y = (l['y'] as double) * constraints.maxHeight;
                      return Positioned(
                        left: x - 6, top: y - 6,
                        child: Column(children: [
                          Container(
                            width: 14, height: 14,
                            decoration: BoxDecoration(color: _couleurDot(l['statut'] as String), shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2), boxShadow: [BoxShadow(color: _couleurDot(l['statut'] as String).withOpacity(0.4), blurRadius: 4)]),
                          ),
                          const SizedBox(height: 2),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                            decoration: BoxDecoration(color: Colors.white.withOpacity(0.85), borderRadius: BorderRadius.circular(4)),
                            child: Text(l['nom'] as String, style: const TextStyle(fontSize: 9, color: _primary, fontWeight: FontWeight.bold)),
                          ),
                        ]),
                      );
                    }),
                    Positioned(
                      bottom: 8, left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(color: _primary.withOpacity(0.85), borderRadius: BorderRadius.circular(6)),
                        child: const Text('Ouagadougou', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          Row(children: [
            _legendeDot(_green, 'En livraison (18)'),
            const SizedBox(width: 16),
            _legendeDot(const Color(0xFFEF9F27), 'En pause (3)'),
            const SizedBox(width: 16),
            _legendeDot(const Color(0xFFE24B4A), 'Problème (2)'),
          ]),
        ],
      ),
    );
  }

  Widget _legendeDot(Color couleur, String label) {
    return Row(children: [
      Container(width: 8, height: 8, decoration: BoxDecoration(color: couleur, shape: BoxShape.circle)),
      const SizedBox(width: 4),
      Text(label, style: TextStyle(fontSize: 11, color: Colors.grey[600])),
    ]);
  }

  // ── Commandes Supabase ──
  Widget _buildCommandesSection() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade200)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Commandes récentes', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: _primary)),
              IconButton(icon: const Icon(Icons.refresh, color: _green, size: 20), onPressed: _loadCommandes),
            ],
          ),
          const SizedBox(height: 8),
          _loadingCommandes
              ? const Center(child: CircularProgressIndicator())
              : _commandesSupabase.isEmpty
                  ? Center(child: Text('Aucune commande', style: TextStyle(color: Colors.grey[600], fontSize: 13)))
                  : Column(children: _commandesSupabase.take(6).map((c) => _ligneCommandeSupabase(c)).toList()),
        ],
      ),
    );
  }

  Widget _ligneCommandeSupabase(Map<String, dynamic> c) {
    final orderId = c['id'] ?? '';
    final statut = c['statut'] ?? 'en_attente';
    final buyer = c['buyer'] ?? {};
    final buyerName = '${buyer['first_name'] ?? ''} ${buyer['last_name'] ?? ''}'.trim();
    final montant = c['montant_total'] ?? 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(color: _surface, borderRadius: BorderRadius.circular(8)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('#${orderId.toString().substring(0, 8)}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: _primary)),
              const SizedBox(width: 10),
              Expanded(child: Text(buyerName.isNotEmpty ? buyerName : 'Acheteur', style: const TextStyle(fontSize: 12), overflow: TextOverflow.ellipsis)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: _bgStatut(statut), borderRadius: BorderRadius.circular(6)),
                child: Text(statut, style: TextStyle(fontSize: 10, color: _couleurStatut(statut), fontWeight: FontWeight.bold)),
              ),
              const SizedBox(width: 8),
              Text('${montant.toStringAsFixed(0)} F', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: _primary)),
            ],
          ),
          // Boutons admin
          if (statut == 'en_attente') ...[
            const SizedBox(height: 8),
            Row(
              children: [
                _adminBtn('Valider', Colors.green, () => _changerStatutCommande(orderId, 'validee')),
                const SizedBox(width: 8),
                _adminBtn('Annuler', Colors.red, () => _changerStatutCommande(orderId, 'annulee')),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _adminBtn(String label, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(8), border: Border.all(color: color.withOpacity(0.4))),
        child: Text(label, style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.bold)),
      ),
    );
  }

  // ── Utilisateurs Supabase ──
  Widget _buildUtilisateursSection() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade200)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Gestion utilisateurs', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: _primary)),
              IconButton(icon: const Icon(Icons.refresh, color: _green, size: 20), onPressed: _loadUtilisateurs),
            ],
          ),
          const SizedBox(height: 12),
          _loadingUtilisateurs
              ? const Center(child: CircularProgressIndicator())
              : _utilisateursSupabase.isEmpty
                  ? Center(child: Text('Aucun utilisateur', style: TextStyle(color: Colors.grey[600])))
                  : Column(children: _utilisateursSupabase.take(10).map((u) => _ligneUtilisateurSupabase(u)).toList()),
        ],
      ),
    );
  }

  Widget _ligneUtilisateurSupabase(Map<String, dynamic> u) {
    final userId = u['id'] ?? '';
    final nom = '${u['first_name'] ?? ''} ${u['last_name'] ?? ''}'.trim();
    final role = u['role'] ?? 'acheteur';
    final isActive = u['is_active'] ?? true;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: Colors.grey.shade100))),
      child: Row(
        children: [
          Expanded(flex: 3, child: Text(nom.isNotEmpty ? nom : 'Utilisateur', style: const TextStyle(fontSize: 12), overflow: TextOverflow.ellipsis)),
          Expanded(
            flex: 2,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(color: _bgRole(role), borderRadius: BorderRadius.circular(10)),
              child: Text(role, style: TextStyle(fontSize: 10, color: _couleurRole(role), fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
            ),
          ),
          Expanded(
            flex: 2,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(color: isActive ? const Color(0xFFEAF3DE) : const Color(0xFFFCEBEB), borderRadius: BorderRadius.circular(6)),
              child: Text(isActive ? 'Actif' : 'Suspendu', style: TextStyle(fontSize: 10, color: isActive ? const Color(0xFF3B6D11) : const Color(0xFFA32D2D), fontWeight: FontWeight.bold)),
            ),
          ),
          Switch(
            value: isActive,
            onChanged: (val) => _toggleUtilisateur(userId, val),
            activeColor: _green,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
        ],
      ),
    );
  }

  Widget _buildGraphique() {
    final data = _vueGraphiqueSemaine ? _statsSemaine : _statsMois;
    final maxRev = data.map((d) => d['revenus'] as int).reduce((a, b) => a > b ? a : b).toDouble();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade200)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Statistiques', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: _primary)),
              Row(children: [
                _toggleGraphique('Semaine', _vueGraphiqueSemaine, () => setState(() => _vueGraphiqueSemaine = true)),
                const SizedBox(width: 6),
                _toggleGraphique('Mois', !_vueGraphiqueSemaine, () => setState(() => _vueGraphiqueSemaine = false)),
              ]),
            ],
          ),
          const SizedBox(height: 14),
          Row(children: [
            _legendeBar(_primary, 'Revenus (F)'),
            const SizedBox(width: 16),
            _legendeBar(_green, 'Livraisons'),
          ]),
          const SizedBox(height: 12),
          SizedBox(
            height: 160,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: data.map((d) {
                final rev = d['revenus'] as int;
                final liv = d['livraisons'] as int;
                final hauteurRev = (rev / maxRev) * 130;
                final hauteurLiv = (liv / 60.0) * 130;
                return Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Container(width: 10, height: hauteurRev.clamp(4, 130), decoration: BoxDecoration(color: _primary, borderRadius: const BorderRadius.vertical(top: Radius.circular(3)))),
                          const SizedBox(width: 2),
                          Container(width: 10, height: hauteurLiv.clamp(4, 130), decoration: BoxDecoration(color: _green, borderRadius: const BorderRadius.vertical(top: Radius.circular(3)))),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(d['jour'] as String, style: TextStyle(fontSize: 10, color: Colors.grey[600])),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _legendeBar(Color couleur, String label) {
    return Row(children: [
      Container(width: 10, height: 10, decoration: BoxDecoration(color: couleur, borderRadius: BorderRadius.circular(2))),
      const SizedBox(width: 4),
      Text(label, style: TextStyle(fontSize: 11, color: Colors.grey[600])),
    ]);
  }

  Widget _toggleGraphique(String label, bool actif, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: actif ? _surface : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: actif ? Colors.grey.shade300 : Colors.transparent),
        ),
        child: Text(label, style: TextStyle(fontSize: 12, color: actif ? _primary : Colors.grey, fontWeight: actif ? FontWeight.bold : FontWeight.normal)),
      ),
    );
  }
}

// ─── PAINTERS ────────────────────────────────────────────────────────────────
class _GrillePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.grey.withOpacity(0.2)..strokeWidth = 0.5;
    for (int i = 1; i < 4; i++) canvas.drawLine(Offset(0, size.height * i / 4), Offset(size.width, size.height * i / 4), paint);
    for (int i = 1; i < 5; i++) canvas.drawLine(Offset(size.width * i / 5, 0), Offset(size.width * i / 5, size.height), paint);
  }
  @override
  bool shouldRepaint(_) => false;
}

class _RoutesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xFF1A237E).withOpacity(0.25)..strokeWidth = 1.5..style = PaintingStyle.stroke;
    final path1 = Path()..moveTo(size.width * 0.05, size.height * 0.4)..quadraticBezierTo(size.width * 0.3, size.height * 0.2, size.width * 0.55, size.height * 0.45)..quadraticBezierTo(size.width * 0.75, size.height * 0.65, size.width * 0.95, size.height * 0.5);
    canvas.drawPath(path1, paint);
    final paint2 = Paint()..color = const Color(0xFF00C853).withOpacity(0.25)..strokeWidth = 1.5..style = PaintingStyle.stroke;
    final path2 = Path()..moveTo(size.width * 0.1, size.height * 0.7)..quadraticBezierTo(size.width * 0.4, size.height * 0.5, size.width * 0.65, size.height * 0.75)..quadraticBezierTo(size.width * 0.8, size.height * 0.9, size.width * 0.95, size.height * 0.8);
    canvas.drawPath(path2, paint2);
  }
  @override
  bool shouldRepaint(_) => false;
}