part of '../admin_dashboard_screen.dart';

extension AdminBoutiquesTab on _AdminDashboardScreenState {
  Widget _buildBoutiquesView(bool isDesktop) {
    _inventoryFuture ??= SupabaseService.fetchProducts();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF2196F3), Color(0xFF00BFA5)]),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.storefront_rounded, color: Colors.white, size: 22),
            ),
            const SizedBox(width: 12),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Boutiques & Articles', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1A1A2E))),
                Text('Articles publiés par les vendeurs', style: TextStyle(fontSize: 12, color: Color(0xFF6B7280))),
              ],
            ),
            const Spacer(),
            GestureDetector(
              onTap: () => setState(() => _inventoryFuture = SupabaseService.fetchProducts()),
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: const Color(0xFFEDF6FB), borderRadius: BorderRadius.circular(10)),
                child: const Icon(Icons.refresh_rounded, color: Color(0xFF2196F3), size: 20),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        FutureBuilder<List<Map<String, dynamic>>>(
          future: _inventoryFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator()));
            }
            if (snapshot.hasError) {
              return Center(child: Text('Erreur: ${snapshot.error}', style: const TextStyle(color: Colors.red)));
            }
            final products = snapshot.data ?? [];
            if (products.isEmpty) {
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.all(60),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                child: const Column(
                  children: [
                    Icon(Icons.storefront_outlined, size: 60, color: Colors.grey),
                    SizedBox(height: 16),
                    Text('Aucune boutique / article trouvé', style: TextStyle(color: Colors.grey, fontSize: 16)),
                    SizedBox(height: 8),
                    Text('Les articles publiés par les vendeurs apparaîtront ici.', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey, fontSize: 13)),
                  ],
                ),
              );
            }

            // Grouper par boutique
            final Map<String, List<Map<String, dynamic>>> groupedByShop = {};
            for (var p in products) {
              final shopName = p['shops']?['name'] ?? 'Boutique Inconnue';
              if (!groupedByShop.containsKey(shopName)) {
                groupedByShop[shopName] = [];
              }
              groupedByShop[shopName]!.add(p);
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: groupedByShop.entries.map((entry) {
                final shopName = entry.key;
                final shopProducts = entry.value;

                return Theme(
                  data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                  child: Card(
                    margin: const EdgeInsets.only(bottom: 16),
                    elevation: 2,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    child: ExpansionTile(
                      initiallyExpanded: true,
                      leading: const Icon(Icons.store, color: Color(0xFF2196F3)),
                      title: Text(shopName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      subtitle: Text('${shopProducts.length} article(s)', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            children: shopProducts.map((p) {
                              final imageUrl = p['image_url'] ?? p['photo_url'];
                              final int stock = p['stock'] ?? 0;
                              final bool inStock = stock > 0;

                              return Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF9FAFB),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: Colors.grey.shade200),
                                ),
                                child: Row(
                                  children: [
                                    // Image ou icone
                                    Container(
                                      width: 60,
                                      height: 60,
                                      decoration: BoxDecoration(
                                        color: Colors.grey.shade200,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: imageUrl != null
                                        ? ClipRRect(
                                            borderRadius: BorderRadius.circular(10),
                                            child: Image.network(imageUrl, fit: BoxFit.cover,
                                              errorBuilder: (_, __, ___) => const Icon(Icons.image_not_supported, color: Colors.grey),
                                            ),
                                          )
                                        : Column(
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            children: [
                                              const Icon(Icons.inventory_2_outlined, color: Colors.grey, size: 24),
                                              Text(p['category'] ?? '', style: const TextStyle(fontSize: 8, color: Colors.grey), textAlign: TextAlign.center),
                                            ],
                                          ),
                                    ),
                                    const SizedBox(width: 12),
                                    // Infos
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(p['name'] ?? 'Sans nom', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                          const SizedBox(height: 4),
                                          Text('${p['price'] ?? 0} FCFA', style: const TextStyle(color: Color(0xFF2196F3), fontWeight: FontWeight.w600)),
                                          if (p['description'] != null && (p['description'] as String).isNotEmpty)
                                            Text(p['description'], style: const TextStyle(fontSize: 11, color: Colors.grey), maxLines: 1, overflow: TextOverflow.ellipsis),
                                        ],
                                      ),
                                    ),
                                    // Stock badge
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.end,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: inStock ? const Color(0xFFECFCCB) : const Color(0xFFFEF2F2),
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: Text(
                                            inStock ? 'Stock: $stock' : 'Épuisé',
                                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: inStock ? const Color(0xFF4D7C0F) : Colors.red),
                                          ),
                                        ),
                                        if (p['category'] != null) ...[
                                          const SizedBox(height: 4),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                            decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(6)),
                                            child: Text(p['category'], style: TextStyle(fontSize: 10, color: Colors.blue.shade700)),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }
}
