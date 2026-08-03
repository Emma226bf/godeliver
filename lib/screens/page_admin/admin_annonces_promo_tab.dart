part of '../admin_dashboard_screen.dart';

extension _AdminAnnoncesPromoTab on _AdminDashboardScreenState {
  Widget _buildAnnoncesPromoView(bool isDesktop) {
    _annoncesFuture ??= SupabaseService.fetchAnnonces();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ─── Header ───
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [_bleu, _vert]),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.campaign_rounded,
                color: Colors.white,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Annonces & Promotions',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1A1A2E),
                  ),
                ),
                Text(
                  'Gestion des annonces promotionnelles',
                  style: TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
                ),
              ],
            ),
            const Spacer(),
            GestureDetector(
              onTap: () => _mutate(() {
                _annoncesFuture = SupabaseService.fetchAnnonces();
              }),
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFEDF6FB),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.refresh_rounded,
                  color: Color(0xFF2196F3),
                  size: 20,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),

        // ─── Contenu ───
        FutureBuilder<List<Map<String, dynamic>>>(
          future: _annoncesFuture,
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
              return Center(
                child: Text(
                  'Erreur: ${snapshot.error}',
                  style: const TextStyle(color: Colors.red),
                ),
              );
            }

            final annonces = snapshot.data ?? [];
            final total = annonces.length;
            final actives = annonces
                .where((a) => a['is_active'] == true)
                .length;
            final expirees = annonces.where((a) {
              final exp = a['expires_at'];
              if (exp == null) return false;
              return DateTime.tryParse(exp)?.isBefore(DateTime.now()) ?? false;
            }).length;
            final enAttente = total - actives - expirees;

            return Column(
              children: [
                // ─── Stat Cards ───
                GridView.count(
                  crossAxisCount: isDesktop ? 4 : 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  childAspectRatio: 1.6,
                  children: [
                    _buildAnnonceStatCard(
                      icon: Icons.campaign_rounded,
                      label: 'Total Annonces',
                      value: '$total',
                      gradient: const [Color(0xFF2196F3), Color(0xFF00BFA5)],
                    ),
                    _buildAnnonceStatCard(
                      icon: Icons.check_circle_rounded,
                      label: 'Actives',
                      value: '$actives',
                      gradient: const [Color(0xFFFF9800), Color(0xFFFFB74D)],
                    ),
                    _buildAnnonceStatCard(
                      icon: Icons.hourglass_top_rounded,
                      label: 'En attente',
                      value: '$enAttente',
                      gradient: const [Color(0xFF7C4DFF), Color(0xFFAB47BC)],
                    ),
                    _buildAnnonceStatCard(
                      icon: Icons.timer_off_rounded,
                      label: 'Expirées',
                      value: '$expirees',
                      gradient: const [Color(0xFF00BFA5), Color(0xFF26C6DA)],
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // ─── Liste ───
                if (annonces.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(60),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Column(
                      children: [
                        Icon(
                          Icons.campaign_outlined,
                          size: 60,
                          color: Colors.grey,
                        ),
                        SizedBox(height: 16),
                        Text(
                          'Aucune annonce trouvée',
                          style: TextStyle(color: Colors.grey, fontSize: 16),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Les annonces promotionnelles apparaîtront ici.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey, fontSize: 13),
                        ),
                      ],
                    ),
                  )
                else
                  Column(
                    children: annonces
                        .map((a) => _buildAnnonceCard(a))
                        .toList(),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildAnnonceStatCard({
    required IconData icon,
    required String label,
    required String value,
    required List<Color> gradient,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: gradient),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.25),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: Colors.white, size: 20),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.white.withValues(alpha: 0.9),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAnnonceCard(Map<String, dynamic> annonce) {
    final bool isActive = annonce['is_active'] == true;
    final String? expiresAt = annonce['expires_at'];
    final DateTime? expDate = expiresAt != null
        ? DateTime.tryParse(expiresAt)
        : null;
    final bool isExpired = expDate != null && expDate.isBefore(DateTime.now());

    String statutLabel = 'En attente';
    Color statutColor = const Color(0xFF7C4DFF);
    Color statutBg = const Color(0xFFF3E5F5);

    if (isExpired) {
      statutLabel = 'Expirée';
      statutColor = Colors.grey;
      statutBg = Colors.grey.shade100;
    } else if (isActive) {
      statutLabel = 'Active';
      statutColor = const Color(0xFF00897B);
      statutBg = const Color(0xFFE0F2F1);
    }

    final String titre = annonce['title'] ?? annonce['titre'] ?? 'Sans titre';
    final String description = annonce['description'] ?? '';
    final String? imageUrl = annonce['image_url'];
    final String dateStr = annonce['created_at'] != null
        ? _formatAnnonceDate(annonce['created_at'])
        : '--/--/----';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          leading: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: const Color(0xFFF3E8FF),
              borderRadius: BorderRadius.circular(10),
            ),
            child: imageUrl != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.network(
                      imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.campaign_outlined,
                        color: Color(0xFF7C4DFF),
                      ),
                    ),
                  )
                : const Icon(Icons.campaign_outlined, color: Color(0xFF7C4DFF)),
          ),
          title: Text(
            titre,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 15,
              color: Color(0xFF1A1A2E),
            ),
          ),
          subtitle: Text(
            dateStr,
            style: const TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: statutBg,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  statutLabel,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: statutColor,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.keyboard_arrow_down_rounded),
            ],
          ),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (description.isNotEmpty) ...[
                    const Divider(),
                    const SizedBox(height: 8),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.info_outline,
                          size: 16,
                          color: Color(0xFF6B7280),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            description,
                            style: const TextStyle(
                              fontSize: 13,
                              color: Color(0xFF374151),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (expDate != null) ...[
                    Row(
                      children: [
                        const Icon(
                          Icons.timer_outlined,
                          size: 16,
                          color: Color(0xFF6B7280),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Expire le : ${_formatAnnonceDate(expiresAt!)}',
                          style: TextStyle(
                            fontSize: 13,
                            color: isExpired
                                ? Colors.red
                                : const Color(0xFF374151),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                  ],
                  Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => _toggleAnnonceStatus(annonce),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF3F4F6),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  isActive
                                      ? Icons.pause_circle_outline
                                      : Icons.play_circle_outline,
                                  size: 18,
                                  color: const Color(0xFF374151),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  isActive ? 'Désactiver' : 'Activer',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF374151),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      if (annonce['is_approved'] != true)
                        Expanded(
                          child: ElevatedButton.icon(
                            icon: const Icon(Icons.check, color: Colors.white),
                            label: const Text('Approuver'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                            onPressed: () async {
                              try {
                                await SupabaseService.approveAnnonce(annonce['id']);
                                setState(() {
                                  _annoncesFuture = SupabaseService.fetchAnnonces();
                                });
                                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Annonce publiée ✅')));
                              } catch (e) {
                                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur : $e')));
                              }
                            },
                          ),
                        ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => _supprimerAnnonce(annonce),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEF2F2),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.delete_outline,
                                  size: 18,
                                  color: Color(0xFFEF4444),
                                ),
                                SizedBox(width: 6),
                                Text(
                                  'Supprimer',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFFEF4444),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatAnnonceDate(String raw) {
    final d = DateTime.tryParse(raw);
    if (d == null) return raw;
    return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year} '
        '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  }

  Future<void> _toggleAnnonceStatus(Map<String, dynamic> annonce) async {
    final bool current = annonce['is_active'] == true;
    try {
      await SupabaseService.client
          .from('annonces')
          .update({'is_active': !current})
          .eq('id', annonce['id']);
      _mutate(() {
        _annoncesFuture = SupabaseService.fetchAnnonces();
      });
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(current ? 'Annonce désactivée' : 'Annonce activée'),
            backgroundColor: current ? _orange : _vert,
          ),
        );
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: $e'), backgroundColor: _rouge),
        );
    }
  }

  Future<void> _supprimerAnnonce(Map<String, dynamic> annonce) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer annonce'),
        content: const Text('Voulez-vous vraiment supprimer cette annonce ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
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
          .from('annonces')
          .delete()
          .eq('id', annonce['id']);
      _mutate(() {
        _annoncesFuture = SupabaseService.fetchAnnonces();
      });
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Annonce supprimée'),
            backgroundColor: _vert,
          ),
        );
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: $e'), backgroundColor: _rouge),
        );
    }
  }
}
