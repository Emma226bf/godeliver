import 'dart:async';
import 'package:flutter/material.dart';
import 'profil_vendeur_screen.dart';
import 'profil_acheteur_screen.dart';
import 'detail_produit_screen.dart';
import 'panier_screen.dart';
import 'chekete/liste_livreurs_screen.dart';
import 'inscription_livreur_screen.dart';
import 'inscription_vendeur_screen.dart';

// ─── Modèle produit ──────────────────────────────────────────────────────────
class Product {
  final String name;
  final String category;
  final String price;
  final IconData icon;
  const Product({
    required this.name,
    required this.category,
    required this.price,
    required this.icon,
  });
}

// ─── Écran principal ─────────────────────────────────────────────────────────
class HomeAcheteurScreen extends StatefulWidget {
  const HomeAcheteurScreen({super.key});

  @override
  State<HomeAcheteurScreen> createState() => _HomeAcheteurScreenState();
}

// ─── Modèle bannière ────────────────────────────────────────────────────────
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

class _HomeAcheteurScreenState extends State<HomeAcheteurScreen>
    with TickerProviderStateMixin {
  int _selectedNavIndex = 0;
  int _selectedCategoryIndex = 0;
  int _cartCount = 0;

  // ── Carousel bannières ──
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
      title: 'Reabonnez-vous a votre fibre CanalBox \ndès 15 000 FCFA',
      subtitle: 'Pour tout reabonnement',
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
      title: 'Nouveautés\nTextile & Mode',
      subtitle: 'Découvrez la collection',
      buttonLabel: 'Voir tout',
      gradient: [Color(0xFF4527A0), Color(0xFF7C4DFF), Color(0xFF9575CD)],
    ),
  ];

  late AnimationController _animController;
  late Animation<double> _fadeAnim;

  // ── Palettes ──
  static const _blue = Color(0xFF2196F3);
  static const _teal = Color(0xFF00BFA5);
  static const _bgLight = Color(0xFFF4F7FB);
  static const _textDark = Color(0xFF1A1A2E);
  static const _textGrey = Color(0xFF6B7280);
  static const _border = Color(0xFFD1D5DB);

  final List<String> _categories = [
    'Tout',
    'Vêtements',
    'Électro-ménager',
    'Textile',
    'Aliments',
  ];

  final List<Product> _products = const [
    Product(
      name: 'Faso Danfani',
      category: 'Textile',
      price: '4 500 FCFA/m',
      icon: Icons.style_rounded,
    ),
    Product(
      name: 'Robe en laine',
      category: 'Vêtements',
      price: '3 000 FCFA',
      icon: Icons.checkroom_rounded,
    ),
    Product(
      name: 'Foutou banane',
      category: 'Aliments',
      price: '2 000 FCFA',
      icon: Icons.restaurant_rounded,
    ),
    Product(
      name: 'Fauteuils 3 places',
      category: 'Habitation',
      price: '90 000 FCFA',
      icon: Icons.weekend_rounded,
    ),
  ];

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

  // ─── BUILD ────────────────────────────────────────────────────────────────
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
                      const SizedBox(height: 16),
                      _buildBannerCarousel(),
                      const SizedBox(height: 20),
                      _buildDevenirCard(), // ← NOUVEAU
                      const SizedBox(height: 24),
                      _buildSectionTitle('Catégories'),
                      const SizedBox(height: 12),
                      _buildCategoryChips(),
                      const SizedBox(height: 24),
                      _buildSectionTitle('Populaires'),
                      const SizedBox(height: 12),
                      _buildProductsGrid(),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: _buildFabCart(),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: _buildBottomBar(),
    );
  }

  // ─── NOUVEAU : Card "Devenir livreur / vendeur" ───────────────────────────
  Widget _buildDevenirCard() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF1565C0), Color(0xFF00BFA5)],
          ),
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: _blue.withOpacity(0.3),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            // Cercles décoratifs
            Positioned(
              right: -20,
              top: -20,
              child: Container(
                width: 110,
                height: 110,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withOpacity(0.07),
                ),
              ),
            ),
            Positioned(
              right: 30,
              bottom: -30,
              child: Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withOpacity(0.05),
                ),
              ),
            ),
            // Contenu
            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.rocket_launch_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Text(
                        'Rejoignez GoDeliver !',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Gagnez de l\'argent en livrant ou en vendant vos produits.',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.85),
                      fontSize: 12.5,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      // Bouton Livreur
                      Expanded(
                        child: GestureDetector(
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  const InscriptionLivreurScreen(),
                            ),
                          ),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.1),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: const [
                                Icon(Icons.delivery_dining_rounded,
                                    color: Color(0xFF1565C0), size: 18),
                                SizedBox(width: 6),
                                Text(
                                  'Livreur',
                                  style: TextStyle(
                                    color: Color(0xFF1565C0),
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      // Bouton Vendeur
                      Expanded(
                        child: GestureDetector(
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  const InscriptionVendeurScreen(),
                            ),
                          ),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.1),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: const [
                                Icon(Icons.storefront_rounded,
                                    color: Color(0xFF00BFA5), size: 18),
                                SizedBox(width: 6),
                                Text(
                                  'Vendeur',
                                  style: TextStyle(
                                    color: Color(0xFF00BFA5),
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                  ),
                                ),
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

  // ─── Top Bar ──────────────────────────────────────────────────────────────
  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _iconButton(Icons.menu_rounded, onTap: () {}),
          const Text(
            'GoDeliver',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: _blue,
              letterSpacing: 0.3,
            ),
          ),
          _iconButton(Icons.search_rounded, onTap: () {}),
        ],
      ),
    );
  }

  Widget _iconButton(IconData icon, {required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Icon(icon, size: 20, color: _textDark),
      ),
    );
  }

  // ─── Carousel de bannières ────────────────────────────────────────────────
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
          boxShadow: [
            BoxShadow(
              color: b.gradient[1].withOpacity(0.35),
              blurRadius: 18,
              offset: const Offset(0, 7),
            ),
          ],
        ),
        child: Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            Positioned(
              right: -25,
              top: -25,
              child: Container(
                width: 130,
                height: 130,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withOpacity(0.09),
                ),
              ),
            ),
            Positioned(
              right: 15,
              bottom: -35,
              child: Container(
                width: 95,
                height: 95,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withOpacity(0.06),
                ),
              ),
            ),
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        b.subtitle,
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.75),
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 0.4,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        b.title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15.5,
                          fontWeight: FontWeight.bold,
                          height: 1.35,
                        ),
                      ),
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
                      child: Text(
                        b.buttonLabel,
                        style: TextStyle(
                          color: b.gradient[0],
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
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

  // ─── Titre de section ─────────────────────────────────────────────────────
  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: _textDark,
        ),
      ),
    );
  }

  // ─── Chips catégories ─────────────────────────────────────────────────────
  Widget _buildCategoryChips() {
    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        physics: const BouncingScrollPhysics(),
        itemCount: _categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (_, i) {
          final selected = i == _selectedCategoryIndex;
          return GestureDetector(
            onTap: () => setState(() => _selectedCategoryIndex = i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeInOut,
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
              decoration: BoxDecoration(
                gradient: selected
                    ? const LinearGradient(
                        colors: [_blue, Color(0xFF42A5F5)],
                      )
                    : null,
                color: selected ? null : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: selected ? Colors.transparent : _border,
                  width: 1,
                ),
                boxShadow: selected
                    ? [
                        BoxShadow(
                          color: _blue.withOpacity(0.25),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ]
                    : [],
              ),
              child: Text(
                _categories[i],
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  color: selected ? Colors.white : _textGrey,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ─── Grille produits ──────────────────────────────────────────────────────
  Widget _buildProductsGrid() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: GridView.builder(
        physics: const NeverScrollableScrollPhysics(),
        shrinkWrap: true,
        itemCount: _products.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 14,
          mainAxisSpacing: 14,
          childAspectRatio: 0.82,
        ),
        itemBuilder: (_, i) => _buildProductCard(_products[i]),
      ),
    );
  }

  Widget _buildProductCard(Product p) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                color: Color(0xFFF0F6FF),
                borderRadius:
                    BorderRadius.vertical(top: Radius.circular(16)),
              ),
              child: Center(
                child:
                    Icon(p.icon, size: 52, color: _blue.withOpacity(0.55)),
              ),
            ),
          ),
          Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      p.category,
                      style: const TextStyle(
                        fontSize: 11,
                        color: _textGrey,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => DetailProduitScreen(
                              productName: p.name,
                              productPrice: p.price,
                              category: p.category,
                              icon: p.icon,
                            ),
                          ),
                        );
                      },
                      child: const Icon(
                        Icons.more_horiz,
                        size: 18,
                        color: _textGrey,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  p.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                    color: _textDark,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        p.price,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: _textDark,
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => setState(() => _cartCount++),
                      child: Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [_blue, _teal],
                          ),
                          borderRadius: BorderRadius.circular(10),
                          boxShadow: [
                            BoxShadow(
                              color: _blue.withOpacity(0.3),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.shopping_cart_rounded,
                          color: Colors.white,
                          size: 15,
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
    );
  }

  // ─── FAB panier ───────────────────────────────────────────────────────────
  Widget _buildFabCart() {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const PanierScreen()),
        );
      },
      child: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_blue, _teal],
          ),
          boxShadow: [
            BoxShadow(
              color: _blue.withOpacity(0.4),
              blurRadius: 14,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            const Icon(Icons.shopping_bag_rounded,
                color: Colors.white, size: 26),
            if (_cartCount > 0)
              Positioned(
                top: 6,
                right: 6,
                child: Container(
                  width: 16,
                  height: 16,
                  decoration: const BoxDecoration(
                    color: Colors.redAccent,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      '$_cartCount',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ─── Bottom Navigation Bar ────────────────────────────────────────────────
  Widget _buildBottomBar() {
    final items = [
      (Icons.home_rounded, 'Accueil'),
      (Icons.people_rounded, 'Livreurs'),
      (Icons.notifications_rounded, 'Alertes'),
      (Icons.person_rounded, 'Profil'),
    ];

    return BottomAppBar(
      shape: const CircularNotchedRectangle(),
      notchMargin: 8,
      color: const Color(0xFF1565C0),
      elevation: 0,
      child: SizedBox(
        height: 60,
        child: Row(
          children: [
            ...items.sublist(0, 2).asMap().entries.map((e) {
              final idx = e.key;
              final item = e.value;
              return Expanded(child: _navItem(item.$1, item.$2, idx));
            }),
            const Expanded(child: SizedBox()),
            ...items.sublist(2).asMap().entries.map((e) {
              final idx = e.key + 2;
              final item = e.value;
              return Expanded(child: _navItem(item.$1, item.$2, idx));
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
        switch (index) {
          case 0:
            setState(() => _selectedNavIndex = index);
            break;
          case 1:
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const ListeLivreursScreen(),
              ),
            );
            setState(() => _selectedNavIndex = index);
            break;
          case 2:
            setState(() => _selectedNavIndex = index);
            break;
          case 3:
            Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (context) => const ProfilAcheteurScreen()),
            );
            break;
          default:
            setState(() => _selectedNavIndex = index);
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: selected
                  ? Colors.white
                  : Colors.white.withOpacity(0.55),
              size: 22,
            ),
            const SizedBox(height: 2),
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 200),
              style: TextStyle(
                fontSize: 10,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                color: selected
                    ? Colors.white
                    : Colors.white.withOpacity(0.55),
              ),
              child: Text(label),
            ),
          ],
        ),
      ),
    );
  }
}
