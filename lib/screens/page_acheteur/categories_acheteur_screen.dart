import 'package:flutter/material.dart';
import 'home_acheteur_screen.dart';

class CategoriesAcheteurScreen extends StatelessWidget {
  const CategoriesAcheteurScreen({super.key});

  static const List<_CategoryItem> _categories = [
    _CategoryItem(
      name: 'Tout',
      description: 'Tous les produits disponibles',
      imageUrl: 'https://picsum.photos/seed/tout/600/400',
      icon: Icons.grid_view_rounded,
    ),
    _CategoryItem(
      name: 'Vêtements',
      description: 'Mode, tenues et accessoires',
      imageUrl: 'https://picsum.photos/seed/vetements/600/400',
      icon: Icons.checkroom_rounded,
    ),
    _CategoryItem(
      name: 'Électro-ménager',
      description: 'Appareils pour la maison',
      imageUrl: 'https://picsum.photos/seed/electromenager/600/400',
      icon: Icons.kitchen_rounded,
    ),
    _CategoryItem(
      name: 'Textile',
      description: 'Tissus et articles textiles',
      imageUrl: 'https://picsum.photos/seed/textile/600/400',
      icon: Icons.style_rounded,
    ),
    _CategoryItem(
      name: 'Aliments',
      description: 'Produits alimentaires variés',
      imageUrl: 'https://picsum.photos/seed/aliments/600/400',
      icon: Icons.restaurant_rounded,
    ),
    _CategoryItem(
      name: 'Habitation',
      description: 'Maison, décoration et équipement',
      imageUrl: 'https://picsum.photos/seed/habitation/600/400',
      icon: Icons.home_work_rounded,
    ),
    _CategoryItem(
      name: 'Autre',
      description: 'Articles et accessoires divers',
      imageUrl: 'https://picsum.photos/seed/autre/600/400',
      icon: Icons.category_rounded,
    ),
  ];

  void _selectCategory(BuildContext context, String categoryName) {
    if (Navigator.canPop(context)) {
      Navigator.pop(context, categoryName);
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => HomeAcheteurScreen(initialCategory: categoryName),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FB),
      appBar: AppBar(
        title: const Text('Catégories acheteur'),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1A1A2E),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Images fictives par catégorie',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF374151),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${_categories.where((e) => e.name != 'Tout').length} catégories '
                  '— au moins 10 articles par catégorie',
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.35,
                    color: Color(0xFF6B7280),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              itemCount: _categories.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (_, index) {
                final category = _categories[index];
                return _CategoryCard(
                  item: category,
                  onTap: () => _selectCategory(context, category.name),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: () => _selectCategory(context, 'Tout'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2196F3),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text('Continuer vers l\'accueil'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  final _CategoryItem item;
  final VoidCallback onTap;

  const _CategoryCard({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(16),
                ),
                child: Image.network(
                  item.imageUrl,
                  height: 150,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  loadingBuilder: (context, child, progress) {
                    if (progress == null) return child;
                    return Container(
                      height: 150,
                      color: const Color(0xFFEFF4FF),
                      alignment: Alignment.center,
                      child: const CircularProgressIndicator(strokeWidth: 2),
                    );
                  },
                  errorBuilder: (_, __, ___) => Container(
                    height: 150,
                    color: const Color(0xFFEFF4FF),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.broken_image_outlined,
                      color: Color(0xFF6B7280),
                      size: 30,
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: const Color(0xFF2196F3).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        item.icon,
                        size: 18,
                        color: const Color(0xFF2196F3),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.name,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1A1A2E),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            item.description,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF6B7280),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryItem {
  final String name;
  final String description;
  final String imageUrl;
  final IconData icon;

  const _CategoryItem({
    required this.name,
    required this.description,
    required this.imageUrl,
    required this.icon,
  });
}
