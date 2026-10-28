import 'package:flutter/material.dart';
import '../../services/supabase_service.dart';
import 'detail_boutique_screen.dart';
import '../../utils/responsive_utils.dart';

class Boutique {
  final String id;
  final String name;
  final String category;
  final String logoUrl;
  final String? coverUrl;
  final double rating;
  final String deliveryTime;
  final List<String> productPreviews;

  const Boutique({
    required this.id,
    required this.name,
    required this.category,
    required this.logoUrl,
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

  Future<void> _loadBoutiques() async {
    try {
      // Requête de base (sans jointure) - marche avec n'importe quelle version du schéma
      final data = await SupabaseService.fetchData('shops');
      print('DEBUG ListeBoutiques: ${data.length} boutiques récupérées');

      if (!mounted) return;

      final List<Boutique> boutiques = [];
      for (final item in data) {
        final shopId = item['id']?.toString() ?? '';
        final shopName = item['name'] ?? 'Boutique Sans Nom';

        // Tenter de charger les vraies images produits
        List<String> productImages = [];
        try {
          final prods = await SupabaseService.client
              .from('products')
              .select('image_url')
              .eq('shop_id', shopId)
              .not('image_url', 'is', null)
              .limit(3);
          productImages = (prods as List)
              .map((p) => p['image_url'] as String?)
              .whereType<String>()
              .where((url) => url.isNotEmpty)
              .toList();
        } catch (_) {}

        // Lire la note (peut ne pas exister dans l'ancienne version du schéma)
        double rating = 0.0;
        try {
          final r = item['rating'];
          if (r != null) rating = (r as num).toDouble();
        } catch (_) {}

        // Logo URL
        String logoUrl;
        final rawLogo = item['logo_url'];
        if (rawLogo != null && (rawLogo as String).isNotEmpty) {
          logoUrl = rawLogo;
        } else {
          logoUrl =
              'https://ui-avatars.com/api/?name=${Uri.encodeComponent(shopName)}&background=1A56DB&color=fff';
        }

        // Photo de couverture
        String? coverUrl;
        try {
          final rawCover = item['photo_url'];
          if (rawCover != null && (rawCover as String).isNotEmpty) {
            coverUrl = rawCover;
          }
        } catch (_) {}

        boutiques.add(
          Boutique(
            id: shopId,
            name: shopName,
            category: item['category'] ?? 'Divers',
            logoUrl: logoUrl,
            coverUrl: coverUrl,
            rating: rating,
            deliveryTime: '20-30 min',
            productPreviews: productImages,
          ),
        );
      }

      if (!mounted) return;
      setState(() {
        _boutiques = boutiques;
        _categories = ['Tout'];
        _categories.addAll(_boutiques.map((b) => b.category).toSet().toList());
        _isLoading = false;
      });
    } catch (e) {
      print('ERROR ListeBoutiques: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  List<Boutique> get _filteredBoutiques {
    return _boutiques.where((b) {
      final matchesCategory =
          _selectedCategory == 'Tout' || b.category == _selectedCategory;
      final matchesSearch = b.name.toLowerCase().contains(
        _searchQuery.toLowerCase(),
      );
      return matchesCategory && matchesSearch;
    }).toList();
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
            : null,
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
                    child: Text(
                      'Aucune boutique trouvée',
                      style: TextStyle(color: _textGrey, fontSize: 16),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    physics: const BouncingScrollPhysics(),
                    itemCount: filteredBoutiques.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 20),
                    itemBuilder: (context, index) {
                      return _buildBoutiqueCard(filteredBoutiques[index]);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchAndFilter() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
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
                  color: isSelected ? _blue : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isSelected ? _blue : Colors.grey.shade300,
                  ),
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

  Widget _buildBoutiqueCard(Boutique boutique) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Photo de couverture (si disponible)
          if (boutique.coverUrl != null)
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(16),
              ),
              child: SizedBox(
                height: R.imgH(context, 0.14, min: 80, max: 150),
                width: double.infinity,
                child: Image.network(
                  boutique.coverUrl!,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    color: Colors.grey.shade100,
                    height: R.imgH(context, 0.14, min: 80, max: 150),
                  ),
                ),
              ),
            ),
          // En-tête de la boutique
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                // Avatar logo
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.grey.shade200, width: 2),
                    color: Colors.white,
                  ),
                  child: ClipOval(
                    child: Image.network(
                      boutique.logoUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        color: const Color(0xFF1A56DB),
                        child: Center(
                          child: Text(
                            boutique.name.isNotEmpty
                                ? boutique.name[0].toUpperCase()
                                : 'B',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 20,
                            ),
                          ),
                        ),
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
                        boutique.name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: _textDark,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        boutique.category,
                        style: const TextStyle(fontSize: 12, color: _textGrey),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.star_rounded,
                          color: boutique.rating > 0
                              ? Colors.amber
                              : Colors.grey.shade400,
                          size: 16,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          boutique.rating > 0
                              ? boutique.rating.toStringAsFixed(1)
                              : 'Nouveau',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: _textDark,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(
                          Icons.access_time_rounded,
                          color: _textGrey,
                          size: 14,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          boutique.deliveryTime,
                          style: const TextStyle(
                            fontSize: 11,
                            color: _textGrey,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Aperçu des produits
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              'Aperçu des produits',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: _textDark,
              ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 100,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount:
                  boutique.productPreviews.length +
                  1, // +1 pour le bouton "Voir plus"
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                if (index == boutique.productPreviews.length) {
                  // Bouton "Voir plus"
                  return GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => DetailBoutiqueScreen(
                            boutiqueId: boutique.id,
                            boutiqueName: boutique.name,
                            logoUrl: boutique.logoUrl,
                          ),
                        ),
                      );
                    },
                    child: Container(
                      width: 100,
                      decoration: BoxDecoration(
                        color: _bgLight,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.05),
                                  blurRadius: 5,
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.arrow_forward_rounded,
                              color: _blue,
                              size: 20,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Voir\nla boutique',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: _blue,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                // Image produit
                final imageUrl = boutique.productPreviews[index];
                return ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width: 100,
                    height: 100,
                    child: Image.network(
                      imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Container(
                        color: Colors.grey.shade100,
                        child: const Icon(
                          Icons.image_not_supported_rounded,
                          color: Colors.grey,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
