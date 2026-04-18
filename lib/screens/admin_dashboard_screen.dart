import 'package:flutter/material.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  // ─── Constantes ────────────────────────────────────────────────
  static const Color _primary   = Color(0xFF1A237E);
  static const Color _green     = Color(0xFF00C853);
  static const Color _surface   = Color(0xFFF5F5F5);
  static const String _adminNom = 'Ibrahim KOURAOGO';
  static const String _adminInitiales = 'IK';

  // ─── État navigation ───────────────────────────────────────────
  int _ongletActif = 0;
  final List<String> _onglets = [
    'Vue d\'ensemble',
    'Commandes',
    'Utilisateurs',
    'Rapports',
  ];

  // ─── Données KPI ───────────────────────────────────────────────
  final List<Map<String, dynamic>> _kpis = [
    {
      'label': 'Livraisons du jour',
      'valeur': '148',
      'sub': '+12 vs hier',
      'hausse': true,
      'icone': Icons.delivery_dining,
    },
    {
      'label': 'Revenus du jour',
      'valeur': '74 200 F',
      'sub': '+8% vs hier',
      'hausse': true,
      'icone': Icons.payments_outlined,
    },
    {
      'label': 'Livreurs actifs',
      'valeur': '23',
      'sub': '5 en livraison',
      'hausse': true,
      'icone': Icons.people_outline,
    },
    {
      'label': 'Taux de succès',
      'valeur': '94%',
      'sub': '-2% vs hier',
      'hausse': false,
      'icone': Icons.check_circle_outline,
    },
  ];

  // ─── Données commandes ─────────────────────────────────────────
  final List<Map<String, dynamic>> _commandes = [
    {
      'id': '#4821',
      'trajet': 'Ouagadougou Centre',
      'livreur': 'Konaté → Traoré',
      'statut': 'En cours',
      'prix': '1 500 F',
    },
    {
      'id': '#4820',
      'trajet': 'Pissy → Gounghin',
      'livreur': 'Sawadogo → Zoungrana',
      'statut': 'Terminé',
      'prix': '2 200 F',
    },
    {
      'id': '#4819',
      'trajet': 'Dassasgho → Tampouy',
      'livreur': 'Ouédraogo → Kaboré',
      'statut': 'Terminé',
      'prix': '800 F',
    },
    {
      'id': '#4818',
      'trajet': 'Zone 1 → Hamdalaye',
      'livreur': 'Diallo → Compaoré',
      'statut': 'Annulé',
      'prix': '1 200 F',
    },
    {
      'id': '#4817',
      'trajet': 'Wemtenga → Kolgondin',
      'livreur': 'Traoré → Nikiéma',
      'statut': 'En cours',
      'prix': '3 000 F',
    },
    {
      'id': '#4816',
      'trajet': 'Balkuy → Cissin',
      'livreur': 'Kaboré → Zerbo',
      'statut': 'Terminé',
      'prix': '950 F',
    },
  ];

  // ─── Données utilisateurs ──────────────────────────────────────
  final List<Map<String, dynamic>> _utilisateurs = [
    {
      'nom': 'Issa Konaté',
      'role': 'Livreur',
      'statut': 'Actif',
      'date': 'Jan 26',
    },
    {
      'nom': 'Fatou Traoré',
      'role': 'Acheteur',
      'statut': 'Actif',
      'date': 'Fév 26',
    },
    {
      'nom': 'Moussa Sawadogo',
      'role': 'Vendeur',
      'statut': 'En attente',
      'date': 'Mar 26',
    },
    {
      'nom': 'Aïcha Ouédraogo',
      'role': 'Livreur',
      'statut': 'Actif',
      'date': 'Avr 26',
    },
    {
      'nom': 'Hamidou Diallo',
      'role': 'Acheteur',
      'statut': 'Suspendu',
      'date': 'Jan 26',
    },
  ];

  // ─── Données graphique ─────────────────────────────────────────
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

  // ─── Livreurs sur carte simulée ────────────────────────────────
  final List<Map<String, dynamic>> _livreursCarte = [
    {'nom': 'Konaté',     'x': 0.20, 'y': 0.20, 'statut': 'actif'},
    {'nom': 'Traoré',     'x': 0.48, 'y': 0.38, 'statut': 'actif'},
    {'nom': 'Ouédraogo',  'x': 0.71, 'y': 0.26, 'statut': 'pause'},
    {'nom': 'Sawadogo',   'x': 0.33, 'y': 0.52, 'statut': 'actif'},
    {'nom': 'Diallo',     'x': 0.82, 'y': 0.42, 'statut': 'probleme'},
    {'nom': 'Kaboré',     'x': 0.58, 'y': 0.62, 'statut': 'actif'},
  ];

  // ─── Helpers couleur statut ────────────────────────────────────
  Color _couleurStatut(String statut) {
    switch (statut) {
      case 'Terminé':  return const Color(0xFF3B6D11);
      case 'En cours': return const Color(0xFF185FA5);
      case 'Annulé':   return const Color(0xFFA32D2D);
      case 'Actif':    return const Color(0xFF3B6D11);
      case 'En attente': return const Color(0xFF185FA5);
      case 'Suspendu': return const Color(0xFFA32D2D);
      default: return Colors.grey;
    }
  }

  Color _bgStatut(String statut) {
    switch (statut) {
      case 'Terminé':  return const Color(0xFFEAF3DE);
      case 'En cours': return const Color(0xFFE6F1FB);
      case 'Annulé':   return const Color(0xFFFCEBEB);
      case 'Actif':    return const Color(0xFFEAF3DE);
      case 'En attente': return const Color(0xFFE6F1FB);
      case 'Suspendu': return const Color(0xFFFCEBEB);
      default: return Colors.grey.shade100;
    }
  }

  Color _couleurRole(String role) {
    switch (role) {
      case 'Livreur':  return const Color(0xFF0F6E56);
      case 'Acheteur': return const Color(0xFF3C3489);
      case 'Vendeur':  return const Color(0xFF854F0B);
      default: return Colors.grey;
    }
  }

  Color _bgRole(String role) {
    switch (role) {
      case 'Livreur':  return const Color(0xFFE1F5EE);
      case 'Acheteur': return const Color(0xFFEEEDFE);
      case 'Vendeur':  return const Color(0xFFFAEEDA);
      default: return Colors.grey.shade100;
    }
  }

  Color _couleurDot(String statut) {
    switch (statut) {
      case 'actif':    return _green;
      case 'pause':    return const Color(0xFFEF9F27);
      case 'probleme': return const Color(0xFFE24B4A);
      default: return Colors.grey;
    }
  }

  // ─── BUILD ─────────────────────────────────────────────────────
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
                  _buildMainGrid(),
                  const SizedBox(height: 16),
                  _buildBottomGrid(),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── TOPBAR ────────────────────────────────────────────────────
  Widget _buildTopBar() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: SafeArea(
        child: Row(
          children: [
            // Logo
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: _primary,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Center(
                child: Text('Go', style: TextStyle(color: _green, fontWeight: FontWeight.bold, fontSize: 13)),
              ),
            ),
            const SizedBox(width: 10),
            // Nav onglets (scrollable sur mobile)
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
                        child: Text(
                          _onglets[i],
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: actif ? FontWeight.bold : FontWeight.normal,
                            color: actif ? _primary : Colors.grey,
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ),
            // Avatar admin
            Row(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_adminNom,
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: _primary)),
                    const Text('Administrateur',
                        style: TextStyle(fontSize: 10, color: Colors.grey)),
                  ],
                ),
                const SizedBox(width: 8),
                CircleAvatar(
                  radius: 18,
                  backgroundColor: _green,
                  child: const Text(_adminInitiales,
                      style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ─── WELCOME ───────────────────────────────────────────────────
  Widget _buildWelcome() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Bienvenue, $_adminNom',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: _primary)),
        const SizedBox(height: 2),
        Text(
          'Aperçu de la plateforme — Vendredi 17 avril 2026',
          style: TextStyle(fontSize: 13, color: Colors.grey[600]),
        ),
      ],
    );
  }

  // ─── KPIs ──────────────────────────────────────────────────────
  Widget _buildKPIs() {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _kpis.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 1.8,
      ),
      itemBuilder: (_, i) {
        final k = _kpis[i];
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(k['icone'] as IconData, size: 16, color: _primary),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(k['label'] as String,
                        style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                        overflow: TextOverflow.ellipsis),
                  ),
                ],
              ),
              Text(k['valeur'] as String,
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: _primary)),
              Row(
                children: [
                  Icon(
                    (k['hausse'] as bool) ? Icons.arrow_upward : Icons.arrow_downward,
                    size: 12,
                    color: (k['hausse'] as bool) ? _green : const Color(0xFFE24B4A),
                  ),
                  const SizedBox(width: 2),
                  Text(k['sub'] as String,
                      style: TextStyle(
                        fontSize: 11,
                        color: (k['hausse'] as bool) ? _green : const Color(0xFFE24B4A),
                      )),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  // ─── GRILLE PRINCIPALE ─────────────────────────────────────────
  Widget _buildMainGrid() {
    return Column(
      children: [
        _buildCarte(),
        const SizedBox(height: 16),
        _buildCommandes(),
      ],
    );
  }

  // ─── CARTE LIVREURS ────────────────────────────────────────────
  Widget _buildCarte() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Carte en temps réel — Livreurs',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: _primary)),
          const SizedBox(height: 12),
          // Carte simulée
          Container(
            width: double.infinity,
            height: 200,
            decoration: BoxDecoration(
              color: const Color(0xFFEEF2F7),
              borderRadius: BorderRadius.circular(10),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                return Stack(
                  children: [
                    // Grille de fond
                    CustomPaint(
                      size: Size(constraints.maxWidth, constraints.maxHeight),
                      painter: _GrillePainter(),
                    ),
                    // Routes simulées
                    CustomPaint(
                      size: Size(constraints.maxWidth, constraints.maxHeight),
                      painter: _RoutesPainter(),
                    ),
                    // Dots livreurs
                    ..._livreursCarte.map((l) {
                      final x = (l['x'] as double) * constraints.maxWidth;
                      final y = (l['y'] as double) * constraints.maxHeight;
                      return Positioned(
                        left: x - 6,
                        top: y - 6,
                        child: Column(
                          children: [
                            Container(
                              width: 14,
                              height: 14,
                              decoration: BoxDecoration(
                                color: _couleurDot(l['statut'] as String),
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white, width: 2),
                                boxShadow: [
                                  BoxShadow(
                                    color: _couleurDot(l['statut'] as String).withOpacity(0.4),
                                    blurRadius: 4,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 2),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.85),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                l['nom'] as String,
                                style: const TextStyle(fontSize: 9, color: _primary, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                    // Label Ouagadougou
                    Positioned(
                      bottom: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: _primary.withOpacity(0.85),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text('Ouagadougou',
                            style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          // Légende
          Row(
            children: [
              _legendeDot(_green, 'En livraison (18)'),
              const SizedBox(width: 16),
              _legendeDot(const Color(0xFFEF9F27), 'En pause (3)'),
              const SizedBox(width: 16),
              _legendeDot(const Color(0xFFE24B4A), 'Problème (2)'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _legendeDot(Color couleur, String label) {
    return Row(
      children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: couleur, shape: BoxShape.circle)),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(fontSize: 11, color: Colors.grey[600])),
      ],
    );
  }

  // ─── COMMANDES ─────────────────────────────────────────────────
  Widget _buildCommandes() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Commandes récentes',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: _primary)),
              TextButton(
                onPressed: () {},
                child: const Text('Voir tout', style: TextStyle(fontSize: 12, color: _green)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ..._commandes.map((c) => _ligneCommande(c)),
        ],
      ),
    );
  }

  Widget _ligneCommande(Map<String, dynamic> c) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Text(c['id'] as String,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: _primary)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(c['trajet'] as String,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                    overflow: TextOverflow.ellipsis),
                Text(c['livreur'] as String,
                    style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                    overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: _bgStatut(c['statut'] as String),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(c['statut'] as String,
                style: TextStyle(fontSize: 10, color: _couleurStatut(c['statut'] as String), fontWeight: FontWeight.bold)),
          ),
          const SizedBox(width: 8),
          Text(c['prix'] as String,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: _primary)),
        ],
      ),
    );
  }

  // ─── GRILLE BASSE ──────────────────────────────────────────────
  Widget _buildBottomGrid() {
    return Column(
      children: [
        _buildGraphique(),
        const SizedBox(height: 16),
        _buildUtilisateurs(),
      ],
    );
  }

  // ─── GRAPHIQUE ─────────────────────────────────────────────────
  Widget _buildGraphique() {
    final data = _vueGraphiqueSemaine ? _statsSemaine : _statsMois;
    final maxRev = data.map((d) => d['revenus'] as int).reduce((a, b) => a > b ? a : b).toDouble();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Statistiques',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: _primary)),
              Row(
                children: [
                  _toggleGraphique('Semaine', _vueGraphiqueSemaine, () => setState(() => _vueGraphiqueSemaine = true)),
                  const SizedBox(width: 6),
                  _toggleGraphique('Mois', !_vueGraphiqueSemaine, () => setState(() => _vueGraphiqueSemaine = false)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Légende
          Row(
            children: [
              _legendeBar(_primary, 'Revenus (F)'),
              const SizedBox(width: 16),
              _legendeBar(_green, 'Livraisons'),
            ],
          ),
          const SizedBox(height: 12),
          // Barres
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
                          Container(
                            width: 10,
                            height: hauteurRev.clamp(4, 130),
                            decoration: BoxDecoration(
                              color: _primary,
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
                            ),
                          ),
                          const SizedBox(width: 2),
                          Container(
                            width: 10,
                            height: hauteurLiv.clamp(4, 130),
                            decoration: BoxDecoration(
                              color: _green,
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(d['jour'] as String,
                          style: TextStyle(fontSize: 10, color: Colors.grey[600])),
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
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: couleur, borderRadius: BorderRadius.circular(2)),
        ),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(fontSize: 11, color: Colors.grey[600])),
      ],
    );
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
        child: Text(label,
            style: TextStyle(
              fontSize: 12,
              color: actif ? _primary : Colors.grey,
              fontWeight: actif ? FontWeight.bold : FontWeight.normal,
            )),
      ),
    );
  }

  // ─── UTILISATEURS ──────────────────────────────────────────────
  Widget _buildUtilisateurs() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Gestion utilisateurs',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: _primary)),
          const SizedBox(height: 12),
          // Compteurs rôles
          Row(
            children: [
              _compteurRole('Livreurs', '47', const Color(0xFF0F6E56), const Color(0xFFE1F5EE)),
              const SizedBox(width: 10),
              _compteurRole('Acheteurs', '312', const Color(0xFF3C3489), const Color(0xFFEEEDFE)),
              const SizedBox(width: 10),
              _compteurRole('Vendeurs', '28', const Color(0xFF854F0B), const Color(0xFFFAEEDA)),
            ],
          ),
          const SizedBox(height: 14),
          // En-têtes tableau
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              color: _surface,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Row(
              children: [
                Expanded(flex: 3, child: Text('Nom', style: TextStyle(fontSize: 11, color: Colors.grey[600], fontWeight: FontWeight.bold))),
                Expanded(flex: 2, child: Text('Rôle', style: TextStyle(fontSize: 11, color: Colors.grey[600], fontWeight: FontWeight.bold))),
                Expanded(flex: 2, child: Text('Statut', style: TextStyle(fontSize: 11, color: Colors.grey[600], fontWeight: FontWeight.bold))),
                Expanded(flex: 1, child: Text('Date', style: TextStyle(fontSize: 11, color: Colors.grey[600], fontWeight: FontWeight.bold))),
              ],
            ),
          ),
          // Lignes
          ..._utilisateurs.map((u) => _ligneUtilisateur(u)),
        ],
      ),
    );
  }

  Widget _compteurRole(String label, String valeur, Color textColor, Color bgColor) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(fontSize: 11, color: textColor)),
            const SizedBox(height: 2),
            Text(valeur, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textColor)),
          ],
        ),
      ),
    );
  }

  Widget _ligneUtilisateur(Map<String, dynamic> u) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Colors.grey.shade100)),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Text(u['nom'] as String,
                style: const TextStyle(fontSize: 12), overflow: TextOverflow.ellipsis),
          ),
          Expanded(
            flex: 2,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: _bgRole(u['role'] as String),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(u['role'] as String,
                  style: TextStyle(fontSize: 10, color: _couleurRole(u['role'] as String), fontWeight: FontWeight.bold)),
            ),
          ),
          Expanded(
            flex: 2,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: _bgStatut(u['statut'] as String),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(u['statut'] as String,
                  style: TextStyle(fontSize: 10, color: _couleurStatut(u['statut'] as String), fontWeight: FontWeight.bold),
                  overflow: TextOverflow.ellipsis),
            ),
          ),
          Expanded(
            flex: 1,
            child: Text(u['date'] as String,
                style: TextStyle(fontSize: 11, color: Colors.grey[600])),
          ),
        ],
      ),
    );
  }
}

// ─── PAINTERS ──────────────────────────────────────────────────────
class _GrillePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.grey.withOpacity(0.2)
      ..strokeWidth = 0.5;

    for (int i = 1; i < 4; i++) {
      canvas.drawLine(Offset(0, size.height * i / 4), Offset(size.width, size.height * i / 4), paint);
    }
    for (int i = 1; i < 5; i++) {
      canvas.drawLine(Offset(size.width * i / 5, 0), Offset(size.width * i / 5, size.height), paint);
    }
  }

  @override
  bool shouldRepaint(_) => false;
}

class _RoutesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF1A237E).withOpacity(0.25)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    final path1 = Path()
      ..moveTo(size.width * 0.05, size.height * 0.4)
      ..quadraticBezierTo(size.width * 0.3, size.height * 0.2, size.width * 0.55, size.height * 0.45)
      ..quadraticBezierTo(size.width * 0.75, size.height * 0.65, size.width * 0.95, size.height * 0.5);
    canvas.drawPath(path1, paint);

    final paint2 = Paint()
      ..color = const Color(0xFF00C853).withOpacity(0.25)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    final path2 = Path()
      ..moveTo(size.width * 0.1, size.height * 0.7)
      ..quadraticBezierTo(size.width * 0.4, size.height * 0.5, size.width * 0.65, size.height * 0.75)
      ..quadraticBezierTo(size.width * 0.8, size.height * 0.9, size.width * 0.95, size.height * 0.8);
    canvas.drawPath(path2, paint2);
  }

  @override
  bool shouldRepaint(_) => false;
}
