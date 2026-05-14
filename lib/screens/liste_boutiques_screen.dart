import 'package:flutter/material.dart';

class Boutique {
  final String id;
  final String name;
  final String category;
  final String logoUrl;
  final double rating;
  final String deliveryTime;
  final List<String> productPreviews;

  const Boutique({
    required this.id,
    required this.name,
    required this.category,
    required this.logoUrl,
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

  // Fake data for boutiques
  final List<Boutique> _boutiques = const [
    Boutique(
      id: '1',
      name: 'Sika Mode',
      category: 'Vêtements & Accessoires',
      logoUrl: 'https://picsum.photos/seed/sika/100/100',
      rating: 4.8,
      deliveryTime: '15-25 min',
      productPreviews: [
        'https://picsum.photos/seed/bazin/200/200',
        'https://picsum.photos/seed/pagne/200/200',
        'https://picsum.photos/seed/boubou/200/200',
      ],
    ),
    Boutique(
      id: '2',
      name: 'Électro Plus',
      category: 'Électro-ménager',
      logoUrl: 'https://picsum.photos/seed/electro/100/100',
      rating: 4.5,
      deliveryTime: '30-45 min',
      productPreviews: [
        'https://picsum.photos/seed/frigo/200/200',
        'https://picsum.photos/seed/cuisiniere/200/200',
        'https://picsum.photos/seed/microonde/200/200',
      ],
    ),
    Boutique(
      id: '3',
      name: 'Marché Frais',
      category: 'Alimentation',
      logoUrl: 'https://picsum.photos/seed/marche/100/100',
      rating: 4.9,
      deliveryTime: '10-20 min',
      productPreviews: [
        'https://picsum.photos/seed/tomates/200/200',
        'https://picsum.photos/seed/riz/200/200',
        'https://picsum.photos/seed/huile/200/200',
      ],
    ),
    Boutique(
      id: '4',
      name: 'Tech Store',
      category: 'Informatique & Téléphonie',
      logoUrl: 'https://picsum.photos/seed/tech/100/100',
      rating: 4.6,
      deliveryTime: '20-30 min',
      productPreviews: [
        'https://picsum.photos/seed/phone/200/200',
        'https://picsum.photos/seed/laptop/200/200',
        'https://picsum.photos/seed/headphone/200/200',
      ],
    ),
  ];

  late List<String> _categories;

  @override
  void initState() {
    super.initState();
    // Extraire les catégories uniques
    _categories = ['Tout'];
    _categories.addAll(_boutiques.map((b) => b.category).toSet().toList());
  }

  List<Boutique> get _filteredBoutiques {
    return _boutiques.where((b) {
      final matchesCategory = _selectedCategory == 'Tout' || b.category == _selectedCategory;
      final matchesSearch = b.name.toLowerCase().contains(_searchQuery.toLowerCase());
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
        title: const Text(
          'Boutiques partenaires',
          style: TextStyle(
            color: _textDark,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          _buildSearchAndFilter(),
          Expanded(
            child: filteredBoutiques.isEmpty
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Barre de recherche
          Container(
            height: 44,
            decoration: BoxDecoration(
              color: _bgLight,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: Row(
              children: [
                const SizedBox(width: 12),
                const Icon(Icons.search_rounded, size: 20, color: _textGrey),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    onChanged: (value) => setState(() => _searchQuery = value),
                    style: const TextStyle(fontSize: 14, color: _textDark),
                    decoration: const InputDecoration(
                      hintText: 'Rechercher une boutique...',
                      hintStyle: TextStyle(fontSize: 14, color: _textGrey),
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ),
                if (_searchQuery.isNotEmpty)
                  GestureDetector(
                    onTap: () {
                      // On efface la recherche manuellement si besoin, mais ici le setState suffit avec le TextField (nécessiterait un controller pour clear).
                      // On va juste rebuild avec _searchQuery vide.
                      setState(() => _searchQuery = '');
                    },
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12),
                      child: Icon(Icons.close_rounded, size: 18, color: _textGrey),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          // Liste des catégories
          SizedBox(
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
        ],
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
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // En-tête de la boutique
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    image: DecorationImage(
                      image: NetworkImage(boutique.logoUrl),
                      fit: BoxFit.cover,
                    ),
                    border: Border.all(color: Colors.grey.shade200),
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
                        style: const TextStyle(
                          fontSize: 12,
                          color: _textGrey,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.star_rounded, color: Colors.amber, size: 16),
                        const SizedBox(width: 4),
                        Text(
                          boutique.rating.toString(),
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
                        const Icon(Icons.access_time_rounded, color: _textGrey, size: 14),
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
              itemCount: boutique.productPreviews.length + 1, // +1 pour le bouton "Voir plus"
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                if (index == boutique.productPreviews.length) {
                  // Bouton "Voir plus"
                  return Container(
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
                                color: Colors.black.withOpacity(0.05),
                                blurRadius: 5,
                              ),
                            ],
                          ),
                          child: const Icon(Icons.arrow_forward_rounded, color: _blue, size: 20),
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
                  );
                }
                
                // Image produit
                return Container(
                  width: 100,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    image: DecorationImage(
                      image: NetworkImage(boutique.productPreviews[index]),
                      fit: BoxFit.cover,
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
