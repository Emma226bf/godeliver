import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/product.dart';
import '../../services/supabase_service.dart';
import 'detail_produit_screen.dart';

// Liste globale en mémoire (utilisée pour l'affichage rapide dans l'app)
List<Product> globalFavorisItems = [];

// IDs des favoris de l'utilisateur connecté
Set<String> globalFavorisIds = {};

// Clé de stockage basée sur l'userId (pour que chaque utilisateur ait ses propres favoris)
String _favKey() {
  final userId = SupabaseService.client.auth.currentUser?.id ?? 'guest';
  return 'favoris_$userId';
}

/// Charge les favoris depuis SharedPreferences et réconcilie avec le catalogue
Future<void> loadFavorisFromSupabase(List<Product> catalogue) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getStringList(_favKey()) ?? [];
    globalFavorisIds = stored.toSet();
    // Reconstruire la liste en mémoire à partir du catalogue
    globalFavorisItems = catalogue
        .where((p) => p.productId != null && globalFavorisIds.contains(p.productId))
        .toList();
  } catch (e) {
    debugPrint('Erreur loadFavoris: $e');
  }
}

/// Ajoute un favori et le sauvegarde
Future<void> addFavori(Product p) async {
  if (p.productId == null) return;
  globalFavorisIds.add(p.productId!);
  if (!globalFavorisItems.any((item) => item.productId == p.productId)) {
    globalFavorisItems.add(p);
  }
  // Incrémenter likes_count dans Supabase
  try {
    await SupabaseService.client.rpc('increment_likes', params: {'product_id': p.productId});
  } catch (_) {
    // Fallback simple si la fonction RPC n'existe pas
    try {
      final current = await SupabaseService.client
          .from('products')
          .select('likes_count')
          .eq('id', p.productId!)
          .single();
      final count = (current['likes_count'] as num?)?.toInt() ?? 0;
      await SupabaseService.client
          .from('products')
          .update({'likes_count': count + 1})
          .eq('id', p.productId!);
    } catch (_) {}
  }
  // Sauvegarder dans SharedPreferences
  final prefs = await SharedPreferences.getInstance();
  await prefs.setStringList(_favKey(), globalFavorisIds.toList());
}

/// Retire un favori et le supprime des prefs
Future<void> removeFavori(Product p) async {
  if (p.productId == null) return;
  globalFavorisIds.remove(p.productId);
  globalFavorisItems.removeWhere((item) => item.productId == p.productId);
  // Décrémenter likes_count dans Supabase
  try {
    final current = await SupabaseService.client
        .from('products')
        .select('likes_count')
        .eq('id', p.productId!)
        .single();
    final count = (current['likes_count'] as num?)?.toInt() ?? 0;
    if (count > 0) {
      await SupabaseService.client
          .from('products')
          .update({'likes_count': count - 1})
          .eq('id', p.productId!);
    }
  } catch (_) {}
  // Sauvegarder dans SharedPreferences
  final prefs = await SharedPreferences.getInstance();
  await prefs.setStringList(_favKey(), globalFavorisIds.toList());
}

class FavorisScreen extends StatefulWidget {
  const FavorisScreen({super.key});

  @override
  State<FavorisScreen> createState() => _FavorisScreenState();
}

class _FavorisScreenState extends State<FavorisScreen> {
  static const _blue = Color(0xFF1A56DB);
  static const _dark = Color(0xFF0F172A);
  static const _grey = Color(0xFF64748B);
  static const _bg = Color(0xFFF8FAFF);
  static const _white = Colors.white;

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    final maxW = w > 640 ? 640.0 : w;

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _white,
        surfaceTintColor: _white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: _dark,
            size: 20,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Mes Favoris',
          style: TextStyle(
            color: _dark,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
      ),
      body: Center(
        child: SizedBox(
          width: maxW,
          child: globalFavorisItems.isEmpty
              ? _buildEmptyState()
              : _buildFavoritesList(),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: const BoxDecoration(
            color: Color(0xFFFDF2F8),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.favorite_rounded,
            size: 64,
            color: Color(0xFFEC4899),
          ),
        ),
        const SizedBox(height: 24),
        const Text(
          'Aucun favori pour le moment',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: _dark,
          ),
        ),
        const SizedBox(height: 8),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 40),
          child: Text(
            'Explorez notre catalogue et ajoutez vos produits préférés à vos favoris en cliquant sur l\'icône cœur.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: _grey, height: 1.5),
          ),
        ),
      ],
    );
  }

  Widget _buildFavoritesList() {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      itemCount: globalFavorisItems.length,
      itemBuilder: (context, index) {
        final p = globalFavorisItems[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: Colors.grey.shade200),
          ),
          color: _white,
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () {
              Navigator.push(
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
              ).then((_) => setState(() {}));
            },
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  // Image
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: SizedBox(
                      width: 72,
                      height: 72,
                      child: Image.network(
                        p.imageUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          color: const Color(0xFFEFF6FF),
                          child: Icon(p.icon, color: _blue, size: 24),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Informations
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          p.category,
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: _blue,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          p.name,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: _dark,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          p.price,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: _blue,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Bouton retirer
                  IconButton(
                    icon: const Icon(
                      Icons.favorite_rounded,
                      color: Colors.red,
                      size: 22,
                    ),
                    onPressed: () async {
                      await removeFavori(p);
                      if (mounted) setState(() {});
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('${p.name} retiré des favoris'),
                            duration: const Duration(seconds: 1),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
