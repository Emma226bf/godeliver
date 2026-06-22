import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'panier_screen.dart';
import '../../models/product.dart';
import 'favoris_screen.dart';

class DetailProduitScreen extends StatefulWidget {
  final String productName;
  final String productPrice;
  final String category;
  final IconData icon;
  final String? imageUrl;
  final String? imagesSupplementaires;
  final String? shopId;

  const DetailProduitScreen({
    super.key,
    required this.productName,
    required this.productPrice,
    required this.category,
    required this.icon,
    this.imageUrl,
    this.imagesSupplementaires,
    this.shopId,
  });

  @override
  State<DetailProduitScreen> createState() => _DetailProduitScreenState();
}

class _DetailProduitScreenState extends State<DetailProduitScreen> {
  // ─── Couleurs GoDeliver ──────────────────────────────────────
  static const _blue = Color(0xFF2196F3);
  static const _teal = Color(0xFF00BFA5);
  static const _darkBlue = Color(0xFF1565C0);
  static const _textDark = Color(0xFF1A1A2E);
  static const _textGrey = Color(0xFF6B7280);
  static const _bgLight = Color(0xFFF4F7FB);

  bool _isFavori = false;
  int _vues = 20;
  int _interets = 0;

  @override
  void initState() {
    super.initState();
    _isFavori = globalFavorisItems.any((p) => p.name == widget.productName);
  }

  // Images du produit
  List<String> get _images {
    List<String> list = [];
    if (widget.imageUrl != null && widget.imageUrl!.isNotEmpty) {
      list.add(widget.imageUrl!);
    }
    if (widget.imagesSupplementaires != null && widget.imagesSupplementaires!.isNotEmpty) {
      list.addAll(widget.imagesSupplementaires!.split(','));
    }
    if (list.isEmpty) {
      list = [
        'https://picsum.photos/seed/${widget.productName}/800/600',
        'https://picsum.photos/seed/${widget.productName}2/800/600',
        'https://picsum.photos/seed/${widget.productName}3/800/600',
      ];
    }
    return list;
  }

  int _imageIndex = 0;

  // Position boutique simulée (Ouagadougou)
  final LatLng _positionBoutique = const LatLng(12.3714, -1.5197);

  String _formatPrice(String price) => price;

  @override
  Widget build(BuildContext context) {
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
                          _circleBtn(Icons.share_outlined, () {}),
                          const SizedBox(width: 8),
                          _circleBtn(
                            _isFavori
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            () {
                              setState(() {
                                _isFavori = !_isFavori;
                                if (_isFavori) {
                                  _interets++;
                                  globalFavorisItems.add(Product(
                                    name: widget.productName,
                                    category: widget.category,
                                    price: widget.productPrice,
                                    icon: widget.icon,
                                    imageUrl: widget.imageUrl ?? '',
                                    imagesSupplementaires: widget.imagesSupplementaires,
                                  ));
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('${widget.productName} ajouté aux favoris'),
                                      duration: const Duration(seconds: 1),
                                      behavior: SnackBarBehavior.floating,
                                    ),
                                  );
                                } else {
                                  _interets = (_interets - 1).clamp(0, 999);
                                  globalFavorisItems.removeWhere((p) => p.name == widget.productName);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('${widget.productName} retiré des favoris'),
                                      duration: const Duration(seconds: 1),
                                      behavior: SnackBarBehavior.floating,
                                    ),
                                  );
                                }
                              });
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

  // ─── CAROUSEL IMAGES ─────────────────────────────────────────
  Widget _buildImageCarousel() {
    return Stack(
      children: [
        // Image principale
        SizedBox(
          height: 300,
          width: double.infinity,
          child: PageView.builder(
            itemCount: _images.length,
            onPageChanged: (i) => setState(() => _imageIndex = i),
            itemBuilder: (_, i) => Image.network(
              _images[i],
              fit: BoxFit.cover,
              loadingBuilder: (_, child, progress) => progress == null
                  ? child
                  : Container(
                      color: _bgLight,
                      child: const Center(
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: _blue,
                        ),
                      ),
                    ),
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
                  '$_vues vues',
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
                      style: const TextStyle(color: Colors.white, fontSize: 11),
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
                    onTap: () {},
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

              // Localisation boutique
              Row(
                children: [
                  const Icon(
                    Icons.location_on_outlined,
                    size: 14,
                    color: _textGrey,
                  ),
                  const SizedBox(width: 4),
                  const Text(
                    'Secteur 15, Ouagadougou',
                    style: TextStyle(fontSize: 12, color: _textGrey),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Prix
              Text(
                _formatPrice(widget.productPrice),
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFFDC2626),
                ),
              ),
              const Text(
                'Prix négociable',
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
                    '$_vues vues',
                    _blue,
                  ),
                  const SizedBox(width: 10),
                  _carteCarac(
                    Icons.favorite_outline_rounded,
                    'Intéressés',
                    '$_interets personnes',
                    Colors.red,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              _carteCarac(
                Icons.chat_bubble_outline_rounded,
                'Commentaires',
                '0',
                _textGrey,
                fullWidth: true,
              ),
            ],
          ),
        ),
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
                'Ce produit de qualité supérieure est disponible à la vente. '
                'Issu de notre sélection locale, il est idéal pour votre quotidien. '
                'N\'hésitez pas à nous contacter pour plus d\'informations. '
                'Livraison disponible sur Ouagadougou via GoDeliver.',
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
                    child: const Center(
                      child: Text(
                        'BS',
                        style: TextStyle(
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
                        const Text(
                          'Boutique Sahel',
                          style: TextStyle(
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
                            const Text(
                              ' 4.7  ·  ',
                              style: TextStyle(fontSize: 12, color: _textGrey),
                            ),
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
                        ),
                      ],
                    ),
                  ),
                  // Bouton voir boutique
                  GestureDetector(
                    onTap: () {},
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
                    _statVendeur('12', 'Produits'),
                    _dividerV(),
                    _statVendeur('48', 'Ventes'),
                    _dividerV(),
                    _statVendeur('4.7 ★', 'Note'),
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
              const Row(
                children: [
                  Icon(Icons.location_on_outlined, size: 14, color: _textGrey),
                  SizedBox(width: 4),
                  Text(
                    'Secteur 15, Ouagadougou',
                    style: TextStyle(fontSize: 12, color: _textGrey),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // Carte OSM
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  height: 200,
                  child: FlutterMap(
                    options: MapOptions(
                      initialCenter: _positionBoutique,
                      initialZoom: 14,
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
                            point: _positionBoutique,
                            width: 40,
                            height: 40,
                            child: Column(
                              children: [
                                Container(
                                  width: 32,
                                  height: 32,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFDC2626),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 2,
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.storefront_rounded,
                                    color: Colors.white,
                                    size: 16,
                                  ),
                                ),
                              ],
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
        const SizedBox(height: 12),

        // ── Documents officiels ───────────────────────────────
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
              Row(
                children: [
                  const Icon(
                    Icons.description_outlined,
                    size: 18,
                    color: _blue,
                  ),
                  const SizedBox(width: 6),
                  const Text(
                    'Documents officiels',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: _textDark,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: const Color(0xFFF59E0B).withValues(alpha: 0.3),
                  ),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      color: Color(0xFFF59E0B),
                      size: 16,
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Aucun document fourni. Nous recommandons de vérifier avant tout engagement.',
                        style: TextStyle(
                          fontSize: 11,
                          color: Color(0xFF854F0B),
                        ),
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
                      shopId: widget.shopId,
                    ),
                  );
                  if (widget.shopId != null) globalCurrentShopId = widget.shopId;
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
                      shopId: widget.shopId,
                    ),
                  );
                  if (widget.shopId != null) globalCurrentShopId = widget.shopId;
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
}
