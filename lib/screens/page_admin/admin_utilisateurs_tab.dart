part of '../admin_dashboard_screen.dart';

extension _AdminUtilisateursTab on _AdminDashboardScreenState {
  void _refreshUsers() {
    _mutate(() {
      _usersFuture = SupabaseService.fetchUsersWithRoles();
    });
  }

  void _requireSelfieForLivreurs() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Forcer le Test d\'Identité ?'),
        content: const Text('Ceci obligera TOUS les livreurs à prendre un selfie avant de se mettre en ligne.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: _orange, foregroundColor: Colors.white),
            child: const Text('Confirmer'),
          ),
        ],
      ),
    );
    
    if (confirm == true) {
      try {
        await SupabaseService.setRequireIdentityVerificationForAllDrivers(true);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: const Text('Test d\'identité requis pour tous les livreurs'), backgroundColor: _vert,
                behavior: SnackBarBehavior.floating, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Erreur: $e'), backgroundColor: _rouge,
                behavior: SnackBarBehavior.floating, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
          );
        }
      }
    }
  }

  Widget _buildUtilisateursView() {
    _usersFuture ??= SupabaseService.fetchUsersWithRoles();
    final rolesFiltres = ['Tous', 'livreur', 'client_vendeur', 'admin'];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [

        // ── En-tête ──
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [_bleu, _vert]),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.people_alt_rounded, color: Colors.white, size: 22),
            ),
            const SizedBox(width: 12),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Utilisateurs',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: _darkText)),
                Text('Rôles, droits et documents',
                    style: TextStyle(fontSize: 12, color: _greyText)),
              ],
            ),
            const Spacer(),
            Row(
              children: [
                GestureDetector(
                  onTap: _requireSelfieForLivreurs,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(color: _orange.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
                    child: Row(
                      children: const [
                        Icon(Icons.camera_alt_outlined, color: _orange, size: 18),
                        SizedBox(width: 8),
                        Text('Test Identité (Tous)', style: TextStyle(color: _orange, fontWeight: FontWeight.bold, fontSize: 13)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                GestureDetector(
                  onTap: _refreshUsers,
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: const Color(0xFFEDF6FB), borderRadius: BorderRadius.circular(10)),
                    child: const Icon(Icons.refresh_rounded, color: _bleu, size: 20),
                  ),
                ),
              ],
            ),
          ],
        ),

        const SizedBox(height: 20),

        // ── Données ──
        FutureBuilder<List<Map<String, dynamic>>>(
          future: _usersFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator()));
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
                  GestureDetector(onTap: _refreshUsers, child: const Icon(Icons.refresh_rounded, color: _rouge)),
                ]),
              );
            }

            final allUsers = snapshot.data ?? [];

            // Stats pour les cartes
            final total    = allUsers.length;
            final actifs   = allUsers.where((u) => u['is_active'] != false).length;
            final vendeurs = allUsers.where((u) => u['role'] == 'client_vendeur').length;
            final livreurs = allUsers.where((u) => u['role'] == 'livreur').length;

            // Filtrage rôle
            var users = _usersRoleFilter == 'Tous'
                ? allUsers
                : allUsers.where((u) => u['role'] == _usersRoleFilter).toList();

            // Filtrage recherche
            if (_usersSearchQuery.isNotEmpty) {
              users = users.where((u) {
                final nom = '${u['first_name'] ?? ''} ${u['last_name'] ?? ''}'.toLowerCase();
                final pays = (u['country'] ?? '').toString().toLowerCase();
                return nom.contains(_usersSearchQuery) || pays.contains(_usersSearchQuery);
              }).toList();
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [

                // ── 4 cartes stats ──
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _userCard('Total Utilisateurs', '$total',  Icons.people_rounded,          const LinearGradient(colors: [_bleu, Color(0xFF42A5F5)])),
                      const SizedBox(width: 14),
                      _userCard('Actifs',             '$actifs', Icons.check_circle_rounded,     const LinearGradient(colors: [_vert, Color(0xFF4DB6AC)])),
                      const SizedBox(width: 14),
                      _userCard('Vendeurs',           '$vendeurs',Icons.storefront_rounded,      const LinearGradient(colors: [Color(0xFF7C4DFF), Color(0xFFAB74FF)])),
                      const SizedBox(width: 14),
                      _userCard('Livreurs',           '$livreurs',Icons.delivery_dining_rounded, const LinearGradient(colors: [Color(0xFFFF9800), Color(0xFFFFB74D)])),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // ── Barre de recherche ──
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 8, offset: const Offset(0, 2))],
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.search_rounded, color: _greyText, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          onChanged: (v) => _mutate(() => _usersSearchQuery = v.toLowerCase()),
                          decoration: const InputDecoration(
                            hintText: 'Rechercher par nom, pays…',
                            border: InputBorder.none,
                            isDense: true,
                            hintStyle: TextStyle(fontSize: 13, color: _greyText),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 12),

                // ── Filtres par rôle ──
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: rolesFiltres.map((r) {
                      final actif = _usersRoleFilter == r;
                      final label = r == 'client_vendeur' ? 'Vendeurs'
                          : r == 'livreur' ? 'Livreurs'
                          : r == 'admin' ? 'Admins' : 'Tous';
                      return GestureDetector(
                        onTap: () => _mutate(() => _usersRoleFilter = r),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          margin: const EdgeInsets.only(right: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
                          decoration: BoxDecoration(
                            gradient: actif ? const LinearGradient(colors: [_bleu, _vert]) : null,
                            color: actif ? null : Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: actif ? _bleu.withValues(alpha: 0.25) : Colors.black.withValues(alpha: 0.05),
                                blurRadius: 6, offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Text(label,
                            style: TextStyle(
                              color: actif ? Colors.white : _greyText,
                              fontWeight: actif ? FontWeight.bold : FontWeight.normal,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),

                const SizedBox(height: 16),

                // ── Liste des utilisateurs ──
                if (users.isEmpty)
                  _emptyState(Icons.people_outline_rounded, 'Aucun utilisateur trouvé')
                else
                  Column(
                    children: users.map((u) {
                      final nom = '${u['first_name'] ?? ''} ${u['last_name'] ?? ''}'.trim();
                      final role = u['role'] ?? 'client';
                      final phone = u['phone'] ?? '';
                      final isActive = u['is_active'] != false;
                      final ville = u['city'] ?? '-';
                      final pays = u['country'] ?? 'Burkina Faso';
                      final createdAt = u['created_at'] != null
                          ? DateTime.tryParse(u['created_at'].toString())
                          : null;
                      final dateStr = createdAt != null
                          ? '${createdAt.day.toString().padLeft(2,'0')}/${createdAt.month.toString().padLeft(2,'0')}/${createdAt.year}'
                          : '--/--/----';
                      final roleLabel = role == 'client_vendeur' ? 'Vendeur'
                          : role == 'livreur' ? 'Livreur'
                          : role == 'admin' ? 'Admin' : 'Client';
                      final roleColor = role == 'client_vendeur' ? _violet
                          : role == 'livreur' ? _orange
                          : role == 'admin' ? _rouge : _bleu;

                      return _UserCard(
                        nom: nom.isEmpty ? 'Sans nom' : nom,
                        roleLabel: roleLabel,
                        roleColor: roleColor,
                        phone: phone,
                        isActive: isActive,
                        ville: '$ville, $pays',
                        dateInscription: dateStr,
                        avatarUrl: u['avatar_url'],
                        onChangerRole: () => _showChangeRoleDialog(u),
                        onSuspendre: () => _toggleUser(u),
                        onVoirDetails: () => _showUserDetailsDialog(u),
                        onRequireSelfie: role == 'livreur' ? () => _requireSelfieForUser(u) : null,
                      );
                    }).toList(),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  // ── Carte stat colorée ──
  Widget _userCard(String label, String valeur, IconData icon, LinearGradient gradient) {
    return Container(
      width: 160,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.12), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.25), borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: Colors.white, size: 20),
          ),
          const SizedBox(height: 12),
          Text(valeur, style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(label, style: TextStyle(color: Colors.white.withValues(alpha: 0.88), fontSize: 12)),
        ],
      ),
    );
  }

  void _requireSelfieForUser(Map<String, dynamic> u) async {
    final nom = '${u['first_name'] ?? ''} ${u['last_name'] ?? ''}'.trim();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Forcer le Test d\'Identité ?'),
        content: Text('Ceci obligera le livreur $nom à prendre un selfie avant de se mettre en ligne.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: _orange, foregroundColor: Colors.white),
            child: const Text('Confirmer'),
          ),
        ],
      ),
    );
    
    if (confirm == true) {
      try {
        await SupabaseService.setRequireIdentityVerification(u['id'], true);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Test d\'identité requis pour $nom'), backgroundColor: _vert,
                behavior: SnackBarBehavior.floating, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Erreur: $e'), backgroundColor: _rouge,
                behavior: SnackBarBehavior.floating, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
          );
        }
      }
    }
  }

  void _showChangeRoleDialog(Map<String, dynamic> u) async {
    final nom = '${u['first_name'] ?? ''} ${u['last_name'] ?? ''}'.trim();
    String? selectedRole = u['role'] ?? 'client_vendeur';
    final rolesLabels = {'livreur': 'Livreur', 'client_vendeur': 'Vendeur', 'admin': 'Administrateur'};
    final newRole = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Rôle de $nom'),
        content: StatefulBuilder(
          builder: (context, setStateDialog) => Column(
            mainAxisSize: MainAxisSize.min,
            children: rolesLabels.entries.map((e) => RadioListTile<String>(
              value: e.key, groupValue: selectedRole,
              title: Text(e.value),
              activeColor: _bleu,
              onChanged: (v) => setStateDialog(() => selectedRole = v),
            )).toList(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, selectedRole),
            style: ElevatedButton.styleFrom(backgroundColor: _bleu, foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
            child: const Text('Confirmer'),
          ),
        ],
      ),
    );
    if (newRole != null && newRole != u['role']) {
      try {
        await SupabaseService.updateUserRole(u['id'], newRole);
        _refreshUsers();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Rôle mis à jour : ${rolesLabels[newRole]}'), backgroundColor: _vert,
                behavior: SnackBarBehavior.floating, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Erreur: $e'), backgroundColor: _rouge,
                behavior: SnackBarBehavior.floating, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
          );
        }
      }
    }
  }

  void _toggleUser(Map<String, dynamic> u) async {
    final bool current = u['is_active'] ?? true;
    final nom = '${u['first_name'] ?? ''} ${u['last_name'] ?? ''}'.trim();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(current ? 'Suspendre le compte ?' : 'Activer le compte ?'),
        content: Text('${current ? "Suspendre" : "Activer"} le compte de $nom ?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
                backgroundColor: current ? _rouge : _vert, foregroundColor: Colors.white),
            child: Text(current ? 'Suspendre' : 'Activer'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      try {
        await SupabaseService.toggleUserActive(u['id'], !current);
        _refreshUsers();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(current ? 'Compte suspendu' : 'Compte activé'), backgroundColor: _vert,
                behavior: SnackBarBehavior.floating, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Erreur: $e'), backgroundColor: _rouge,
                behavior: SnackBarBehavior.floating, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
          );
        }
      }
    }
  }

  void _showUserDetailsDialog(Map<String, dynamic> user) {
    showDialog(
      context: context,
      builder: (context) {
        final nom = '${user['first_name'] ?? ''} ${user['last_name'] ?? ''}'.trim();
        final details = _registrationDetailsForUser(user);
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Détails utilisateur', style: TextStyle(fontWeight: FontWeight.bold)),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: CircleAvatar(
                    radius: 36, backgroundColor: _bleu.withValues(alpha: 0.1),
                    backgroundImage: user['avatar_url'] != null ? NetworkImage(user['avatar_url']) : null,
                    child: user['avatar_url'] == null ? const Icon(Icons.person, size: 36, color: _bleu) : null,
                  ),
                ),
                const SizedBox(height: 16),
                _detailRow2b('Nom', nom.isEmpty ? 'Non renseigné' : nom),
                _detailRow2b('Rôle', user['role'] ?? '-'),
                _detailRow2b('Statut', user['is_active'] != false ? 'Actif' : 'Suspendu'),
                if (details.isEmpty)
                  _detailRow2b('Informations', 'Aucune donnée d\'inscription')
                else ...[
                  const SizedBox(height: 8),
                  const Text(
                    'Informations d\'inscription',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  const SizedBox(height: 8),
                  ...details.map(
                    (item) => _detailRow2b(item['label']!, item['value']!),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Fermer')),
          ],
        );
      },
    );
  }

  Widget _detailRow2b(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('$label : ', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
      Expanded(child: Text(value, style: const TextStyle(fontSize: 13))),
    ]),
  );
}

// ═══════════════════════════════════════════════════════════
// Widget carte utilisateur (expand/collapse — même design)
// ═══════════════════════════════════════════════════════════
class _UserCard extends StatefulWidget {
  final String nom;
  final String roleLabel;
  final Color roleColor;
  final String phone;
  final bool isActive;
  final String ville;
  final String dateInscription;
  final String? avatarUrl;
  final VoidCallback onChangerRole;
  final VoidCallback onSuspendre;
  final VoidCallback onVoirDetails;
  final VoidCallback? onRequireSelfie;

  const _UserCard({
    required this.nom,
    required this.roleLabel,
    required this.roleColor,
    required this.phone,
    required this.isActive,
    required this.ville,
    required this.dateInscription,
    this.avatarUrl,
    required this.onChangerRole,
    required this.onSuspendre,
    required this.onVoirDetails,
    this.onRequireSelfie,
  });

  @override
  State<_UserCard> createState() => _UserCardState();
}

class _UserCardState extends State<_UserCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final initials = widget.nom.isNotEmpty ? widget.nom[0].toUpperCase() : '?';

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(
        children: [
          // ── Ligne principale ──
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                // Avatar
                CircleAvatar(
                  radius: 22,
                  backgroundColor: widget.roleColor.withValues(alpha: 0.15),
                  backgroundImage: widget.avatarUrl != null ? NetworkImage(widget.avatarUrl!) : null,
                  child: widget.avatarUrl == null
                      ? Text(initials, style: TextStyle(color: widget.roleColor, fontWeight: FontWeight.bold, fontSize: 17))
                      : null,
                ),
                const SizedBox(width: 12),
                // Nom + rôle + tel
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.nom,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: _darkText)),
                      const SizedBox(height: 3),
                      Row(children: [
                        Icon(_roleIcon(widget.roleLabel), size: 13, color: widget.roleColor),
                        const SizedBox(width: 4),
                        Text(widget.roleLabel,
                            style: TextStyle(fontSize: 12, color: widget.roleColor, fontWeight: FontWeight.w600)),
                        if (widget.phone.isNotEmpty) ...[
                          const SizedBox(width: 10),
                          const Icon(Icons.phone_outlined, size: 13, color: _greyText),
                          const SizedBox(width: 3),
                          Text(widget.phone, style: const TextStyle(fontSize: 12, color: _greyText)),
                        ],
                      ]),
                    ],
                  ),
                ),
                // Statut
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: widget.isActive ? _vert.withValues(alpha: 0.1) : _rouge.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    widget.isActive ? 'Actif' : 'Suspendu',
                    style: TextStyle(
                      fontSize: 11, fontWeight: FontWeight.bold,
                      color: widget.isActive ? _vert : _rouge,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                // Toggle
                GestureDetector(
                  onTap: () => setState(() => _expanded = !_expanded),
                  child: Icon(
                    _expanded ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                    color: _greyText, size: 24,
                  ),
                ),
              ],
            ),
          ),

          // ── Détails dépliables ──
          if (_expanded) ...[
            const Divider(height: 1, color: Color(0xFFF0F0F0)),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    const Icon(Icons.location_on_outlined, color: _greyText, size: 16),
                    const SizedBox(width: 6),
                    Text('Lieu : ${widget.ville}', style: const TextStyle(fontSize: 13, color: _greyText)),
                  ]),
                  const SizedBox(height: 6),
                  Row(children: [
                    const Icon(Icons.calendar_today_outlined, color: _greyText, size: 16),
                    const SizedBox(width: 6),
                    Text('Inscription : ${widget.dateInscription}',
                        style: const TextStyle(fontSize: 13, color: _greyText)),
                  ]),
                  const SizedBox(height: 14),
                  Row(children: [
                    // Changer Rôle
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: widget.onChangerRole,
                        icon: const Icon(Icons.swap_horiz_rounded, size: 16),
                        label: const Text('Changer Rôle'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _darkText,
                          side: const BorderSide(color: Color(0xFFDDE3EA)),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    // Suspendre / Activer
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: widget.onSuspendre,
                        icon: Icon(widget.isActive ? Icons.block_rounded : Icons.check_circle_outline,
                            size: 16, color: widget.isActive ? _rouge : _vert),
                        label: Text(widget.isActive ? 'Suspendre' : 'Activer'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: widget.isActive ? _rouge : _vert,
                          side: BorderSide(color: widget.isActive ? _rouge.withValues(alpha: 0.4) : _vert.withValues(alpha: 0.4)),
                          backgroundColor: widget.isActive ? _rouge.withValues(alpha: 0.05) : _vert.withValues(alpha: 0.05),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                    if (widget.onRequireSelfie != null) ...[
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: widget.onRequireSelfie,
                          icon: const Icon(Icons.camera_alt_outlined, size: 16),
                          label: const Text('Exiger Selfie'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: _orange,
                            side: BorderSide(color: _orange.withValues(alpha: 0.4)),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                    ],
                  ]),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  IconData _roleIcon(String role) {
    if (role == 'Livreur') return Icons.delivery_dining_rounded;
    if (role == 'Vendeur') return Icons.storefront_rounded;
    if (role == 'Admin') return Icons.shield_rounded;
    return Icons.person_outline_rounded;
  }
}