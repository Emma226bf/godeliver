import 'package:flutter/material.dart';
import '../../services/supabase_service.dart';
import 'detail_boutique_screen.dart';

class Boutique {
  final String id;
  final String name;
  final String category;
  /// Image transmise à la fiche boutique (photo du vendeur ou avatar généré).
  final String logoUrl;
  /// Photo de profil du vendeur (profiles.avatar_url), null si aucune.
  final String? avatarUrl;
  /// Photo de la boutique (shops.photo_url), affichée en couverture.
  final String? coverUrl;
  final double rating;
  final String deliveryTime;
  final List<String> productPreviews;

  const Boutique({
    required this.id,
    required this.name,
    required this.category,
    required this.logoUrl,
    this.avatarUrl,
    this.coverUrl,
    required this.rating,
    required this.deliveryTime,
    required this.productPreviews,
  });
}

class ListeBoutiquesScreen extends StatefulWidget {
  const ListeBoutiquesScreen({super.key});

  @override
  State<ListeBoutiquesScreen> createState() => _ListeBoutiquesScreenState();
}

class _ListeBoutiquesScreenState extends State<ListeBoutiquesScreen> {
  static const _blue = Color(0xFF2196F3);
  static const _bleuFonce = Color(0xFF1A56DB);
  static const _vert = Color(0xFF00C48C);
  static const _bgLight = Color(0xFFF4F7FB);
  static const _textDark = Color(0xFF1A1A2E);
  static const _textGrey = Color(0xFF6B7280);

  String _searchQuery = '';
  String _selectedCategory = 'Tout';
  bool _searchExpanded = false;
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  List<Boutique> _boutiques = [];
  List<String> _categories = ['Tout'];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadBoutiques();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _toggleSearch() {
    setState(() {
      _searchExpanded = !_searchExpanded;
      if (_searchExpanded) {
        Future.delayed(const Duration(milliseconds: 150), () {
          _searchFocusNode.requestFocus();
        });
      } else {
        _searchFocusNode.unfocus();
        _searchController.clear();
        _searchQuery = '';
      }
    });
  }

  /// Boutiques + photo de profil de leur vendeur + 3 aperçus produits.
  /// Avant : une requête produits PAR boutique, et une colonne « logo_url »
  /// qui n'existe pas (d'où les initiales au lieu de la photo du vendeur).
  Future<void> _loadBoutiques() async {
    try {
      final data = await SupabaseService.fetchData('shops');
      if (!mounted) return;

      final shopIds = data.map((s) => s['id']?.toString() ?? '').where((id) => id.isNotEmpty).toList();
      final ownerIds = data.map((s) => s['owner_id']?.toString() ?? '').where((id) => id.isNotEmpty).toSet().toList();

      // Photos de profil des vendeurs (une seule requête)
      final avatars = <String, String>{};
      if (ownerIds.isNotEmpty) {
        try {
          final rows = await SupabaseService.client
              .from('profiles')
              .select('id, avatar_url')
              .inFilter('id', ownerIds);
          for (final r in rows) {
            final url = r['avatar_url']?.toString() ?? '';
            if (url.isNotEmpty) avatars[r['id'].toString()] = url;
          }
        } catch (e) {
          debugPrint('Photos des vendeurs : $e');
        }
      }

      // Aperçus produits (une seule requête, 3 par boutique)
      final apercus = <String, List<String>>{};
      if (shopIds.isNotEmpty) {
        try {
          final prods = await SupabaseService.client
              .from('products')
              .select('shop_id, image_url')
              .inFilter('shop_id', shopIds)
              .not('image_url', 'is', null)
              .limit(300);
          for (final p in prods) {
            final sid = p['shop_id']?.toString() ?? '';
            final url = p['image_url']?.toString() ?? '';
            if (sid.isEmpty || url.isEmpty) continue;
            final liste = apercus.putIfAbsent(sid, () => []);
            if (liste.length < 3) liste.add(url);
          }
        } catch (e) {
          debugPrint('Aperçus produits : $e');
        }
      }

      final boutiques = <Boutique>[];
      for (final item in data) {
        final shopId = item['id']?.toString() ?? '';
        final shopName = (item['name'] ?? 'Boutique sans nom').toString();
        final avatar = avatars[item['owner_id']?.toString() ?? ''];
        final cover = item['photo_url']?.toString();
        final rating = (item['rating'] as num?)?.toDouble() ?? 0.0;

        boutiques.add(Boutique(
          id: shopId,
          name: shopName,
          category: (item['category'] ?? 'Divers').toString(),
          avatarUrl: avatar,
          coverUrl: (cover != null && cover.isNotEmpty) ? cover : null,
          logoUrl: avatar ??
              'https://ui-avatars.com/api/?name=${Uri.encodeComponent(shopName)}&background=1A56DB&color=fff',
          rating: rating,
          deliveryTime: '20-30 min',
          productPreviews: apercus[shopId] ?? const [],
        ));
      }

      if (!mounted) return;
      setState(() {
        _boutiques = boutiques;
        _categories = ['Tout', ..._boutiques.map((b) => b.category).toSet()];
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('ERROR ListeBoutiques: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  List<Boutique> get _filteredBoutiques {
    return _boutiques.where((b) {
      final matchesCategory = _selectedCategory == 'Tout' || b.category == _selectedCategory;
      final matchesSearch = b.name.toLowerCase().contains(_searchQuery.toLowerCase());
      return matchesCategory && matchesSearch;
    }).toList();
  }

  void _ouvrir(Boutique b) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DetailBoutiqueScreen(
          boutiqueId: b.id,
          boutiqueName: b.name,
          logoUrl: b.logoUrl,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filteredBoutiques = _filteredBoutiques;

    return Scaffold(
      backgroundColor: _bgLight,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: _textDark),
        centerTitle: false,
        title: _searchExpanded
            ? TextField(
                controller: _searchController,
                focusNode: _searchFocusNode,
                autofocus: true,
                onChanged: (v) => setState(() => _searchQuery = v),
                style: const TextStyle(fontSize: 15, color: _textDark),
                decoration: const InputDecoration(
                  hintText: 'Rechercher une boutique...',
                  hintStyle: TextStyle(fontSize: 15, color: _textGrey),
                  border: InputBorder.none,
                  isDense: true,
                ),
              )
            : const Text('Boutiques',
                style: TextStyle(color: _textDark, fontWeight: FontWeight.w800, fontSize: 18)),
        actions: [
          IconButton(
            onPressed: _toggleSearch,
            icon: Icon(
              _searchExpanded ? Icons.close_rounded : Icons.search_rounded,
              color: _textDark,
              size: 24,
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          _buildSearchAndFilter(),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : filteredBoutiques.isEmpty
                    ? const Center(
                        child: Text('Aucune boutique trouvée',
                            style: TextStyle(color: _textGrey, fontSize: 16)),
                      )
                    : RefreshIndicator(
                        onRefresh: _loadBoutiques,
                        child: LayoutBuilder(
                          builder: (context, c) {
                            // 1 colonne sur téléphone, 2 ou 3 sur grand écran
                            const espace = 16.0;
                            final colonnes = c.maxWidth >= 1100 ? 3 : (c.maxWidth >= 680 ? 2 : 1);
                            final largeur = (c.maxWidth - espace * (colonnes + 1)) / colonnes;
                            return SingleChildScrollView(
                              physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                              padding: const EdgeInsets.all(espace),
                              child: Wrap(
                                spacing: espace,
                                runSpacing: espace,
                                children: filteredBoutiques
                                    .map((b) => SizedBox(width: largeur, child: _buildBoutiqueCard(b)))
                                    .toList(),
                              ),
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchAndFilter() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: SizedBox(
        height: 36,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          itemCount: _categories.length,
          separatorBuilder: (_, __) => const SizedBox(width: 10),
          itemBuilder: (context, index) {
            final cat = _categories[index];
            final isSelected = cat == _selectedCategory;
            return GestureDetector(
              onTap: () => setState(() => _selectedCategory = cat),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: isSelected ? const LinearGradient(colors: [_blue, _vert]) : null,
                  color: isSelected ? null : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: isSelected ? Colors.transparent : Colors.grey.shade300),
                ),
                child: Text(
                  cat,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                    color: isSelected ? Colors.white : _textDark,
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  // ── Carte boutique : couverture courte + photo de profil qui chevauche ──
  Widget _buildBoutiqueCard(Boutique b) {
    const hauteurCouverture = 110.0;
    const tailleAvatar = 64.0;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _ouvrir(b),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE5EAF2)),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // Couverture + avatar
            SizedBox(
              height: hauteurCouverture + tailleAvatar / 2,
              child: Stack(clipBehavior: Clip.none, children: [
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: hauteurCouverture,
                  child: _couverture(b),
                ),
                Positioned(
                  left: 14,
                  top: hauteurCouverture - tailleAvatar / 2,
                  child: Container(
                    width: tailleAvatar,
                    height: tailleAvatar,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 3),
                      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.12), blurRadius: 8)],
                    ),
                    child: ClipOval(child: _avatar(b)),
                  ),
                ),
                // Note
                Positioned(
                  right: 10,
                  top: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.95),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.star_rounded,
                          size: 14, color: b.rating > 0 ? Colors.amber : Colors.grey.shade400),
                      const SizedBox(width: 3),
                      Text(b.rating > 0 ? b.rating.toStringAsFixed(1) : 'Nouveau',
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: _textDark)),
                    ]),
                  ),
                ),
              ]),
            ),
            // Nom, catégorie, délai
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(b.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: _textDark)),
                const SizedBox(height: 6),
                Wrap(spacing: 8, runSpacing: 6, children: [
                  _pastille(Icons.category_outlined, b.category),
                  _pastille(Icons.access_time_rounded, b.deliveryTime),
                ]),
              ]),
            ),
            // Aperçu des produits
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Row(children: [
                ...b.productPreviews.map((url) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: SizedBox(
                          width: 54,
                          height: 54,
                          child: _image(
                              url,
                              Container(
                                color: Colors.grey.shade100,
                                child: const Icon(Icons.image_not_supported_rounded,
                                    color: Colors.grey, size: 18),
                              )),
                        ),
                      ),
                    )),
                if (b.productPreviews.isEmpty)
                  const Expanded(
                    child: Text('Découvrez ses produits',
                        style: TextStyle(fontSize: 12, color: _textGrey)),
                  )
                else
                  const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [_blue, _vert]),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Row(mainAxisSize: MainAxisSize.min, children: [
                    Text('Voir',
                        style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
                    SizedBox(width: 4),
                    Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 15),
                  ]),
                ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _couverture(Boutique b) {
    final degrade = Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [_blue, _bleuFonce],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: const Center(child: Icon(Icons.storefront_rounded, color: Colors.white24, size: 48)),
    );
    return _image(b.coverUrl, degrade);
  }

  /// Affiche une image (URL, data: ou base64) ; sinon le widget de secours.
  Widget _image(String? source, Widget secours) {
    final image = SupabaseService.safeImageProvider(source);
    if (image == null) return secours;
    return Image(image: image, fit: BoxFit.cover, errorBuilder: (_, __, ___) => secours);
  }

  /// Photo du vendeur ; sinon initiales sur fond dégradé (sans service externe).
  Widget _avatar(Boutique b) {
    final initiales = Container(
      decoration: const BoxDecoration(gradient: LinearGradient(colors: [_blue, _vert])),
      alignment: Alignment.center,
      child: Text(
        _initiales(b.name),
        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 20),
      ),
    );
    return _image(b.avatarUrl, initiales);
  }

  static String _initiales(String nom) {
    final mots = nom.trim().split(RegExp(r'\s+')).where((m) => m.isNotEmpty).toList();
    if (mots.isEmpty) return 'B';
    if (mots.length == 1) return mots.first[0].toUpperCase();
    return (mots[0][0] + mots[1][0]).toUpperCase();
  }

  Widget _pastille(IconData icone, String texte) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: _bgLight, borderRadius: BorderRadius.circular(8)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icone, size: 13, color: _textGrey),
        const SizedBox(width: 4),
        Text(texte, style: const TextStyle(fontSize: 11.5, color: _textGrey, fontWeight: FontWeight.w600)),
      ]),
    );
  }
}
