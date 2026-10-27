part of '../admin_dashboard_screen.dart';

/// Onglet « Documents » : dossiers des utilisateurs et VALIDATION des livreurs.
///
/// Les pièces d'identité sont dans le bucket privé « pieces_identite » : on
/// stocke leur chemin, et l'affichage passe par un lien signé temporaire
/// (voir _ImagePiece). Les anciennes URL publiques restent affichées telles
/// quelles.
extension _AdminDocumentsTab on _AdminDashboardScreenState {
  void _refreshDocuments() {
    _mutate(() {
      _documentsFuture = SupabaseService.fetchUsersWithDocuments();
    });
  }

  List<Map<String, dynamic>> _collectUserDocuments(Map<String, dynamic> user) {
    final docs = <Map<String, dynamic>>[];
    final role = user['role']?.toString();
    final estPasseport = user['document_type']?.toString() == 'Passeport';

    void ajouter(dynamic source, String type, [Map<String, dynamic> extra = const {}]) {
      final s = source?.toString().trim() ?? '';
      if (s.isEmpty && extra['license_plate'] == null) return;
      docs.add({'user': user, 'source': s.isEmpty ? null : s, 'type': type, ...extra});
    }

    // Pièce d'identité : CNIB recto / passeport
    ajouter(
      user['document_url'],
      estPasseport ? 'Passeport' : (role == 'livreur' ? 'CNIB Recto' : 'Pièce Identité'),
    );
    if (!estPasseport) ajouter(user['cnib_verso_url'], 'CNIB Verso');
    ajouter(user['selfie_url'], 'Selfie');
    ajouter(user['permis_url'], 'Permis Conduire');

    for (final v in _userVehicles(user)) {
      final plate = (v['license_plate'] ?? '').toString().trim();
      final type = (v['type'] ?? 'Inconnu').toString();
      if (v['photo_url'] == null && plate.isEmpty) continue;
      ajouter(
        v['photo_url'],
        plate.isNotEmpty ? 'Plaque $type — $plate' : 'Véhicule ($type)',
        {'vehicle_id': v['id'], 'license_plate': plate, 'vehicle_type': type},
      );
    }

    for (final shop in _userShops(user)) {
      final photoUrl = _shopPhotoUrl(shop);
      if (photoUrl != null) {
        ajouter(photoUrl, 'Photo Boutique (${shop['name'] ?? 'Sans nom'})', {'shop_id': shop['id']});
      }
    }
    return docs;
  }

  String _documentRoleLabel(String? roleRaw) {
    if (roleRaw == 'livreur') return 'Dossier: Livreurs';
    if (roleRaw == 'client_vendeur') return 'Dossier: Vendeurs';
    return 'Dossier: Acheteurs / Autres';
  }

  String _statutDossier(Map<String, dynamic> user) =>
      user['statut_validation']?.toString() ?? 'non_soumis';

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
              child: const Icon(Icons.folder_shared_rounded, color: Colors.white, size: 22),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Documents & validation',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: _darkText)),
                  Text('Dossiers d\'inscription, pièces d\'identité et plaques',
                      style: TextStyle(fontSize: 12, color: _greyText)),
                ],
              ),
            ),
            GestureDetector(
              onTap: _refreshDocuments,
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFEDF6FB),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.refresh_rounded, color: _bleu, size: 20),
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
                child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator()),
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
                child: Row(children: [
                  const Icon(Icons.error_outline_rounded, color: _rouge),
                  const SizedBox(width: 12),
                  Expanded(child: Text('Erreur: ${snapshot.error}', style: const TextStyle(color: _rouge))),
                  GestureDetector(onTap: _refreshDocuments, child: const Icon(Icons.refresh_rounded, color: _rouge)),
                ]),
              );
            }

            final users = snapshot.data ?? [];
            final livreurs = users.where((u) => u['role'] == 'livreur').toList();
            final nbAValider = livreurs.where((u) => _statutDossier(u) == 'en_attente').length;
            final nbValides = livreurs.where((u) => _statutDossier(u) == 'valide').length;
            final nbRefuses = livreurs.where((u) => _statutDossier(u) == 'refuse').length;

            // Filtre par statut de dossier (livreurs uniquement, sauf « Tous »)
            var visibles = users;
            if (_documentsFiltre != 'tous') {
              visibles = livreurs.where((u) => _statutDossier(u) == _documentsFiltre).toList();
            }

            final allDocs = <Map<String, dynamic>>[];
            for (final u in visibles) {
              final docs = _collectUserDocuments(u);
              // Un livreur à valider apparaît même sans photo (dossier vide = à refuser)
              if (docs.isEmpty && u['role'] == 'livreur' && _documentsFiltre != 'tous') {
                allDocs.add({'user': u, 'source': null, 'type': '_vide'});
              } else {
                allDocs.addAll(docs);
              }
            }

            var filteredDocs = allDocs;
            if (_documentsSearchQuery.isNotEmpty) {
              filteredDocs = allDocs.where((docItem) {
                final user = docItem['user'] as Map<String, dynamic>?;
                final userName = '${user?['first_name'] ?? ''} ${user?['last_name'] ?? ''}'.trim().toLowerCase();
                final docType = (docItem['type'] ?? '').toString().toLowerCase();
                final role = (user?['role'] ?? '').toString().toLowerCase();
                final plate = (docItem['license_plate'] ?? '').toString().toLowerCase();
                final phone = (user?['phone'] ?? '').toString().toLowerCase();
                return userName.contains(_documentsSearchQuery) ||
                    docType.contains(_documentsSearchQuery) ||
                    role.contains(_documentsSearchQuery) ||
                    plate.contains(_documentsSearchQuery) ||
                    phone.contains(_documentsSearchQuery);
              }).toList();
            }

            // Regroupement rôle → utilisateur (par id, deux homonymes restent distincts)
            final Map<String, Map<String, List<Map<String, dynamic>>>> grouped = {};
            for (final docItem in filteredDocs) {
              final user = docItem['user'] as Map<String, dynamic>;
              final roleName = _documentRoleLabel(user['role']?.toString());
              grouped.putIfAbsent(roleName, () => {});
              grouped[roleName]!.putIfAbsent(user['id'].toString(), () => []).add(docItem);
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(children: [
                    _adminStatCard('Livreurs à valider', '$nbAValider', Icons.hourglass_top_rounded,
                        const LinearGradient(colors: [_orange, Color(0xFFFFB74D)])),
                    const SizedBox(width: 14),
                    _adminStatCard('Livreurs validés', '$nbValides', Icons.verified_rounded,
                        const LinearGradient(colors: [_vert, Color(0xFF4DB6AC)])),
                    const SizedBox(width: 14),
                    _adminStatCard('Refusés', '$nbRefuses', Icons.cancel_rounded,
                        const LinearGradient(colors: [_rouge, Color(0xFFF87171)])),
                    const SizedBox(width: 14),
                    _adminStatCard('Utilisateurs', '${users.length}', Icons.folder_rounded,
                        const LinearGradient(colors: [_bleu, Color(0xFF42A5F5)])),
                  ]),
                ),
                if (users.any(_aPiecesPubliques)) ...[
                  const SizedBox(height: 16),
                  _bandeauMigration(users.where(_aPiecesPubliques).toList()),
                ],
                const SizedBox(height: 16),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  _filtreChip('en_attente', 'À valider ($nbAValider)', _orange),
                  _filtreChip('refuse', 'Refusés', _rouge),
                  _filtreChip('valide', 'Validés', _vert),
                  _filtreChip('tous', 'Tous les documents', _bleu),
                ]),
                const SizedBox(height: 16),
                _adminSearchBar(
                  hint: 'Rechercher un nom, un téléphone, une plaque...',
                  onChanged: (v) => _mutate(() => _documentsSearchQuery = v.toLowerCase()),
                ),
                const SizedBox(height: 20),
                if (grouped.isEmpty)
                  _adminEmptyState(
                    icon: _documentsFiltre == 'en_attente' ? Icons.task_alt_rounded : Icons.folder_off_outlined,
                    title: _documentsFiltre == 'en_attente' ? 'Aucun dossier à valider' : 'Aucun document trouvé',
                    subtitle: _documentsFiltre == 'en_attente'
                        ? 'Les nouveaux livreurs apparaîtront ici après leur inscription.'
                        : null,
                  )
                else
                  ...grouped.entries.map((roleEntry) => Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10)],
                        ),
                        child: Theme(
                          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                          child: ExpansionTile(
                            initiallyExpanded: true,
                            tilePadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                            leading: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEDF6FB),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(Icons.folder_rounded, color: _bleu, size: 22),
                            ),
                            title: Text(roleEntry.key,
                                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: _darkText)),
                            subtitle: Text('${roleEntry.value.length} utilisateur(s)',
                                style: const TextStyle(fontSize: 12, color: _greyText)),
                            children: roleEntry.value.values
                                .map((userDocs) => _carteDossier(userDocs, crossAxisCount))
                                .toList(),
                          ),
                        ),
                      )),
              ],
            );
          },
        ),
      ],
    );
  }

  bool _aPiecesPubliques(Map<String, dynamic> u) =>
      SupabaseService.colonnesPieces.any((c) => SupabaseService.estPiecePublique(u[c]));

  /// Anciennes pièces encore dans le bucket PUBLIC « documents » : lisibles
  /// par quiconque a le lien. Un bouton les déplace vers le bucket privé.
  Widget _bandeauMigration(List<Map<String, dynamic>> concernes) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _rouge.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _rouge.withValues(alpha: 0.3)),
      ),
      child: Row(children: [
        const Icon(Icons.lock_open_rounded, color: _rouge),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            '${concernes.length} utilisateur(s) ont encore des pièces d\'identité publiques '
            '(accessibles à quiconque possède le lien).',
            style: const TextStyle(fontSize: 13, color: _darkText),
          ),
        ),
        const SizedBox(width: 12),
        ElevatedButton.icon(
          onPressed: () => _migrerPieces(concernes),
          icon: const Icon(Icons.lock_rounded, size: 16),
          label: const Text('Sécuriser'),
          style: ElevatedButton.styleFrom(backgroundColor: _rouge, foregroundColor: Colors.white),
        ),
      ]),
    );
  }

  Future<void> _migrerPieces(List<Map<String, dynamic>> concernes) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sécuriser les anciennes pièces ?'),
        content: const Text('Les pièces d\'identité et permis seront déplacés dans l\'espace privé, '
            'puis les fichiers publics seront supprimés. Cela peut prendre quelques minutes.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Lancer')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const AlertDialog(
        content: Row(children: [
          SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5)),
          SizedBox(width: 16),
          Expanded(child: Text('Déplacement des pièces…')),
        ]),
      ),
    );
    final (n, erreurs) = await SupabaseService.migrerPiecesPubliques(concernes);
    if (!mounted) return;
    Navigator.of(context, rootNavigator: true).pop();
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(erreurs.isEmpty ? 'Terminé ✅' : 'Terminé avec des erreurs'),
        content: SingleChildScrollView(
          child: Text('$n pièce(s) sécurisée(s).'
              '${erreurs.isEmpty ? '' : '\n\nÉchecs :\n${erreurs.join('\n')}'}'),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK'))],
      ),
    );
    _refreshDocuments();
  }

  Widget _filtreChip(String valeur, String label, Color couleur) {
    final actif = _documentsFiltre == valeur;
    return GestureDetector(
      onTap: () => _mutate(() => _documentsFiltre = valeur),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: actif ? couleur : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: actif ? couleur : Colors.grey.shade300),
        ),
        child: Text(label,
            style: TextStyle(
                fontSize: 12,
                fontWeight: actif ? FontWeight.bold : FontWeight.w500,
                color: actif ? Colors.white : _darkText)),
      ),
    );
  }

  /// Un utilisateur : infos, état de son dossier, décision, documents.
  Widget _carteDossier(List<Map<String, dynamic>> userDocs, int crossAxisCount) {
    final user = userDocs.first['user'] as Map<String, dynamic>;
    final nom = '${user['first_name'] ?? ''} ${user['last_name'] ?? ''}'.trim();
    final avatarUrl = user['avatar_url'];
    final estLivreur = user['role'] == 'livreur';
    final statut = _statutDossier(user);
    final docs = userDocs.where((d) => d['type'] != '_vide').toList();

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFFF9FAFB),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: estLivreur && statut == 'en_attente' ? _orange.withValues(alpha: 0.5) : Colors.grey.shade200,
            width: estLivreur && statut == 'en_attente' ? 1.5 : 1,
          ),
        ),
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            initiallyExpanded: estLivreur && statut == 'en_attente',
            tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            title: Text(nom.isEmpty ? 'Utilisateur sans nom' : nom,
                style: const TextStyle(fontWeight: FontWeight.bold, color: _darkText)),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Wrap(spacing: 6, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                if (estLivreur) _badgeStatutDossier(statut),
                Text('${docs.length} document(s)', style: const TextStyle(fontSize: 12, color: _greyText)),
              ]),
            ),
            leading: CircleAvatar(
              radius: 22,
              backgroundColor: const Color(0xFFEDF6FB),
              backgroundImage: avatarUrl != null ? NetworkImage(avatarUrl.toString()) : null,
              child: avatarUrl == null ? const Icon(Icons.person, color: _bleu) : null,
            ),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _registrationInfoPanel(user),
                    if (estLivreur) _panneauDecision(user),
                    if (docs.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: Text('Aucune photo envoyée.', style: TextStyle(color: _rouge)),
                      )
                    else
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: crossAxisCount,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 0.82,
                        ),
                        itemCount: docs.length,
                        itemBuilder: (context, index) => _buildDocumentCard(docs[index]),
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

  Widget _badgeStatutDossier(String statut) {
    final (Color c, String label) = switch (statut) {
      'en_attente' => (_orange, 'À valider'),
      'valide' => (_vert, 'Validé'),
      'refuse' => (_rouge, 'Refusé'),
      _ => (_greyText, 'Dossier incomplet'),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: c.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
      child: Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: c)),
    );
  }

  /// Contrôles automatiques + boutons Valider / Refuser.
  Widget _panneauDecision(Map<String, dynamic> user) {
    final statut = _statutDossier(user);
    final verif = (user['verif_auto'] as Map?)?.cast<String, dynamic>() ?? const {};
    final motif = user['motif_refus']?.toString();
    final soumis = DateTime.tryParse(user['soumis_le']?.toString() ?? '');

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.fact_check_outlined, color: _bleu, size: 18),
          const SizedBox(width: 8),
          const Expanded(
            child: Text('Contrôle du dossier',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: _darkText)),
          ),
          if (soumis != null)
            Text('Envoyé le ${soumis.toLocal().day.toString().padLeft(2, '0')}/'
                '${soumis.toLocal().month.toString().padLeft(2, '0')} à '
                '${soumis.toLocal().hour.toString().padLeft(2, '0')}:${soumis.toLocal().minute.toString().padLeft(2, '0')}',
                style: const TextStyle(fontSize: 11, color: _greyText)),
        ]),
        const SizedBox(height: 10),
        if (verif.isEmpty)
          const Text('Aucun contrôle automatique enregistré (inscription ancienne).',
              style: TextStyle(fontSize: 12, color: _greyText))
        else
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final e in verif.entries)
              if (e.value is Map) ..._puceVerif(e.key, (e.value as Map).cast<String, dynamic>()),
          ]),
        if (statut == 'refuse' && motif != null && motif.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text('Motif du refus : $motif', style: const TextStyle(fontSize: 12, color: _rouge)),
        ],
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: statut == 'refuse' ? null : () => _deciderDossier(user, 'refuse'),
              icon: const Icon(Icons.close_rounded, size: 16),
              label: Text(statut == 'valide' ? 'Révoquer' : 'Refuser'),
              style: OutlinedButton.styleFrom(
                foregroundColor: _rouge,
                side: BorderSide(color: _rouge.withValues(alpha: 0.5)),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: ElevatedButton.icon(
              onPressed: statut == 'valide' ? null : () => _deciderDossier(user, 'valide'),
              icon: const Icon(Icons.verified_rounded, size: 16),
              label: const Text('Valider le livreur'),
              style: ElevatedButton.styleFrom(
                backgroundColor: _vert,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ),
        ]),
      ]),
    );
  }

  /// Puces lisibles pour un contrôle automatique.
  List<Widget> _puceVerif(String cle, Map<String, dynamic> d) {
    final nom = switch (cle) {
      'cnib_recto' => 'CNIB recto',
      'cnib_verso' => 'CNIB verso',
      'passeport' => 'Passeport',
      'plaque' => 'Plaque',
      _ => cle,
    };
    final puces = <Widget>[];
    void puce(String texte, Color c, IconData i) => puces.add(Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(color: c.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(i, size: 13, color: c),
            const SizedBox(width: 4),
            Text(texte, style: TextStyle(fontSize: 11, color: c, fontWeight: FontWeight.w600)),
          ]),
        ));

    if (d['forcee'] == true) {
      puce('$nom : NON reconnue (envoyée quand même)', _rouge, Icons.report_gmailerrorred_rounded);
    } else if (d['verifie'] != true) {
      puce('$nom : non contrôlée${d['raison'] == 'web' ? ' (web)' : ''}', _greyText, Icons.help_outline_rounded);
    } else {
      puce('$nom : reconnue', _vert, Icons.check_circle_rounded);
    }
    if (d['visage'] == false) puce('$nom : pas de visage', _rouge, Icons.face_retouching_off);
    if (d['nom_correspond'] == false) puce('$nom : nom non retrouvé', _orange, Icons.person_off_outlined);
    if (d['nom_correspond'] == true) puce('$nom : nom retrouvé', _vert, Icons.person_search_rounded);
    if (d['plaque_lue'] != null) {
      puce('Lu : ${d['plaque_lue']}', d['plaque_correspond'] == false ? _rouge : _bleu, Icons.pin_outlined);
    }
    return puces;
  }

  Future<void> _deciderDossier(Map<String, dynamic> user, String decision) async {
    final nom = '${user['first_name'] ?? ''} ${user['last_name'] ?? ''}'.trim();
    String? motif;

    if (decision == 'refuse') {
      motif = await _demanderMotifRefus(nom);
      if (motif == null) return;
    } else {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Valider ce livreur ?'),
          content: Text('Vous confirmez avoir vérifié les documents de ${nom.isEmpty ? 'ce livreur' : nom}. '
              'Il pourra accepter des courses immédiatement.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(backgroundColor: _vert, foregroundColor: Colors.white),
              child: const Text('Valider'),
            ),
          ],
        ),
      );
      if (ok != true) return;
    }

    try {
      final erreur = await SupabaseService.deciderDossierLivreur(
        user['id'].toString(),
        decision,
        motif: motif,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(erreur ?? (decision == 'valide' ? 'Livreur validé ✅' : 'Dossier refusé, le livreur est notifié')),
        backgroundColor: erreur != null ? _rouge : (decision == 'valide' ? _vert : _orange),
      ));
      if (erreur == null) _refreshDocuments();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: $e'), backgroundColor: _rouge),
        );
      }
    }
  }

  Future<String?> _demanderMotifRefus(String nom) {
    const motifs = [
      'Photo floue ou illisible',
      'Pièce d\'identité expirée',
      'Le nom ne correspond pas au compte',
      'La plaque ne correspond pas au numéro saisi',
      'Document non conforme',
    ];
    final ctrl = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text('Refuser le dossier${nom.isEmpty ? '' : ' de $nom'}'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Le livreur verra ce motif et pourra renvoyer ses documents.',
                  style: TextStyle(fontSize: 12, color: _greyText)),
              const SizedBox(height: 12),
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (final m in motifs)
                  ActionChip(
                    label: Text(m, style: const TextStyle(fontSize: 12)),
                    onPressed: () => setLocal(() => ctrl.text = m),
                  ),
              ]),
              const SizedBox(height: 12),
              TextField(
                controller: ctrl,
                maxLines: 2,
                decoration: InputDecoration(
                  hintText: 'Motif du refus',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
            ElevatedButton(
              onPressed: () {
                if (ctrl.text.trim().isEmpty) return;
                Navigator.pop(ctx, ctrl.text.trim());
              },
              style: ElevatedButton.styleFrom(backgroundColor: _rouge, foregroundColor: Colors.white),
              child: const Text('Refuser'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDocumentCard(Map<String, dynamic> docItem) {
    final source = docItem['source']?.toString();
    final docType = docItem['type']?.toString() ?? 'Document';
    final plate = docItem['license_plate']?.toString().trim();

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 6)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(11)),
              child: _ImagePiece(
                source: source,
                placeholder: _documentPlaceholder(plate),
                onTap: (url) => _showImageDialog(context, url),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(10),
            child: Row(children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: _bleu.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: _bleu.withValues(alpha: 0.15)),
                  ),
                  child: Text(docType,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: _bleu)),
                ),
              ),
              const SizedBox(width: 6),
              _documentActionButton(
                icon: Icons.delete_outline_rounded,
                color: _greyText,
                background: const Color(0xFFF3F4F6),
                onTap: () => _supprimerDocument(docItem),
              ),
            ]),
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
              plate != null && plate.isNotEmpty ? Icons.directions_car_rounded : Icons.insert_drive_file,
              size: 36,
              color: Colors.grey,
            ),
            if (plate != null && plate.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(plate,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: _darkText)),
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
        decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(8)),
        child: Icon(icon, color: color, size: 18),
      ),
    );
  }

  Future<void> _supprimerDocument(Map<String, dynamic> docItem) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer document'),
        content: const Text('Voulez-vous vraiment supprimer ce document ? '
            'Pour un livreur, préférez « Refuser » avec un motif : il pourra le renvoyer.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler', style: TextStyle(color: _greyText)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: _rouge),
            child: const Text('Supprimer', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    final user = docItem['user'] as Map<String, dynamic>;
    final type = docItem['type'] as String;

    try {
      Future<void> viderProfil(String col) async {
        await SupabaseService.client.from('profiles').update({col: null}).eq('id', user['id']);
      }

      if (type == 'CNIB Recto' || type == 'Pièce Identité' || type == 'Passeport') {
        await viderProfil('document_url');
      } else if (type == 'CNIB Verso') {
        await viderProfil('cnib_verso_url');
      } else if (type == 'Selfie') {
        await viderProfil('selfie_url');
      } else if (type == 'Permis Conduire') {
        await viderProfil('permis_url');
      } else if (type.startsWith('Plaque') || type.startsWith('Véhicule')) {
        final vehicleId = docItem['vehicle_id'];
        if (vehicleId != null) {
          await SupabaseService.client.from('vehicles').update({'photo_url': null}).eq('id', vehicleId);
        }
      } else if (type.startsWith('Photo Boutique')) {
        final shopId = docItem['shop_id'];
        if (shopId != null) {
          await SupabaseService.client.from('shops').update({'photo_url': null}).eq('id', shopId);
        }
      }

      _refreshDocuments();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Document supprimé'), backgroundColor: _vert),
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

/// Image d'une pièce : résout le lien signé (bucket privé) puis l'affiche.
/// Un appui ouvre l'image en grand (zoomable).
class _ImagePiece extends StatefulWidget {
  final String? source;
  final Widget placeholder;
  final void Function(String url)? onTap;

  const _ImagePiece({
    required this.source,
    required this.placeholder,
    this.onTap,
  });

  @override
  State<_ImagePiece> createState() => _ImagePieceState();
}

class _ImagePieceState extends State<_ImagePiece> {
  late Future<String?> _url;

  @override
  void initState() {
    super.initState();
    _url = SupabaseService.urlPieceIdentite(widget.source);
  }

  @override
  void didUpdateWidget(covariant _ImagePiece old) {
    super.didUpdateWidget(old);
    if (old.source != widget.source) _url = SupabaseService.urlPieceIdentite(widget.source);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String?>(
      future: _url,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return Container(
            color: Colors.grey.shade100,
            child: const Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))),
          );
        }
        final url = snap.data;
        if (url == null) return widget.placeholder;
        return GestureDetector(
          onTap: widget.onTap == null ? null : () => widget.onTap!(url),
          child: Image.network(
            url,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => widget.placeholder,
          ),
        );
      },
    );
  }
}
