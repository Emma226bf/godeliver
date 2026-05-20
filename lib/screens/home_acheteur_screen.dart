import 'dart:async';
import 'package:flutter/material.dart';
// cached_network_image kept in pubspec but not used directly
import 'profil_acheteur_screen.dart';
import 'detail_produit_screen.dart';
import 'panier_screen.dart';
import 'liste_livreurs_screen.dart';
import 'inscription_livreur_screen.dart';
import 'inscription_vendeur_screen.dart';
import 'alerte_screen.dart';
import 'nouvelle_livraison_screen.dart';
import 'suivi_livraison_screen.dart';

import '../services/supabase_service.dart';
import 'liste_boutiques_screen.dart';
import 'historique_achats_screen.dart';
import 'login_screen.dart';
// ─── Modèle produit étendu avec image réseau ──────────────────────────────
class Product {
  final String name;
  final String category;
  final String price;
  final IconData icon;
  final String imageUrl;
  final bool isNew;
  final int? discountPercent;

  const Product({
    required this.name,
    required this.category,
    required this.price,
    required this.icon,
    required this.imageUrl,
    this.isNew = false,
    this.discountPercent,
  });
}

// ─── Catalogue avec vraies images ─────────────────────────────────────────
const int kMinArticlesParCategorie = 10;

List<Product> buildCatalogueAcheteurDemo() {
  // Images réalistes par catégorie via Picsum (seeds fixes = images stables)
  final vetements = [
    ('Bazin richesse doré',    '45 000 FCFA', 'https://picsum.photos/seed/bazin/400/300', true,  null),
    ('Pagne Wax Vlisco',       '9 500 FCFA',  'https://picsum.photos/seed/pagne/400/300', false, 10),
    ('Boubou cérémonie',       '38 000 FCFA', 'https://picsum.photos/seed/boubou/400/300', false, null),
    ('Polo coton premium',     '11 000 FCFA', 'https://picsum.photos/seed/polo/400/300', false, null),
    ('Jean coupe slim',        '17 500 FCFA', 'https://picsum.photos/seed/jean/400/300', false, 15),
    ('Robe dentelle soirée',   '22 900 FCFA', 'https://picsum.photos/seed/robe/400/300', true,  null),
    ('Costume trois pièces',   '95 000 FCFA', 'https://picsum.photos/seed/costume/400/300', false, null),
    ('Sneakers sport confort', '15 200 FCFA', 'https://picsum.photos/seed/sneakers/400/300', false, 20),
    ('Sandales cuir artisanal','8 750 FCFA',  'https://picsum.photos/seed/sandales/400/300', false, null),
    ('Chemise popeline',       '13 400 FCFA', 'https://picsum.photos/seed/chemise/400/300', false, null),
  ];
  final electro = [
    ('Réfrigérateur 210 L',       '185 000 FCFA', 'https://picsum.photos/seed/frigo/400/300', false, null),
    ('Cuisinière gaz 4 feux',     '52 000 FCFA',  'https://picsum.photos/seed/cuisiniere/400/300', false, 5),
    ('Micro-ondes solo 20 L',     '28 500 FCFA',  'https://picsum.photos/seed/microonde/400/300', false, null),
    ('Blender professionnel 750W','31 000 FCFA',  'https://picsum.photos/seed/blender/400/300', true,  null),
    ('Fer à vapeur céramique',    '9 200 FCFA',   'https://picsum.photos/seed/fer/400/300', false, null),
    ('Ventilateur sur pied',      '16 800 FCFA',  'https://picsum.photos/seed/ventilo/400/300', false, null),
    ('Bouilloire inox',           '7 400 FCFA',   'https://picsum.photos/seed/bouilloire/400/300', false, null),
    ('Hotte aspirante 60 cm',     '44 000 FCFA',  'https://picsum.photos/seed/hotte/400/300', false, null),
    ('Presse-agrumes électrique', '12 100 FCFA',  'https://picsum.photos/seed/presse/400/300', false, 10),
    ('Grille-pain deux fentes',   '6 900 FCFA',   'https://picsum.photos/seed/grillepain/400/300', false, null),
  ];
  final textile = [
    ('Faso Danfani artisanal', '4 800 FCFA/m', 'https://picsum.photos/seed/fasodanfani/400/300', true,  null),
    ('Jacquard floral',        '6 200 FCFA/m', 'https://picsum.photos/seed/jacquard/400/300', false, null),
    ('Bazin glacé uni rouge',  '5 900 FCFA/m', 'https://picsum.photos/seed/bazinrouge/400/300', false, 10),
    ('Voilage léger premium',  '3 100 FCFA/m', 'https://picsum.photos/seed/voilage/400/300', false, null),
    ('Popeline coton blanc',   '2 850 FCFA/m', 'https://picsum.photos/seed/popeline/400/300', false, null),
    ('Polyester doublé satin', '4 200 FCFA/m', 'https://picsum.photos/seed/polyester/400/300', false, null),
    ('Lin naturel écru',       '7 900 FCFA/m', 'https://picsum.photos/seed/fasodanfani/400/300', false, null),
    ('Toile polycoton',        '2 400 FCFA/m', 'https://picsum.photos/seed/lin/400/300', false, null),
    ('Wax hollandais',         '13 500 FCFA/m','https://picsum.photos/seed/pagne/400/300', true,  null),
    ('Brocart traditionnel',   '9 750 FCFA/m', 'https://picsum.photos/seed/brocart/400/300', false, null),
  ];
  final aliments = [
    ('Foutou placali (sachet)', '2 200 FCFA',  'https://picsum.photos/seed/foutou/400/300', false, null),
    ('Riz parfumé Jasmine',     '24 500 FCFA', 'https://picsum.photos/seed/riz/400/300', false, 5),
    ('Huile rouge 5 L',         '18 750 FCFA', 'https://picsum.photos/seed/huile/400/300', false, null),
    ('Couscous moyen 1 kg',     '1 950 FCFA',  'https://picsum.photos/seed/couscous/400/300', false, null),
    ('Haricots rouges 1 kg',    '2 500 FCFA',  'https://picsum.photos/seed/riz/400/300', false, null),
    ('Tomates pelées boîte',    '950 FCFA',    'https://picsum.photos/seed/tomates/400/300', false, null),
    ('Lait évaporé lot x12',    '6 400 FCFA',  'https://picsum.photos/seed/lait/400/300', false, null),
    ('Pâte d\'arachide pot',    '2 850 FCFA',  'https://picsum.photos/seed/arachide/400/300', true,  null),
    ('Gari tamisé 2 kg',        '3 700 FCFA',  'https://picsum.photos/seed/gari/400/300', false, null),
    ('Poisson fumé caisse',     '14 900 FCFA', 'https://picsum.photos/seed/poisson/400/300', false, 10),
  ];

  List<Product> fromData(String cat, List<(String, String, String, bool, int?)> data) {
    return data.map((d) => Product(
      name: d.$1, price: d.$2, imageUrl: d.$3,
      isNew: d.$4, discountPercent: d.$5,
      category: cat, icon: Icons.image_outlined,
    )).toList();
  }

  return [
    ...fromData('Vêtements', vetements),
    ...fromData('Électro-ménager', electro),
    ...fromData('Textile', textile),
    ...fromData('Aliments', aliments),
  ];
}

// ─── Modèle bannière ──────────────────────────────────────────────────────
class BannerData {
  final String title;
  final String subtitle;
  final String buttonLabel;
  final List<Color> gradient;
  const BannerData({
    required this.title, required this.subtitle,
    required this.buttonLabel, required this.gradient,
  });
}

// ─── Écran principal ──────────────────────────────────────────────────────
class HomeAcheteurScreen extends StatefulWidget {
  const HomeAcheteurScreen({super.key, this.initialCategory});
  final String? initialCategory;
  @override
  State<HomeAcheteurScreen> createState() => _HomeAcheteurScreenState();
}

class _HomeAcheteurScreenState extends State<HomeAcheteurScreen>
    with TickerProviderStateMixin {
  // ─── Couleurs ────────────────────────────────────────────────
  static const _blue     = Color(0xFF2196F3);
  static const _teal     = Color(0xFF00BFA5);
  static const _darkBlue = Color(0xFF1565C0);
  static const _bgLight  = Color(0xFFF4F7FB);
  static const _textDark = Color(0xFF1A1A2E);
  static const _textGrey = Color(0xFF6B7280);
  static const _border   = Color(0xFFD1D5DB);

  int _selectedNavIndex      = 0;
  int _selectedCategoryIndex = 0;
  bool _showDevenirCard      = true;
  String _searchQuery        = '';
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  int get _cartCount =>
      globalCartItems.fold(0, (sum, item) => sum + item.quantity);

  // ─── Bannières ───────────────────────────────────────────────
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
      title: 'Livraison rapide\npartout à Ouaga',
      subtitle: 'GoDeliver Express',
      buttonLabel: 'Commander',
      gradient: [Color(0xFF1565C0), Color(0xFF00BFA5), Color(0xFF00BFA5)],
    ),
  ];

  // ─── Catégories ──────────────────────────────────────────────
  final List<Map<String, dynamic>> _categories = [
    {'label': 'Tout',           'emoji': '🛍',  'bg': const Color(0xFFE6F1FB)},
    {'label': 'Vêtements',      'emoji': '👗',  'bg': const Color(0xFFEAF3DE)},
    {'label': 'Électro-ménager','emoji': '⚡',  'bg': const Color(0xFFFAEEDA)},
    {'label': 'Textile',        'emoji': '🧵',  'bg': const Color(0xFFEEEDFE)},
    {'label': 'Aliments',       'emoji': '🍔',  'bg': const Color(0xFFFCEBEB)},
  ];

  List<Product> _products = [];
  bool _isLoadingProducts = true;

  late AnimationController _animController;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    final preset = widget.initialCategory;
    if (preset != null) {
      final i = _categories.indexWhere((c) => c['label'] == preset);
      if (i >= 0) _selectedCategoryIndex = i;
    }
    _animController = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 700));
    _fadeAnim = CurvedAnimation(
        parent: _animController, curve: Curves.easeOut);
    _animController.forward();

    _bannerController = PageController(viewportFraction: 0.92);
    _bannerTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      final next = (_currentBanner + 1) % _banners.length;
      _bannerController.animateToPage(next,
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeInOut);
    });
    
    _loadProducts();
  }

  Future<void> _loadProducts() async {
    try {
      final data = await SupabaseService.fetchProducts();
      if (mounted) {
        setState(() {
          _products = data.map((item) {
            return Product(
              name: item['name'] ?? 'Produit',
              category: item['category'] ?? 'Autre',
              price: '${item['price'] ?? 0} FCFA',
              icon: Icons.image_outlined,
              imageUrl: item['image_url'] ?? 'https://picsum.photos/seed/${item['id'] ?? 'default'}/400/300',
              isNew: item['state'] == 'Neuf',
            );
          }).toList();
          _isLoadingProducts = false;
        });
      }
    } catch (e) {
      debugPrint('Erreur chargement produits: $e');
      if (mounted) setState(() => _isLoadingProducts = false);
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    _bannerController.dispose();
    _bannerTimer?.cancel();
    super.dispose();
  }

  List<Product> _visibleProducts() {
    final label = _categories[_selectedCategoryIndex]['label'] as String;
    List<Product> list = label == 'Tout' ? List<Product>.from(_products) : _products.where((p) => p.category == label).toList();
    if (_searchQuery.isNotEmpty) {
      list = list.where((p) => p.name.toLowerCase().contains(_searchQuery.toLowerCase())).toList();
    }
    return list;
  }

  // ─── BUILD PRINCIPAL ─────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: _bgLight,
      drawer: _buildDrawer(),
      body: FadeTransition(
        opacity: _fadeAnim,
        child: SafeArea(
          child: Column(
            children: [
              _buildTopBar(),
              _buildSearchBar(),
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.only(bottom: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 12),
                      _buildBannerCarousel(),
                      const SizedBox(height: 16),
                      _buildServices(),
                      const SizedBox(height: 14),
                      _buildDemandeLivraisonCard(),
                      const SizedBox(height: 14),
                      _buildSuiviLivraisonCard(),
                      const SizedBox(height: 20),
                      _buildCategoriesSection(),
                      const SizedBox(height: 20),
                      _buildSectionHeader('Populaires près de vous'),
                      const SizedBox(height: 12),
                      _buildProductsGrid(),
                      const SizedBox(height: 16),
                      if (_showDevenirCard) _buildDevenirCard(),
                      if (_showDevenirCard) const SizedBox(height: 16),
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

  // ─── TOP BAR ─────────────────────────────────────────────────
  Widget _buildTopBar() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          _iconBtn(Icons.menu_rounded, onTap: () {
            _scaffoldKey.currentState?.openDrawer();
          }),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Livrer à',
                    style: TextStyle(fontSize: 10, color: _textGrey)),
                Row(
                  children: [
                    const Icon(Icons.location_on_rounded,
                        size: 13, color: _blue),
                    const SizedBox(width: 2),
                    const Text('Ouagadougou, BF',
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: _textDark)),
                    const Icon(Icons.keyboard_arrow_down_rounded,
                        size: 16, color: _textGrey),
                  ],
                ),
              ],
            ),
          ),
          Stack(
            children: [
              _iconBtn(Icons.notifications_outlined, onTap: () {
                Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const AlerteScreen()));
              }),
              Positioned(
                top: 6, right: 6,
                child: Container(
                  width: 8, height: 8,
                  decoration: BoxDecoration(
                    color: Colors.red,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 1.5),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: 8),
          _iconBtn(Icons.person_outline_rounded, onTap: () {
            Navigator.push(context,
                MaterialPageRoute(builder: (_) => const ProfilAcheteurScreen()));
          }),
        ],
      ),
    );
  }

  // ─── BARRE DE RECHERCHE ──────────────────────────────────────
  Widget _buildSearchBar() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: Container(
        height: 42,
        decoration: BoxDecoration(
          color: _bgLight,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _border),
        ),
        child: Row(
          children: [
            const SizedBox(width: 12),
            const Icon(Icons.search_rounded, size: 18, color: _textGrey),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                onChanged: (val) => setState(() => _searchQuery = val),
                style: const TextStyle(fontSize: 13, color: _textDark),
                decoration: const InputDecoration(
                  hintText: 'Rechercher produits, livreurs...',
                  hintStyle: TextStyle(fontSize: 13, color: _textGrey),
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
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

  // ─── BANNIÈRES ───────────────────────────────────────────────
  Widget _buildBannerCarousel() {
    return Column(
      children: [
        SizedBox(
          height: 150,
          child: PageView.builder(
            controller: _bannerController,
            itemCount: _banners.length,
            physics: const BouncingScrollPhysics(),
            onPageChanged: (i) => setState(() => _currentBanner = i),
            itemBuilder: (_, i) => _buildBannerSlide(_banners[i]),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(_banners.length, (i) {
            final active = i == _currentBanner;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: active ? 20 : 6,
              height: 6,
              decoration: BoxDecoration(
                color: active
                    ? _banners[_currentBanner].gradient[1]
                    : const Color(0xFFBBCCDD),
                borderRadius: BorderRadius.circular(3),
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
          borderRadius: BorderRadius.circular(16),
        ),
        child: Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            Positioned(
              right: -20, top: -20,
              child: Container(
                width: 120, height: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withOpacity(0.08),
                ),
              ),
            ),
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        physics: const NeverScrollableScrollPhysics(),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(b.subtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    color: Colors.white.withOpacity(0.75),
                                    fontSize: 11)),
                            const SizedBox(height: 2),
                            Text(b.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    height: 1.2)),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    GestureDetector(
                      onTap: () {},
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(b.buttonLabel,
                            style: TextStyle(
                                color: b.gradient[0],
                                fontSize: 12,
                                fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── SERVICES ────────────────────────────────────────────────
  Widget _buildServices() {
    final services = [
      {'label': 'Achats',    'icon': Icons.shopping_cart_outlined,     'bg': const Color(0xFFEAF3DE), 'color': const Color(0xFF3B6D11)},
      {'label': 'Boutiques', 'icon': Icons.storefront_outlined,        'bg': const Color(0xFFEEEDFE), 'color': const Color(0xFF534AB7)},
      {'label': 'Colis',     'icon': Icons.inventory_2_outlined,       'bg': const Color(0xFFFAEEDA), 'color': const Color(0xFF854F0B)},
      {'label': 'Favoris',   'icon': Icons.favorite_border_rounded,    'bg': const Color(0xFFFCEBEB), 'color': const Color(0xFFE53935)},
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: services.map((s) {
          return Expanded(
            child: GestureDetector(
              onTap: () {
                if (s['label'] == 'Boutiques') {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const ListeBoutiquesScreen(),
                    ),
                  );
                } else if (s['label'] == 'Achats') {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const HistoriqueAchatsScreen(),
                    ),
                  );
                }
              },
              child: Column(
                children: [
                  Container(
                    width: 52, height: 52,
                    decoration: BoxDecoration(
                      color: s['bg'] as Color,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(s['icon'] as IconData,
                        color: s['color'] as Color, size: 24),
                  ),
                  const SizedBox(height: 6),
                  Text(s['label'] as String,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: _textDark)),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // ─── DEMANDE LIVRAISON ───────────────────────────────────────
  Widget _buildDemandeLivraisonCard() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: GestureDetector(
        onTap: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => NouvelleLivraisonScreen())),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _blue.withOpacity(0.15)),
          ),
          child: Row(
            children: [
              Container(
                width: 44, height: 44,
                decoration: BoxDecoration(
                  color: _blue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.local_shipping_rounded,
                    color: _blue, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Demande de livraison',
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: _textDark)),
                    Text('Envoyez un colis rapidement partout',
                        style: TextStyle(fontSize: 11, color: _textGrey)),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_ios_rounded,
                  color: _blue, size: 14),
            ],
          ),
        ),
      ),
    );
  }

  // ─── SUIVI LIVRAISON ─────────────────────────────────────────
  Widget _buildSuiviLivraisonCard() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: GestureDetector(
        onTap: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => const SuiviLivraisonScreen(codeConfirmation: '54321'))),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _teal.withOpacity(0.15)),
          ),
          child: Row(
            children: [
              Container(
                width: 44, height: 44,
                decoration: BoxDecoration(
                  color: _teal.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.share_location_rounded,
                    color: _teal, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Suivre mon produit',
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: _textDark)),
                    const Text('Suivez votre colis en temps réel',
                        style: TextStyle(fontSize: 11, color: _textGrey)),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_ios_rounded,
                  color: _teal, size: 14),
            ],
          ),
        ),
      ),
    );
  }

  // ─── CATÉGORIES EN CERCLES ───────────────────────────────────
  Widget _buildCategoriesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: _buildSectionHeader('Catégories'),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 80,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            physics: const BouncingScrollPhysics(),
            itemCount: _categories.length,
            separatorBuilder: (_, __) => const SizedBox(width: 14),
            itemBuilder: (_, i) {
              final cat = _categories[i];
              final selected = i == _selectedCategoryIndex;
              return GestureDetector(
                onTap: () => setState(() => _selectedCategoryIndex = i),
                child: Column(
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 52, height: 52,
                      decoration: BoxDecoration(
                        color: cat['bg'] as Color,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: selected ? _blue : Colors.transparent,
                          width: 2.5,
                        ),
                      ),
                      child: Center(
                        child: Text(cat['emoji'] as String,
                            style: const TextStyle(fontSize: 22)),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(cat['label'] as String,
                        style: TextStyle(
                            fontSize: 10,
                            fontWeight: selected
                                ? FontWeight.bold
                                : FontWeight.normal,
                            color: selected ? _blue : _textGrey)),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  // ─── GRILLE PRODUITS AVEC VRAIES IMAGES ──────────────────────
  Widget _buildProductsGrid() {
    if (_isLoadingProducts) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(20.0),
          child: CircularProgressIndicator(),
        ),
      );
    }

    final visible = _visibleProducts();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: visible.isEmpty
          ? _buildVide()
          : GridView.builder(
              physics: const NeverScrollableScrollPhysics(),
              shrinkWrap: true,
              itemCount: visible.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                mainAxisExtent: 230,
              ),
              itemBuilder: (_, i) => _buildProductCard(visible[i]),
            ),
    );
  }

  Widget _buildProductCard(Product p) {
    return GestureDetector(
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
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: Colors.grey.shade200),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Image fixe 140px ─────────────────────────────
              SizedBox(
                height: 140,
                width: double.infinity,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.network(
                      p.imageUrl,
                      fit: BoxFit.cover,
                      loadingBuilder: (_, child, progress) =>
                          progress == null
                              ? child
                              : Container(
                                  color: const Color(0xFFF0F6FF),
                                  child: const Center(
                                    child: SizedBox(
                                      width: 18, height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Color(0xFF2196F3),
                                      ),
                                    ),
                                  ),
                                ),
                      errorBuilder: (_, __, ___) => Container(
                        color: const Color(0xFFF0F6FF),
                        child: const Center(
                          child: Icon(Icons.image_outlined,
                              color: Color(0xFF2196F3), size: 32),
                        ),
                      ),
                    ),
                    // Badge
                    if (p.isNew || p.discountPercent != null)
                      Positioned(
                        top: 7, left: 7,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: p.isNew
                                ? const Color(0xFF16A34A)
                                : const Color(0xFFDC2626),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            p.isNew
                                ? 'Nouveau'
                                : '-${p.discountPercent}%',
                            style: const TextStyle(
                                fontSize: 9,
                                color: Colors.white,
                                fontWeight: FontWeight.w600)),
                        ),
                      ),
                    // Favori
                    Positioned(
                      top: 7, right: 7,
                      child: Container(
                        width: 26, height: 26,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.92),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: const Icon(Icons.favorite_border_rounded,
                            size: 14, color: Colors.grey),
                      ),
                    ),
                  ],
                ),
              ),
              // ── Infos ────────────────────────────────────────
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(p.category,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 10,
                                    color: _textGrey,
                                    letterSpacing: 0.3)),
                            const SizedBox(height: 2),
                            Text(p.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: _textDark,
                                    letterSpacing: -0.2)),
                          ],
                        ),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(p.price,
                                style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF1A56DB))),
                          ),
                          GestureDetector(
                            onTap: () {
                              final price = int.tryParse(
                                      p.price.replaceAll(
                                          RegExp(r'[^0-9]'), '')) ??
                                  0;
                              globalCartItems.add(CartItem(
                                name: p.name,
                                brand: p.category,
                                detail: '1 unité',
                                price: price,
                                quantity: 1,
                                icon: p.icon,
                              ));
                              setState(() {});
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                      '${p.name} ajouté au panier'),
                                  backgroundColor: _teal,
                                  behavior: SnackBarBehavior.floating,
                                  duration: const Duration(seconds: 1),
                                  shape: RoundedRectangleBorder(
                                      borderRadius:
                                          BorderRadius.circular(8)),
                                ),
                              );
                            },
                            child: Container(
                              width: 28, height: 28,
                              decoration: BoxDecoration(
                                color: const Color(0xFF1A56DB),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(
                                  Icons.add_shopping_cart_rounded,
                                  color: Colors.white, size: 15),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }


  // ─── CARD DEVENIR LIVREUR/VENDEUR ────────────────────────────
  Widget _buildDevenirCard() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF1565C0), Color(0xFF00BFA5)],
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            Positioned(
              right: -20, top: -20,
              child: Container(
                width: 110, height: 110,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withOpacity(0.07),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 44, 16),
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
                        child: const Icon(Icons.rocket_launch_rounded,
                            color: Colors.white, size: 18),
                      ),
                      const SizedBox(width: 8),
                      const Text('Rejoignez GoDeliver !',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Gagnez de l\'argent en livrant ou en vendant.',
                    style: TextStyle(
                        color: Colors.white.withOpacity(0.85),
                        fontSize: 12, height: 1.4),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => Navigator.push(context,
                              MaterialPageRoute(
                                  builder: (_) =>
                                      const InscriptionLivreurScreen())),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.delivery_dining_rounded,
                                    color: Color(0xFF1565C0), size: 16),
                                SizedBox(width: 5),
                                Text('Livreur',
                                    style: TextStyle(
                                        color: Color(0xFF1565C0),
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12)),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => Navigator.push(context,
                              MaterialPageRoute(
                                  builder: (_) =>
                                      const InscriptionVendeurScreen())),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.storefront_rounded,
                                    color: Color(0xFF00BFA5), size: 16),
                                SizedBox(width: 5),
                                Text('Vendeur',
                                    style: TextStyle(
                                        color: Color(0xFF00BFA5),
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12)),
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
            Positioned(
              top: 8, right: 8,
              child: GestureDetector(
                onTap: () => setState(() => _showDevenirCard = false),
                child: Container(
                  width: 26, height: 26,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.close_rounded,
                      color: Colors.white, size: 14),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── FAB PANIER ──────────────────────────────────────────────
  Widget _buildFabCart() {
    return GestureDetector(
      onTap: () => Navigator.push(context,
          MaterialPageRoute(builder: (_) => const PanierScreen())),
      child: Container(
        width: 54, height: 54,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_blue, _teal],
          ),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            const Icon(Icons.shopping_bag_rounded,
                color: Colors.white, size: 26),
            if (_cartCount > 0)
              Positioned(
                top: 6, right: 6,
                child: Container(
                  width: 16, height: 16,
                  decoration: BoxDecoration(
                    color: Colors.red,
                    shape: BoxShape.circle,
                    border: Border.all(color: _darkBlue, width: 1.5),
                  ),
                  child: Center(
                    child: Text('$_cartCount',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.bold)),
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
      (Icons.home_rounded,          'Accueil'),
      (Icons.people_rounded,        'Livreurs'),
      (Icons.notifications_rounded, 'Alertes'),
      (Icons.person_rounded,        'Profil'),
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
            ...items.sublist(0, 2).asMap().entries.map((e) =>
                Expanded(child: _navItem(e.value.$1, e.value.$2, e.key))),
            const Expanded(child: SizedBox()),
            ...items.sublist(2).asMap().entries.map((e) =>
                Expanded(child: _navItem(e.value.$1, e.value.$2, e.key + 2))),
          ],
        ),
      ),
    );
  }

  Widget _buildDrawer() {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          DrawerHeader(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [_blue, _teal],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Container(
                  width: 60, height: 60,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: Text('G', style: TextStyle(color: _blue, fontSize: 30, fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(height: 10),
                const Text('GoDeliver', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          ListTile(
            leading: const Icon(Icons.home_rounded, color: _textDark),
            title: const Text('Accueil', style: TextStyle(color: _textDark)),
            onTap: () => Navigator.pop(context),
          ),
          ListTile(
            leading: const Icon(Icons.person_rounded, color: _textDark),
            title: const Text('Mon Profil', style: TextStyle(color: _textDark)),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfilAcheteurScreen()));
            },
          ),
          ListTile(
            leading: const Icon(Icons.shopping_bag_rounded, color: _textDark),
            title: const Text('Mes Achats', style: TextStyle(color: _textDark)),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(builder: (_) => const HistoriqueAchatsScreen()));
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout_rounded, color: Colors.red),
            title: const Text('Déconnexion', style: TextStyle(color: Colors.red)),
            onTap: () async {
              Navigator.pop(context);
              await SupabaseService.signOut();
              if (mounted) {
                // Return to login screen
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                  (route) => false,
                );
              }
            },
          ),
        ],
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
                MaterialPageRoute(builder: (_) => const ListeLivreursScreen()));
            break;
          case 2:
            Navigator.push(context,
                MaterialPageRoute(builder: (_) => const AlerteScreen()));
            break;
          case 3:
            Navigator.push(context,
                MaterialPageRoute(builder: (_) => const ProfilAcheteurScreen()));
            break;
        }
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon,
              color: selected ? Colors.white : Colors.white.withOpacity(0.55),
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

  // ─── HELPERS ─────────────────────────────────────────────────
  Widget _buildSectionHeader(String title) {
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
          const Text('Voir tout',
              style: TextStyle(fontSize: 12, color: _blue)),
        ],
      ),
    );
  }

  Widget _iconBtn(IconData icon, {required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36, height: 36,
        decoration: BoxDecoration(
          color: _bgLight,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Icon(icon, size: 20, color: _textDark),
      ),
    );
  }

  Widget _buildVide() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 36),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _border.withOpacity(0.6)),
      ),
      child: Column(
        children: [
          Icon(Icons.shopping_bag_outlined, size: 40,
              color: _textGrey.withOpacity(0.4)),
          const SizedBox(height: 10),
          Text(
            'Aucun produit dans cette catégorie',
            style: TextStyle(fontSize: 13, color: _textGrey),
          ),
        ],
      ),
    );
  }
}
