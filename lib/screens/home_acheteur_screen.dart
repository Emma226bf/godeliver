import 'dart:async';
import 'package:flutter/material.dart';
import 'profil_acheteur_screen.dart';
import 'detail_produit_screen.dart';
import 'panier_screen.dart';
import 'liste_livreurs_screen.dart';
import 'inscription_livreur_screen.dart';
import 'inscription_vendeur_screen.dart';
import 'alerte_screen.dart';
import 'nouvelle_livraison_screen.dart';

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

/// Minimum d’entrées catalogue par étiquette réelle (hors « Tout »).
const int kMinArticlesParCategorie = 10;

List<Product> buildCatalogueAcheteurDemo() {
  const vetements = [
    ('Bazin richesse doré', '45 000 FCFA'),
    ('Pagne Wax Vlisco', '9 500 FCFA'),
    ('Boubou cérémonie', '38 000 FCFA'),
    ('Polo coton premium', '11 000 FCFA'),
    ('Jean coupe slim', '17 500 FCFA'),
    ('Robe dentelle soirée', '22 900 FCFA'),
    ('Costume trois pièces', '95 000 FCFA'),
    ('Sneakers sport confort', '15 200 FCFA'),
    ('Sandales cuir artisanal', '8 750 FCFA'),
    ('Chemise popeline', '13 400 FCFA'),
  ];
  const electro = [
    ('Réfrigérateur 210 L', '185 000 FCFA'),
    ('Cuisinière gaz 4 feux', '52 000 FCFA'),
    ('Micro-ondes solo 20 L', '28 500 FCFA'),
    ('Blender professionnel 750 W', '31 000 FCFA'),
    ('Fer à vapeur céramique', '9 200 FCFA'),
    ('Ventilateur sur pied', '16 800 FCFA'),
    ('Bouilloire inox', '7 400 FCFA'),
    ('Hotte aspirante 60 cm', '44 000 FCFA'),
    ('Presse-agrumes électrique', '12 100 FCFA'),
    ('Grille-pain deux fentes', '6 900 FCFA'),
  ];
  const textile = [
    ('Faso Danfani artisanal', '4 800 FCFA/m'),
    ('Jacquard floral', '6 200 FCFA/m'),
    ('Bazin glacé uni rouge', '5 900 FCFA/m'),
    ('Voilage léger premium', '3 100 FCFA/m'),
    ('Popeline coton blanc', '2 850 FCFA/m'),
    ('Polyester doublé satin', '4 200 FCFA/m'),
    ('Lin naturel écru', '7 900 FCFA/m'),
    ('Toile polycoton', '2 400 FCFA/m'),
    ('Wax hollandais', '13 500 FCFA/m'),
    ('Brocart traditionnel', '9 750 FCFA/m'),
  ];
  const aliments = [
    ('Foutou placali (sachet)', '2 200 FCFA'),
    ('Riz parfumé Jasmine', '24 500 FCFA'),
    ('Huile rouge 5 L', '18 750 FCFA'),
    ('Couscous moyen 1 kg', '1 950 FCFA'),
    ('Haricots rouges secs 1 kg', '2 500 FCFA'),
    ('Tomates pelées boîte', '950 FCFA'),
    ('Lait évaporé lot de 12', '6 400 FCFA'),
    ('Pâte d’arachide pot', '2 850 FCFA'),
    ('Gari tamisé 2 kg', '3 700 FCFA'),
    ('Poisson fumée caisse', '14 900 FCFA'),
  ];

  final vIcons = [
    Icons.checkroom_rounded,
    Icons.style_rounded,
    Icons.dry_cleaning,
    Icons.shopping_bag_outlined,
    Icons.face_6_outlined,
    Icons.face_3_outlined,
    Icons.checkroom_outlined,
    Icons.face_outlined,
    Icons.dry_cleaning_outlined,
    Icons.check_circle_outline,
  ];
  final eIcons = [
    Icons.kitchen,
    Icons.blender_outlined,
    Icons.microwave,
    Icons.local_fire_department_outlined,
    Icons.iron_outlined,
    Icons.tv,
    Icons.coffee_outlined,
    Icons.electrical_services,
    Icons.ac_unit_outlined,
    Icons.kitchen_outlined,
  ];
  final tIcons = [
    Icons.style_rounded,
    Icons.texture,
    Icons.grid_view_rounded,
    Icons.dashboard_customize_outlined,
    Icons.layers_outlined,
    Icons.polyline,
    Icons.brush_outlined,
    Icons.collections_bookmark_outlined,
    Icons.view_quilt_outlined,
    Icons.inventory_2_outlined,
  ];
  final aIcons = [
    Icons.restaurant_rounded,
    Icons.breakfast_dining_rounded,
    Icons.lunch_dining_rounded,
    Icons.ramen_dining_rounded,
    Icons.icecream_rounded,
    Icons.local_cafe_rounded,
    Icons.bakery_dining_rounded,
    Icons.liquor_rounded,
    Icons.set_meal_rounded,
    Icons.grass_rounded,
  ];

  List<Product> fromPairs(
    String cat,
    List<(String name, String price)> pairs,
    List<IconData> icons,
  ) {
    assert(pairs.length >= kMinArticlesParCategorie);
    return [
      for (var i = 0; i < pairs.length; i++)
        Product(
          name: pairs[i].$1,
          category: cat,
          price: pairs[i].$2,
          icon: icons[i % icons.length],
        ),
    ];
  }

  return [
    ...fromPairs('Vêtements', vetements, vIcons),
    ...fromPairs('Électro-ménager', electro, eIcons),
    ...fromPairs('Textile', textile, tIcons),
    ...fromPairs('Aliments', aliments, aIcons),
  ];
}

class HomeAcheteurScreen extends StatefulWidget {
  const HomeAcheteurScreen({super.key, this.initialCategory});

  /// Doit correspondre à un libellé de chip (ex. « Textile »).
  final String? initialCategory;

  @override
  State<HomeAcheteurScreen> createState() => _HomeAcheteurScreenState();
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

class _HomeAcheteurScreenState extends State<HomeAcheteurScreen>
    with TickerProviderStateMixin {
  int _selectedNavIndex = 0;
  int _selectedCategoryIndex = 0;
  int get _cartCount => globalCartItems.fold(0, (sum, item) => sum + item.quantity);

  // ── Card dismissible ──
  bool _showDevenirCard = true;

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

  late final List<Product> _products = buildCatalogueAcheteurDemo();

  @override
  void initState() {
    super.initState();
    final preset = widget.initialCategory;
    if (preset != null) {
      final i = _categories.indexOf(preset);
      if (i >= 0) _selectedCategoryIndex = i;
    }
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _fadeAnim = CurvedAnimation(parent: _animController, curve: Curves.easeOut);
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

  List<Product> _visibleProducts() {
    final label = _categories[_selectedCategoryIndex];
    if (label == 'Tout') return List<Product>.from(_products);
    return _products.where((p) => p.category == label).toList();
  }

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
                      // Card dismissible — visible seulement si pas fermée
                      if (_showDevenirCard) _buildDevenirCard(),
                      if (_showDevenirCard) const SizedBox(height: 20),
                      _buildDemandeLivraisonCard(),
                      const SizedBox(height: 24),
                      _buildSectionTitle(
                        'Catégories (${_categories.where((String c) => c != 'Tout').length})',
                      ),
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

  // ─── Card dismissible "Devenir livreur/vendeur" ───────────────────────────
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

            // Contenu principal
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 18, 48, 18),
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
                              builder: (_) => const InscriptionLivreurScreen(),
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
                                Icon(
                                  Icons.delivery_dining_rounded,
                                  color: Color(0xFF1565C0),
                                  size: 18,
                                ),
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
                              builder: (_) => const InscriptionVendeurScreen(),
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
                                Icon(
                                  Icons.storefront_rounded,
                                  color: Color(0xFF00BFA5),
                                  size: 18,
                                ),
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

            // ── Bouton ✕ pour fermer ──
            Positioned(
              top: 8,
              right: 8,
              child: GestureDetector(
                onTap: () => setState(() => _showDevenirCard = false),
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.close_rounded,
                    color: Colors.white,
                    size: 16,
                  ),
                ),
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

  // ─── Carousel ─────────────────────────────────────────────────────────────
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
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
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
                        horizontal: 14,
                        vertical: 7,
                      ),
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
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
              decoration: BoxDecoration(
                gradient: selected
                    ? const LinearGradient(colors: [_blue, Color(0xFF42A5F5)])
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

  Widget _buildProductsGrid() {
    final visible = _visibleProducts();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: visible.isEmpty
          ? Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _border.withOpacity(0.6)),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.shopping_bag_outlined,
                    size: 40,
                    color: _textGrey.withOpacity(0.5),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Aucun produit dans « ${_categories[_selectedCategoryIndex]} » pour le moment.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13.5,
                      color: _textGrey.withOpacity(0.95),
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            )
          : GridView.builder(
              physics: const NeverScrollableScrollPhysics(),
              shrinkWrap: true,
              itemCount: visible.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 14,
                mainAxisSpacing: 14,
                childAspectRatio: 0.82,
              ),
              itemBuilder: (_, i) => _buildProductCard(visible[i]),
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
                borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
              ),
              child: Center(
                child: Icon(p.icon, size: 52, color: _blue.withOpacity(0.55)),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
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
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => DetailProduitScreen(
                            productName: p.name,
                            productPrice: p.price,
                            category: p.category,
                            icon: p.icon,
                          ),
                        ),
                      ),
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
                      onTap: () {
                        int parsedPrice = int.tryParse(p.price.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
                        globalCartItems.add(
                          CartItem(
                            name: p.name,
                            brand: p.category,
                            detail: '1 unité',
                            price: parsedPrice,
                            quantity: 1,
                            icon: p.icon,
                          ),
                        );
                        setState(() {});
                      },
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

  Widget _buildFabCart() {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const PanierScreen()),
      ),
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
            const Icon(
              Icons.shopping_bag_rounded,
              color: Colors.white,
              size: 26,
            ),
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
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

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
            ...items
                .sublist(0, 2)
                .asMap()
                .entries
                .map(
                  (e) =>
                      Expanded(child: _navItem(e.value.$1, e.value.$2, e.key)),
                ),
            const Expanded(child: SizedBox()),
            ...items
                .sublist(2)
                .asMap()
                .entries
                .map(
                  (e) => Expanded(
                    child: _navItem(e.value.$1, e.value.$2, e.key + 2),
                  ),
                ),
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
              MaterialPageRoute(builder: (_) => const ListeLivreursScreen()),
            );
            setState(() => _selectedNavIndex = index);
            break;
          case 2:
            Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const AlerteScreen()));
            setState(() => _selectedNavIndex = index);
            break;
          case 3:
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const ProfilAcheteurScreen(),
              ),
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
              color: selected ? Colors.white : Colors.white.withOpacity(0.55),
              size: 22,
            ),
            const SizedBox(height: 2),
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 200),
              style: TextStyle(
                fontSize: 10,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                color: selected ? Colors.white : Colors.white.withOpacity(0.55),
              ),
              child: Text(label),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Card "Faire une demande de livraison" ──────────────────────────────
  Widget _buildDemandeLivraisonCard() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: GestureDetector(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => NouvelleLivraisonScreen()),
        ),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 15,
                offset: const Offset(0, 5),
              ),
            ],
            border: Border.all(color: _blue.withOpacity(0.1), width: 1),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _blue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: const Icon(
                  Icons.local_shipping_rounded,
                  color: _blue,
                  size: 28,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Faire une demande livraison',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: _textDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Envoyez un colis rapidement partout.',
                      style: TextStyle(fontSize: 12, color: _textGrey),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: _bgLight,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: _blue,
                  size: 14,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
