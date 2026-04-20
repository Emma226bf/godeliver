import 'dart:async';
import 'package:flutter/material.dart';
import 'profil_vendeur_screen.dart';
import 'notification_vendeur_screen.dart';
import 'nouvelle_annonce_screen.dart';
import 'detail_produit_screen.dart';
import 'interface_vendeur_screen.dart';
import 'chekete/liste_livreurs_screen.dart';
import 'chekete/chat_screen.dart';

// ─── Modèles ───────────────────────────────────────────────────────────────
class Product {
  final String name;
  final String category;
  final String price;
  final IconData icon;
  final String emoji;
  final int stock;
  final bool isNew;
  const Product({
    required this.name,
    required this.category,
    required this.price,
    required this.icon,
    required this.emoji,
    required this.stock,
    this.isNew = false,
  });
}

class BannerData {
  final String title;
  final String subtitle;
  final String buttonLabel;
  final List<Color> gradient;
  const BannerData({
    required this.title,
    required this.subtitle,
    required this.buttonLabel,
    required this.gradient,
  });
}

// ─── Écran principal ───────────────────────────────────────────────────────
class HomeVendeurScreen extends StatefulWidget {
  const HomeVendeurScreen({super.key});

  @override
  State<HomeVendeurScreen> createState() => _HomeVendeurScreenState();
}

class _HomeVendeurScreenState extends State<HomeVendeurScreen>
    with TickerProviderStateMixin {
  // ─── Couleurs GoDeliver ────────────────────────────────────────
  static const _blue     = Color(0xFF2196F3);
  static const _teal     = Color(0xFF00BFA5);
  static const _darkBlue = Color(0xFF1565C0);
  static const _bgLight  = Color(0xFFF4F7FB);
  static const _textDark = Color(0xFF1A1A2E);
  static const _textGrey = Color(0xFF6B7280);
  static const _border   = Color(0xFFD1D5DB);

  // ─── État navigation ───────────────────────────────────────────
  int _selectedNavIndex    = 0;
  int _selectedCategoryIndex = 0;

  // ─── Bannières ────────────────────────────────────────────────
  late PageController _bannerController;
  int _currentBanner = 0;
  Timer? _bannerTimer;

  final List<BannerData> _banners = const [
    BannerData(
      title: 'Obtenez votre\nfibre orange à 0f',
      subtitle: 'Offre limitée',
      buttonLabel: 'En savoir plus',
      gradient: [Colors.black, Colors.orange, Colors.orange],
    ),
    BannerData(
      title: 'Réabonnez-vous à CanalBox\ndès 15 000 FCFA',
      subtitle: 'Pour tout réabonnement',
      buttonLabel: 'Voir plus',
      gradient: [Colors.black, Colors.black, Colors.white],
    ),
    BannerData(
      title: 'Nouveautés\nTextile & Mode',
      subtitle: 'Découvrez la collection',
      buttonLabel: 'Voir tout',
      gradient: [Color(0xFF4527A0), Color(0xFF7C4DFF), Color(0xFF9575CD)],
    ),
    BannerData(
      title: 'Vendez plus,\ngagnez plus avec GoDeliver',
      subtitle: 'Rejoignez 500+ vendeurs',
      buttonLabel: 'Commencer',
      gradient: [Color(0xFF2196F3), Color(0xFF00BFA5), Color(0xFF00BFA5)],
    ),
  ];

  // ─── Produits ─────────────────────────────────────────────────
  final List<String> _categories = [
    'Tout', 'Vêtements', 'Textile', 'Aliments', 'Habitation',
  ];

  final List<Product> _products = const [
    Product(
      name: 'Faso Danfani',
      category: 'Textile',
      price: '4 500 F/m',
      icon: Icons.style_rounded,
      emoji: '🧵',
      stock: 24,
      isNew: true,
    ),
    Product(
      name: 'Robe en laine',
      category: 'Vêtements',
      price: '3 000 F',
      icon: Icons.checkroom_rounded,
      emoji: '👗',
      stock: 3,
    ),
    Product(
      name: 'Foutou banane',
      category: 'Aliments',
      price: '2 000 F',
      icon: Icons.restaurant_rounded,
      emoji: '🍌',
      stock: 15,
    ),
    Product(
      name: 'Fauteuil 3 places',
      category: 'Habitation',
      price: '90 000 F',
      icon: Icons.weekend_rounded,
      emoji: '🛋',
      stock: 0,
    ),
  ];

  // ─── Données graphique ─────────────────────────────────────────
  final List<Map<String, dynamic>> _chartData = [
    {'l': 'Lun', 'v': 8500},
    {'l': 'Mar', 'v': 12000},
    {'l': 'Mer', 'v': 7000},
    {'l': 'Jeu', 'v': 15000},
    {'l': 'Ven', 'v': 18500},
    {'l': 'Sam', 'v': 9000},
    {'l': 'Dim', 'v': 4500},
  ];

  late AnimationController _animController;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _fadeAnim =
        CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _animController.forward();

    _bannerController = PageController(viewportFraction: 0.92);
    _bannerTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      final next = (_currentBanner + 1) % _banners.length;
      _bannerController.animateToPage(
        next,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  void dispose() {
    _animController.dispose();
    _bannerController.dispose();
    _bannerTimer?.cancel();
    super.dispose();
  }

  // ─── BUILD ─────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgLight,
      body: FadeTransition(
        opacity: _fadeAnim,
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.only(bottom: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildTopBar(),
                      _buildSearchBar(),
                      const SizedBox(height: 12),
                      _buildKPIs(),
                      const SizedBox(height: 16),
                      _buildBannerCarousel(),
                      const SizedBox(height: 20),
                      _buildActionsRapides(),
                      const SizedBox(height: 20),
                      _buildGraphique(),
                      const SizedBox(height: 20),
                      _buildSectionHeader('Mes produits', onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) =>
                                  const InterfaceVendeurScreen()),
                        );
                      }),
                      const SizedBox(height: 12),
                      _buildCategoryChips(),
                      const SizedBox(height: 12),
                      _buildProductsGrid(),
                      const SizedBox(height: 20),
                      _buildSectionHeader('Commandes récentes',
                          onTap: () {}),
                      const SizedBox(height: 12),
                      _buildCommandes(),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: _buildFab(),
      floatingActionButtonLocation:
          FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: _buildBottomBar(),
    );
  }

  // ─── TOP BAR ───────────────────────────────────────────────────
  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          _iconBtn(Icons.menu_rounded, onTap: () {}),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Boutique Sahel',
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: _textDark)),
                const Text('Vendeur vérifié ✓',
                    style: TextStyle(fontSize: 11, color: _teal)),
              ],
            ),
          ),
          _iconBtn(Icons.notifications_outlined, onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => const NotificationVendeurScreen()),
            );
          }),
          const SizedBox(width: 8),
          _iconBtn(Icons.settings_outlined, onTap: () {}),
        ],
      ),
    );
  }

  // ─── BARRE DE RECHERCHE ────────────────────────────────────────
  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        height: 42,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _border),
        ),
        child: Row(
          children: [
            const SizedBox(width: 12),
            const Icon(Icons.search_rounded, size: 18, color: _textGrey),
            const SizedBox(width: 8),
            const Expanded(
              child: Text('Rechercher dans ma boutique...',
                  style: TextStyle(fontSize: 13, color: _textGrey)),
            ),
            Container(
              margin: const EdgeInsets.all(5),
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: _blue,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text('Filtrer',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  // ─── KPIs ──────────────────────────────────────────────────────
  Widget _buildKPIs() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          _kpiCard('18 500 F', 'Ventes', '+12%', true,
              Icons.payments_outlined),
          const SizedBox(width: 8),
          _kpiCard('7', 'Commandes', '3 nouvelles', true,
              Icons.receipt_outlined),
          const SizedBox(width: 8),
          _kpiCard('4.7 ★', 'Note', '+0.1', true,
              Icons.star_outline_rounded),
        ],
      ),
    );
  }

  Widget _kpiCard(String val, String label, String sub, bool up,
      IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 16, color: _blue),
            const SizedBox(height: 6),
            Text(val,
                style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: _textDark)),
            Text(label,
                style: const TextStyle(
                    fontSize: 10, color: _textGrey)),
            const SizedBox(height: 2),
            Text(sub,
                style: TextStyle(
                    fontSize: 10,
                    color: up
                        ? const Color(0xFF3B6D11)
                        : const Color(0xFFA32D2D))),
          ],
        ),
      ),
    );
  }

  // ─── BANNIÈRES ─────────────────────────────────────────────────
  Widget _buildBannerCarousel() {
    return Column(
      children: [
        SizedBox(
          height: 140,
          child: PageView.builder(
            controller: _bannerController,
            itemCount: _banners.length,
            physics: const BouncingScrollPhysics(),
            onPageChanged: (i) => setState(() => _currentBanner = i),
            itemBuilder: (_, i) => _buildBannerSlide(_banners[i]),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(_banners.length, (i) {
            final active = i == _currentBanner;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: active ? 22 : 7,
              height: 7,
              decoration: BoxDecoration(
                color: active
                    ? _banners[_currentBanner].gradient[1]
                    : const Color(0xFFBBCCDD),
                borderRadius: BorderRadius.circular(4),
              ),
            );
          }),
        ),
      ],
    );
  }

  Widget _buildBannerSlide(BannerData b) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: b.gradient,
          ),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            Positioned(
              right: -25, top: -25,
              child: Container(
                width: 130, height: 130,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withOpacity(0.09),
                ),
              ),
            ),
            Positioned(
              right: 15, bottom: -35,
              child: Container(
                width: 95, height: 95,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withOpacity(0.06),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: 22, vertical: 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(b.subtitle,
                          style: TextStyle(
                              color: Colors.white.withOpacity(0.75),
                              fontSize: 11,
                              fontWeight: FontWeight.w500)),
                      const SizedBox(height: 4),
                      Text(b.title,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15.5,
                              fontWeight: FontWeight.bold,
                              height: 1.35)),
                    ],
                  ),
                  GestureDetector(
                    onTap: () {},
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 7),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(b.buttonLabel,
                          style: TextStyle(
                              color: b.gradient[0],
                              fontSize: 12,
                              fontWeight: FontWeight.w700)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── ACTIONS RAPIDES ───────────────────────────────────────────
  Widget _buildActionsRapides() {
    final actions = [
      {
        'label': 'Ajouter\nproduit',
        'icon': Icons.add_box_outlined,
        'bg': const Color(0xFFE6F1FB),
        'color': _blue,
        'onTap': () => Navigator.push(context,
            MaterialPageRoute(
                builder: (_) => const NouvelleAnnonceScreen())),
      },
      {
        'label': 'Mes\nstocks',
        'icon': Icons.inventory_2_outlined,
        'bg': const Color(0xFFEAF3DE),
        'color': const Color(0xFF3B6D11),
        'onTap': () => Navigator.push(context,
            MaterialPageRoute(
                builder: (_) => const InterfaceVendeurScreen())),
      },
      {
        'label': 'Promo-\ntions',
        'icon': Icons.local_offer_outlined,
        'bg': const Color(0xFFFAEEDA),
        'color': const Color(0xFF854F0B),
        'onTap': () {},
      },
      {
        'label': 'Statis-\ntiques',
        'icon': Icons.bar_chart_rounded,
        'bg': const Color(0xFFFCEBEB),
        'color': const Color(0xFFA32D2D),
        'onTap': () {},
      },
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader('Actions rapides', onTap: null),
          const SizedBox(height: 10),
          Row(
            children: actions.map((a) {
              return Expanded(
                child: GestureDetector(
                  onTap: a['onTap'] as VoidCallback?,
                  child: Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: a['bg'] as Color,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(a['icon'] as IconData,
                              color: a['color'] as Color, size: 20),
                        ),
                        const SizedBox(height: 6),
                        Text(a['label'] as String,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                fontSize: 10, color: _textGrey)),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  // ─── GRAPHIQUE ─────────────────────────────────────────────────
  Widget _buildGraphique() {
    final maxVal = _chartData
        .map((d) => d['v'] as int)
        .reduce((a, b) => a > b ? a : b)
        .toDouble();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('74 500 F',
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: _textDark)),
                    const Text('Revenus cette semaine',
                        style:
                            TextStyle(fontSize: 11, color: _textGrey)),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: _blue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text('Semaine',
                      style: TextStyle(
                          color: _blue,
                          fontSize: 11,
                          fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 80,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: _chartData.map((d) {
                  final h = ((d['v'] as int) / maxVal * 70).clamp(4.0, 70.0);
                  return Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Container(
                          height: h,
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          decoration: BoxDecoration(
                            color: _blue,
                            borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(4)),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(d['l'] as String,
                            style: const TextStyle(
                                fontSize: 9, color: _textGrey)),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── CATÉGORIES ────────────────────────────────────────────────
  Widget _buildCategoryChips() {
    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        physics: const BouncingScrollPhysics(),
        itemCount: _categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final selected = i == _selectedCategoryIndex;
          return GestureDetector(
            onTap: () => setState(() => _selectedCategoryIndex = i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              padding: const EdgeInsets.symmetric(
                  horizontal: 16, vertical: 7),
              decoration: BoxDecoration(
                color: selected ? _blue : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                    color: selected ? _blue : _border),
              ),
              child: Text(_categories[i],
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: selected
                          ? FontWeight.w600
                          : FontWeight.w400,
                      color:
                          selected ? Colors.white : _textGrey)),
            ),
          );
        },
      ),
    );
  }

  // ─── GRILLE PRODUITS ───────────────────────────────────────────
  Widget _buildProductsGrid() {
    final List<Color> bgColors = [
      const Color(0xFFE6F1FB),
      const Color(0xFFEAF3DE),
      const Color(0xFFFAEEDA),
      const Color(0xFFFCEBEB),
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: GridView.builder(
        physics: const NeverScrollableScrollPhysics(),
        shrinkWrap: true,
        itemCount: _products.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: 0.82,
        ),
        itemBuilder: (_, i) {
          final p = _products[i];
          final bg = bgColors[i % bgColors.length];

          String? badgeText;
          Color? badgeColor;
          Color? badgeBg;
          if (p.isNew) {
            badgeText = 'Nouveau';
            badgeColor = const Color(0xFF3B6D11);
            badgeBg    = const Color(0xFFEAF3DE);
          } else if (p.stock == 0) {
            badgeText = 'Rupture';
            badgeColor = const Color(0xFFA32D2D);
            badgeBg    = const Color(0xFFFCEBEB);
          } else if (p.stock <= 5) {
            badgeText = 'Stock: ${p.stock}';
            badgeColor = const Color(0xFF854F0B);
            badgeBg    = const Color(0xFFFAEEDA);
          }

          return Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Image zone
                Expanded(
                  child: Stack(
                    children: [
                      Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: bg,
                          borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(14)),
                        ),
                        child: Center(
                          child: Text(p.emoji,
                              style: const TextStyle(fontSize: 40)),
                        ),
                      ),
                      if (badgeText != null)
                        Positioned(
                          top: 6, left: 6,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: badgeBg,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(badgeText,
                                style: TextStyle(
                                    fontSize: 9,
                                    color: badgeColor,
                                    fontWeight: FontWeight.bold)),
                          ),
                        ),
                      // Bouton modifier
                      Positioned(
                        top: 6, right: 6,
                        child: GestureDetector(
                          onTap: () {},
                          child: Container(
                            width: 26, height: 26,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                  color: Colors.grey.shade300),
                            ),
                            child: const Icon(Icons.edit_outlined,
                                size: 14, color: _textGrey),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                // Infos
                Padding(
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.category,
                          style: const TextStyle(
                              fontSize: 10, color: _textGrey)),
                      const SizedBox(height: 2),
                      Text(p.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: _textDark)),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment:
                            MainAxisAlignment.spaceBetween,
                        children: [
                          Text(p.price,
                              style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: _blue)),
                          GestureDetector(
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => DetailProduitScreen(
                                  productName: p.name,
                                  productPrice: p.price,
                                  category: p.category,
                                  icon: p.icon,
                                ),
                              ),
                            ),
                            child: Container(
                              width: 26, height: 26,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                    colors: [_blue, _teal]),
                                borderRadius:
                                    BorderRadius.circular(8),
                              ),
                              child: const Icon(Icons.arrow_forward,
                                  color: Colors.white, size: 14),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  // ─── COMMANDES ─────────────────────────────────────────────────
  Widget _buildCommandes() {
    final commandes = [
      {'initiales': 'KI', 'nom': 'Konaté Issa',    'prod': 'Faso Danfani x2',    'prix': '9 000 F',  'statut': 'Nouvelle',  'bg': const Color(0xFFE6F1FB), 'cl': _blue},
      {'initiales': 'TF', 'nom': 'Traoré Fatou',   'prod': 'Robe en laine x1',   'prix': '3 000 F',  'statut': 'En prépa',  'bg': const Color(0xFFFAEEDA), 'cl': const Color(0xFF854F0B)},
      {'initiales': 'DH', 'nom': 'Diallo Hamidou', 'prod': 'Foutou banane x3',   'prix': '6 000 F',  'statut': 'Livré',     'bg': const Color(0xFFEAF3DE), 'cl': const Color(0xFF3B6D11)},
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: commandes.map((c) {
          Color statusBg;
          Color statusColor;
          switch (c['statut']) {
            case 'Nouvelle':  statusBg = const Color(0xFFE6F1FB); statusColor = _blue; break;
            case 'En prépa':  statusBg = const Color(0xFFFAEEDA); statusColor = const Color(0xFF854F0B); break;
            default:          statusBg = const Color(0xFFEAF3DE); statusColor = const Color(0xFF3B6D11);
          }
          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(
                horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: c['bg'] as Color,
                  child: Text(c['initiales'] as String,
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: c['cl'] as Color)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(c['nom'] as String,
                          style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: _textDark)),
                      Text(c['prod'] as String,
                          style: const TextStyle(
                              fontSize: 11, color: _textGrey),
                          overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(c['prix'] as String,
                        style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: _textDark)),
                    const SizedBox(height: 3),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: statusBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(c['statut'] as String,
                          style: TextStyle(
                              fontSize: 10,
                              color: statusColor,
                              fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  // ─── HELPERS ───────────────────────────────────────────────────
  Widget _buildSectionHeader(String title,
      {required VoidCallback? onTap}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title,
              style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: _textDark)),
          if (onTap != null)
            GestureDetector(
              onTap: onTap,
              child: const Text('Voir tout',
                  style: TextStyle(fontSize: 12, color: _blue)),
            ),
        ],
      ),
    );
  }

  Widget _iconBtn(IconData icon, {required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 38, height: 38,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Icon(icon, size: 20, color: _textDark),
      ),
    );
  }

  // ─── FAB ───────────────────────────────────────────────────────
  Widget _buildFab() {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => const NouvelleAnnonceScreen()),
      ),
      child: Container(
        width: 54, height: 54,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_blue, _teal],
          ),
        ),
        child: const Icon(Icons.add, color: Colors.white, size: 28),
      ),
    );
  }

  // ─── BOTTOM BAR ────────────────────────────────────────────────
  Widget _buildBottomBar() {
    final items = [
      (Icons.home_rounded, 'Accueil'),
      (Icons.inventory_2_outlined, 'Produits'),
      (Icons.chat_rounded, 'Messages'),
      (Icons.person_rounded, 'Profil'),
    ];

    return BottomAppBar(
      shape: const CircularNotchedRectangle(),
      notchMargin: 8,
      color: _darkBlue,
      elevation: 0,
      child: SizedBox(
        height: 60,
        child: Row(
          children: [
            ...items.sublist(0, 2).asMap().entries.map((e) {
              return Expanded(
                  child: _navItem(e.value.$1, e.value.$2, e.key));
            }),
            const Expanded(child: SizedBox()),
            ...items.sublist(2).asMap().entries.map((e) {
              return Expanded(
                  child: _navItem(e.value.$1, e.value.$2, e.key + 2));
            }),
          ],
        ),
      ),
    );
  }

  Widget _navItem(IconData icon, String label, int index) {
    final selected = _selectedNavIndex == index;
    return GestureDetector(
      onTap: () {
        setState(() => _selectedNavIndex = index);
        switch (index) {
          case 1:
            Navigator.push(context,
                MaterialPageRoute(
                    builder: (_) => const InterfaceVendeurScreen()));
            break;
          case 2:
            Navigator.push(context,
                MaterialPageRoute(
                    builder: (_) => const ChatScreen(
                      nomInterlocuteur: 'Support GoDeliver',
                      interlocuteurDisponible: true,
                    )
                )
            );
            break;
          case 3:
            Navigator.push(context,
                MaterialPageRoute(
                    builder: (_) => const ProfilVendeurScreen()));
            break;
        }
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon,
              color: selected
                  ? Colors.white
                  : Colors.white.withOpacity(0.55),
              size: 22),
          const SizedBox(height: 2),
          Text(label,
              style: TextStyle(
                  fontSize: 10,
                  fontWeight:
                      selected ? FontWeight.w600 : FontWeight.w400,
                  color: selected
                      ? Colors.white
                      : Colors.white.withOpacity(0.55))),
        ],
      ),
    );
  }
}
