import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../services/supabase_service.dart';
import 'panier_screen.dart';
import '../../models/product.dart';
import 'favoris_screen.dart';
import 'detail_boutique_screen.dart';
import '../../utils/responsive_utils.dart';

class DetailProduitScreen extends StatefulWidget {
  final String productName;
  final String productPrice;
  final String category;
  final IconData icon;
  final String? imageUrl;
  final String? imagesSupplementaires;
  final String? shopId;
  final String? productId; // ID du produit dans Supabase
  final int? discountPercent; // % de réduction (promo active)

  const DetailProduitScreen({
    super.key,
    required this.productName,
    required this.productPrice,
    required this.category,
    required this.icon,
    this.imageUrl,
    this.imagesSupplementaires,
    this.shopId,
    this.productId,
    this.discountPercent,
  });

  @override
  State<DetailProduitScreen> createState() => _DetailProduitScreenState();
}

// Mémoire de session pour les vues (static = partagée entre instances)
class _DetailProduitScreenState extends State<DetailProduitScreen> {
  static final Set<String> _viewedProducts = {};
  // ─── Couleurs GoDeliver ──────────────────────────────────────
  static const _blue = Color(0xFF2196F3);
  static const _teal = Color(0xFF00BFA5);
  static const _textDark = Color(0xFF1A1A2E);
  static const _textGrey = Color(0xFF6B7280);
  static const _bgLight = Color(0xFFF4F7FB);

  bool _isFavori = false;
  bool _isLoadingData = true;

  int _vues = 0;
  int _interets = 0;
  int _commentairesCount = 0;
  String _description = 'Chargement...';
  List<String> _fetchedImages = [];

  // Commentaires
  List<Map<String, dynamic>> _comments = [];
  final TextEditingController _commentController = TextEditingController();
  bool _isSendingComment = false;
  String? _replyingToCommentId;
  String? _editingCommentId;
  static const int _commentMaxLength = 500;

  // Infos Boutique
  String _shopName = 'Chargement...';
  String _shopRating = '0.0';
  bool _isVerified = false;
  int _shopProductsCount = 0;
  int _shopSalesCount = 0;
  String? _fetchedShopId;
  String _shopAddress = '';
  String _shopCity = '';
  String? _shopQuartier; // nom du quartier obtenu par reverse geocoding GPS

  @override
  void initState() {
    super.initState();
    _isFavori = widget.productId != null
        ? globalFavorisIds.contains(widget.productId)
        : globalFavorisItems.any((p) => p.name == widget.productName);
    _loadProductAndShopDetails();
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _loadProductAndShopDetails() async {
    try {
      if (widget.productId != null) {
        // 1. Fetch product
        final productData = await SupabaseService.client
            .from('products')
            .select()
            .eq('id', widget.productId!)
            .maybeSingle();

        if (productData != null && mounted) {
          int currentViews = productData['views_count'] ?? 0;

          final currentUser = SupabaseService.client.auth.currentUser;
          if (currentUser != null) {
            try {
              // Option B: Insert into product_views
              final res = await SupabaseService.client
                  .from('product_views')
                  .insert({
                    'product_id': widget.productId!,
                    'user_id': currentUser.id,
                  })
                  .select();

              if (res.isNotEmpty) {
                await SupabaseService.client
                    .from('products')
                    .update({'views_count': currentViews + 1})
                    .eq('id', widget.productId!);
                currentViews += 1;
              }
            } catch (e) {
              // La contrainte unique échoue silencieusement si déjà vu
              print('Utilisateur a déjà vu ce produit ou erreur : $e');
            }
          } else {
            // Mode invité
            if (!_viewedProducts.contains(widget.productId!)) {
              try {
                await SupabaseService.client
                    .from('products')
                    .update({'views_count': currentViews + 1})
                    .eq('id', widget.productId!);
                _viewedProducts.add(widget.productId!);
                currentViews += 1;
              } catch (e) {
                print('Erreur MAJ vues invité: $e');
              }
            }
          }

          // Extraction des images réelles du produit
          final List<String> loadedImgs = [];
          final rawImg = productData['image_url'] ?? productData['photo_url'];
          if (rawImg != null && rawImg.toString().trim().isNotEmpty) {
            loadedImgs.add(rawImg.toString().trim());
          }
          final rawImgs = productData['images'];
          if (rawImgs is List) {
            for (final im in rawImgs) {
              if (im != null && im.toString().trim().isNotEmpty) {
                loadedImgs.add(im.toString().trim());
              }
            }
          } else if (rawImgs is String && rawImgs.trim().isNotEmpty) {
            loadedImgs.addAll(rawImgs.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty));
          }

          setState(() {
            _description =
                productData['description'] ?? 'Aucune description fournie.';
            _vues = currentViews;
            _interets = productData['likes_count'] ?? 0;
            if (loadedImgs.isNotEmpty) {
              _fetchedImages = loadedImgs;
            }
          });

          // 2. Fetch comments and count
          try {
            final commentsRes = await SupabaseService.client
                .from('comments')
                .select(
                  'id, content, created_at, user_id, parent_id, profiles(first_name, last_name, avatar_url)',
                )
                .eq('product_id', widget.productId!)
                .order('created_at', ascending: false);

            if (mounted) {
              setState(() {
                _comments = List<Map<String, dynamic>>.from(commentsRes);
                _commentairesCount = _comments.length;
              });
            }
          } catch (e) {
            print('Erreur lecture commentaires: $e');
          }

          // 3. Fetch shop
          final shopId = widget.shopId ?? productData['shop_id']?.toString();
          if (shopId != null) {
            final shopData = await SupabaseService.client
                .from('shops')
                .select()
                .eq('id', shopId)
                .maybeSingle();

            if (shopData != null && mounted) {
              // Fetch total products for this shop dynamically
              final productsCountRes = await SupabaseService.client
                  .from('products')
                  .select('id')
                  .eq('shop_id', shopId)
                  .count();

              // Récupérer la position GPS réelle de la boutique
              final lat = (shopData['latitude'] as num?)?.toDouble();
              final lng = (shopData['longitude'] as num?)?.toDouble();
              setState(() {
                _fetchedShopId = shopId;
                _shopName = shopData['name'] ?? 'Boutique inconnue';
                _shopRating = shopData['rating']?.toString() ?? 'N/A';
                _isVerified = shopData['verified'] ?? false;
                _shopSalesCount = shopData['total_sales'] ?? 0;
                _shopProductsCount = productsCountRes.count;
                _shopAddress = shopData['address'] ?? '';
                _shopCity = shopData['city'] ?? '';
                if (lat != null && lng != null) {
                  _positionBoutique = LatLng(lat, lng);
                }
              });

              // Reverse geocoding : obtenir le vrai nom du quartier depuis les coords GPS
              if (lat != null && lng != null) {
                try {
                  final resp = await http.get(
                    Uri.parse(
                      'https://nominatim.openstreetmap.org/reverse?format=json'
                      '&lat=$lat&lon=$lng&accept-language=fr&zoom=16',
                    ),
                    headers: {'User-Agent': 'GoDeliver/1.0'},
                  );
                  if (resp.statusCode == 200 && mounted) {
                    final data = json.decode(resp.body);
                    final addr = data['address'] as Map<String, dynamic>?;
                    // Priorité : suburb > neighbourhood > quarter > village > city_district
                    final quartier = addr?['suburb']
                        ?? addr?['neighbourhood']
                        ?? addr?['quarter']
                        ?? addr?['village']
                        ?? addr?['city_district']
                        ?? addr?['county'];
                    final ville = addr?['city'] ?? addr?['town'] ?? addr?['state'] ?? _shopCity;
                    if (quartier != null && mounted) {
                      setState(() {
                        _shopQuartier = ville.isNotEmpty
                            ? '$quartier, $ville'
                            : quartier.toString();
                      });
                    } else if (ville.isNotEmpty && mounted) {
                      setState(() => _shopQuartier = ville.toString());
                    }
                  }
                } catch (_) { /* reverse geocoding non bloquant */ }
              }
            }
          }
        }
      } else {
        // Mode simulation si productId manquant (pour pas casser l'UI)
        setState(() {
          _description =
              'Ce produit de qualité supérieure est disponible à la vente...';
          _vues = 20;
          _interets = 0;
          _shopName = 'Boutique Sahel';
          _shopRating = '4.7';
          _isVerified = true;
          _shopSalesCount = 48;
          _shopProductsCount = 12;
        });
      }
    } catch (e) {
      print('Erreur chargement détails produit: $e');
    } finally {
      if (mounted) setState(() => _isLoadingData = false);
    }
  }

  // Images du produit
  List<String> get _images {
    List<String> list = [];
    if (_fetchedImages.isNotEmpty) {
      list.addAll(_fetchedImages);
    }
    if (widget.imageUrl != null && widget.imageUrl!.isNotEmpty) {
      list.add(widget.imageUrl!);
    }
    if (widget.imagesSupplementaires != null &&
        widget.imagesSupplementaires!.isNotEmpty) {
      list.addAll(widget.imagesSupplementaires!.split(',').where((s) => s.trim().isNotEmpty));
    }
    return list.map((s) => s.trim()).where((s) => s.isNotEmpty).toSet().toList();
  }

  String _formatInt(int val) {
    return val.toString().replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]} ',
        ) +
        ' FCFA';
  }

  Future<void> _partagerProduit() async {
    try {
      final int rawPrice = int.tryParse(widget.productPrice.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
      final int discountedPrice = (widget.discountPercent != null && widget.discountPercent! > 0)
          ? (rawPrice * (100 - widget.discountPercent!) ~/ 100)
          : rawPrice;
      final priceStr = _formatInt(discountedPrice);
      final boutique = (_shopName.isNotEmpty && _shopName != 'Chargement...') ? ' chez $_shopName' : '';
      
      final message = 'Découvrez "${widget.productName}"$boutique pour $priceStr sur GoDeliver !\n'
          'Commandez et faites-vous livrer en toute sécurité.';
      
      await Share.share(
        message,
        subject: widget.productName,
      );
    } catch (e) {
      debugPrint('Erreur lors du partage : $e');
    }
  }

  int _imageIndex = 0;

  // Position GPS réelle de la boutique (null = non renseignée)
  LatLng? _positionBoutique;

  @override
  Widget build(BuildContext context) {
    if (_isLoadingData) {
      return const Scaffold(
        backgroundColor: _bgLight,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    // ── Largeur max 640px centrée ──
    final w = MediaQuery.of(context).size.width;
    final maxW = w > 640 ? 640.0 : w;

    return Scaffold(
      backgroundColor: _bgLight,
      body: Center(
        child: SizedBox(
          width: maxW,
          child: Stack(
            children: [
              // ── Contenu principal scrollable ──────────────────
              SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildImageCarousel(),
                    _buildCorpsAnnonce(),
                    const SizedBox(height: 100),
                  ],
                ),
              ),

              // ── Boutons haut (retour + partage) ──────────────
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _circleBtn(
                        Icons.arrow_back_rounded,
                        () => Navigator.pop(context),
                      ),
                      Row(
                        children: [
                          _circleBtn(Icons.share_outlined, _partagerProduit),
                          const SizedBox(width: 8),
                          _circleBtn(
                            _isFavori
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            () async {
                              final newFav = !_isFavori;
                              setState(() {
                                _isFavori = newFav;
                                _interets = newFav
                                    ? _interets + 1
                                    : (_interets - 1).clamp(0, 9999);
                              });

                              final prod = Product(
                                name: widget.productName,
                                category: widget.category,
                                price: widget.productPrice,
                                icon: widget.icon,
                                imageUrl: widget.imageUrl ?? '',
                                imagesSupplementaires:
                                    widget.imagesSupplementaires,
                                productId: widget.productId,
                                shopId: widget.shopId,
                              );

                              if (newFav) {
                                await addFavori(prod);
                              } else {
                                await removeFavori(prod);
                              }

                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      newFav
                                          ? '${widget.productName} ajouté aux favoris'
                                          : '${widget.productName} retiré des favoris',
                                    ),
                                    duration: const Duration(seconds: 1),
                                    behavior: SnackBarBehavior.floating,
                                  ),
                                );
                              }
                            },
                            color: _isFavori ? Colors.red : null,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              // ── Boutons bas flottants ─────────────────────────
              Align(
                alignment: Alignment.bottomCenter,
                child: _buildBottomBar(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Section prix : barré si promo, réduit en rouge, sinon prix normal
  Widget _buildPrixSection() {
    final hasPromo =
        widget.discountPercent != null && widget.discountPercent! > 0;
    final rawPrice =
        int.tryParse(widget.productPrice.replaceAll(RegExp(r'[^0-9]'), '')) ??
        0;
    final discountedInt = hasPromo
        ? (rawPrice * (1 - widget.discountPercent! / 100)).round()
        : rawPrice;

    String _formatInt(int val) {
      return val.toString().replaceAllMapped(
            RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
            (m) => '${m[1]} ',
          ) +
          ' FCFA';
    }

    if (!hasPromo) {
      return Text(
        _formatInt(rawPrice),
        style: const TextStyle(
          fontSize: 26,
          fontWeight: FontWeight.bold,
          color: Color(0xFFDC2626),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Badge promo
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFDC2626), Color(0xFFEA580C)],
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            '🔥 PROMO -${widget.discountPercent}%',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5,
            ),
          ),
        ),
        const SizedBox(height: 6),
        // Prix barré
        Text(
          _formatInt(rawPrice),
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
            color: Color(0xFF9CA3AF),
            decoration: TextDecoration.lineThrough,
            decorationColor: Color(0xFFDC2626),
            decorationThickness: 2.0,
          ),
        ),
        // Prix réduit
        Text(
          _formatInt(discountedInt),
          style: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: Color(0xFFDC2626),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          'Économisez ${_formatInt(rawPrice - discountedInt)}',
          style: const TextStyle(
            fontSize: 11,
            color: Color(0xFF16A34A),
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildImageCarousel() {
    final images = _images;
    if (images.isEmpty) {
      return SizedBox(
        height: R.imgH(context, 0.35, min: 200, max: 380),
        width: double.infinity,
        child: Stack(
          children: [
            Container(
              width: double.infinity,
              height: double.infinity,
              color: _bgLight,
              child: Center(
                child: Icon(
                  widget.icon,
                  size: 80,
                  color: _blue.withValues(alpha: 0.35),
                ),
              ),
            ),
            // Badge type (Vente)
            Positioned(
              top: 56,
              left: 16,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFF16A34A),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  widget.category,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            // Badge vues
            Positioned(
              top: 56,
              right: 16,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.remove_red_eye_outlined,
                      color: Colors.white,
                      size: 14,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '$_vues ${_vues <= 1 ? "vue" : "vues"}',
                      style: const TextStyle(color: Colors.white, fontSize: 11),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }
    return SizedBox(
      height: R.imgH(context, 0.35, min: 200, max: 380),
      width: double.infinity,
      child: Stack(
        children: [
          PageView.builder(
            itemCount: images.length,
            onPageChanged: (i) => setState(() => _imageIndex = i),
            itemBuilder: (_, i) => Image.network(
              images[i],
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                color: _bgLight,
                child: Icon(
                  widget.icon,
                  size: 80,
                  color: _blue.withValues(alpha: 0.4),
                ),
              ),
            ),
          ),

          // Badge type (Vente)
          Positioned(
            top: 56,
            left: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFF16A34A),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                widget.category,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),

          // Badge vues
          Positioned(
            top: 56,
            right: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.remove_red_eye_outlined,
                    color: Colors.white,
                    size: 14,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '$_vues ${_vues <= 1 ? "vue" : "vues"}',
                    style: const TextStyle(color: Colors.white, fontSize: 11),
                  ),
                ],
              ),
            ),
          ),

          // Indicateurs photos
          Positioned(
            bottom: 12,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Bouton Photos (N)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.photo_library_outlined,
                        color: Colors.white,
                        size: 13,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Photos (${_images.length})',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                // Dots
                ...List.generate(
                  _images.length,
                  (i) => Container(
                    width: i == _imageIndex ? 18 : 6,
                    height: 6,
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    decoration: BoxDecoration(
                      color: i == _imageIndex
                          ? Colors.white
                          : Colors.white.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── CORPS ANNONCE ────────────────────────────────────────────
  Widget _buildCorpsAnnonce() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Card info principale ──────────────────────────────
        Container(
          margin: const EdgeInsets.all(12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Titre + partage
              Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.productName,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: _textDark,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: _partagerProduit,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade300),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.share_outlined,
                            size: 14,
                            color: _textGrey,
                          ),
                          SizedBox(width: 4),
                          Text(
                            'Partager',
                            style: TextStyle(fontSize: 12, color: _textGrey),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),

              // Localisation boutique (quartier r\u00e9el via GPS)
              Row(
                children: [
                  const Icon(
                    Icons.location_on_outlined,
                    size: 14,
                    color: _textGrey,
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Builder(builder: (context) {
                      String texte;
                      if (_shopQuartier != null && _shopQuartier!.isNotEmpty) {
                        texte = _shopQuartier!;
                      } else {
                        final parts = [
                          if (_shopAddress.isNotEmpty &&
                              double.tryParse(_shopAddress.replaceAll(',', '.')) == null)
                            _shopAddress,
                          if (_shopCity.isNotEmpty) _shopCity,
                        ];
                        texte = parts.isNotEmpty ? parts.join(', ') : 'Adresse non renseign\u00e9e';
                      }
                      return Text(
                        texte,
                        style: const TextStyle(fontSize: 12, color: _textGrey),
                        overflow: TextOverflow.ellipsis,
                      );
                    }),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Prix
              _buildPrixSection(),
              const Text(
                '',
                style: TextStyle(fontSize: 11, color: _textGrey),
              ),
            ],
          ),
        ),

        // ── Caractéristiques ──────────────────────────────────
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Caractéristiques',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: _textDark,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _carteCarac(
                    Icons.remove_red_eye_outlined,
                    'vues',
                    '$_vues ${_vues <= 1 ? "vue" : "vues"}',
                    _blue,
                  ),
                  const SizedBox(width: 10),
                  _carteCarac(
                    Icons.favorite_outline_rounded,
                    'Intéressés',
                    '$_interets ${_interets <= 1 ? "personne" : "personnes"}',
                    Colors.red,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              _carteCarac(
                Icons.chat_bubble_outline_rounded,
                'Commentaires',
                '$_commentairesCount',
                _textGrey,
                fullWidth: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // ── Commentaires ──────────────────────────────────────
        _buildCommentsSection(),
        const SizedBox(height: 12),

        // ── Description ───────────────────────────────────────
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Description',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: _textDark,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                _description,
                style: const TextStyle(
                  fontSize: 13,
                  color: _textGrey,
                  height: 1.6,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // ── Profil vendeur ────────────────────────────────────
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Propriétaire',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: _textDark,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  // Avatar
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: _blue.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        _shopName.isNotEmpty
                            ? _shopName.substring(0, 2).toUpperCase()
                            : '??',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: _blue,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _shopName,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: _textDark,
                          ),
                        ),
                        Row(
                          children: [
                            const Icon(
                              Icons.star_rounded,
                              size: 13,
                              color: Color(0xFFF59E0B),
                            ),
                            Text(
                              ' $_shopRating  ·  ',
                              style: const TextStyle(
                                fontSize: 12,
                                color: _textGrey,
                              ),
                            ),
                            if (_isVerified) ...[
                              const Icon(
                                Icons.verified_rounded,
                                size: 13,
                                color: _blue,
                              ),
                              const Text(
                                ' Vendeur vérifié',
                                style: TextStyle(fontSize: 12, color: _blue),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                  // Bouton voir boutique
                  GestureDetector(
                    onTap: () {
                      final targetShopId = widget.shopId ?? _fetchedShopId;
                      if (targetShopId != null) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => DetailBoutiqueScreen(
                              boutiqueId: targetShopId,
                              boutiqueName: _shopName,
                              logoUrl: '',
                            ),
                          ),
                        );
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        border: Border.all(color: _blue),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        'Voir',
                        style: TextStyle(
                          fontSize: 12,
                          color: _blue,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // Stats vendeur
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: _bgLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _statVendeur('$_shopProductsCount', 'Produits'),
                    _dividerV(),
                    _statVendeur('$_shopSalesCount', 'Ventes'),
                    _dividerV(),
                    _statVendeur('$_shopRating ★', 'Note'),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              // Publié le
              Row(
                children: [
                  const Icon(
                    Icons.calendar_today_outlined,
                    size: 13,
                    color: _textGrey,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Publié le ${_datePublication()}',
                    style: const TextStyle(fontSize: 11, color: _textGrey),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // ── Galerie photos ────────────────────────────────────
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Photos (${_images.length})',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: _textDark,
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 80,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _images.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, i) => GestureDetector(
                    onTap: () => setState(() => _imageIndex = i),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        width: 80,
                        decoration: BoxDecoration(
                          border: i == _imageIndex
                              ? Border.all(color: _blue, width: 2)
                              : null,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Image.network(
                          _images[i],
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            color: _bgLight,
                            child: Icon(
                              widget.icon,
                              color: _blue.withValues(alpha: 0.4),
                              size: 30,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // ── Localisation sur carte OSM ────────────────────────
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Localisation',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: _textDark,
                ),
              ),
              const SizedBox(height: 4),
              // Adresse réelle (quartier via GPS ou adresse BDD)
              Builder(builder: (context) {
                String texte;
                if (_shopQuartier != null && _shopQuartier!.isNotEmpty) {
                  texte = _shopQuartier!;
                } else {
                  final parts = [
                    if (_shopAddress.isNotEmpty &&
                        double.tryParse(_shopAddress.replaceAll(',', '.')) == null)
                      _shopAddress,
                    if (_shopCity.isNotEmpty) _shopCity,
                  ];
                  texte = parts.isNotEmpty ? parts.join(', ') : 'Adresse non renseignée';
                }
                return Row(
                  children: [
                    const Icon(Icons.location_on_outlined, size: 14, color: _textGrey),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        texte,
                        style: const TextStyle(fontSize: 12, color: _textGrey),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                );
              }),
              const SizedBox(height: 12),
              // Carte OSM avec position réelle ou message si non renseignée
              if (_positionBoutique != null)
                GestureDetector(
                  onTap: () async {
                    final p = _positionBoutique!;
                    final uri = Uri.parse(
                      'https://www.google.com/maps/dir/?api=1&destination=${p.latitude},${p.longitude}&travelmode=driving',
                    );
                    try {
                      if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
                        await launchUrl(Uri.parse('geo:${p.latitude},${p.longitude}?q=${p.latitude},${p.longitude}($_shopName)'));
                      }
                    } catch (_) {}
                  },
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: SizedBox(
                      height: 200,
                      child: Stack(
                        children: [
                          FlutterMap(
                            options: MapOptions(
                              initialCenter: _positionBoutique!,
                              initialZoom: 16,
                              interactionOptions: const InteractionOptions(
                                flags: InteractiveFlag.none,
                              ),
                            ),
                            children: [
                              TileLayer(
                                urlTemplate:
                                    'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                                userAgentPackageName: 'com.example.godeliver_2026',
                              ),
                              MarkerLayer(
                                markers: [
                                  Marker(
                                    point: _positionBoutique!,
                                    width: 44,
                                    height: 44,
                                    alignment: Alignment.topCenter,
                                    child: const Icon(
                                      Icons.location_on_rounded,
                                      color: Color(0xFFEF4444),
                                      size: 44,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          // Bouton "Y aller" en overlay
                          Positioned(
                            bottom: 10,
                            right: 10,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              decoration: BoxDecoration(
                                color: _blue,
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.2),
                                    blurRadius: 6,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.directions_rounded, color: Colors.white, size: 16),
                                  SizedBox(width: 6),
                                  Text('Y aller', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF7ED),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFFED7AA)),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.location_off_rounded, color: Color(0xFFF97316), size: 20),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'La position exacte de cette boutique n\'a pas encore été renseignée par le vendeur.',
                          style: TextStyle(fontSize: 12, color: Color(0xFF9A3412)),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  // ─── BARRE BAS ────────────────────────────────────────────────
  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 20,
            offset: const Offset(0, -8),
          ),
        ],
      ),
      child: Row(
        children: [
          // Bouton Ajouter au panier
          Expanded(
            child: GestureDetector(
              onTap: () {
                final price =
                    int.tryParse(
                      widget.productPrice.replaceAll(RegExp(r'[^0-9]'), ''),
                    ) ??
                    0;
                setState(() {
                  globalCartItems.add(
                    CartItem(
                      name: widget.productName,
                      brand: widget.category,
                      detail: '1 unité',
                      price: price,
                      quantity: 1,
                      icon: widget.icon,
                      imageUrl: widget.imageUrl,
                      shopId: widget.shopId ?? _fetchedShopId,
                      productId: widget.productId,
                    ),
                  );
                  if (widget.shopId != null || _fetchedShopId != null) {
                    globalCurrentShopId = widget.shopId ?? _fetchedShopId;
                  }
                });
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Row(
                      children: [
                        const Icon(
                          Icons.check_circle_outline,
                          color: Colors.white,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text('${widget.productName} ajouté au panier'),
                        ),
                      ],
                    ),
                    backgroundColor: _teal,
                    behavior: SnackBarBehavior.floating,
                    duration: const Duration(seconds: 2),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                );
              },
              child: Container(
                height: 50,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _blue, width: 1.5),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.add_shopping_cart_rounded,
                      color: _blue,
                      size: 18,
                    ),
                    SizedBox(width: 6),
                    Text(
                      'Ajouter au panier',
                      style: TextStyle(
                        color: _blue,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),

          // Bouton Payer maintenant
          Expanded(
            child: GestureDetector(
              onTap: () {
                final price =
                    int.tryParse(
                      widget.productPrice.replaceAll(RegExp(r'[^0-9]'), ''),
                    ) ??
                    0;
                setState(() {
                  globalCartItems.add(
                    CartItem(
                      name: widget.productName,
                      brand: widget.category,
                      detail: '1 unité',
                      price: price,
                      quantity: 1,
                      icon: widget.icon,
                      imageUrl: widget.imageUrl,
                      shopId: widget.shopId ?? _fetchedShopId,
                      productId: widget.productId,
                    ),
                  );
                  if (widget.shopId != null || _fetchedShopId != null) {
                    globalCurrentShopId = widget.shopId ?? _fetchedShopId;
                  }
                });
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const PanierScreen()),
                );
              },
              child: Container(
                height: 50,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [_blue, _teal]),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: _blue.withValues(alpha: 0.3),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.payment_rounded, color: Colors.white, size: 18),
                    SizedBox(width: 6),
                    Text(
                      'Payer maintenant',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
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
    );
  }

  // ─── WIDGETS HELPERS ─────────────────────────────────────────
  Widget _circleBtn(IconData icon, VoidCallback onTap, {Color? color}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Icon(icon, color: color ?? _textDark, size: 20),
      ),
    );
  }

  Widget _carteCarac(
    IconData icon,
    String label,
    String value,
    Color color, {
    bool fullWidth = false,
  }) {
    final card = Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: _bgLight,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(fontSize: 10, color: _textGrey),
              ),
              Text(
                value,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
        ],
      ),
    );
    return fullWidth
        ? SizedBox(width: double.infinity, child: card)
        : Expanded(child: card);
  }

  Widget _statVendeur(String val, String label) {
    return Column(
      children: [
        Text(
          val,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: _textDark,
          ),
        ),
        Text(label, style: const TextStyle(fontSize: 11, color: _textGrey)),
      ],
    );
  }

  Widget _dividerV() {
    return Container(width: 1, height: 30, color: Colors.grey.shade300);
  }

  String _datePublication() {
    final now = DateTime.now();
    return '${now.day.toString().padLeft(2, '0')} '
        '${_mois(now.month)} ${now.year}';
  }

  String _mois(int m) {
    const mois = [
      '',
      'jan.',
      'fév.',
      'mars',
      'avr.',
      'mai',
      'juin',
      'juil.',
      'août',
      'sep.',
      'oct.',
      'nov.',
      'déc.',
    ];
    return mois[m];
  }

  // ─── Format de date relatif (ex: "à l'instant", "5 min", "2 j") ──
  String _formatRelativeDate(String? createdAt) {
    if (createdAt == null) return '';
    try {
      final date = DateTime.parse(createdAt).toLocal();
      final now = DateTime.now();
      final diff = now.difference(date);

      if (diff.inSeconds < 60) return 'à l\'instant';
      if (diff.inMinutes < 60) return 'il y a ${diff.inMinutes} min';
      if (diff.inHours < 24) return 'il y a ${diff.inHours} h';
      if (diff.inDays < 7) return 'il y a ${diff.inDays} j';
      return '${date.day.toString().padLeft(2, '0')} ${_mois(date.month)} ${date.year}';
    } catch (e) {
      return '';
    }
  }

  Future<void> _sendComment() async {
    final text = _commentController.text.trim();
    if (text.isEmpty) return;

    if (text.length > _commentMaxLength) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Le commentaire ne peut pas dépasser $_commentMaxLength caractères',
          ),
        ),
      );
      return;
    }

    if (widget.productId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Ce produit ne peut pas encore être commenté (ID manquant)',
          ),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    final user = SupabaseService.client.auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Veuillez vous connecter pour commenter')),
      );
      return;
    }

    setState(() => _isSendingComment = true);

    try {
      if (_editingCommentId != null) {
        // Mode modification
        await SupabaseService.client
            .from('comments')
            .update({'content': text})
            .eq('id', _editingCommentId!);

        final index = _comments.indexWhere((c) => c['id'] == _editingCommentId);
        if (index != -1 && mounted) {
          setState(() {
            _comments[index]['content'] = text;
          });
        }
      } else {
        // Mode ajout (nouveau ou réponse)
        final res = await SupabaseService.client
            .from('comments')
            .insert({
              'product_id': widget.productId,
              'user_id': user.id,
              'content': text,
              'parent_id': _replyingToCommentId,
            })
            .select(
              'id, content, created_at, user_id, parent_id, profiles(first_name, last_name, avatar_url)',
            )
            .single();

        if (mounted) {
          setState(() {
            _comments.insert(0, res);
            _commentairesCount++;
          });
        }
      }

      if (mounted) {
        setState(() {
          _commentController.clear();
          _replyingToCommentId = null;
          _editingCommentId = null;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Erreur lors de l\'envoi : $e')));
      }
    } finally {
      if (mounted) setState(() => _isSendingComment = false);
    }
  }

  Future<void> _confirmDeleteComment(
    String commentId, {
    StateSetter? setModalState,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer le commentaire'),
        content: const Text(
          'Cette action est irréversible. Si ce commentaire a des réponses, elles seront également supprimées.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Supprimer', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _deleteComment(commentId);
      setModalState?.call(() {});
    }
  }

  Future<void> _deleteComment(String commentId) async {
    try {
      await SupabaseService.client
          .from('comments')
          .delete()
          .eq('id', commentId);
      if (mounted) {
        setState(() {
          int countRemoved = 0;
          _comments.removeWhere((c) {
            if (c['id'] == commentId || c['parent_id'] == commentId) {
              countRemoved++;
              return true;
            }
            return false;
          });
          _commentairesCount -= countRemoved;
        });
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Commentaire supprimé')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur lors de la suppression : $e')),
        );
      }
    }
  }

  void _showCommentOptions(
    Map<String, dynamic> comment, {
    StateSetter? setModalState,
  }) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.edit, color: _blue),
                title: const Text('Modifier'),
                onTap: () {
                  Navigator.pop(context);
                  setState(() {
                    _editingCommentId = comment['id'];
                    _replyingToCommentId = null;
                    _commentController.text = comment['content'] ?? '';
                    _commentController.selection = TextSelection.fromPosition(
                      TextPosition(offset: _commentController.text.length),
                    );
                  });
                  // Force le rafraîchissement de la modal "Voir tous les commentaires"
                  // si l'édition a été déclenchée depuis celle-ci.
                  setModalState?.call(() {});
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete, color: Colors.red),
                title: const Text(
                  'Supprimer',
                  style: TextStyle(color: Colors.red),
                ),
                onTap: () {
                  Navigator.pop(context);
                  _confirmDeleteComment(
                    comment['id'],
                    setModalState: setModalState,
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCommentItem(
    Map<String, dynamic> c, {
    bool isReply = false,
    StateSetter? setModalState,
  }) {
    final dateStr = _formatRelativeDate(c['created_at']?.toString());
    final profile = c['profiles'];
    final firstName = profile != null
        ? (profile['first_name'] ?? 'Utilisateur')
        : 'Utilisateur';
    final lastName = profile != null ? (profile['last_name'] ?? '') : '';
    final fullName = '$firstName $lastName'.trim();
    final avatarUrl = profile != null
        ? profile['avatar_url']?.toString()
        : null;

    final currentUserId = SupabaseService.client.auth.currentUser?.id;
    final isMine = currentUserId != null && currentUserId == c['user_id'];

    return Padding(
      padding: EdgeInsets.only(left: isReply ? 40.0 : 0, bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: _blue.withValues(alpha: 0.1),
            backgroundImage: (avatarUrl != null && avatarUrl.isNotEmpty)
                ? NetworkImage(avatarUrl)
                : null,
            child: (avatarUrl == null || avatarUrl.isEmpty)
                ? const Icon(Icons.person_outline, size: 20, color: _blue)
                : null,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        fullName,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: _textDark,
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        Text(
                          dateStr,
                          style: const TextStyle(
                            fontSize: 11,
                            color: _textGrey,
                          ),
                        ),
                        if (isMine)
                          InkWell(
                            onTap: () => _showCommentOptions(
                              c,
                              setModalState: setModalState,
                            ),
                            child: const Padding(
                              padding: EdgeInsets.only(left: 8.0),
                              child: Icon(
                                Icons.more_vert,
                                size: 16,
                                color: _textGrey,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  c['content']?.toString() ?? '',
                  style: const TextStyle(
                    fontSize: 13,
                    color: _textDark,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 4),
                GestureDetector(
                  onTap: () {
                    setState(() {
                      _replyingToCommentId = isReply ? c['parent_id'] : c['id'];
                      _editingCommentId = null;
                      if (isReply) {
                        final username = profile != null
                            ? (profile['first_name'] ?? 'Utilisateur')
                            : 'Utilisateur';
                        _commentController.text = '@$username ';
                        _commentController
                            .selection = TextSelection.fromPosition(
                          TextPosition(offset: _commentController.text.length),
                        );
                      }
                    });
                    setModalState?.call(() {});
                  },
                  child: const Text(
                    'Répondre',
                    style: TextStyle(
                      fontSize: 12,
                      color: _blue,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showAllCommentsBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            final parentComments = _comments
                .where((c) => c['parent_id'] == null)
                .toList();
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              child: SizedBox(
                height: MediaQuery.of(context).size.height * 0.8,
                child: Column(
                  children: [
                    Container(
                      margin: const EdgeInsets.symmetric(vertical: 10),
                      height: 5,
                      width: 40,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                    Text(
                      'Avis & Commentaires ($_commentairesCount)',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Divider(),
                    Expanded(
                      child: parentComments.isEmpty
                          ? const Center(
                              child: Text(
                                'Soyez le premier à commenter !',
                                style: TextStyle(
                                  color: _textGrey,
                                  fontSize: 13,
                                ),
                              ),
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.all(16),
                              itemCount: parentComments.length,
                              itemBuilder: (context, index) {
                                final parent = parentComments[index];
                                final replies = _comments
                                    .where(
                                      (c) => c['parent_id'] == parent['id'],
                                    )
                                    .toList();
                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildCommentItem(
                                      parent,
                                      setModalState: setModalState,
                                    ),
                                    ...replies.map(
                                      (r) => _buildCommentItem(
                                        r,
                                        isReply: true,
                                        setModalState: setModalState,
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                    ),
                    const Divider(height: 1),
                    _buildCommentInputArea(setModalState: setModalState),
                  ],
                ),
              ),
            );
          },
        );
      },
    ).whenComplete(() {
      setState(() {
        _replyingToCommentId = null;
        _editingCommentId = null;
        _commentController.clear();
      });
    });
  }

  Widget _buildCommentInputArea({StateSetter? setModalState}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_replyingToCommentId != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'En train de répondre...',
                    style: TextStyle(fontSize: 12, color: _blue),
                  ),
                  GestureDetector(
                    onTap: () {
                      setState(() => _replyingToCommentId = null);
                      setModalState?.call(() {});
                    },
                    child: const Icon(Icons.close, size: 16, color: _textGrey),
                  ),
                ],
              ),
            ),
          if (_editingCommentId != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Modification du commentaire...',
                    style: TextStyle(fontSize: 12, color: Colors.orange),
                  ),
                  GestureDetector(
                    onTap: () {
                      setState(() {
                        _editingCommentId = null;
                        _commentController.clear();
                      });
                      setModalState?.call(() {});
                    },
                    child: const Icon(Icons.close, size: 16, color: _textGrey),
                  ),
                ],
              ),
            ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: TextField(
                  controller: _commentController,
                  maxLength: _commentMaxLength,
                  maxLines: 4,
                  minLines: 1,
                  buildCounter:
                      (
                        context, {
                        required currentLength,
                        required isFocused,
                        maxLength,
                      }) => null,
                  decoration: InputDecoration(
                    hintText: 'Ajouter un commentaire...',
                    hintStyle: const TextStyle(
                      fontSize: 13,
                      color: Colors.grey,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(20),
                      borderSide: BorderSide(color: Colors.grey.shade300),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(20),
                      borderSide: BorderSide(color: Colors.grey.shade300),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(20),
                      borderSide: const BorderSide(color: _blue),
                    ),
                  ),
                  onChanged: (_) => setModalState?.call(() {}),
                ),
              ),
              const SizedBox(width: 8),
              _isSendingComment
                  ? const Padding(
                      padding: EdgeInsets.all(12.0),
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  : IconButton(
                      icon: const Icon(Icons.send_rounded, color: _blue),
                      onPressed: () async {
                        await _sendComment();
                        setModalState?.call(() {});
                      },
                    ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCommentsSection() {
    final parentComments = _comments
        .where((c) => c['parent_id'] == null)
        .take(3)
        .toList();

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Avis & Commentaires ($_commentairesCount)',
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: _textDark,
            ),
          ),
          const SizedBox(height: 16),
          // Champ de saisie direct sur la page
          _buildCommentInputArea(),
          const SizedBox(height: 16),
          // Liste des commentaires (Aperçu)
          if (_comments.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(16.0),
                child: Text(
                  'Soyez le premier à commenter !',
                  style: TextStyle(color: _textGrey, fontSize: 13),
                ),
              ),
            )
          else ...[
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: parentComments.length,
              separatorBuilder: (_, __) =>
                  const Divider(height: 24, color: Color(0xFFEEEEEE)),
              itemBuilder: (context, index) {
                return _buildCommentItem(parentComments[index]);
              },
            ),
            if (_comments.length > 3 ||
                _comments.any(
                  (c) => c['parent_id'] != null,
                )) // S'il y a plus de 3 parents ou des réponses
              Center(
                child: TextButton(
                  onPressed: _showAllCommentsBottomSheet,
                  child: const Text(
                    'Voir tous les commentaires',
                    style: TextStyle(color: _blue),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
