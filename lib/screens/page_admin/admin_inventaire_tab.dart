part of '../admin_dashboard_screen.dart';

extension _AdminInventaireTab on _AdminDashboardScreenState {
  void _refreshInventory() {
    _mutate(() {
      _inventoryFuture = SupabaseService.fetchProducts();
    });
  }

  Widget _buildInventaireView() {
    _inventoryFuture ??= SupabaseService.fetchProducts();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [_bleu, _vert]),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.inventory_2_rounded,
                color: Colors.white,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Inventaire Global',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: _darkText,
                  ),
                ),
                Text(
                  'Tous les produits des vendeurs',
                  style: TextStyle(fontSize: 12, color: _greyText),
                ),
              ],
            ),
            const Spacer(),
            GestureDetector(
              onTap: _refreshInventory,
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFEDF6FB),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.refresh_rounded,
                  color: _bleu,
                  size: 20,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        FutureBuilder<List<Map<String, dynamic>>>(
          future: _inventoryFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(40),
                  child: CircularProgressIndicator(),
                ),
              );
            }
            if (snapshot.hasError) {
              return Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: _rouge.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _rouge.withValues(alpha: 0.2)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline_rounded, color: _rouge),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Erreur: ${snapshot.error}',
                        style: const TextStyle(color: _rouge),
                      ),
                    ),
                    GestureDetector(
                      onTap: _refreshInventory,
                      child: const Icon(Icons.refresh_rounded, color: _rouge),
                    ),
                  ],
                ),
              );
            }

            var products = snapshot.data ?? [];
            final total = products.length;
            final inStock = products.where((p) => ((p['stock'] as num?)?.toInt() ?? 0) > 0).length;
            final published = products.where((p) => p['is_published'] == true).length;
            final shopCount = products
                .map((p) => (p['shops']?['id'] ?? p['shop_id'])?.toString())
                .whereType<String>()
                .where((id) => id.isNotEmpty)
                .toSet()
                .length;

            if (_inventorySearchQuery.isNotEmpty) {
              products = products.where((p) {
                final name = (p['name'] ?? '').toString().toLowerCase();
                final category = (p['category'] ?? '').toString().toLowerCase();
                final shop = p['shops'] as Map<String, dynamic>?;
                final shopName = _shopDisplayName(shop).toLowerCase();
                final city = _shopDisplayCity(shop).toLowerCase();
                return name.contains(_inventorySearchQuery) ||
                    category.contains(_inventorySearchQuery) ||
                    shopName.contains(_inventorySearchQuery) ||
                    city.contains(_inventorySearchQuery);
              }).toList();
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _adminStatCard(
                        'Total produits',
                        '$total',
                        Icons.inventory_2_rounded,
                        const LinearGradient(colors: [_bleu, Color(0xFF42A5F5)]),
                      ),
                      const SizedBox(width: 14),
                      _adminStatCard(
                        'En stock',
                        '$inStock',
                        Icons.check_circle_rounded,
                        const LinearGradient(colors: [_vert, Color(0xFF4DB6AC)]),
                      ),
                      const SizedBox(width: 14),
                      _adminStatCard(
                        'Publiés',
                        '$published',
                        Icons.publish_rounded,
                        const LinearGradient(colors: [_violet, Color(0xFFAB74FF)]),
                      ),
                      const SizedBox(width: 14),
                      _adminStatCard(
                        'Boutiques',
                        '$shopCount',
                        Icons.storefront_rounded,
                        const LinearGradient(colors: [_orange, Color(0xFFFFB74D)]),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                _adminSearchBar(
                  hint: 'Rechercher un produit, une boutique, une catégorie...',
                  onChanged: (v) =>
                      _mutate(() => _inventorySearchQuery = v.toLowerCase()),
                ),
                const SizedBox(height: 20),
                if (products.isEmpty)
                  _adminEmptyState(
                    icon: Icons.inventory_2_outlined,
                    title: 'Aucun produit trouvé',
                    subtitle: 'Les produits ajoutés par les vendeurs apparaîtront ici.',
                  )
                else
                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 10,
                        ),
                      ],
                    ),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: DataTable(
                        headingRowColor: WidgetStateProperty.all(
                          const Color(0xFFF9FAFB),
                        ),
                        columnSpacing: 24,
                        columns: const [
                          DataColumn(
                            label: Text(
                              'IMAGE',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              'PRODUIT',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              'PRIX',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              'STOCK',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              'CATÉGORIE',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              'BOUTIQUE',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              'VILLE',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              'STATUT',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              'ACTIONS',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                        rows: products.map((p) {
                          final shop = p['shops'] as Map<String, dynamic>?;
                          final int stock = (p['stock'] as num?)?.toInt() ?? 0;
                          final isPublished = p['is_published'] == true;
                          final imageUrl = _productImageUrl(p);
                          return DataRow(
                            cells: [
                              DataCell(
                                GestureDetector(
                                  onTap: imageUrl != null
                                      ? () => _showImageDialog(context, imageUrl)
                                      : null,
                                  child: Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: Colors.grey.shade200,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: imageUrl != null
                                        ? ClipRRect(
                                            borderRadius: BorderRadius.circular(8),
                                            child: Image.network(
                                              imageUrl,
                                              fit: BoxFit.cover,
                                              errorBuilder: (_, __, ___) =>
                                                  const Icon(
                                                Icons.image_not_supported,
                                                color: Colors.grey,
                                                size: 20,
                                              ),
                                            ),
                                          )
                                        : const Icon(
                                            Icons.inventory_2_outlined,
                                            color: Colors.grey,
                                            size: 20,
                                          ),
                                  ),
                                ),
                              ),
                              DataCell(
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      p['name'] ?? 'Sans nom',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                      ),
                                    ),
                                    Text(
                                      'Ref: ${p['id'].toString().substring(0, 8)}',
                                      style: const TextStyle(
                                        fontSize: 10,
                                        color: _greyText,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              DataCell(
                                Text(
                                  '${p['price'] ?? 0} FCFA',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                              DataCell(
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: stock > 0
                                        ? _vert.withValues(alpha: 0.1)
                                        : _rouge.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    '$stock',
                                    style: TextStyle(
                                      color: stock > 0 ? _vert : _rouge,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ),
                              DataCell(
                                Text(
                                  (p['category'] ?? '—').toString(),
                                  style: const TextStyle(fontSize: 13),
                                ),
                              ),
                              DataCell(
                                Text(
                                  _shopDisplayName(shop),
                                  style: const TextStyle(fontSize: 13),
                                ),
                              ),
                              DataCell(
                                Text(
                                  _shopDisplayCity(shop),
                                  style: const TextStyle(fontSize: 13),
                                ),
                              ),
                              DataCell(
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isPublished
                                        ? _vert.withValues(alpha: 0.1)
                                        : _orange.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    isPublished ? 'Publié' : 'Brouillon',
                                    style: TextStyle(
                                      color: isPublished ? _vert : _orange,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                              DataCell(
                                Row(
                                  children: [
                                    IconButton(
                                      icon: const Icon(
                                        Icons.edit_outlined,
                                        color: _bleu,
                                        size: 18,
                                      ),
                                      onPressed: () {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'La modification sera disponible dans la v2',
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.delete_outline_rounded,
                                        color: _rouge,
                                        size: 18,
                                      ),
                                      onPressed: () =>
                                          _deleteProduct(p['id'].toString()),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          );
                        }).toList(),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  Future<void> _deleteProduct(String productId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmation'),
        content: const Text('Voulez-vous vraiment supprimer ce produit ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler', style: TextStyle(color: _greyText)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: _rouge),
            child: const Text(
              'Supprimer',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await SupabaseService.client
          .from('products')
          .delete()
          .eq('id', productId);
      _refreshInventory();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Produit supprimé avec succès'),
            backgroundColor: _vert,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: $e'), backgroundColor: _rouge),
        );
      }
    }
  }
}
