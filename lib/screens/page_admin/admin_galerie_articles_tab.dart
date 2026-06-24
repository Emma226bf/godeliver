part of '../admin_dashboard_screen.dart';

extension _AdminGalerieArticlesTab on _AdminDashboardScreenState {
  void _refreshGalerie() {
    _mutate(() {
      _inventoryFuture = SupabaseService.fetchProducts();
    });
  }

  Widget _buildGalerieArticlesView(bool isDesktop) {
    _inventoryFuture ??= SupabaseService.fetchProducts();
    final int crossAxisCount = isDesktop ? 5 : 2;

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
                Icons.collections_rounded,
                color: Colors.white,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Galerie des Articles',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: _darkText,
                  ),
                ),
                Text(
                  'Images des produits par boutique',
                  style: TextStyle(fontSize: 12, color: _greyText),
                ),
              ],
            ),
            const Spacer(),
            GestureDetector(
              onTap: _refreshGalerie,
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
                      onTap: _refreshGalerie,
                      child: const Icon(Icons.refresh_rounded, color: _rouge),
                    ),
                  ],
                ),
              );
            }

            var products = snapshot.data ?? [];
            final total = products.length;
            final withImage = products
                .where((p) => _productImageUrl(p) != null)
                .length;
            final shopCount = products
                .map((p) => (p['shops']?['id'] ?? p['shop_id'])?.toString())
                .whereType<String>()
                .where((id) => id.isNotEmpty)
                .toSet()
                .length;

            if (_galerieSearchQuery.isNotEmpty) {
              products = products.where((p) {
                final name = (p['name'] ?? '').toString().toLowerCase();
                final shop = p['shops'] as Map<String, dynamic>?;
                final shopName = _shopDisplayName(shop).toLowerCase();
                return name.contains(_galerieSearchQuery) ||
                    shopName.contains(_galerieSearchQuery);
              }).toList();
            }

            final Map<String, List<Map<String, dynamic>>> groupedByShop = {};
            for (final p in products) {
              final shop = p['shops'] as Map<String, dynamic>?;
              final shopName = _shopDisplayName(shop);
              groupedByShop.putIfAbsent(shopName, () => []).add(p);
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _adminStatCard(
                        'Total articles',
                        '$total',
                        Icons.image_rounded,
                        const LinearGradient(colors: [_bleu, Color(0xFF42A5F5)]),
                      ),
                      const SizedBox(width: 14),
                      _adminStatCard(
                        'Avec photo',
                        '$withImage',
                        Icons.photo_library_rounded,
                        const LinearGradient(colors: [_vert, Color(0xFF4DB6AC)]),
                      ),
                      const SizedBox(width: 14),
                      _adminStatCard(
                        'Boutiques',
                        '$shopCount',
                        Icons.storefront_rounded,
                        const LinearGradient(colors: [_violet, Color(0xFFAB74FF)]),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                _adminSearchBar(
                  hint: 'Rechercher un article ou une boutique...',
                  onChanged: (v) =>
                      _mutate(() => _galerieSearchQuery = v.toLowerCase()),
                ),
                const SizedBox(height: 20),
                if (groupedByShop.isEmpty)
                  _adminEmptyState(
                    icon: Icons.collections_outlined,
                    title: 'Aucun article trouvé',
                    subtitle: 'Les photos des produits apparaîtront ici.',
                  )
                else
                  ...groupedByShop.entries.map((entry) {
                    final shopName = entry.key;
                    final shopProducts = entry.value;
                    final shop = shopProducts.first['shops'] as Map<String, dynamic>?;
                    final shopPhoto = _shopPhotoUrl(shop);
                    final city = _shopDisplayCity(shop);

                    return Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 20),
                      padding: const EdgeInsets.all(16),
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
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEDF6FB),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: shopPhoto != null
                                    ? ClipRRect(
                                        borderRadius: BorderRadius.circular(12),
                                        child: Image.network(
                                          shopPhoto,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, __, ___) =>
                                              const Icon(
                                            Icons.storefront_rounded,
                                            color: _bleu,
                                          ),
                                        ),
                                      )
                                    : const Icon(
                                        Icons.storefront_rounded,
                                        color: _bleu,
                                      ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      shopName,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: _darkText,
                                      ),
                                    ),
                                    Text(
                                      '$city • ${shopProducts.length} article(s)',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: _greyText,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: crossAxisCount,
                              crossAxisSpacing: 12,
                              mainAxisSpacing: 12,
                              childAspectRatio: 0.72,
                            ),
                            itemCount: shopProducts.length,
                            itemBuilder: (context, index) {
                              final p = shopProducts[index];
                              final imageUrl = _productImageUrl(p);
                              final stock = (p['stock'] as num?)?.toInt() ?? 0;
                              return Container(
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF9FAFB),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: Colors.grey.shade200),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    Expanded(
                                      child: GestureDetector(
                                        onTap: imageUrl != null
                                            ? () => _showImageDialog(
                                                  context,
                                                  imageUrl,
                                                )
                                            : null,
                                        child: ClipRRect(
                                          borderRadius: const BorderRadius.vertical(
                                            top: Radius.circular(11),
                                          ),
                                          child: imageUrl != null
                                              ? Image.network(
                                                  imageUrl,
                                                  fit: BoxFit.cover,
                                                  errorBuilder: (_, __, ___) =>
                                                      const Center(
                                                    child: Icon(
                                                      Icons.image_not_supported,
                                                      color: Colors.grey,
                                                    ),
                                                  ),
                                                )
                                              : Container(
                                                  color: Colors.grey.shade200,
                                                  child: const Center(
                                                    child: Icon(
                                                      Icons.image_not_supported,
                                                      color: Colors.grey,
                                                    ),
                                                  ),
                                                ),
                                        ),
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.all(8),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            p['name'] ?? 'Sans nom',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 12,
                                              color: _darkText,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            '${p['price'] ?? 0} FCFA',
                                            style: const TextStyle(
                                              fontSize: 11,
                                              color: _bleu,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          Text(
                                            'Stock: $stock',
                                            style: const TextStyle(
                                              fontSize: 10,
                                              color: _greyText,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    );
                  }),
              ],
            );
          },
        ),
      ],
    );
  }
}
