import 'package:flutter/material.dart';

class Offre {
  final String titre;
  final String description;
  final String recompense;
  final String progression;
  final double pourcentage;
  final IconData icon;
  final Color couleur;
  final bool obtenu;
  final String expire;

  const Offre({
    required this.titre,
    required this.description,
    required this.recompense,
    required this.progression,
    required this.pourcentage,
    required this.icon,
    required this.couleur,
    required this.obtenu,
    required this.expire,
  });
}

class CadeauxScreen extends StatefulWidget {
  const CadeauxScreen({super.key});

  @override
  State<CadeauxScreen> createState() => _CadeauxScreenState();
}

class _CadeauxScreenState extends State<CadeauxScreen> {
  int _ongletIndex = 0;

  final List<Offre> _offres = const [
    Offre(
      titre: 'Parrainage Livreur',
      description:
          'Invite un ami à rejoindre GoDeliver en tant que livreur. Gagne 500 FCFA dès sa première livraison.',
      recompense: '+500 FCFA',
      progression: '0 / 1 ami parrainé',
      pourcentage: 0.0,
      icon: Icons.people_alt_rounded,
      couleur: Color(0xFF7C4DFF),
      obtenu: false,
      expire: 'Sans limite',
    ),
    Offre(
      titre: 'Top Livreur de la Semaine',
      description:
          'Effectue 20 livraisons cette semaine et reçois un bonus spécial.',
      recompense: '+2 000 FCFA',
      progression: '3 / 20 livraisons',
      pourcentage: 0.15,
      icon: Icons.emoji_events_rounded,
      couleur: Color(0xFFFFB300),
      obtenu: false,
      expire: 'Dans 4 jours',
    ),
    Offre(
      titre: 'Note Parfaite',
      description:
          'Obtiens 5 étoiles sur 5 évaluations consécutives et décroche ce bonus.',
      recompense: '+1 000 FCFA',
      progression: '2 / 5 évaluations',
      pourcentage: 0.4,
      icon: Icons.star_rounded,
      couleur: Color(0xFFFF6D00),
      obtenu: false,
      expire: 'Dans 7 jours',
    ),
    Offre(
      titre: 'Objectif du Jour',
      description:
          'Complète 5 livraisons aujourd\'hui avant 18h pour recevoir ton bonus journalier.',
      recompense: '+1 500 FCFA',
      progression: '3 / 5 livraisons',
      pourcentage: 0.6,
      icon: Icons.today_rounded,
      couleur: Color(0xFF2196F3),
      obtenu: false,
      expire: 'Aujourd\'hui 18h',
    ),
    Offre(
      titre: 'Livreur Fidèle',
      description:
          'Tu as cumulé 50 livraisons sur GoDeliver ! Un badge exclusif et un gros bonus t\'attendent.',
      recompense: '+5 000 FCFA + Badge',
      progression: '47 / 50 livraisons',
      pourcentage: 0.94,
      icon: Icons.workspace_premium_rounded,
      couleur: Color(0xFF00BFA5),
      obtenu: false,
      expire: 'Sans limite',
    ),
    Offre(
      titre: 'Première Livraison',
      description:
          'Félicitations pour ta première livraison sur GoDeliver ! Voici ton bonus de bienvenue.',
      recompense: '+1 000 FCFA',
      progression: 'Complété !',
      pourcentage: 1.0,
      icon: Icons.rocket_launch_rounded,
      couleur: Color(0xFF43A047),
      obtenu: true,
      expire: 'Obtenu',
    ),
    Offre(
      titre: 'Sans Incident',
      description:
          '30 jours de livraisons sans réclamation client = bonus de fiabilité.',
      recompense: '+3 000 FCFA',
      progression: '12 / 30 jours',
      pourcentage: 0.4,
      icon: Icons.verified_rounded,
      couleur: Color(0xFF1565C0),
      obtenu: false,
      expire: 'Dans 18 jours',
    ),
    Offre(
      titre: 'Livraison Express',
      description:
          'Livre 10 commandes urgentes en moins de 20 minutes chacune.',
      recompense: '+2 500 FCFA',
      progression: '4 / 10 express',
      pourcentage: 0.4,
      icon: Icons.flash_on_rounded,
      couleur: Color(0xFFE53935),
      obtenu: false,
      expire: 'Dans 14 jours',
    ),
  ];

  List<Offre> get _offresFiltrees {
    if (_ongletIndex == 0) return _offres.where((o) => !o.obtenu).toList();
    if (_ongletIndex == 1) return _offres.where((o) => o.obtenu).toList();
    // En attente : progression 100% mais pas encore créditée
    return _offres.where((o) => !o.obtenu && o.pourcentage >= 1.0).toList();
  }

  @override
  Widget build(BuildContext context) {
    final obtenues = _offres.where((o) => o.obtenu).length;
    final totalGains = _offres
        .where((o) => o.obtenu)
        .map(
          (o) =>
              int.tryParse(o.recompense.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0,
        )
        .fold(0, (a, b) => a + b);

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFEDF6FB),
              Color(0xFFE8F5F0),
              Color(0xFFF7FBFF),
              Color(0xFFEAF7F0),
            ],
            stops: [0.0, 0.35, 0.65, 1.0],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // ── AppBar ──
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 16,
                ),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(
                        Icons.arrow_back_rounded,
                        color: Color(0xFF1A1A2E),
                      ),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const Expanded(
                      child: Text(
                        'Cadeaux & Offres',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1A1A2E),
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    const SizedBox(width: 48),
                  ],
                ),
              ),

              // ── Bannière résumé ──
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF1565C0), Color(0xFF00BFA5)],
                    ),
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF2196F3).withValues(alpha: 0.3),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      // Icône
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.card_giftcard_rounded,
                          color: Colors.white,
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: 16),
                      // Texte
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Mes récompenses',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '$obtenues offre${obtenues > 1 ? 's' : ''} obtenue${obtenues > 1 ? 's' : ''}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Gains
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Text(
                            'Gains totaux',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 11,
                            ),
                          ),
                          Text(
                            '$totalGains FCFA',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // ── Onglets ──
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    _buildOnglet('En cours', 0),
                    const SizedBox(width: 10),
                    _buildOnglet('Obtenues', 1),
                    const SizedBox(width: 10),
                    _buildOnglet('En attente', 2),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // ── Liste offres ──
              Expanded(
                child: _offresFiltrees.isEmpty
                    ? _buildVide()
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        physics: const BouncingScrollPhysics(),
                        itemCount: _offresFiltrees.length,
                        itemBuilder: (context, index) =>
                            _buildCarteOffre(_offresFiltrees[index]),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOnglet(String label, int index) {
    final selected = _ongletIndex == index;
    return GestureDetector(
      onTap: () => setState(() => _ongletIndex = index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        decoration: BoxDecoration(
          gradient: selected
              ? const LinearGradient(
                  colors: [Color(0xFF1565C0), Color(0xFF00BFA5)],
                )
              : null,
          color: selected ? null : Colors.white.withValues(alpha: 0.7),
          borderRadius: BorderRadius.circular(20),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: const Color(0xFF2196F3).withValues(alpha: 0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ]
              : [],
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : const Color(0xFF6B7280),
            fontWeight: selected ? FontWeight.bold : FontWeight.w500,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  Widget _buildCarteOffre(Offre offre) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
        border: offre.obtenu
            ? Border.all(
                color: const Color(0xFF43A047).withValues(alpha: 0.3),
                width: 1.5,
              )
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: offre.couleur.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(offre.icon, color: offre.couleur, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      offre.titre,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: Color(0xFF1A1A2E),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Icon(
                          Icons.access_time_rounded,
                          size: 11,
                          color: offre.obtenu
                              ? const Color(0xFF43A047)
                              : Colors.grey,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          offre.expire,
                          style: TextStyle(
                            fontSize: 10,
                            color: offre.obtenu
                                ? const Color(0xFF43A047)
                                : Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              // Badge récompense
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: offre.obtenu
                        ? [const Color(0xFF43A047), const Color(0xFF66BB6A)]
                        : [offre.couleur, offre.couleur.withValues(alpha: 0.8)],
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  offre.recompense,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Description
          Text(
            offre.description,
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFF6B7280),
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),

          // Barre de progression
          if (!offre.obtenu) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  offre.progression,
                  style: TextStyle(
                    fontSize: 11,
                    color: offre.couleur,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  '${(offre.pourcentage * 100).toInt()}%',
                  style: TextStyle(
                    fontSize: 11,
                    color: offre.couleur,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: offre.pourcentage,
                minHeight: 8,
                backgroundColor: offre.couleur.withValues(alpha: 0.12),
                valueColor: AlwaysStoppedAnimation<Color>(offre.couleur),
              ),
            ),
          ] else
            // Badge obtenu
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFF43A047).withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: const Color(0xFF43A047).withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Icon(
                    Icons.check_circle_rounded,
                    size: 14,
                    color: Color(0xFF43A047),
                  ),
                  SizedBox(width: 6),
                  Text(
                    'Récompense obtenue et créditée !',
                    style: TextStyle(
                      fontSize: 11,
                      color: Color(0xFF43A047),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildVide() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.card_giftcard_rounded, size: 60, color: Colors.grey),
          SizedBox(height: 12),
          Text(
            'Aucune offre obtenue pour l\'instant',
            style: TextStyle(color: Colors.grey, fontSize: 14),
          ),
          SizedBox(height: 4),
          Text(
            'Continue à livrer pour débloquer des cadeaux !',
            style: TextStyle(color: Colors.grey, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
