import 'package:flutter/material.dart';
import 'profil_livreur_screen.dart';
import 'notification_livreur_screen.dart';

import 'chekete/historique_livraison_screen.dart';
import 'chekete/livraison_screen.dart';

class HomeLivreurScreen extends StatefulWidget {
  const HomeLivreurScreen({super.key});

  @override
  State<HomeLivreurScreen> createState() => _HomeLivreurScreenState();
}

class _HomeLivreurScreenState extends State<HomeLivreurScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  // ── Nouvelles variables ──
  bool _isAvailable = true;        // Disponibilité du livreur
  int _nouvellesDemandes = 3;      // Nombre de nouvelles demandes en attente

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fadeAnim =
        CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.15),
      end: Offset.zero,
    ).animate(
        CurvedAnimation(parent: _animController, curve: Curves.easeOut));
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  Widget _decorCircle(double size, Color color) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<Map<String, dynamic>> historiques = [
      {
        'titre': 'Livraison SIAO',
        'date': 'Hier  10:35',
        'montant': '+2500',
        'statut': 'Payé',
      },
      {
        'titre': 'Livraison SAABA',
        'date': 'Hier  9:30',
        'montant': '+3500',
        'statut': 'Payé',
      },
      {
        'titre': 'Livraison ZAD',
        'date': 'Jeudi  8:15',
        'montant': '+1500',
        'statut': 'Payé',
      },
    ];

    return Scaffold(
      bottomNavigationBar: BottomAppBar(
        color: Colors.white.withOpacity(0.92),
        elevation: 10,
        shape: const CircularNotchedRectangle(),
        notchMargin: 8,
        child: SizedBox(
          height: 60,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildNavItem(Icons.home_rounded, 'Home', true, () {}),

              // ── Bouton Livraison avec badge rouge ──
              GestureDetector(
                onTap: () {
                  setState(() => _nouvellesDemandes = 0);
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const LivraisonScreen(),
                    ),
                  );
                },
                behavior: HitTestBehavior.opaque,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.delivery_dining,
                          color: const Color(0xFF9CA3AF),
                          size: 24,
                        ),
                        const Text(
                          'Livraison',
                          style: TextStyle(
                            fontSize: 11,
                            color: Color(0xFF9CA3AF),
                          ),
                        ),
                      ],
                    ),
                    // Badge rouge
                    if (_nouvellesDemandes > 0)
                      Positioned(
                        top: -4,
                        right: -8,
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          decoration: const BoxDecoration(
                            color: Colors.red,
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            '$_nouvellesDemandes',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              const SizedBox(width: 48),

              _buildNavItem(Icons.history, 'Historique', false, () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const HistoriqueLivraisonScreen(),
                  ),
                );
              }),
              _buildNavItem(Icons.person_outline, 'Profil', false, () {
                Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (context) => const ProfilLivreurScreen()));
              }),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {},
        backgroundColor: const Color(0xFF2196F3),
        shape: const CircleBorder(),
        child:
            const Icon(Icons.fingerprint, color: Colors.white, size: 30),
      ),
      floatingActionButtonLocation:
          FloatingActionButtonLocation.centerDocked,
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
          child: Stack(
            children: [
              Positioned(
                top: -60,
                left: -80,
                child: _decorCircle(
                    220, const Color(0xFFB2E8D5).withOpacity(0.35)),
              ),
              Positioned(
                bottom: -40,
                right: -60,
                child: _decorCircle(
                    180, const Color(0xFFB3D9F5).withOpacity(0.3)),
              ),
              Positioned(
                top: 100,
                right: -50,
                child: _decorCircle(
                    130, const Color(0xFFC8F0E0).withOpacity(0.25)),
              ),
              FadeTransition(
                opacity: _fadeAnim,
                child: SlideTransition(
                  position: _slideAnim,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ── Header ──
                        Row(
                          mainAxisAlignment:
                              MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: const [
                                Text(
                                  'Bienvenu, Madi!',
                                  style: TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF1A1A2E),
                                  ),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  'Prêt à se faire de l\'argent ?',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Color(0xFF6B7280),
                                  ),
                                ),
                              ],
                            ),
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [
                                        Color(0xFFE8F5F0),
                                        Color(0xFFF7FBFF)
                                      ],
                                    ),
                                    borderRadius:
                                        BorderRadius.circular(20),
                                  ),
                                  child: Row(
                                    children: const [
                                      Icon(Icons.card_giftcard,
                                          color: Color(0xFF00BFA5),
                                          size: 18),
                                      SizedBox(width: 4),
                                      Text(
                                        'Cadeaux',
                                        style: TextStyle(
                                          color: Color(0xFF00BFA5),
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 10),
                                GestureDetector(
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) => const NotificationLivreurScreen(),
                                      ),
                                    );
                                  },
                                  child: Stack(
                                    children: [
                                      const Icon(
                                          Icons.notifications_outlined,
                                          size: 28,
                                          color: Color(0xFF1A1A2E)),
                                      Positioned(
                                        right: 0,
                                        top: 0,
                                        child: Container(
                                          width: 8,
                                          height: 8,
                                          decoration:
                                              const BoxDecoration(
                                            color: Colors.red,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),

                        const SizedBox(height: 16),

                        // ── Bouton disponibilité ──
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 12),
                          decoration: BoxDecoration(
                            color: _isAvailable
                                ? const Color(0xFF43A047).withOpacity(0.1)
                                : Colors.red.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: _isAvailable
                                  ? const Color(0xFF43A047).withOpacity(0.3)
                                  : Colors.red.withOpacity(0.3),
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: _isAvailable
                                      ? const Color(0xFF43A047)
                                      : Colors.red,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  _isAvailable
                                      ? '🟢 Disponible pour les livraisons'
                                      : '🔴 Indisponible',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                    color: _isAvailable
                                        ? const Color(0xFF43A047)
                                        : Colors.red,
                                  ),
                                ),
                              ),
                              Switch(
                                value: _isAvailable,
                                onChanged: (val) =>
                                    setState(() => _isAvailable = val),
                                activeColor: const Color(0xFF43A047),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 16),

                        // ── Badge nouvelles demandes ──
                        if (_nouvellesDemandes > 0)
                          GestureDetector(
                            onTap: () {
                              setState(() => _nouvellesDemandes = 0);
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const LivraisonScreen(),
                                ),
                              );
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 12),
                              decoration: BoxDecoration(
                                color: Colors.orange.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                    color:
                                        Colors.orange.withOpacity(0.3)),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 32,
                                    height: 32,
                                    decoration: BoxDecoration(
                                      color: Colors.orange,
                                      borderRadius:
                                          BorderRadius.circular(8),
                                    ),
                                    child: Center(
                                      child: Text(
                                        '$_nouvellesDemandes',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  const Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Nouvelles demandes !',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 13,
                                            color: Color(0xFF1A1A2E),
                                          ),
                                        ),
                                        Text(
                                          'Appuyez pour voir les livraisons',
                                          style: TextStyle(
                                              fontSize: 11,
                                              color: Colors.grey),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Icon(Icons.arrow_forward_ios,
                                      size: 14, color: Colors.orange),
                                ],
                              ),
                            ),
                          ),

                        if (_nouvellesDemandes > 0)
                          const SizedBox(height: 16),

                        // ── Carte solde ──
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                Color(0xFF2196F3),
                                Color(0xFF00BFA5)
                              ],
                            ),
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.blue.withOpacity(0.07),
                                blurRadius: 30,
                                offset: const Offset(0, 10),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    '7500 FCFA',
                                    style: TextStyle(
                                      fontSize: 28,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                  Icon(
                                    Icons.grid_view_rounded,
                                    color:
                                        Colors.white.withOpacity(0.7),
                                    size: 28,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                '+3.50% de plus qu\'hier',
                                style: TextStyle(
                                  color: Color(0xFFB3D9F5),
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 16),
                              const Text(
                                'ORANGE MONEY',
                                style: TextStyle(
                                  color: Colors.white60,
                                  fontSize: 11,
                                  letterSpacing: 1.2,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    '56891214',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: 1.5,
                                    ),
                                  ),
                                  ElevatedButton(
                                    onPressed: () {},
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor:
                                          Colors.black.withOpacity(0.2),
                                      foregroundColor: Colors.white,
                                      shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(20),
                                      ),
                                      padding:
                                          const EdgeInsets.symmetric(
                                              horizontal: 20,
                                              vertical: 10),
                                    ),
                                    child: const Text(
                                      'Add money',
                                      style: TextStyle(
                                          fontWeight: FontWeight.w600),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 24),

                        // ── Boutons d'action ──
                        Row(
                          mainAxisAlignment:
                              MainAxisAlignment.spaceAround,
                          children: [
                            _buildActionButton(
                                Icons.sync_rounded, 'En cours'),
                            _buildActionButton(
                                Icons.task_alt_rounded, 'Executer'),
                            _buildActionButton(
                                Icons.account_balance_wallet_outlined,
                                'Retirer'),
                            _buildActionButton(
                                Icons.more_horiz, 'Plus'),
                          ],
                        ),

                        const SizedBox(height: 28),

                        // ── Historiques ──
                        Row(
                          mainAxisAlignment:
                              MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Historiques',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF1A1A2E),
                              ),
                            ),
                            TextButton(
                              onPressed: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        const HistoriqueLivraisonScreen(),
                                  ),
                                );
                              },
                              child: const Text(
                                'Tout voir',
                                style: TextStyle(
                                  color: Color(0xFF2196F3),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 8),

                        ...historiques
                            .map((item) =>
                                _buildHistoriqueItem(item))
                            .toList(),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionButton(IconData icon, String label) {
    return Column(
      children: [
        Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.92),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.blue.withOpacity(0.07),
                blurRadius: 30,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child:
              Icon(icon, color: const Color(0xFF1A1A2E), size: 26),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: const TextStyle(
              fontSize: 12, color: Color(0xFF6B7280)),
        ),
      ],
    );
  }

  Widget _buildHistoriqueItem(Map<String, dynamic> item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(
          horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.92),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withOpacity(0.07),
            blurRadius: 30,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: const Color(0xFFE8F5F0),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.check_circle_outline,
              color: Color(0xFF00BFA5),
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item['titre'],
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    color: Color(0xFF1A1A2E),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  item['date'],
                  style: const TextStyle(
                      fontSize: 12, color: Color(0xFF6B7280)),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                item['montant'],
                style: const TextStyle(
                  color: Color(0xFF00BFA5),
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                item['statut'],
                style: const TextStyle(
                    fontSize: 12, color: Color(0xFF6B7280)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildNavItem(
      IconData icon, String label, bool isActive, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            color: isActive
                ? const Color(0xFF2196F3)
                : const Color(0xFF9CA3AF),
            size: 24,
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: isActive
                  ? const Color(0xFF2196F3)
                  : const Color(0xFF9CA3AF),
              fontWeight:
                  isActive ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }
}
