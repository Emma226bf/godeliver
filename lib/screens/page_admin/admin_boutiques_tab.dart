part of '../admin_dashboard_screen.dart';

extension _AdminBoutiquesTab on _AdminDashboardScreenState {
  void _refreshBoutiques() {
    _mutate(() {
      _boutiquesFuture = SupabaseService.fetchShopsWithDetails();
    });
  }

  Widget _buildBoutiquesView(bool isDesktop) {
    _boutiquesFuture ??= SupabaseService.fetchShopsWithDetails();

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
                Icons.storefront_rounded,
                color: Colors.white,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Boutiques & Articles',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: _darkText,
                  ),
                ),
                Text(
                  'Toutes les boutiques, vendeurs et produits',
                  style: TextStyle(fontSize: 12, color: _greyText),
                ),
              ],
            ),
            const Spacer(),
            GestureDetector(
              onTap: _refreshBoutiques,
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
          future: _boutiquesFuture,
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
                      onTap: _refreshBoutiques,
                      child: const Icon(Icons.refresh_rounded, color: _rouge),
                    ),
                  ],
                ),
              );
            }

            final allShops = snapshot.data ?? [];

            final totalArticles = allShops.fold<int>(
              0,
              (sum, s) => sum + _boutiqueProducts(s).length,
            );
            final avecArticles = allShops
                .where((s) => _boutiqueProducts(s).isNotEmpty)
                .length;
            final villes = allShops
                .map((s) => (s['city'] ?? '').toString().trim())
                .where((c) => c.isNotEmpty)
                .toSet()
                .length;
            final vendeursActifs = allShops
                .where((s) => s['profiles']?['is_active'] != false)
                .length;

            var shops = allShops;
            if (_boutiquesSearchQuery.isNotEmpty) {
              shops = shops.where((s) {
                final name = (s['name'] ?? '').toString().toLowerCase();
                final city = (s['city'] ?? '').toString().toLowerCase();
                final category = (s['category'] ?? '').toString().toLowerCase();
                final owner = s['profiles'];
                final ownerName = owner != null
                    ? '${owner['first_name'] ?? ''} ${owner['last_name'] ?? ''}'
                          .toLowerCase()
                    : '';
                return name.contains(_boutiquesSearchQuery) ||
                    city.contains(_boutiquesSearchQuery) ||
                    category.contains(_boutiquesSearchQuery) ||
                    ownerName.contains(_boutiquesSearchQuery);
              }).toList();
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _boutiqueStatCard(
                        'Total Boutiques',
                        '${allShops.length}',
                        Icons.storefront_rounded,
                        const LinearGradient(
                          colors: [_bleu, Color(0xFF42A5F5)],
                        ),
                      ),
                      const SizedBox(width: 14),
                      _boutiqueStatCard(
                        'Avec articles',
                        '$avecArticles',
                        Icons.inventory_2_rounded,
                        const LinearGradient(
                          colors: [_vert, Color(0xFF4DB6AC)],
                        ),
                      ),
                      const SizedBox(width: 14),
                      _boutiqueStatCard(
                        'Total articles',
                        '$totalArticles',
                        Icons.shopping_bag_rounded,
                        const LinearGradient(
                          colors: [_violet, Color(0xFFAB74FF)],
                        ),
                      ),
                      const SizedBox(width: 14),
                      _boutiqueStatCard(
                        'Villes',
                        '$villes',
                        Icons.location_city_rounded,
                        const LinearGradient(
                          colors: [_orange, Color(0xFFFFB74D)],
                        ),
                      ),
                      const SizedBox(width: 14),
                      _boutiqueStatCard(
                        'Vendeurs actifs',
                        '$vendeursActifs',
                        Icons.verified_user_rounded,
                        const LinearGradient(
                          colors: [Color(0xFF00897B), Color(0xFF26A69A)],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.search_rounded,
                        color: _greyText,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          onChanged: (v) => _mutate(
                            () => _boutiquesSearchQuery = v.toLowerCase(),
                          ),
                          decoration: const InputDecoration(
                            hintText:
                                'Rechercher une boutique, ville, vendeur...',
                            border: InputBorder.none,
                            isDense: true,
                            hintStyle: TextStyle(
                              fontSize: 13,
                              color: _greyText,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                if (shops.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(60),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: const Column(
                      children: [
                        Icon(
                          Icons.storefront_outlined,
                          size: 60,
                          color: Colors.grey,
                        ),
                        SizedBox(height: 16),
                        Text(
                          'Aucune boutique trouvée',
                          style: TextStyle(color: Colors.grey, fontSize: 16),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Les boutiques créées par les vendeurs apparaîtront ici.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey, fontSize: 13),
                        ),
                      ],
                    ),
                  )
                else
                  ...shops.map(_buildBoutiqueCard),
              ],
            );
          },
        ),
      ],
    );
  }

  List<Map<String, dynamic>> _boutiqueProducts(Map<String, dynamic> shop) {
    final products = shop['products'];
    if (products is List) {
      return products.cast<Map<String, dynamic>>();
    }
    return [];
  }

  Widget _boutiqueStatCard(
    String label,
    String value,
    IconData icon,
    LinearGradient gradient,
  ) {
    return Container(
      width: 155,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.25),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: Colors.white, size: 20),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.88),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBoutiqueCard(Map<String, dynamic> shop) {
    final products = _boutiqueProducts(shop);
    final owner = shop['profiles'] as Map<String, dynamic>?;
    final ownerName = owner != null
        ? '${owner['first_name'] ?? ''} ${owner['last_name'] ?? ''}'.trim()
        : 'Vendeur inconnu';
    final ownerEmail = owner?['email'] ?? '—';
    final ownerPhone = owner?['phone'] ?? '—';
    final isOwnerActive = owner?['is_active'] != false;
    final shopName = shop['name'] ?? 'Boutique sans nom';
    final city = shop['city'] ?? 'Ville non renseignée';
    final category = shop['category'] ?? 'Divers';
    final description = shop['description'] ?? '';
    final logoUrl = shop['logo_url'];
    final createdAt = shop['created_at'] != null
        ? _formatBoutiqueDate(shop['created_at'])
        : '—';
    final publishedCount = products
        .where((p) => p['is_published'] == true)
        .length;
    final totalStock = products.fold<int>(
      0,
      (sum, p) => sum + ((p['stock'] as num?)?.toInt() ?? 0),
    );
    // Position GPS de la boutique
    final lat = (shop['latitude'] as num?)?.toDouble();
    final lng = (shop['longitude'] as num?)?.toDouble();
    final hasPosition = lat != null && lng != null;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [_bleu, _vert],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.white30),
                    ),
                    child: logoUrl != null
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: Image.network(
                              logoUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => const Icon(
                                Icons.storefront_rounded,
                                color: Colors.white,
                                size: 28,
                              ),
                            ),
                          )
                        : const Icon(
                            Icons.storefront_rounded,
                            color: Colors.white,
                            size: 28,
                          ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          shopName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              color: Colors.white70,
                              size: 14,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              city,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                category,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (description.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.85),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      children: [
                        Text(
                          '${products.length}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                        const Text(
                          'articles',
                          style: TextStyle(color: Colors.white70, fontSize: 10),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 18,
                        backgroundColor: const Color(0xFFEDF6FB),
                        backgroundImage: owner?['avatar_url'] != null
                            ? NetworkImage(owner!['avatar_url'])
                            : null,
                        child: owner?['avatar_url'] == null
                            ? const Icon(Icons.person, color: _bleu, size: 18)
                            : null,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              ownerName.isEmpty ? 'Vendeur inconnu' : ownerName,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: _darkText,
                              ),
                            ),
                            Text(
                              ownerEmail,
                              style: const TextStyle(
                                fontSize: 11,
                                color: _greyText,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: isOwnerActive
                              ? const Color(0xFFECFCCB)
                              : const Color(0xFFFEF2F2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          isOwnerActive ? 'Vendeur actif' : 'Inactif',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: isOwnerActive
                                ? const Color(0xFF4D7C0F)
                                : _rouge,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      _boutiqueInfoChip(Icons.phone_outlined, ownerPhone),
                      _boutiqueInfoChip(
                        Icons.calendar_today_outlined,
                        'Créée le $createdAt',
                      ),
                      _boutiqueInfoChip(
                        Icons.publish_rounded,
                        '$publishedCount publié(s)',
                      ),
                      _boutiqueInfoChip(
                        Icons.inventory_outlined,
                        'Stock total: $totalStock',
                      ),
                      if (shop['id'] != null)
                        _boutiqueInfoChip(
                          Icons.tag_outlined,
                          'ID: ${shop['id'].toString().substring(0, shop['id'].toString().length > 8 ? 8 : shop['id'].toString().length)}',
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  // ── Position GPS ──────────────────────────────────
                  GestureDetector(
                    onTap: hasPosition
                        ? () async {
                            final uri = Uri.parse(
                              'https://www.google.com/maps/search/?api=1&query=$lat,$lng',
                            );
                            try {
                              await launchUrl(
                                uri,
                                mode: LaunchMode.externalApplication,
                              );
                            } catch (_) {
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Impossible d\'ouvrir la carte.',
                                    ),
                                  ),
                                );
                              }
                            }
                          }
                        : null,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: hasPosition
                            ? const Color(0xFFEDF6FB)
                            : const Color(0xFFFFF7ED),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: hasPosition
                              ? _bleu.withValues(alpha: 0.25)
                              : _orange.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            hasPosition
                                ? Icons.location_on_rounded
                                : Icons.location_off_rounded,
                            size: 16,
                            color: hasPosition ? _bleu : _orange,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              hasPosition
                                  ? 'GPS: ${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)} — Toucher pour voir sur la carte'
                                  : 'Position non renseignée — Le vendeur doit indiquer la localisation de sa boutique',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: hasPosition ? _bleu : _orange,
                              ),
                            ),
                          ),
                          if (hasPosition)
                            const Icon(
                              Icons.open_in_new_rounded,
                              size: 14,
                              color: _bleu,
                            ),
                        ],
                      ),
                    ),
                  ),
                  if (products.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Theme(
                      data: Theme.of(
                        context,
                      ).copyWith(dividerColor: Colors.transparent),
                      child: ExpansionTile(
                        tilePadding: EdgeInsets.zero,
                        childrenPadding: const EdgeInsets.only(top: 8),
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [_bleu, _vert],
                            ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.list_alt_rounded,
                            color: Colors.white,
                            size: 18,
                          ),
                        ),
                        title: const Text(
                          'Voir les articles',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: _darkText,
                          ),
                        ),
                        subtitle: Text(
                          '${products.length} produit(s) dans cette boutique',
                          style: const TextStyle(
                            fontSize: 12,
                            color: _greyText,
                          ),
                        ),
                        children: products
                            .map((p) => _buildBoutiqueProductRow(p))
                            .toList(),
                      ),
                    ),
                  ] else
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF9FAFB),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: const Row(
                          children: [
                            Icon(
                              Icons.info_outline_rounded,
                              color: _greyText,
                              size: 18,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Aucun article publié pour cette boutique',
                              style: TextStyle(fontSize: 12, color: _greyText),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _boutiqueInfoChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F4F6),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: _greyText),
          const SizedBox(width: 6),
          Text(label, style: const TextStyle(fontSize: 11, color: _darkText)),
        ],
      ),
    );
  }

  Widget _buildBoutiqueProductRow(Map<String, dynamic> p) {
    final imageUrl = p['image_url'] ?? p['photo_url'];
    final stock = (p['stock'] as num?)?.toInt() ?? 0;
    final inStock = stock > 0;
    final isPublished = p['is_published'] == true;
    final price = p['price'] ?? 0;
    final createdAt = p['created_at'] != null
        ? _formatBoutiqueDate(p['created_at'])
        : null;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFB),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: imageUrl != null
                ? () => _showImageDialog(context, imageUrl)
                : null,
            child: Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: Colors.grey.shade200,
                borderRadius: BorderRadius.circular(10),
              ),
              child: imageUrl != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.network(
                        imageUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const Icon(
                          Icons.image_not_supported,
                          color: Colors.grey,
                        ),
                      ),
                    )
                  : const Icon(Icons.inventory_2_outlined, color: Colors.grey),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  p['name'] ?? 'Sans nom',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: _darkText,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$price FCFA',
                  style: const TextStyle(
                    color: _bleu,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
                if (p['description'] != null &&
                    (p['description'] as String).isNotEmpty)
                  Text(
                    p['description'],
                    style: const TextStyle(fontSize: 11, color: _greyText),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                if (createdAt != null)
                  Text(
                    'Ajouté le $createdAt',
                    style: const TextStyle(fontSize: 10, color: _greyText),
                  ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: inStock
                      ? const Color(0xFFECFCCB)
                      : const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  inStock ? 'Stock: $stock' : 'Épuisé',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: inStock ? const Color(0xFF4D7C0F) : _rouge,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isPublished
                      ? const Color(0xFFE0F2F1)
                      : Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  isPublished ? 'Publié' : 'Brouillon',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: isPublished
                        ? const Color(0xFF00897B)
                        : Colors.orange.shade800,
                  ),
                ),
              ),
              if (p['category'] != null) ...[
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    p['category'],
                    style: TextStyle(fontSize: 10, color: Colors.blue.shade700),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  String _formatBoutiqueDate(String raw) {
    final date = DateTime.tryParse(raw);
    if (date == null) return raw;
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }
}
