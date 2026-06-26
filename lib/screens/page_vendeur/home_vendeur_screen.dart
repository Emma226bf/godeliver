import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import '../../models/product.dart';
import '../../models/banner_data.dart';
import 'profil_vendeur_screen.dart';
import 'notification_vendeur_screen.dart';
import 'nouvelle_annonce_screen.dart';
import '../page_acheteur/profil_acheteur_screen.dart';
import '../page_acheteur/detail_produit_screen.dart';
import '../chekete/liste_livreurs_screen.dart';
import '../page_acheteur/home_acheteur_screen.dart';
import '../page_acheteur/panier_screen.dart';
import 'commandes_vendeur_screen.dart';
import 'messagerie_vendeur_screen.dart';
import 'interface_vendeur_screen.dart';
import '../page_livreur/zone_livraison_screen.dart';
import '../../services/supabase_service.dart';

// ─── Écran principal ─────────────────────────────────────────────────────────
class HomeVendeurScreen extends StatefulWidget {
  const HomeVendeurScreen({super.key});

  @override
  State<HomeVendeurScreen> createState() => _HomeVendeurScreenState();
}

class _HomeVendeurScreenState extends State<HomeVendeurScreen>
    with TickerProviderStateMixin {
  int _selectedNavIndex = 0;
  int _selectedCategoryIndex = 0;
  String _selectedCity = "Ouagadougou";

  int get _cartCount =>
      globalCartItems.fold(0, (sum, item) => sum + item.quantity);

  // ── Géolocalisation dynamique de la boutique ──────────────────────────
  // Ville/zone affichée en haut, calculée à partir des coordonnées GPS
  // (latitude/longitude) enregistrées dans le profil du vendeur à
  // l'inscription. Tant que le backend n'a pas encore renseigné ces
  // colonnes pour ce compte, on retombe sur une valeur par défaut.
  String _shopLocationLabel = 'Localisation...';
  bool _isLoadingLocation = true;
  double? _shopLat;
  double? _shopLng;

  Future<void> _loadShopLocation() async {
    setState(() => _isLoadingLocation = true);
    try {
      // La position GPS appartient à la boutique (table shops), pas au
      // profil personnel du vendeur.
      final shop = await SupabaseService.getSellerShopDetails();
      final lat = (shop?['Latitude'] as num?)?.toDouble();
      final lng = (shop?['Longitude'] as num?)?.toDouble();

      if (lat == null || lng == null) {
        // Coordonnées pas encore disponibles côté backend : on garde
        // la ville déclarée sur la boutique comme repli.
        final villeBoutique = shop?['city'] as String?;
        setState(() {
          _shopLocationLabel = (villeBoutique != null && villeBoutique.isNotEmpty)
              ? villeBoutique
              : 'Ouagadougou';
          _isLoadingLocation = false;
        });
        return;
      }

      _shopLat = lat;
      _shopLng = lng;

      final placemarks = await placemarkFromCoordinates(lat, lng);
      if (placemarks.isNotEmpty && mounted) {
        final p = placemarks.first;
        final zone = p.subLocality?.isNotEmpty == true
            ? p.subLocality
            : (p.locality?.isNotEmpty == true ? p.locality : null);
        setState(() {
          _shopLocationLabel = zone ?? 'Ouagadougou';
          _isLoadingLocation = false;
        });
      } else if (mounted) {
        setState(() {
          _shopLocationLabel = 'Ouagadougou';
          _isLoadingLocation = false;
        });
      }
    } catch (e) {
      debugPrint('Erreur géolocalisation boutique: $e');
      if (mounted) {
        setState(() {
          _shopLocationLabel = 'Ouagadougou';
          _isLoadingLocation = false;
        });
      }
    }
  }

  List<Product>? get _filteredProducts {
    if (_products == null) return null;
    return _products!.where((p) {
      return _selectedCategoryIndex == 0 ||
          p.category.toLowerCase() ==
              _categories[_selectedCategoryIndex].toLowerCase();
    }).toList();
  }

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
  ];

  late AnimationController _animController;
  late Animation<double> _fadeAnim;

  // ── Palettes (même thème que login / register) ──
  static const _blue = Color(0xFF2196F3);
  static const _teal = Color(0xFF00BFA5);
  static const _green = Color(0xFF43A047);
  static const _bgLight = Color(0xFFF0F4FF);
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

  List<Product>? _products;

  Future<void> _fetchProducts() async {
    try {
      final data = await SupabaseService.fetchProducts();
      if (mounted) {
        setState(() {
          _products = data.map((map) {
            return Product(
              name: map['name'] ?? 'Inconnu',
              category: map['category'] ?? 'Divers',
              price: '${map['price'] ?? 0} FCFA',
              icon: Icons.inventory_2_rounded,
              imageUrl: map['image_url'] ?? map['photo_url'] ?? '',
              boutique: map['shops']?['name'] ?? 'Boutique GoDeliver',
            );
          }).toList();
        });
      }
    } catch (e) {
      debugPrint("Erreur chargement produits: $e");
      if (mounted) {
        setState(() {
          _products = [];
        });
      }
    }
  }
  void _showCitySelector() {
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text(
        "Sélectionner une zone",
        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            "Ouagadougou",
            "Bobo-Dioulasso",
            "Koudougou",
            "Ouahigouya",
            "Gaoua",
          ].map((city) {
            return GestureDetector(
              onTap: () {
                setState(() => _selectedCity = city);
                Navigator.pop(context);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: const Color(0xFFD1D5DB),
                      width: 0.5,
                    ),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.location_on_rounded,
                      color: _selectedCity == city
                          ? const Color(0xFF1A56DB)
                          : const Color(0xFF6B7280),
                      size: 16,
                    ),
                    const SizedBox(width: 12),
                    Text(
                      city,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: _selectedCity == city
                            ? FontWeight.w600
                            : FontWeight.w400,
                        color: _selectedCity == city
                            ? const Color(0xFF1A56DB)
                            : const Color(0xFF1A1A2E),
                      ),
                    ),
                    if (_selectedCity == city)
                      const Spacer(),
                    if (_selectedCity == city)
                      const Icon(Icons.check_circle, color: Color(0xFF1A56DB), size: 18),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text("Fermer"),
        ),
      ],
    ),
  );
}

  @override
  void initState() {
    super.initState();
    _fetchProducts();
    _loadShopLocation();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _fadeAnim = CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _animController.forward();

    // Carousel auto-scroll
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
              _buildTopBar(),
              // Contenu scrollable
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.only(bottom: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 16),
                      _buildBannerCarousel(),
                      const SizedBox(height: 20),
                      _buildCarteRechercherLivreur(),
                      const SizedBox(height: 24),
                      _buildMaBoutiqueSection(),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      // ─── Bottom Nav Bar ─────────────────────────────────────────────────
      floatingActionButton: _buildFabCart(),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: _buildBottomBar(),
    );
  }

  // ─── Top Bar ──────────────────────────────────────────────────────────────
  // Barre de recherche supprimée : remplacée par un badge de localisation
  // dynamique de la boutique, calculé via les coordonnées GPS du profil.
  Widget _buildTopBar() {
    return Container(
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
        child: Row(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Image.asset(
                          'assets/logo_scooter.png',
                          height: 80,
                          fit: BoxFit.contain,
                        ),
                        ShaderMask(
                          shaderCallback: (bounds) => const LinearGradient(
                            colors: [Color(0xFF2196F3), Color(0xFF00BFA5)],
                          ).createShader(bounds),
                          child: const Text(
                            'GoDeliver',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    reverse: true,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        GestureDetector(
                          onTap: () {
                            _showCitySelector();
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0x0F1A56DB),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.location_on_rounded,
                                  color: Color(0xFF1A56DB),
                                  size: 14,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  _selectedCity,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF1A56DB),
                                  ),
                                ),
                                const Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  color: Color(0xFF1A56DB),
                                  size: 14,
                                ),
                              ],
                            ),
                          ),
                        ),

                      ],
                    ),
                  ),
                ),
              ],
            ),
            const Spacer(),
            // Badge de localisation dynamique de la boutique
            GestureDetector(
              onTap: _isLoadingLocation ? null : _loadShopLocation,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: const Color(0x0F1A56DB),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_isLoadingLocation)
                      const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Color(0xFF1A56DB),
                        ),
                      )
                    else
                      const Icon(
                        Icons.location_on_rounded,
                        color: Color(0xFF1A56DB),
                        size: 16,
                      ),
                    const SizedBox(width: 6),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 110),
                      child: Text(
                        _shopLocationLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF1A56DB),
                        ),
                      ),
                    ),
                    if (!_isLoadingLocation) ...[
                      const SizedBox(width: 2),
                      const Icon(
                        Icons.refresh_rounded,
                        color: Color(0xFF1A56DB),
                        size: 14,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Carte "Trouver un livreur" ──────────────────────────────────────────
  Widget _buildCarteRechercherLivreur() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Center(
        child: GestureDetector(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ListeLivreursScreen()),
          ),
          child: Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 24),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF00BFA5), Color(0xFF1A56DB)],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
              borderRadius: BorderRadius.circular(22),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF1A56DB).withValues(alpha: 0.25),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.delivery_dining_rounded,
                  color: Colors.white,
                  size: 18,
                ),
                SizedBox(width: 6),
                Text(
                  'Trouver un livreur',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
                SizedBox(width: 6),
                Icon(
                  Icons.arrow_forward_rounded,
                  color: Colors.white,
                  size: 14,
                ),
              ],
            ),
          ),
        ),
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
        // Indicateurs de points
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
              color: b.gradient[1].withValues(alpha: 0.35),
              blurRadius: 18,
              offset: const Offset(0, 7),
            ),
          ],
        ),
        child: Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            // Cercles décoratifs
            Positioned(
              right: -25,
              top: -25,
              child: Container(
                width: 130,
                height: 130,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.09),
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
                  color: Colors.white.withValues(alpha: 0.06),
                ),
              ),
            ),
            // Contenu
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
                          color: Colors.white.withValues(alpha: 0.75),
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

  // ─── Section Ma Boutique ────────────────────────────────────────────────
  Widget _buildMaBoutiqueSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: GestureDetector(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const InterfaceVendeurScreen(),
            ),
          );
        },
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [_blue, _teal],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: _blue.withValues(alpha: 0.3),
                blurRadius: 10,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Icon(Icons.storefront_rounded, color: Colors.white, size: 36),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'Gérer',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              const Text(
                'Ma Boutique',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(Icons.location_on_rounded, color: Colors.white70, size: 14),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      _isLoadingLocation
                          ? 'Localisation en cours...'
                          : 'Visible aux clients de $_shopLocationLabel',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── FAB panier ───────────────────────────────────────────────────────────
  Widget _buildFabCart() {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const NouvelleAnnonceScreen(),
          ),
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
              color: _blue.withValues(alpha: 0.4),
              blurRadius: 14,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            const Icon(Icons.add, color: Colors.white, size: 45),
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

  // ─── Bottom Navigation Bar ────────────────────────────────────────────────
  // Nombre de commandes en attente (simulation)
  int get _pendingOrdersCount => 2;

  Widget _buildBottomBar() {
    final items = [
      (Icons.home_rounded, 'Accueil'),
      (Icons.receipt_long_rounded, 'Commandes'),
      (Icons.chat_rounded, 'Messages'),
      (Icons.person_rounded, 'Profil'),
    ];

    return BottomAppBar(
      shape: const CircularNotchedRectangle(),
      notchMargin: 8,
      color: Colors.white,
      elevation: 0,
      child: SizedBox(
        height: 60,
        child: Row(
          children: [
            // 2 items à gauche
            ...items.sublist(0, 2).asMap().entries.map((e) {
              final idx = e.key;
              final item = e.value;
              return Expanded(child: _navItem(item.$1, item.$2, idx));
            }),

            // Espace pour le FAB
            const Expanded(child: SizedBox()),

            // 2 items à droite (index 2, 3)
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
    final hasBadge = index == 2 && _pendingOrdersCount > 0;
    return GestureDetector(
      onTap: () {
        switch (index) {
          case 0:
            setState(() => _selectedNavIndex = index);
            break;
          case 1:
            // Commandes
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CommandesVendeurScreen()),
            );
            setState(() => _selectedNavIndex = index);
            break;
          case 2:
            // Messages
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const MessagerieVendeurScreen(),
              ),
            );
            setState(() => _selectedNavIndex = index);
            break;
          case 3:
            // Profil
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const ProfilVendeurScreen(),
              ),
            );
            break;
          default:
            setState(() => _selectedNavIndex = index);
        }
      },
      behavior: HitTestBehavior.opaque,
      child: Center(
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    icon,
                    color: selected
                        ? const Color(0xFF1A56DB)
                        : const Color(0xFF64748B),
                    size: 22,
                  ),
                  const SizedBox(height: 2),
                  AnimatedDefaultTextStyle(
                    duration: const Duration(milliseconds: 200),
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                      color: selected
                          ? const Color(0xFF1A56DB)
                          : const Color(0xFF64748B),
                    ),
                    child: Text(label),
                  ),
                ],
              ),
            ),
            if (hasBadge)
              Positioned(
                top: 4,
                right: 4,
                child: Container(
                  width: 16,
                  height: 16,
                  decoration: const BoxDecoration(
                    color: Colors.orange,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      '$_pendingOrdersCount',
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
}
