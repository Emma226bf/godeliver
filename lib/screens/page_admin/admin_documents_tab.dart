part of '../admin_dashboard_screen.dart';

extension _AdminDocumentsTab on _AdminDashboardScreenState {
  void _refreshDocuments() {
    _mutate(() {
      _documentsFuture = SupabaseService.fetchUsersWithDocuments();
    });
  }

  List<Map<String, dynamic>> _collectUserDocuments(Map<String, dynamic> user) {
    final docs = <Map<String, dynamic>>[];
    final role = user['role']?.toString();

    // Photo CNIB / Pièce d'identité — Recto
    if (user['document_url'] != null) {
      docs.add({
        'user': user,
        'url': user['document_url'],
        'type': role == 'livreur' ? 'CNIB Recto' : 'Pièce Identité',
      });
    }

    // Photo CNIB — Verso (livreurs uniquement)
    if (user['cnib_verso_url'] != null) {
      docs.add({
        'user': user,
        'url': user['cnib_verso_url'],
        'type': 'CNIB Verso',
      });
    }

    // Selfie du livreur
    if (user['selfie_url'] != null) {
      docs.add({
        'user': user,
        'url': user['selfie_url'],
        'type': 'Selfie',
      });
    }

    // Permis de conduire
    if (user['permis_url'] != null) {
      docs.add({
        'user': user,
        'url': user['permis_url'],
        'type': 'Permis Conduire',
      });
    }

    final vehicles = user['vehicles'];
    if (vehicles is List) {
      for (final v in vehicles) {
        if (v is! Map) continue;
        final plate = (v['license_plate'] ?? '').toString().trim();
        final type = (v['type'] ?? 'Inconnu').toString();
        final photoUrl = v['photo_url'];
        if (photoUrl == null && plate.isEmpty) continue;
        docs.add({
          'user': user,
          'url': photoUrl,
          'type': plate.isNotEmpty
              ? 'Véhicule $type — $plate'
              : 'Véhicule ($type)',
          'vehicle_id': v['id'],
          'license_plate': plate,
          'vehicle_type': type,
        });
      }
    }

    for (final shop in _userShops(user)) {
      final photoUrl = _shopPhotoUrl(shop);
      if (photoUrl != null) {
        docs.add({
          'user': user,
          'url': photoUrl,
          'type': 'Photo Boutique (${shop['name'] ?? 'Sans nom'})',
          'shop_id': shop['id'],
        });
      }
    }

    return docs;
  }

  String _documentRoleLabel(String? roleRaw) {
    if (roleRaw == 'livreur') return 'Dossier: Livreurs';
    if (roleRaw == 'client_vendeur') return 'Dossier: Vendeurs';
    return 'Dossier: Acheteurs / Autres';
  }

  Widget _buildDocumentsView(bool isDesktop) {
    _documentsFuture ??= SupabaseService.fetchUsersWithDocuments();
    final int crossAxisCount = isDesktop ? 4 : 2;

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
                Icons.folder_shared_rounded,
                color: Colors.white,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Documents Utilisateurs',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: _darkText,
                  ),
                ),
                Text(
                  'Pièces d\'identité, permis, véhicules et photos boutiques',
                  style: TextStyle(fontSize: 12, color: _greyText),
                ),
              ],
            ),
            const Spacer(),
            GestureDetector(
              onTap: _refreshDocuments,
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
          future: _documentsFuture,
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
                      onTap: _refreshDocuments,
                      child: const Icon(Icons.refresh_rounded, color: _rouge),
                    ),
                  ],
                ),
              );
            }

            final users = snapshot.data ?? [];
            final allDocs = <Map<String, dynamic>>[];
            for (final u in users) {
              allDocs.addAll(_collectUserDocuments(u));
            }

            final vendeurDocs = allDocs
                .where((d) => d['user']?['role'] == 'client_vendeur')
                .length;
            final livreurDocs = allDocs
                .where((d) => d['user']?['role'] == 'livreur')
                .length;
            final boutiquePhotos = allDocs
                .where((d) => (d['type'] as String?)?.startsWith('Photo Boutique') == true)
                .length;

            var filteredDocs = allDocs;
            if (_documentsSearchQuery.isNotEmpty) {
              filteredDocs = allDocs.where((docItem) {
                final user = docItem['user'] as Map<String, dynamic>?;
                final userName =
                    '${user?['first_name'] ?? ''} ${user?['last_name'] ?? ''}'
                        .trim()
                        .toLowerCase();
                final docType =
                    (docItem['type'] ?? '').toString().toLowerCase();
                final role = (user?['role'] ?? '').toString().toLowerCase();
                final plate =
                    (docItem['license_plate'] ?? '').toString().toLowerCase();
                return userName.contains(_documentsSearchQuery) ||
                    docType.contains(_documentsSearchQuery) ||
                    role.contains(_documentsSearchQuery) ||
                    plate.contains(_documentsSearchQuery);
              }).toList();
            }

            final Map<String, Map<String, List<Map<String, dynamic>>>>
                groupedByRoleAndUser = {};
            for (final docItem in filteredDocs) {
              final user = docItem['user'] as Map<String, dynamic>;
              final roleName = _documentRoleLabel(user['role']?.toString());
              final userName =
                  '${user['first_name'] ?? ''} ${user['last_name'] ?? ''}'
                      .trim();
              final finalUserName =
                  userName.isEmpty ? 'Utilisateur sans nom' : userName;

              groupedByRoleAndUser.putIfAbsent(roleName, () => {});
              groupedByRoleAndUser[roleName]!
                  .putIfAbsent(finalUserName, () => [])
                  .add(docItem);
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _adminStatCard(
                        'Total documents',
                        '${allDocs.length}',
                        Icons.folder_rounded,
                        const LinearGradient(colors: [_bleu, Color(0xFF42A5F5)]),
                      ),
                      const SizedBox(width: 14),
                      _adminStatCard(
                        'Vendeurs',
                        '$vendeurDocs',
                        Icons.storefront_rounded,
                        const LinearGradient(colors: [_vert, Color(0xFF4DB6AC)]),
                      ),
                      const SizedBox(width: 14),
                      _adminStatCard(
                        'Livreurs',
                        '$livreurDocs',
                        Icons.delivery_dining_rounded,
                        const LinearGradient(colors: [_violet, Color(0xFFAB74FF)]),
                      ),
                      const SizedBox(width: 14),
                      _adminStatCard(
                        'Photos boutiques',
                        '$boutiquePhotos',
                        Icons.photo_camera_rounded,
                        const LinearGradient(colors: [_orange, Color(0xFFFFB74D)]),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                _adminSearchBar(
                  hint: 'Rechercher un utilisateur, un type de document...',
                  onChanged: (v) =>
                      _mutate(() => _documentsSearchQuery = v.toLowerCase()),
                ),
                const SizedBox(height: 20),
                if (groupedByRoleAndUser.isEmpty)
                  _adminEmptyState(
                    icon: Icons.folder_off_outlined,
                    title: 'Aucun document trouvé',
                    subtitle:
                        'Les pièces d\'identité, permis et photos de boutique apparaîtront ici.',
                  )
                else
                  ...groupedByRoleAndUser.entries.map((roleEntry) {
                    final roleName = roleEntry.key;
                    final usersMap = roleEntry.value;

                    return Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 16),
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
                      child: Theme(
                        data: Theme.of(context)
                            .copyWith(dividerColor: Colors.transparent),
                        child: ExpansionTile(
                          initiallyExpanded: true,
                          tilePadding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 8,
                          ),
                          leading: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEDF6FB),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.folder_rounded,
                              color: _bleu,
                              size: 22,
                            ),
                          ),
                          title: Text(
                            roleName,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: _darkText,
                            ),
                          ),
                          subtitle: Text(
                            '${usersMap.length} utilisateur(s)',
                            style: const TextStyle(
                              fontSize: 12,
                              color: _greyText,
                            ),
                          ),
                          children: usersMap.entries.map((userEntry) {
                            final userName = userEntry.key;
                            final userDocs = userEntry.value;
                            final userProfile =
                                userDocs.first['user'] as Map<String, dynamic>;
                            final avatarUrl = userProfile['avatar_url'];
                            final isActive = userProfile['is_active'] != false;

                            return Padding(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF9FAFB),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: Colors.grey.shade200),
                                ),
                                child: Theme(
                                  data: Theme.of(context).copyWith(
                                    dividerColor: Colors.transparent,
                                  ),
                                  child: ExpansionTile(
                                    tilePadding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 4,
                                    ),
                                    title: Text(
                                      userName,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: _darkText,
                                      ),
                                    ),
                                    subtitle: Text(
                                      '${userDocs.length} document(s) • ${isActive ? 'Actif' : 'Inactif'}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: _greyText,
                                      ),
                                    ),
                                    leading: CircleAvatar(
                                      radius: 22,
                                      backgroundColor: const Color(0xFFEDF6FB),
                                      backgroundImage: avatarUrl != null
                                          ? NetworkImage(avatarUrl.toString())
                                          : null,
                                      child: avatarUrl == null
                                          ? const Icon(Icons.person, color: _bleu)
                                          : null,
                                    ),
                                    children: [
                                      Padding(
                                        padding: const EdgeInsets.fromLTRB(
                                          16,
                                          0,
                                          16,
                                          16,
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            _registrationInfoPanel(userProfile),
                                            GridView.builder(
                                              shrinkWrap: true,
                                              physics:
                                                  const NeverScrollableScrollPhysics(),
                                              gridDelegate:
                                                  SliverGridDelegateWithFixedCrossAxisCount(
                                                crossAxisCount: crossAxisCount,
                                                crossAxisSpacing: 12,
                                                mainAxisSpacing: 12,
                                                childAspectRatio: 0.78,
                                              ),
                                              itemCount: userDocs.length,
                                              itemBuilder: (context, index) {
                                                return _buildDocumentCard(
                                                  userDocs[index],
                                                );
                                              },
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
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

  Widget _buildDocumentCard(Map<String, dynamic> docItem) {
    final user = docItem['user'] as Map<String, dynamic>;
    final docUrl = docItem['url']?.toString();
    final docType = docItem['type']?.toString() ?? 'Document';
    final plate = docItem['license_plate']?.toString().trim();

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 6),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: GestureDetector(
              onTap: docUrl != null
                  ? () => _showImageDialog(context, docUrl)
                  : null,
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(11),
                ),
                child: docUrl != null
                    ? Image.network(
                        docUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => _documentPlaceholder(plate),
                      )
                    : _documentPlaceholder(plate),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: _bleu.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: _bleu.withValues(alpha: 0.15)),
                  ),
                  child: Text(
                    docType,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: _bleu,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _documentActionButton(
                      icon: Icons.check_rounded,
                      color: _vert,
                      background: const Color(0xFFECFCCB),
                      onTap: () => _approuverDocument(user),
                    ),
                    _documentActionButton(
                      icon: Icons.close_rounded,
                      color: _rouge,
                      background: const Color(0xFFFEF2F2),
                      onTap: () => _rejeterDocument(user),
                    ),
                    _documentActionButton(
                      icon: Icons.delete_outline_rounded,
                      color: _greyText,
                      background: const Color(0xFFF3F4F6),
                      onTap: () => _supprimerDocument(docItem),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _documentPlaceholder(String? plate) {
    return Container(
      color: Colors.grey.shade200,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              plate != null && plate.isNotEmpty
                  ? Icons.directions_car_rounded
                  : Icons.insert_drive_file,
              size: 36,
              color: Colors.grey,
            ),
            if (plate != null && plate.isNotEmpty) ...[
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  plate,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: _darkText,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _documentActionButton({
    required IconData icon,
    required Color color,
    required Color background,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: color, size: 18),
      ),
    );
  }

  Future<void> _approuverDocument(Map<String, dynamic> user) async {
    try {
      await SupabaseService.client
          .from('profiles')
          .update({'is_active': true})
          .eq('id', user['id']);
      _refreshDocuments();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Document approuvé, utilisateur activé'),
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

  Future<void> _rejeterDocument(Map<String, dynamic> user) async {
    try {
      await SupabaseService.client
          .from('profiles')
          .update({'is_active': false})
          .eq('id', user['id']);
      _refreshDocuments();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Document rejeté, utilisateur désactivé'),
            backgroundColor: _orange,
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

  Future<void> _supprimerDocument(Map<String, dynamic> docItem) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer document'),
        content: const Text('Voulez-vous vraiment supprimer ce document ?'),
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

    final user = docItem['user'] as Map<String, dynamic>;
    final type = docItem['type'] as String;

    try {
      if (type == 'CNIB Recto' || type == 'Pièce Identité') {
        await SupabaseService.client
            .from('profiles')
            .update({'document_url': null})
            .eq('id', user['id']);
      } else if (type == 'CNIB Verso') {
        await SupabaseService.client
            .from('profiles')
            .update({'cnib_verso_url': null})
            .eq('id', user['id']);
      } else if (type == 'Selfie') {
        await SupabaseService.client
            .from('profiles')
            .update({'selfie_url': null})
            .eq('id', user['id']);
      } else if (type == 'Permis Conduire') {
        await SupabaseService.client
            .from('profiles')
            .update({'permis_url': null})
            .eq('id', user['id']);
      } else if (type.startsWith('Véhicule')) {
        final vehicleId = docItem['vehicle_id'];
        if (vehicleId != null) {
          await SupabaseService.client
              .from('vehicles')
              .update({'photo_url': null})
              .eq('id', vehicleId);
        }
      } else if (type.startsWith('Photo Boutique')) {
        final shopId = docItem['shop_id'];
        if (shopId != null) {
          await SupabaseService.client
              .from('shops')
              .update({'photo_url': null})
              .eq('id', shopId);
        }
      }

      _refreshDocuments();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Document supprimé'),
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
