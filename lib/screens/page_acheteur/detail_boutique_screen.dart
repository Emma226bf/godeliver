import 'package:flutter/material.dart';
import '../../services/supabase_service.dart';
import '../../services/abonnement_service.dart';
import 'detail_produit_screen.dart';
import '../../utils/responsive_utils.dart';
import '../../widgets/localisation_boutique.dart';

class DetailBoutiqueScreen extends StatefulWidget {
  final String boutiqueId;
  final String boutiqueName;
  final String logoUrl;

  const DetailBoutiqueScreen({
    super.key,
    required this.boutiqueId,
    required this.boutiqueName,
    required this.logoUrl,
  });

  @override
  State<DetailBoutiqueScreen> createState() => _DetailBoutiqueScreenState();
}

class _DetailBoutiqueScreenState extends State<DetailBoutiqueScreen> {
  late Future<List<Map<String, dynamic>>> _productsFuture;
  bool _isFollowing = false;
  String? _ownerId;

  String? _coverUrl;
  String? _avatarUrl;
  String? _slogan;
  String _selectedCategory = 'Tout';

  static String _normalize(String input) {
    var s = input.trim().toLowerCase();
    const withAccents = 'àáâãäåçèéêëìíîïñòóôõöùúûüýÿ';
    const withoutAccents = 'aaaaaaceeeeiiiinooooouuuuyy';
    for (int i = 0; i < withAccents.length; i++) {
      s = s.replaceAll(withAccents[i], withoutAccents[i]);
    }
    return s.replaceAll(RegExp(r'[^a-z0-9]'), '');
  }

  bool _matchCategory(String productCat, String filterCat) {
    if (filterCat == 'Tout') return true;
    final normFilter = _normalize(filterCat);
    final normProd = _normalize(productCat);
    if (normProd == normFilter) return true;
    return normProd.startsWith(normFilter) || normFilter.startsWith(normProd);
  }

  bool _isLoadingProfile = true;

  static const _blue = Color(0xFF2196F3);
  static const _bgLight = Color(0xFFF4F7FB);
  static const _textDark = Color(0xFF1A1A2E);
  static const _textGrey = Color(0xFF6B7280);

  @override
  void initState() {
    super.initState();
    print(
      'DEBUG DetailBoutique: Ouverture boutique ${widget.boutiqueName} (ID: ${widget.boutiqueId})',
    );
    _productsFuture = SupabaseService.fetchProductsByShopId(widget.boutiqueId);
    _loadSellerProfile();
  }

  Future<void> _loadSellerProfile() async {
    try {
      final shopResponse = await SupabaseService.client
          .from('shops')
          .select('owner_id')
          .eq('id', widget.boutiqueId)
          .maybeSingle();

      if (shopResponse != null && shopResponse['owner_id'] != null) {
        final ownerId = shopResponse['owner_id'];
        final profileResponse = await SupabaseService.client
            .from('profiles')
            .select('avatar_url, cover_url, slogan')
            .eq('id', ownerId)
            .maybeSingle();

        if (profileResponse != null && mounted) {
          final isAbonne = await AbonnementService.verifierSiAbonne(ownerId);
          if (mounted) {
            setState(() {
              _ownerId = ownerId;
              _avatarUrl = profileResponse['avatar_url'];
              _coverUrl = profileResponse['cover_url'];
              _slogan = profileResponse['slogan'];
              _isFollowing = isAbonne;
              _isLoadingProfile = false;
            });
          }
          return;
        }
      }
    } catch (e) {
      print('Error loading seller profile: $e');
    }
    if (mounted) {
      setState(() {
        _isLoadingProfile = false;
      });
    }
  }

  void _showRatingModal() {
    final user = SupabaseService.client.auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Veuillez vous connecter pour noter cette boutique.'),
        ),
      );
      return;
    }

    int selectedRating = 5;
    final commentController = TextEditingController();
    bool isSubmitting = false;

    // Charger la note existante si elle existe
    SupabaseService.getUserShopRating(widget.boutiqueId).then((existingRating) {
      if (existingRating != null && mounted) {
        // Optionnel : on pourrait pré-remplir selectedRating et commentController
        // mais pour simplifier on demande juste de noter.
      }
    });

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
                left: 20,
                right: 20,
                top: 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Noter cette boutique',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(5, (index) {
                      return IconButton(
                        icon: Icon(
                          index < selectedRating
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          color: Colors.amber,
                          size: 40,
                        ),
                        onPressed: () {
                          setModalState(() {
                            selectedRating = index + 1;
                          });
                        },
                      );
                    }),
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    controller: commentController,
                    decoration: InputDecoration(
                      hintText: 'Laissez un commentaire (optionnel)',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    maxLines: 3,
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: isSubmitting
                          ? null
                          : () async {
                              setModalState(() {
                                isSubmitting = true;
                              });
                              final nav = Navigator.of(context);
                              final messenger = ScaffoldMessenger.of(context);
                              try {
                                await SupabaseService.submitShopRating(
                                  widget.boutiqueId,
                                  selectedRating,
                                  commentController.text.trim(),
                                );
                                nav.pop();
                                messenger.showSnackBar(
                                  const SnackBar(
                                    content: Text('Merci pour votre note !'),
                                  ),
                                );
                              } catch (e) {
                                messenger.showSnackBar(
                                  SnackBar(content: Text('Erreur: $e')),
                                );
                              } finally {
                                if (mounted) {
                                  setModalState(() {
                                    isSubmitting = false;
                                  });
                                }
                              }
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _blue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: isSubmitting
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : const Text('Envoyer la note'),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgLight,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: _textDark),
        title: Text(
          widget.boutiqueName,
          style: const TextStyle(
            color: _textDark,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              color: Colors.white,
              padding: const EdgeInsets.only(bottom: 20),
              child: Column(
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.center,
                    children: [
                      Container(
                        height: R.imgH(context, 0.19, min: 110, max: 220),
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade900,
                          // N'affiche une image que si une vraie photo existe
                          image: SupabaseService.safeImageProvider(_coverUrl) != null
                              ? DecorationImage(
                                  image: SupabaseService.safeImageProvider(_coverUrl)!,
                                  fit: BoxFit.cover,
                                )
                              : null,
                          // Fond gradient quand pas de photo réelle
                          gradient: SupabaseService.safeImageProvider(_coverUrl) == null
                              ? const LinearGradient(
                                  colors: [Color(0xFF1565C0), Color(0xFF00897B)],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                )
                              : null,
                        ),
                        // Initiale de la boutique en overlay si pas de photo
                        child: SupabaseService.safeImageProvider(_coverUrl) == null
                            ? Center(
                                child: Opacity(
                                  opacity: 0.15,
                                  child: Text(
                                    widget.boutiqueName.isNotEmpty
                                        ? widget.boutiqueName[0].toUpperCase()
                                        : '?',
                                    style: const TextStyle(
                                      fontSize: 96,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              )
                            : null,
                      ),
                      Positioned(
                        bottom: -45,
                        child: Stack(
                          children: [
                            Container(
                              width: 90,
                              height: 90,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.grey.shade200,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 4,
                                ),
                                image: DecorationImage(
                                  image:
                                      SupabaseService.safeImageProvider(
                                        _avatarUrl,
                                      ) ??
                                      SupabaseService.safeImageProvider(
                                        widget.logoUrl,
                                      ) ??
                                      const AssetImage(
                                            'assets/logo_scooter.png',
                                          )
                                          as ImageProvider,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                            Positioned(
                              bottom: 0,
                              right: 0,
                              child: Container(
                                padding: const EdgeInsets.all(5),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.1),
                                      blurRadius: 4,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: const Icon(
                                  Icons.edit_outlined,
                                  color: _blue,
                                  size: 16,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 55),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        widget.boutiqueName,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: _textDark,
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Icon(Icons.verified, color: _blue, size: 20),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _slogan ?? 'Boutique Officielle | Vendeur Certifié',
                    style: const TextStyle(color: _textGrey, fontSize: 13),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ElevatedButton.icon(
                        onPressed: () async {
                          if (_ownerId == null) return;

                          final nouveauStatut = !_isFollowing;
                          setState(() {
                            _isFollowing = nouveauStatut;
                          });

                          try {
                            if (nouveauStatut) {
                              // On récupère le nom de l'acheteur depuis Supabase (ou on met 'Un client')
                              final user =
                                  SupabaseService.client.auth.currentUser;
                              String acheteurNom = 'Un client';
                              if (user != null) {
                                final profile = await SupabaseService.client
                                    .from('profiles')
                                    .select('first_name, last_name')
                                    .eq('id', user.id)
                                    .maybeSingle();
                                if (profile != null) {
                                  acheteurNom =
                                      '${profile['first_name'] ?? ''} ${profile['last_name'] ?? ''}'
                                          .trim();
                                  if (acheteurNom.isEmpty) {
                                    acheteurNom = 'Un client';
                                  }
                                }
                              }
                              await AbonnementService.suivreVendeur(
                                _ownerId!,
                                acheteurNom,
                              );
                            } else {
                              await AbonnementService.nePlusSuivreVendeur(
                                _ownerId!,
                              );
                            }

                            final messenger = ScaffoldMessenger.of(context);
                            if (mounted) {
                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text(
                                    nouveauStatut
                                        ? 'Vous suivez maintenant cette boutique'
                                        : 'Vous ne suivez plus cette boutique',
                                  ),
                                ),
                              );
                            }
                          } catch (e) {
                            // En cas d'erreur, on annule l'état visuel
                            if (mounted) {
                              setState(() {
                                _isFollowing = !nouveauStatut;
                              });
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text("Erreur: ${e.toString()}"),
                                ),
                              );
                            }
                          }
                        },
                        icon: Icon(
                          _isFollowing
                              ? Icons.person_outline_rounded
                              : Icons.person_add_alt_1_rounded,
                          size: 18,
                        ),
                        label: Text(_isFollowing ? 'Suivi' : 'Suivre'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _isFollowing
                              ? Colors.grey.shade300
                              : _blue,
                          foregroundColor: _isFollowing
                              ? _textDark
                              : Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 12,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      ElevatedButton.icon(
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Ouverture du chat...'),
                            ),
                          );
                        },
                        icon: const Icon(
                          Icons.chat_bubble_outline_rounded,
                          size: 18,
                          color: _textDark,
                        ),
                        label: const Text(
                          'Message',
                          style: TextStyle(color: _textDark),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFF0F4FF),
                          foregroundColor: _textDark,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 12,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      ElevatedButton.icon(
                        onPressed: _showRatingModal,
                        icon: const Icon(
                          Icons.star_outline_rounded,
                          size: 18,
                          color: _textDark,
                        ),
                        label: const Text(
                          'Noter',
                          style: TextStyle(color: _textDark),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFFFF3E0),
                          foregroundColor: _textDark,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // ── Localisation : mini-carte + bouton « Y aller » ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: LocalisationBoutique(
                boutiqueId: widget.boutiqueId,
                nomBoutique: widget.boutiqueName,
              ),
            ),
            const SizedBox(height: 16),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Catalogue de la boutique',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: _textDark,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            FutureBuilder<List<Map<String, dynamic>>>(
              future: _productsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Padding(
                    padding: EdgeInsets.all(40.0),
                    child: CircularProgressIndicator(color: _blue),
                  );
                }

                if (snapshot.hasError) {
                  return Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      children: [
                        Icon(
                          Icons.error_outline,
                          size: 48,
                          color: Colors.red.shade300,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Erreur lors du chargement',
                          style: TextStyle(
                            color: Colors.red.shade700,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          snapshot.error.toString(),
                          style: const TextStyle(
                            fontSize: 12,
                            color: _textGrey,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                final products = snapshot.data ?? [];

                if (products.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.all(40.0),
                    child: Column(
                      children: [
                        Icon(
                          Icons.shopping_bag_outlined,
                          size: 48,
                          color: Colors.grey.shade400,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Aucun produit disponible',
                          style: TextStyle(color: _textGrey, fontSize: 14),
                        ),
                      ],
                    ),
                  );
                }

                final rawCategories = products
                    .map((p) => p['category']?.toString().trim() ?? '')
                    .where((c) => c.isNotEmpty)
                    .toList();
                final uniqueCategories = <String>['Tout'];
                final seen = <String>{_normalize('Tout')};
                for (final c in rawCategories) {
                  if (!seen.contains(_normalize(c))) {
                    seen.add(_normalize(c));
                    uniqueCategories.add(c);
                  }
                }

                final filteredProducts = _selectedCategory == 'Tout'
                    ? products
                    : products
                          .where(
                            (p) => _matchCategory(
                              p['category']?.toString() ?? '',
                              _selectedCategory,
                            ),
                          )
                          .toList();

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (uniqueCategories.length > 2) ...[
                      SizedBox(
                        height: 38,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: uniqueCategories.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 8),
                          itemBuilder: (context, catIdx) {
                            final cat = uniqueCategories[catIdx];
                            final isSel = _selectedCategory == 'Tout'
                                ? cat == 'Tout'
                                : (cat != 'Tout' &&
                                      _normalize(cat) ==
                                          _normalize(_selectedCategory));
                            return GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => setState(() {
                                if (isSel && cat != 'Tout') {
                                  _selectedCategory = 'Tout';
                                } else {
                                  _selectedCategory = cat;
                                }
                              }),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                ),
                                decoration: BoxDecoration(
                                  color: isSel ? _blue : Colors.white,
                                  borderRadius: BorderRadius.circular(19),
                                  border: Border.all(
                                    color: isSel
                                        ? _blue
                                        : const Color(0xFFE2E8F0),
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  cat,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: isSel
                                        ? FontWeight.bold
                                        : FontWeight.w500,
                                    color: isSel ? Colors.white : _textGrey,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (filteredProducts.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(40.0),
                        child: Center(
                          child: Text(
                            'Aucun produit dans cette catégorie',
                            style: TextStyle(color: _textGrey, fontSize: 14),
                          ),
                        ),
                      )
                    else
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16.0),
                        child: GridView.builder(
                          physics: const NeverScrollableScrollPhysics(),
                          shrinkWrap: true,
                          itemCount: filteredProducts.length,
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                crossAxisSpacing: 12,
                                mainAxisSpacing: 12,
                                childAspectRatio: 0.8,
                              ),
                          itemBuilder: (context, index) {
                            final product = filteredProducts[index];
                            final name = product['name'] ?? 'Produit sans nom';
                            final price = product['price'] ?? '0';
                            String image = (product['image_url'] != null)
                                ? product['image_url']
                                      .toString()
                                      .replaceAll(RegExp(r'[\{\}\[\]"\s]'), '')
                                      .trim()
                                : '';

                            String? imagesSupplementaires;
                            if (product['images_supplementaires'] != null) {
                              if (product['images_supplementaires'] is List) {
                                imagesSupplementaires =
                                    (product['images_supplementaires'] as List)
                                        .map(
                                          (e) => e
                                              .toString()
                                              .replaceAll(
                                                RegExp(r'[\{\}\[\]"\s]'),
                                                '',
                                              )
                                              .trim(),
                                        )
                                        .where((e) => e.isNotEmpty)
                                        .join(',');
                              } else {
                                imagesSupplementaires =
                                    product['images_supplementaires']
                                        .toString()
                                        .replaceAll(
                                          RegExp(r'[\{\}\[\]"\s]'),
                                          '',
                                        )
                                        .trim();
                              }
                            }

                            if (image.isEmpty &&
                                imagesSupplementaires != null &&
                                imagesSupplementaires.isNotEmpty) {
                              image = imagesSupplementaires.split(',').first;
                            }

                            if (image.isEmpty) {
                              image =
                                  'https://picsum.photos/seed/${widget.boutiqueId}$index/200/200';
                            }

                            return GestureDetector(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => DetailProduitScreen(
                                      productName: name,
                                      productPrice: '$price FCFA',
                                      category: product['category'] ?? 'Divers',
                                      icon: Icons.shopping_bag_outlined,
                                      imageUrl: image,
                                      imagesSupplementaires:
                                          imagesSupplementaires,
                                      shopId:
                                          product['shop_id']?.toString() ??
                                          widget.boutiqueId,
                                      productId: product['id']?.toString(),
                                      discountPercent:
                                          product['discount_percent'] != null
                                          ? int.tryParse(
                                              product['discount_percent']
                                                  .toString(),
                                            )
                                          : null,
                                    ),
                                  ),
                                );
                              },
                              child: Container(
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: Colors.grey.shade200,
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Stack(
                                        children: [
                                          Container(
                                            width: double.infinity,
                                            decoration: BoxDecoration(
                                              borderRadius:
                                                  const BorderRadius.vertical(
                                                    top: Radius.circular(12),
                                                  ),
                                              image: DecorationImage(
                                                image: NetworkImage(image),
                                                fit: BoxFit.cover,
                                                onError: (_, __) {},
                                              ),
                                              color: Colors.grey.shade200,
                                            ),
                                          ),
                                          // Badge promo
                                          if (product['discount_percent'] !=
                                                  null &&
                                              (product['discount_percent']
                                                      as num) >
                                                  0)
                                            Positioned(
                                              top: 6,
                                              left: 6,
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 6,
                                                      vertical: 3,
                                                    ),
                                                decoration: BoxDecoration(
                                                  gradient:
                                                      const LinearGradient(
                                                        colors: [
                                                          Color(0xFFDC2626),
                                                          Color(0xFFEA580C),
                                                        ],
                                                      ),
                                                  borderRadius:
                                                      BorderRadius.circular(6),
                                                ),
                                                child: Text(
                                                  '🔥 -${product['discount_percent']}%',
                                                  style: const TextStyle(
                                                    fontSize: 9,
                                                    color: Colors.white,
                                                    fontWeight: FontWeight.w800,
                                                  ),
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.all(8.0),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            name,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 13,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          // Prix avec promo si applicable
                                          Builder(
                                            builder: (_) {
                                              final rawP =
                                                  int.tryParse(
                                                    price.toString().replaceAll(
                                                      RegExp(r'[^0-9]'),
                                                      '',
                                                    ),
                                                  ) ??
                                                  0;
                                              final discPct =
                                                  product['discount_percent'] !=
                                                      null
                                                  ? (product['discount_percent']
                                                            as num)
                                                        .toInt()
                                                  : 0;
                                              final hasDiscount = discPct > 0;
                                              final discounted = hasDiscount
                                                  ? (rawP * (1 - discPct / 100))
                                                        .round()
                                                  : rawP;

                                              if (!hasDiscount) {
                                                return Text(
                                                  '$price FCFA',
                                                  style: const TextStyle(
                                                    color: _blue,
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 12,
                                                  ),
                                                );
                                              }
                                              return Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    '$price FCFA',
                                                    style: const TextStyle(
                                                      color: Color(0xFF9CA3AF),
                                                      fontWeight:
                                                          FontWeight.w500,
                                                      fontSize: 10,
                                                      decoration: TextDecoration
                                                          .lineThrough,
                                                      decorationColor: Color(
                                                        0xFFDC2626,
                                                      ),
                                                      decorationThickness: 1.6,
                                                    ),
                                                  ),
                                                  Text(
                                                    '$discounted FCFA',
                                                    style: const TextStyle(
                                                      color: Color(0xFFDC2626),
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      fontSize: 12,
                                                    ),
                                                  ),
                                                ],
                                              );
                                            },
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                  ],
                );
              },
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }
}
