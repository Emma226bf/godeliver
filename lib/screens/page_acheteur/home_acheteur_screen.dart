/*
* +==== BEGIN AsperHeader =================+
* LOGO:
* ...........+++....................
* ..........+++++...................
* ..........++..++..................
* .........++...+++.................
* ........+++....++.................
* .......+++......++................
* .......++........++++++++++.......
* ......++......+++++++....+++++++..
* .....+++....+++...+++.........+++.
* ....+++...+++......++......+++....
* ....++...+++........++++++........
* ...++...+++.......+++++...........
* ..++....++....++++...+++..........
* .+++...+++++++........++..........
* +++...++++.............++.........
* +++++..+++.............+++........
* ........++................++++++++
* ........+++.....................++
* .........++.....................++
* ..........++....................++
* ...........+++..................++
* .............+++++..........+++++.
* .................++++++++++++.....
* /STOP
* PROJECT: AsperHeader
* FILE: home_acheteur_screen.dart
* CREATION DATE: 27-10-2026
* LAST MODIFIED: 12:28:54 27-10-2026
* DESCRIPTION:
* 
* /STOP
* COPYRIGHT: (c) Asperguide
* PURPOSE:  
* // AR
* +==== END AsperHeader =================+
*/
import 'dart:async';
import 'package:flutter/material.dart';
import '../../services/app_settings.dart';
import 'demande_services_screen.dart';
import '../../main.dart' show routeObserver;
import '../../models/product.dart';
import '../../models/banner_data.dart';
import '../../services/supabase_service.dart';
import '../../services/greeting_helper.dart';
import 'profil_acheteur_screen.dart';
import 'detail_produit_screen.dart';
import 'panier_screen.dart';
import '../page_livreur/liste_livreurs_screen.dart';
import '../notifications_screen.dart';
import '../../Backend/notification_model.dart';
import '../../Backend/notification_repository.dart';
import 'favoris_screen.dart';

import 'mes_commandes_screen.dart';
import 'commandes_acheteur_screen.dart';

import 'liste_boutiques_screen.dart';
import 'categories_acheteur_screen.dart';
import '../../widgets/institutional_banner_carousel.dart';
import '../../utils/responsive_utils.dart';

// ─── Catalogue ───────────────────────────────────────────────────────────────
List<Product> buildCatalogueAcheteurDemo() {
  return [
    // Vêtements
    const Product(
      name: 'Bazin richesse doré',
      category: 'Vêtements',
      price: '45 000 FCFA',
      icon: Icons.checkroom_outlined,
      imageUrl: 'https://picsum.photos/seed/bazin/400/300',
      isNew: true,
      rating: 4.8,
      boutique: 'Mode Burkina',
    ),
    const Product(
      name: 'Pagne Wax Vlisco',
      category: 'Vêtements',
      price: '9 500 FCFA',
      icon: Icons.checkroom_outlined,
      imageUrl: 'https://picsum.photos/seed/pagne/400/300',
      discountPercent: 10,
      rating: 4.5,
      boutique: 'Wax Palace',
    ),
    const Product(
      name: 'Boubou cérémonie',
      category: 'Vêtements',
      price: '38 000 FCFA',
      icon: Icons.checkroom_outlined,
      imageUrl: 'https://picsum.photos/seed/boubou/400/300',
      rating: 4.7,
      boutique: 'Mode Burkina',
    ),
    const Product(
      name: 'Polo coton premium',
      category: 'Vêtements',
      price: '11 000 FCFA',
      icon: Icons.checkroom_outlined,
      imageUrl: 'https://picsum.photos/seed/polo/400/300',
      rating: 4.3,
      boutique: 'Style Pro',
    ),
    const Product(
      name: 'Jean coupe slim',
      category: 'Vêtements',
      price: '17 500 FCFA',
      icon: Icons.checkroom_outlined,
      imageUrl: 'https://picsum.photos/seed/jean/400/300',
      discountPercent: 15,
      rating: 4.6,
      boutique: 'Denim House',
    ),
    const Product(
      name: 'Robe dentelle soirée',
      category: 'Vêtements',
      price: '22 900 FCFA',
      icon: Icons.checkroom_outlined,
      imageUrl: 'https://picsum.photos/seed/robe/400/300',
      isNew: true,
      rating: 4.9,
      boutique: 'Élégance',
    ),
    // Électro-ménager
    const Product(
      name: 'Réfrigérateur 210 L',
      category: 'Électro-ménager',
      price: '185 000 FCFA',
      icon: Icons.kitchen_outlined,
      imageUrl: 'https://picsum.photos/seed/frigo/400/300',
      rating: 4.7,
      boutique: 'ElectroShop',
    ),
    const Product(
      name: 'Cuisinière gaz 4 feux',
      category: 'Électro-ménager',
      price: '52 000 FCFA',
      icon: Icons.kitchen_outlined,
      imageUrl: 'https://picsum.photos/seed/cuisiniere/400/300',
      discountPercent: 5,
      rating: 4.5,
      boutique: 'ElectroShop',
    ),
    const Product(
      name: 'Blender 750W Pro',
      category: 'Électro-ménager',
      price: '31 000 FCFA',
      icon: Icons.blender_outlined,
      imageUrl: 'https://picsum.photos/seed/blender/400/300',
      isNew: true,
      rating: 4.8,
      boutique: 'MaHome',
    ),
    const Product(
      name: 'Micro-ondes 20 L',
      category: 'Électro-ménager',
      price: '28 500 FCFA',
      icon: Icons.microwave_outlined,
      imageUrl: 'https://picsum.photos/seed/microonde/400/300',
      rating: 4.4,
      boutique: 'MaHome',
    ),
    // Textile
    const Product(
      name: 'Faso Danfani artisanal',
      category: 'Textile',
      price: '4 800 FCFA/m',
      icon: Icons.texture_outlined,
      imageUrl: 'https://picsum.photos/seed/fasodanfani/400/300',
      isNew: true,
      rating: 5.0,
      boutique: 'Artisanat BF',
    ),
    const Product(
      name: 'Wax hollandais',
      category: 'Textile',
      price: '13 500 FCFA/m',
      icon: Icons.texture_outlined,
      imageUrl: 'https://picsum.photos/seed/wax/400/300',
      rating: 4.8,
      boutique: 'Wax Palace',
    ),
    // Aliments
    const Product(
      name: 'Riz Jasmine 25 kg',
      category: 'Aliments',
      price: '24 500 FCFA',
      icon: Icons.rice_bowl_outlined,
      imageUrl: 'https://picsum.photos/seed/riz/400/300',
      discountPercent: 5,
      rating: 4.6,
      boutique: 'Marché Bio',
    ),
    const Product(
      name: 'Huile rouge 5 L',
      category: 'Aliments',
      price: '18 750 FCFA',
      icon: Icons.opacity_outlined,
      imageUrl: 'https://picsum.photos/seed/huile/400/300',
      rating: 4.5,
      boutique: 'Marché Bio',
    ),
  ];
}

// ─── ÉCRAN PRINCIPAL ─────────────────────────────────────────────────────────
class HomeAcheteurScreen extends StatefulWidget {
  final String? initialCategory;
  const HomeAcheteurScreen({super.key, this.initialCategory});
  @override
  State<HomeAcheteurScreen> createState() => _HomeAcheteurScreenState();
}

class _HomeAcheteurScreenState extends State<HomeAcheteurScreen>
    with RouteAware {
  // ── Couleurs GoDeliver ──
  static const _blue = Color(0xFF1A56DB);
  static const _teal = Color(0xFF00BFA5);
  static const _dark = Color(0xFF0F172A);
  static const _grey = Color(0xFF64748B);
  static const _bg = Color(0xFFF8FAFF);
  static const _white = Colors.white;

  int _tabIndex = 0;
  // Carousel
  late PageController _bannerCtrl;
  int _currentBanner = 0;
  Timer? _bannerTimer;
  final List<BannerData> _banners = const [
    BannerData(
      title: 'Livraison gratuite\ndès 20 000 FCFA',
      subtitle: 'Offre du jour 🔥',
      buttonLabel: 'En profiter',
      gradient: [Color(0xFF1A56DB), Color(0xFF0EA5E9)],
    ),
    BannerData(
      title: 'Nouveautés\nTextile & Mode',
      subtitle: 'Collection 2026 ✨',
      buttonLabel: 'Découvrir',
      gradient: [Color(0xFF7C3AED), Color(0xFFEC4899)],
    ),
    BannerData(
      title: 'Livrez vos colis\npartout à Ouaga',
      subtitle: 'Service rapide 🛵',
      buttonLabel: 'Demander',
      gradient: [Color(0xFF00BFA5), Color(0xFF1A56DB)],
    ),
    BannerData(
      title: 'Électro-ménager\nà prix réduits',
      subtitle: 'Jusqu\u0027a -20% 🏷',
      buttonLabel: 'Voir les offres',
      gradient: [Color(0xFFF59E0B), Color(0xFFEF4444)],
    ),
  ];
  late String _categorie;
  String _search = '';
  final _searchCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  bool _scrolled = false;

  static const List<String> _baseCategories = [
    'Tout',
    'Vêtements',
    'Électro-ménager',
    'Textile',
    'Aliments',
    'Habitation',
    'Autre',
  ];

  List<String> get _categories {
    final list = List<String>.from(_baseCategories);
    final seen = _baseCategories.map(_normalize).toSet();
    for (final p in _catalogue) {
      final cat = p.category.trim();
      if (cat.isNotEmpty && !seen.contains(_normalize(cat))) {
        seen.add(_normalize(cat));
        list.add(cat);
      }
    }
    return list;
  }

  /// Normalise une chaîne (minuscules, sans accents, sans espaces superflus)
  static String _normalize(String input) {
    var s = input.trim().toLowerCase();
    const withAccents = 'àáâãäåçèéêëìíîïñòóôõöùúûüýÿ';
    const withoutAccents = 'aaaaaaceeeeiiiinooooouuuuyy';
    for (int i = 0; i < withAccents.length; i++) {
      s = s.replaceAll(withAccents[i], withoutAccents[i]);
    }
    return s.replaceAll(RegExp(r'[^a-z0-9]'), '');
  }

  /// Compare deux catégories sans distinction d'accents ou de casse
  bool _matchCategory(String productCat, String filterCat) {
    if (filterCat == 'Tout') return true;
    final normFilter = _normalize(filterCat);
    final normProd = _normalize(productCat);
    if (normProd == normFilter) return true;
    return normProd.startsWith(normFilter) || normFilter.startsWith(normProd);
  }

  /// Vérifie si la puce de catégorie correspond exactement à la catégorie actuellement sélectionnée
  bool _isCategorySelected(String cat, String selectedCat) {
    if (selectedCat == 'Tout') return cat == 'Tout';
    if (cat == 'Tout') return false;
    return _normalize(cat) == _normalize(selectedCat);
  }

  /*
    'Tout',
    'Vêtements',
    'Électro-ménager',
    'Textile',
    'Aliments',
  ];
  */
  List<Product> _catalogue = [];

  // ── Profil utilisateur (pour la salutation et l'avatar) ──
  String? _prenomUtilisateur;
  String? _nomUtilisateur;
  String? _avatarUrlUtilisateur;

  // ── Compteurs dynamiques des commandes (temps réel) ──────────
  // _commandesActives : commandes en cours ou chez le vendeur (badge "Achats")
  // _commandesSuivies : commandes en livraison active (badge "Suivies")
  int _commandesActives = 0;
  int _commandesSuivies = 0;
  StreamSubscription<List<Map<String, dynamic>>>? _commandesSub;

  @override
  void initState() {
    super.initState();
    _loadCatalogue();
    _categorie = widget.initialCategory ?? 'Tout';
    _loadProfilePrenom();
    _abonnerCommandesStream();
    // Carousel
    _bannerCtrl = PageController(viewportFraction: 0.92);
    _bannerTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      final next = (_currentBanner + 1) % _banners.length;
      if (_bannerCtrl.hasClients) {
        _bannerCtrl.animateToPage(
          next,
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeInOut,
        );
      }
    });
    _scrollCtrl.addListener(() {
      final s = _scrollCtrl.offset > 10;
      if (s != _scrolled) setState(() => _scrolled = s);
    });
  }

  /// Charge uniquement le prénom du profil connecté, pour le message
  /// de salutation affiché sous le logo (voir GreetingHelper).
  Future<void> _loadProfilePrenom() async {
    try {
      final profile = await SupabaseService.getProfile();
      if (mounted) {
        setState(() {
          _prenomUtilisateur = profile?['first_name'] as String?;
          _nomUtilisateur = profile?['last_name'] as String?;
          _avatarUrlUtilisateur = profile?['avatar_url'] as String?;
        });
      }
    } catch (e) {
      // Pas grave si ça échoue : la salutation et l'avatar s'afficheront
      // en version repli (sans nom / icône générique).
      print('Erreur chargement profil pour salutation/avatar: $e');
    }
  }

  @override
  void didUpdateWidget(HomeAcheteurScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialCategory != null &&
        widget.initialCategory != oldWidget.initialCategory) {
      setState(() {
        _categorie = widget.initialCategory!;
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route != null) {
      routeObserver.subscribe(this, route);
    }
  }

  @override
  void didPopNext() {
    // L'écran redevient visible après qu'une page au-dessus a été fermée
    _loadCatalogue();
  }

  /// Charge le catalogue depuis Supabase
  Future<void> _loadCatalogue() async {
    try {
      print('DEBUG HomeAcheteur: Chargement du catalogue...');
      final products = await SupabaseService.fetchProducts();
      print('DEBUG HomeAcheteur: ${products.length} produits récupérés');

      if (mounted) {
        final catalogue = products.map((p) {
          final currentStock = (p['stock'] as num?)?.toInt() ?? 0;

          String mainImg = (p['image_url'] != null)
              ? p['image_url']
                    .toString()
                    .replaceAll(RegExp(r'[\{\}\[\]"\s]'), '')
                    .trim()
              : '';

          String? suppImgStr;
          if (p['images_supplementaires'] != null) {
            if (p['images_supplementaires'] is List) {
              suppImgStr = (p['images_supplementaires'] as List)
                  .map(
                    (e) => e
                        .toString()
                        .replaceAll(RegExp(r'[\{\}\[\]"\s]'), '')
                        .trim(),
                  )
                  .where((e) => e.isNotEmpty)
                  .join(',');
            } else {
              suppImgStr = p['images_supplementaires']
                  .toString()
                  .replaceAll(RegExp(r'[\{\}\[\]"\s]'), '')
                  .trim();
            }
          }

          if (mainImg.isEmpty && suppImgStr != null && suppImgStr.isNotEmpty) {
            mainImg = suppImgStr.split(',').first;
          }

          return Product(
            name: p['name'] ?? 'Produit sans nom',
            category: p['category'] ?? 'Divers',
            price: '${p['price'] ?? 0} FCFA',
            icon: Icons.shopping_bag_outlined,
            imageUrl: mainImg.isNotEmpty
                ? mainImg
                : 'https://picsum.photos/seed/${p['id']}/400/300',
            boutique: p['shops'] != null
                ? (p['shops']['name'] ?? '')
                : 'GoDeliver',
            rating: (p['shops'] != null && p['shops']['rating'] != null)
                ? (p['shops']['rating'] as num).toDouble()
                : 0.0,
            imagesSupplementaires: suppImgStr,
            shopId: p['shop_id']?.toString(),
            stock: currentStock,
            initialStock:
                (p['initial_stock'] as num?)?.toInt() ??
                (currentStock > 0 ? currentStock * 2 : 100),
            description: p['description'] as String?,
            productId: p['id']?.toString(),
            // ── Promo : récupéré depuis la base de données ──
            discountPercent: p['discount_percent'] != null
                ? (p['discount_percent'] as num).toInt()
                : null,
          );
        }).toList();

        setState(() {
          _catalogue = catalogue;
        });
        // Charger les favoris depuis Supabase avec le catalogue
        await loadFavorisFromSupabase(catalogue);
        if (mounted) setState(() {});
      }
    } catch (e) {
      print('ERROR HomeAcheteur: Erreur chargement catalogue: $e');
      // Fallback aux données fictives en cas d'erreur
      _catalogue = buildCatalogueAcheteurDemo();
      if (mounted) setState(() {});
    }
  }

  @override
  void dispose() {
    routeObserver.unsubscribe(this);
    _commandesSub?.cancel();
    _searchCtrl.dispose();
    _scrollCtrl.dispose();
    _bannerCtrl.dispose();
    _bannerTimer?.cancel();
    super.dispose();
  }

  List<Product> get _filtered => _catalogue.where((p) {
    final matchCat = _matchCategory(p.category, _categorie);
    if (_search.isEmpty) return matchCat;
    final normSearch = _normalize(_search);
    final normName = _normalize(p.name);
    final normCat = _normalize(p.category);
    final matchSearch =
        normName.contains(normSearch) || normCat.contains(normSearch);
    return matchCat && matchSearch;
  }).toList();

  /*
  List<Product> get _filteredOld => _catalogue.where((p) {
    // Comparaison insensible à la casse et aux accents pour le filtre de catégorie
    final matchCat = _categorie == 'Tout' || p.category.toLowerCase() == _categorie.toLowerCase();
    final matchSearch =
        _search.isEmpty ||
        p.name.toLowerCase().contains(_search.toLowerCase()) ||
        p.category.toLowerCase().contains(_search.toLowerCase());
    return matchCat && matchSearch;
  }).toList();

  */
  int get _cartCount => globalCartItems.fold(0, (s, i) => s + i.quantity);

  // ── Stream temps réel des commandes ──────────────────────────
  void _abonnerCommandesStream() {
    _commandesSub?.cancel();
    _commandesSub = SupabaseService.streamMesCommandesAcheteur().listen(
      (rows) {
        if (!mounted) return;
        int actives = 0; // chez vendeur ou en_attente
        int suivies = 0; // en livraison active
        for (final r in rows) {
          final statut = r['statut']?.toString() ?? '';
          switch (statut) {
            case 'en_attente':
            case 'nouvelle':
            case 'pending':
            case 'acceptee':
            case 'retrait_boutique':
              actives++;
              break;
            case 'en_cours':
            case 'en_attente_recuperation':
            case 'livreur_present':
              suivies++;
              break;
          }
        }
        setState(() {
          _commandesActives = actives;
          _commandesSuivies = suivies;
        });
      },
      onError: (_) {}, // silencieux si pas de connexion
    );
  }

  // ── Responsive ──────────────────────────────────────────────
  int _colonnes(double width) {
    if (width >= 1200) return 4;
    if (width >= 800) return 3;
    if (width >= 500) return 2;
    return 2;
  }

  double _cardWidth(double screenWidth, int cols) {
    const padding = 32.0;
    const spacing = 12.0;
    return (screenWidth - padding - spacing * (cols - 1)) / cols;
  }

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    final cols = _colonnes(w);

    return Scaffold(
      backgroundColor: _bg,
      body: NestedScrollView(
        controller: _scrollCtrl,
        headerSliverBuilder: (_, __) => [
          _buildAppBar(w),
          _buildGreetingBar(w),
          _buildSearchBar(),
        ],
        body: _tabIndex == 0 ? _buildHome(cols, w) : _buildPlaceholder(),
      ),
      bottomNavigationBar: _buildBottomNav(),
      floatingActionButton: null,
    );
  }

  // ── AppBar ───────────────────────────────────────────────────
  SliverAppBar _buildAppBar(double w) {
    final maxW = w > 900 ? 900.0 : w;
    final showBrandText = w > 420;
    final showPanierText = w > 375;
    final showLocationText = w > 340;
    final spacing = w > 360 ? 8.0 : 4.0;

    return SliverAppBar(
      pinned: true,
      floating: true,
      snap: true,
      elevation: _scrolled ? 2 : 0,
      backgroundColor: _white,
      surfaceTintColor: _white,
      shadowColor: Colors.black.withOpacity(0.08),
      title: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxW),
          child: Row(
            children: [
              // Logo GoDeliver
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Image.asset(
                    'assets/logo_scooter.png',
                    height: 50,
                    fit: BoxFit.contain,
                  ),
                  if (showBrandText)
                    Padding(
                      padding: const EdgeInsets.only(top: 14),
                      child: ShaderMask(
                        shaderCallback: (bounds) => const LinearGradient(
                          colors: [Color(0xFF2196F3), Color(0xFF00BFA5)],
                        ).createShader(bounds),
                        child: Text(
                          'GoDeliver',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const Spacer(),
              // Localisation
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: _blue.withOpacity(0.06),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.location_on_rounded,
                        color: _blue,
                        size: 14,
                      ),
                      if (showLocationText) ...[
                        const SizedBox(width: 4),
                        const Flexible(
                          child: Text(
                            'Ouagadougou',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: _blue,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: _blue,
                          size: 14,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              SizedBox(width: spacing),
              // Alertes / Notifications
              StreamBuilder<List<NotificationModel>>(
                stream: SupabaseService.client.auth.currentUser?.id != null
                    ? NotificationRepository.ecouterNotifications(
                        SupabaseService.client.auth.currentUser!.id,
                      )
                    : const Stream.empty(),
                builder: (context, snapshot) {
                  final notifs = snapshot.data ?? [];
                  final int nonLues = notifs.where((n) => !n.lue).length;
                  return GestureDetector(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const NotificationsScreen(),
                      ),
                    ),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: _blue.withValues(alpha: 0.08),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.notifications_none_rounded,
                            color: _blue,
                            size: 20,
                          ),
                        ),
                        if (nonLues > 0)
                          Positioned(
                            top: -2,
                            right: -2,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 1,
                              ),
                              constraints: const BoxConstraints(
                                minWidth: 16,
                                minHeight: 16,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEF4444),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: Colors.white,
                                  width: 1.5,
                                ),
                              ),
                              child: Text(
                                nonLues > 99 ? '99+' : '$nonLues',
                                textAlign: TextAlign.center,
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
                  );
                },
              ),
              SizedBox(width: spacing),
              // Panier avec badge + texte
              GestureDetector(
                onTap: () =>
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const PanierScreen()),
                    ).then((_) {
                      if (mounted) _loadCatalogue();
                    }),
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: showPanierText ? 12 : 8,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [_blue, _teal]),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: _blue.withOpacity(0.25),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.shopping_basket_rounded,
                        color: _white,
                        size: 16,
                      ),
                      if (showPanierText) ...[
                        const SizedBox(width: 5),
                        const Text(
                          'Panier',
                          style: TextStyle(
                            color: _white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                      if (_cartCount > 0) ...[
                        const SizedBox(width: 5),
                        Container(
                          width: 18,
                          height: 18,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.15),
                                blurRadius: 4,
                              ),
                            ],
                          ),
                          child: Center(
                            child: Text(
                              '$_cartCount',
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: _blue,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      automaticallyImplyLeading: false,
    );
  }

  // ── Barre de salutation ──────────────────────────────────────
  // Affichée juste sous le logo/AppBar, avant la barre de recherche.
  // Le message change selon l'heure (Bonjour/Bon après-midi/Bonsoir)
  // et inclut le prénom de l'utilisateur connecté s'il est disponible.
  SliverToBoxAdapter _buildGreetingBar(double w) => SliverToBoxAdapter(
    child: Container(
      color: _white,
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: Align(
            alignment: Alignment.centerLeft,
            child: GreetingHelper.buildGreetingWidget(_prenomUtilisateur),
          ),
        ),
      ),
    ),
  );

  // ── Barre de recherche ───────────────────────────────────────
  SliverToBoxAdapter _buildSearchBar() => SliverToBoxAdapter(
    child: Container(
      color: _white,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: Container(
            height: 44,
            decoration: BoxDecoration(
              color: _bg,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Row(
              children: [
                const SizedBox(width: 14),
                const Icon(Icons.search_rounded, color: _grey, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: (v) => setState(() => _search = v),
                    decoration: InputDecoration(
                      hintText: 'Rechercher un produit...',
                      hintStyle: TextStyle(
                        color: _grey.withOpacity(0.6),
                        fontSize: 13,
                      ),
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    style: const TextStyle(fontSize: 13, color: _dark),
                  ),
                ),
                if (_search.isNotEmpty)
                  GestureDetector(
                    onTap: () {
                      _searchCtrl.clear();
                      setState(() => _search = '');
                    },
                    child: Padding(
                      padding: const EdgeInsets.only(right: 10),
                      child: Icon(Icons.close_rounded, color: _grey, size: 16),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  // ── Catégories ───────────────────────────────────────────────
  /* (Doublon inutilisé) SliverToBoxAdapter _buildCategories() => SliverToBoxAdapter(
    child: Container(
      color: _white,
      height: 44,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _categories.length,
        itemBuilder: (_, i) {
          final cat = _categories[i];
          final sel = _isCategorySelected(cat, _categorie);
          return GestureDetector(
          behavior: HitTestBehavior.opaque,
            onTap: () => setState(() {
            if (sel && cat != 'Tout') {
              _categorie = 'Tout';
            } else {
              _categorie = cat;
            }
          }),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(right: 8, bottom: 8, top: 4),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: sel ? _blue : _bg,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: sel ? _blue : const Color(0xFFE2E8F0),
                ),
              ),
              child: Center(
                child: Text(
                  cat,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: sel ? FontWeight.bold : FontWeight.w500,
                    color: sel ? _white : _grey,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    ),
  );

  // ── Corps principal ──────────────────────────────────────────
  */
  Widget _buildHome(int cols, double w) {
    final maxW = w > 1200 ? 1200.0 : w;
    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        // Annonces institutionnelles payantes (grandes institutions)
        const SliverToBoxAdapter(child: InstitutionalBannerCarousel()),
        // Services rapides
        SliverToBoxAdapter(child: _buildServices(w)),
        const SliverToBoxAdapter(child: SizedBox(height: 12)),
        // Bouton Demande
        SliverToBoxAdapter(child: _buildDemandeBtn()),
        const SliverToBoxAdapter(child: SizedBox(height: 12)),
        // Catégories
        SliverToBoxAdapter(child: _buildCategoriesBody()),

        // Section produits
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxW),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _search.isNotEmpty
                          ? '${_filtered.length} résultats'
                          : _categorie == 'Tout'
                          ? 'Populaires près de vous'
                          : _categorie,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: _dark,
                      ),
                    ),
                    if (_search.isEmpty)
                      GestureDetector(
                        onTap: () async {
                          if (_categorie != 'Tout') {
                            setState(() => _categorie = 'Tout');
                          } else {
                            final chosen = await Navigator.push<String>(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    const CategoriesAcheteurScreen(),
                              ),
                            );
                            if (chosen != null && mounted) {
                              setState(() => _categorie = chosen);
                            }
                          }
                        },
                        child: Text(
                          _categorie != 'Tout' ? 'Tout afficher' : 'Voir tout',
                          style: TextStyle(
                            fontSize: 12,
                            color: _blue,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),

        // Grille produits responsive
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            16,
            0,
            16,
            MediaQuery.of(context).padding.bottom + 80,
          ),
          sliver: SliverToBoxAdapter(
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxW),
                child: _filtered.isEmpty ? _buildEmpty() : _buildGrid(cols, w),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildGrid(int cols, double w) {
    final maxW = w > 1200 ? 1200.0 : w;
    final cardW = _cardWidth(maxW > w ? w - 32 : maxW - 32, cols);

    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: _filtered
          .map(
            (p) => SizedBox(width: cardW, child: _buildProductCard(p, cardW)),
          )
          .toList(),
    );
  }

  // ── Carousel bannières ──────────────────────────────────────────────────
  Widget _buildDemandeBtn() => Padding(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
    child: Center(
      child: GestureDetector(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const DemandeServicesScreen()),
        ),
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 24),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF00BFA5), Color(0xFF1A56DB)],
            ),
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF1A56DB).withOpacity(0.25),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.delivery_dining_rounded,
                color: Colors.white,
                size: 18,
              ),
              SizedBox(width: 6),
              Text(
                appSettings.isFrench
                    ? 'Demande de services'
                    : 'Service request',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
              SizedBox(width: 6),
              Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 14),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _buildCategoriesBody() => SizedBox(
    height: 48,
    child: ListView.builder(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      itemCount: _categories.length,
      itemBuilder: (_, i) {
        final cat = _categories[i];
        final sel = _isCategorySelected(cat, _categorie);
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => setState(() {
            if (sel && cat != 'Tout') {
              _categorie = 'Tout';
            } else {
              _categorie = cat;
            }
          }),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            margin: const EdgeInsets.only(right: 8),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: sel ? const Color(0xFF1A56DB) : Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: sel ? const Color(0xFF1A56DB) : const Color(0xFFE2E8F0),
              ),
            ),
            child: Center(
              child: Text(
                cat,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: sel ? FontWeight.bold : FontWeight.w500,
                  color: sel ? Colors.white : const Color(0xFF64748B),
                ),
              ),
            ),
          ),
        );
      },
    ),
  );

  Widget _buildBanner(double w) {
    return Column(
      children: [
        SizedBox(
          height: R.imgH(context, 0.175, min: 120, max: 200),
          child: PageView.builder(
            controller: _bannerCtrl,
            itemCount: _banners.length,
            onPageChanged: (i) => setState(() => _currentBanner = i),
            itemBuilder: (_, i) => _bannerSlide(_banners[i]),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(_banners.length, (i) {
            final sel = i == _currentBanner;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: sel ? 20 : 6,
              height: 6,
              decoration: BoxDecoration(
                color: sel
                    ? const Color(0xFF1A56DB)
                    : const Color(0xFF1A56DB).withOpacity(0.2),
                borderRadius: BorderRadius.circular(3),
              ),
            );
          }),
        ),
      ],
    );
  }

  Widget _bannerSlide(BannerData b) {
    return Container(
      margin: const EdgeInsets.fromLTRB(8, 12, 8, 0),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: b.gradient,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: b.gradient.first.withOpacity(0.3),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Stack(
        children: [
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
            bottom: -20,
            child: Container(
              width: 70,
              height: 70,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.05),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          b.subtitle,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        b.title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          b.buttonLabel,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: b.gradient.first,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.delivery_dining_rounded,
                  color: Colors.white,
                  size: 52,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Services rapides ─────────────────────────────────────────
  Widget _buildServices(double w) {
    final services = [
      {
        'label': 'Achats',
        'icon': Icons.shopping_bag_outlined,
        'bg': const Color(0xFFEFF6FF),
        'color': const Color(0xFF1A56DB),
        'badge': _commandesActives,
        'action': () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const CommandesAcheteurScreen()),
        ).then((_) => setState(() {})),
      },
      {
        'label': 'Boutiques',
        'icon': Icons.store,
        'bg': const Color(0xFFEAF3DE),
        'color': const Color(0xFF16A34A),
        'badge': 0,
        'action': () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => ListeBoutiquesScreen()),
        ),
      },
      {
        'label': 'Suivies',
        'icon': Icons.shopping_cart_checkout_outlined,
        'bg': const Color(0xFFFFF7ED),
        'color': const Color(0xFFF59E0B),
        'badge': _commandesSuivies,
        'action': () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const MesCommandesScreen()),
        ).then((_) => setState(() {})),
      },
      {
        'label': 'Favories',
        'icon': Icons.favorite_border_outlined,
        'bg': const Color(0xFFFDF2F8),
        'color': const Color(0xFFEC4899),
        'badge': 0,
        'action': () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const FavorisScreen()),
        ).then((_) => setState(() {})),
      },
    ];

    final maxW = w > 600 ? 600.0 : w;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxW),
          child: Row(
            children: services
                .map(
                  (s) => Expanded(
                    child: GestureDetector(
                      onTap: s['action'] as VoidCallback,
                      child: Column(
                        children: [
                          Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Container(
                                width: 50,
                                height: 50,
                                decoration: BoxDecoration(
                                  color: s['bg'] as Color,
                                  borderRadius: BorderRadius.circular(14),
                                  boxShadow: [
                                    BoxShadow(
                                      color: (s['color'] as Color).withValues(
                                        alpha: 0.12,
                                      ),
                                      blurRadius: 8,
                                      offset: const Offset(0, 3),
                                    ),
                                  ],
                                ),
                                child: Icon(
                                  s['icon'] as IconData,
                                  color: s['color'] as Color,
                                  size: 22,
                                ),
                              ),
                              // Badge dynamique
                              if ((s['badge'] as int) > 0)
                                Positioned(
                                  top: -5,
                                  right: -5,
                                  child: TweenAnimationBuilder<double>(
                                    tween: Tween(begin: 0.5, end: 1.0),
                                    duration: const Duration(milliseconds: 300),
                                    curve: Curves.elasticOut,
                                    builder: (_, scale, child) =>
                                        Transform.scale(
                                          scale: scale,
                                          child: child,
                                        ),
                                    child: Container(
                                      constraints: const BoxConstraints(
                                        minWidth: 18,
                                        minHeight: 18,
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 4,
                                        vertical: 1,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.red,
                                        borderRadius: BorderRadius.circular(9),
                                        border: Border.all(
                                          color: Colors.white,
                                          width: 1.5,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.red.withValues(
                                              alpha: 0.4,
                                            ),
                                            blurRadius: 6,
                                            offset: const Offset(0, 2),
                                          ),
                                        ],
                                      ),
                                      child: Text(
                                        '${s['badge'] as int}',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 9,
                                          fontWeight: FontWeight.bold,
                                          height: 1.2,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          Text(
                            s['label'] as String,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: _dark,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        ),
      ),
    );
  }

  // ── Carte produit ────────────────────────────────────────────
  Widget _buildProductCard(Product p, double cardW) {
    final imgH = cardW * 0.65; // ratio 3:2 limité

    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => DetailProduitScreen(
            productName: p.name,
            productPrice: p.price,
            category: p.category,
            icon: p.icon,
            imageUrl: p.imageUrl,
            imagesSupplementaires: p.imagesSupplementaires,
            productId: p.productId,
            shopId: p.shopId,
            discountPercent: p.discountPercent,
          ),
        ),
      ).then((_) => setState(() {})),
      child: Container(
        decoration: BoxDecoration(
          color: _white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Image ──────────────────────────────────────────
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(14),
              ),
              child: SizedBox(
                height: imgH,
                width: double.infinity,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.network(
                      p.imageUrl,
                      fit: BoxFit.cover,
                      loadingBuilder: (_, child, prog) => prog == null
                          ? child
                          : Container(
                              color: const Color(0xFFF0F6FF),
                              child: Center(
                                child: SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: _blue.withOpacity(0.4),
                                  ),
                                ),
                              ),
                            ),
                      errorBuilder: (_, __, ___) => Container(
                        color: const Color(0xFFEFF6FF),
                        child: Icon(
                          p.icon,
                          color: _blue.withOpacity(0.3),
                          size: 32,
                        ),
                      ),
                    ),
                    // Badges (Nouveau/Promo + Stock)
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (p.isNew || p.hasPromo)
                            Container(
                              margin: const EdgeInsets.only(bottom: 4),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                gradient: p.isNew
                                    ? const LinearGradient(
                                        colors: [
                                          Color(0xFF16A34A),
                                          Color(0xFF059669),
                                        ],
                                      )
                                    : const LinearGradient(
                                        colors: [
                                          Color(0xFFDC2626),
                                          Color(0xFFEA580C),
                                        ],
                                      ),
                                borderRadius: BorderRadius.circular(6),
                                boxShadow: [
                                  BoxShadow(
                                    color:
                                        (p.isNew
                                                ? const Color(0xFF16A34A)
                                                : const Color(0xFFDC2626))
                                            .withOpacity(0.4),
                                    blurRadius: 6,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Text(
                                p.isNew
                                    ? '✨ Nouveau'
                                    : '🔥 -${p.discountPercent}%',
                                style: const TextStyle(
                                  fontSize: 9,
                                  color: _white,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.3,
                                ),
                              ),
                            ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.55),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  p.stock <= 0
                                      ? 'Rupture'
                                      : '${(p.stockPercent * 100).round()}%',
                                  style: const TextStyle(
                                    fontSize: 9,
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                SizedBox(
                                  width: 50,
                                  height: 5,
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(3),
                                    child: LinearProgressIndicator(
                                      value: p.stockPercent,
                                      backgroundColor: Colors.white.withOpacity(
                                        0.3,
                                      ),
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        p.stockColor,
                                      ),
                                      minHeight: 5,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Favori
                    Positioned(
                      top: 8,
                      right: 8,
                      child: GestureDetector(
                        onTap: () async {
                          final isFav =
                              globalFavorisIds.contains(p.productId) ||
                              globalFavorisItems.any(
                                (item) => item.name == p.name,
                              );
                          if (isFav) {
                            await removeFavori(p);
                            if (mounted) {
                              setState(() {});
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('${p.name} retiré des favoris'),
                                  duration: const Duration(seconds: 1),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            }
                          } else {
                            await addFavori(p);
                            if (mounted) {
                              setState(() {});
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('${p.name} ajouté aux favoris'),
                                  duration: const Duration(seconds: 1),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            }
                          }
                        },

                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: _white,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.1),
                                blurRadius: 4,
                              ),
                            ],
                          ),
                          child: Icon(
                            globalFavorisItems.any(
                                  (item) => item.name == p.name,
                                )
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            size: 14,
                            color:
                                globalFavorisItems.any(
                                  (item) => item.name == p.name,
                                )
                                ? Colors.red
                                : Colors.grey,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // ── Infos ──────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Catégorie + boutique
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: _blue.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          p.category,
                          style: TextStyle(
                            fontSize: 9,
                            color: _blue,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  // Nom
                  Text(
                    p.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: _dark,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 4),
                  // Note
                  if (p.rating != null)
                    Row(
                      children: [
                        const Icon(
                          Icons.star_rounded,
                          color: Color(0xFFF59E0B),
                          size: 12,
                        ),
                        const SizedBox(width: 2),
                        Text(
                          '${p.rating}',
                          style: const TextStyle(
                            fontSize: 10,
                            color: _grey,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            p.boutique,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 10, color: _grey),
                          ),
                        ),
                      ],
                    ),
                  const SizedBox(height: 8),
                  // Prix + bouton panier
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Prix barré si promo
                            if (p.hasPromo)
                              Text(
                                p.price,
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w500,
                                  color: _grey,
                                  decoration: TextDecoration.lineThrough,
                                  decorationColor: Color(0xFFDC2626),
                                  decorationThickness: 1.8,
                                ),
                              ),
                            // Prix final (réduit si promo, normal sinon)
                            Text(
                              p.hasPromo ? p.discountedPrice : p.price,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: p.hasPromo
                                    ? const Color(0xFFDC2626)
                                    : _blue,
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Bouton Panier avec texte
                      GestureDetector(
                        onTap: p.stock > 0
                            ? () {
                                // Utilise le prix réduit si promo active
                                final price = p.hasPromo
                                    ? p.discountedPriceInt
                                    : p.priceInt;
                                globalCartItems.add(
                                  CartItem(
                                    name: p.name,
                                    brand: p.boutique,
                                    detail: '${p.category} • 1 unité',
                                    price: price,
                                    quantity: 1,
                                    icon: p.icon,
                                    imageUrl: p.imageUrl,
                                    shopId: p.shopId,
                                    productId: p.productId,
                                    maxStock: p.stock,
                                  ),
                                );
                                // Mettre à jour le shopId global si disponible
                                if (p.shopId != null) {
                                  globalCurrentShopId = p.shopId;
                                }
                                setState(() {});
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Row(
                                      children: [
                                        const Icon(
                                          Icons.check_circle_rounded,
                                          color: Colors.white,
                                          size: 16,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            '${p.name} ajouté au panier',
                                            style: const TextStyle(
                                              fontSize: 12,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    backgroundColor: _green,
                                    duration: const Duration(seconds: 2),
                                    behavior: SnackBarBehavior.floating,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    action: SnackBarAction(
                                      label: 'Voir',
                                      textColor: Colors.white,
                                      onPressed: () =>
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) =>
                                                  const PanierScreen(),
                                            ),
                                          ).then((_) {
                                            if (mounted) _loadCatalogue();
                                          }),
                                    ),
                                  ),
                                );
                              }
                            : null,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            gradient: p.stock > 0
                                ? const LinearGradient(colors: [_blue, _teal])
                                : null,
                            color: p.stock > 0 ? null : Colors.grey.shade400,
                            borderRadius: BorderRadius.circular(10),
                            boxShadow: p.stock > 0
                                ? [
                                    BoxShadow(
                                      color: _blue.withOpacity(0.25),
                                      blurRadius: 6,
                                      offset: const Offset(0, 2),
                                    ),
                                  ]
                                : [],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                p.stock > 0
                                    ? Icons.add_shopping_cart_rounded
                                    : Icons.remove_shopping_cart_rounded,
                                color: _white,
                                size: 13,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                p.stock > 0 ? 'Panier' : 'Indisponible',
                                style: const TextStyle(
                                  color: _white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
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

  Widget _buildEmpty() => Center(
    child: Padding(
      padding: const EdgeInsets.all(40),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.search_off_rounded,
            size: 60,
            color: _grey.withOpacity(0.3),
          ),
          const SizedBox(height: 12),
          Text(
            'Aucun produit trouvé',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: _grey,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Essayez une autre recherche',
            style: TextStyle(fontSize: 12, color: _grey.withOpacity(0.7)),
          ),
        ],
      ),
    ),
  );

  Widget _buildPlaceholder() =>
      const Center(child: Text('En cours de développement'));

  // ── Bottom Nav ───────────────────────────────────────────────
  Widget _buildBottomNav() {
    final items = [
      {'icon': Icons.home_rounded, 'label': 'Accueil'},
      {'icon': Icons.people_alt_outlined, 'label': 'Livreurs'},
      {'icon': Icons.store, 'label': 'Boutiques'},
      {'icon': Icons.person_outline_rounded, 'label': 'Profil'},
    ];

    return Container(
      decoration: BoxDecoration(
        color: _white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: List.generate(items.length, (i) {
              final sel = i == _tabIndex;
              return Expanded(
                child: GestureDetector(
                  onTap: () {
                    if (i == 0) {
                      _searchCtrl.clear();
                      _search = '';
                      _categorie = 'Tout';
                      _loadCatalogue();
                      if (_scrollCtrl.hasClients) {
                        _scrollCtrl.animateTo(
                          0.0,
                          duration: const Duration(milliseconds: 500),
                          curve: Curves.easeInOut,
                        );
                      }
                    }
                    if (i == 1) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ListeLivreursScreen(),
                        ),
                      );
                      return;
                    }
                    if (i == 2) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ListeBoutiquesScreen(),
                        ),
                      );
                      return;
                    }
                    if (i == 3) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ProfilAcheteurScreen(),
                        ),
                      );
                      return;
                    }
                    setState(() => _tabIndex = i);
                  },
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: sel ? 40 : 36,
                        height: sel ? 40 : 36,
                        decoration: BoxDecoration(
                          color: sel
                              ? _blue.withOpacity(0.1)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            // L'onglet "Profil" (index 3) affiche l'avatar
                            // de l'utilisateur (photo ou initiales) à la
                            // place de l'icône générique "personne".
                            if (i == 3)
                              GreetingHelper.buildProfileAvatar(
                                avatarUrl: _avatarUrlUtilisateur,
                                prenom: _prenomUtilisateur,
                                nom: _nomUtilisateur,
                                size: 27,
                                selected: sel,
                              )
                            else
                              Icon(
                                items[i]['icon'] as IconData,
                                color: sel ? _blue : _grey,
                                size: sel ? 22 : 20,
                              ),
                            if (i == 0 && _cartCount > 0)
                              Positioned(
                                top: 4,
                                right: 4,
                                child: Container(
                                  width: 8,
                                  height: 8,
                                  decoration: const BoxDecoration(
                                    color: Colors.red,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        items[i]['label'] as String,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: sel ? FontWeight.bold : FontWeight.normal,
                          color: sel ? _blue : _grey,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

// Couleur verte pour snackbar
const _green = Color(0xFF16A34A);
