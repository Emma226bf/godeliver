part of '../admin_dashboard_screen.dart';

extension _AdminPermisTab on _AdminDashboardScreenState {

  void _refreshPermis() {
    _mutate(() {
      _permisFuture = _fetchDemandesPermis();
    });
  }

  Future<List<Map<String, dynamic>>> _fetchDemandesPermis() async {
    try {
      // Récupérer tous les acteurs ayant coché "peut_conduire"
      final data = await SupabaseService.client
          .from('capacites_acteurs')
          .select('*, profiles:acteur_id(id, first_name, last_name, phone, email, avatar_url)')
          .eq('peut_conduire', true)
          .order('created_at', ascending: false);
      return List<Map<String, dynamic>>.from(data as List);
    } catch (e) {
      return [];
    }
  }

  Future<void> _validerPermis(String acteurId) async {
    try {
      // 1. Valider dans capacites_acteurs
      await SupabaseService.client
          .from('capacites_acteurs')
          .update({
            'permis_valide': true,
            'permis_valide_at': DateTime.now().toIso8601String(),
            'valide_par_admin_id': SupabaseService.client.auth.currentUser?.id,
          })
          .eq('acteur_id', acteurId);

      // 2. Mettre à jour is_chauffeur_valide dans profiles
      await SupabaseService.client
          .from('profiles')
          .update({'is_chauffeur_valide': true})
          .eq('id', acteurId);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Permis validé avec succès !'),
                backgroundColor: Color(0xFF16A34A)));
        _refreshPermis();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Erreur: $e'), backgroundColor: Colors.red));
      }
    }
  }

  Future<void> _rejeterPermis(String acteurId) async {
    final motif = await showDialog<String>(
      context: context,
      builder: (ctx) {
        final ctrl = TextEditingController();
        return AlertDialog(
          title: const Text('Motif de rejet'),
          content: TextField(controller: ctrl,
              decoration: const InputDecoration(hintText: 'Ex: Document illisible, permis expiré...'),
              maxLines: 3),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
            ElevatedButton(onPressed: () => Navigator.pop(ctx, ctrl.text),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                child: const Text('Rejeter', style: TextStyle(color: Colors.white))),
          ],
        );
      },
    );
    if (motif == null) return;
    try {
      await SupabaseService.client
          .from('capacites_acteurs')
          .update({'permis_valide': false, 'permis_url': null})
          .eq('acteur_id', acteurId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Permis rejeté.'), backgroundColor: Colors.orange));
        _refreshPermis();
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur: $e')));
    }
  }

  Widget buildPermisTab() {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _permisFuture ?? _fetchDemandesPermis(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final liste = snap.data ?? [];
        final enAttente = liste.where((e) => e['permis_valide'] == false).toList();
        final valides   = liste.where((e) => e['permis_valide'] == true).toList();

        return RefreshIndicator(
          onRefresh: () async => _refreshPermis(),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

              // ── Statistiques ──
              Row(children: [
                _statCartePermis('${enAttente.length}', 'En attente', const Color(0xFFF59E0B), Icons.hourglass_empty_rounded),
                const SizedBox(width: 12),
                _statCartePermis('${valides.length}', 'Validés', const Color(0xFF16A34A), Icons.verified_rounded),
                const SizedBox(width: 12),
                _statCartePermis('${liste.length}', 'Total', _bleu, Icons.drive_eta_rounded),
              ]),
              const SizedBox(height: 24),

              // ── En attente ──
              if (enAttente.isNotEmpty) ...[
                Row(children: [
                  Container(width: 4, height: 20, decoration: BoxDecoration(
                      color: const Color(0xFFF59E0B), borderRadius: BorderRadius.circular(2))),
                  const SizedBox(width: 8),
                  Text('En attente de validation (${enAttente.length})',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: _darkText)),
                ]),
                const SizedBox(height: 12),
                ...enAttente.map((e) => _cartePermis(e, valide: false)),
              ],

              if (enAttente.isEmpty)
                Container(padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(color: const Color(0xFF16A34A).withOpacity(0.06),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFF16A34A).withOpacity(0.2))),
                  child: Row(children: [
                    const Icon(Icons.check_circle_rounded, color: Color(0xFF16A34A), size: 24),
                    const SizedBox(width: 12),
                    const Text('Aucune demande en attente', style: TextStyle(color: Color(0xFF16A34A), fontWeight: FontWeight.w600)),
                  ])),

              const SizedBox(height: 24),

              // ── Validés ──
              if (valides.isNotEmpty) ...[
                Row(children: [
                  Container(width: 4, height: 20, decoration: BoxDecoration(
                      color: const Color(0xFF16A34A), borderRadius: BorderRadius.circular(2))),
                  const SizedBox(width: 8),
                  Text('Permis validés (${valides.length})',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: _darkText)),
                ]),
                const SizedBox(height: 12),
                ...valides.map((e) => _cartePermis(e, valide: true)),
              ],
            ]),
          ),
        );
      },
    );
  }

  Widget _statCartePermis(String valeur, String label, Color couleur, IconData icon) {
    return Expanded(child: Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: couleur.withOpacity(0.08), borderRadius: BorderRadius.circular(12),
          border: Border.all(color: couleur.withOpacity(0.2))),
      child: Column(children: [
        Icon(icon, color: couleur, size: 22),
        const SizedBox(height: 6),
        Text(valeur, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: couleur)),
        Text(label, style: const TextStyle(fontSize: 11, color: _greyText)),
      ])));
  }

  Widget _cartePermis(Map<String, dynamic> item, {required bool valide}) {
    final profile = item['profiles'] as Map<String, dynamic>?;
    final nom     = '${profile?['first_name'] ?? ''} ${profile?['last_name'] ?? ''}'.trim();
    final phone   = profile?['phone'] ?? '-';
    final email   = profile?['email'] ?? '-';
    final acteurId = item['acteur_id'] as String;
    final permisUrl = item['permis_url'] as String?;
    final valideAt  = item['permis_valide_at'] as String?;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: valide ? const Color(0xFF16A34A).withOpacity(0.3) : const Color(0xFFF59E0B).withOpacity(0.3)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8)]),
      child: Column(children: [
        // ── En-tête ──
        Padding(padding: const EdgeInsets.all(16),
          child: Row(children: [
            CircleAvatar(radius: 24, backgroundColor: _bleu.withOpacity(0.1),
                child: Text(nom.isNotEmpty ? nom[0].toUpperCase() : '?',
                    style: const TextStyle(fontWeight: FontWeight.bold, color: _bleu, fontSize: 18))),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(nom.isEmpty ? 'Inconnu' : nom,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: _darkText)),
              Text(phone, style: const TextStyle(fontSize: 12, color: _greyText)),
              Text(email, style: const TextStyle(fontSize: 11, color: _greyText)),
            ])),
            Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                  color: valide ? const Color(0xFF16A34A).withOpacity(0.1) : const Color(0xFFF59E0B).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(valide ? Icons.verified_rounded : Icons.hourglass_empty_rounded,
                    size: 14, color: valide ? const Color(0xFF16A34A) : const Color(0xFFF59E0B)),
                const SizedBox(width: 4),
                Text(valide ? 'Validé' : 'En attente',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold,
                        color: valide ? const Color(0xFF16A34A) : const Color(0xFFF59E0B))),
              ])),
          ])),

        // ── Infos capacités ──
        Padding(padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(children: [
            _badgeCap('Chauffeur', Icons.drive_eta_rounded, const Color(0xFF00897B)),
            if (item['peut_livrer_colis'] == true) ...[
              const SizedBox(width: 8),
              _badgeCap('Livreur colis', Icons.delivery_dining_rounded, _bleu),
            ],
            if (item['peut_coursier_pied'] == true) ...[
              const SizedBox(width: 8),
              _badgeCap('Expédition gare', Icons.directions_bus_rounded, const Color(0xFFF59E0B)),
            ],
          ])),
        const SizedBox(height: 12),

        // ── Photo permis ──
        if (permisUrl != null) ...[
          Padding(padding: const EdgeInsets.symmetric(horizontal: 16),
            child: GestureDetector(
              onTap: () => _voirPermis(permisUrl),
              child: Container(
                height: 120, width: double.infinity,
                decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.grey.shade300)),
                child: ClipRRect(borderRadius: BorderRadius.circular(10),
                  child: permisUrl.startsWith('http')
                      ? Image.network(permisUrl, fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const Icon(Icons.image_not_supported_rounded, color: Colors.grey, size: 48))
                      : const Center(child: Icon(Icons.picture_as_pdf_rounded, color: _bleu, size: 48)))),
            )),
          const SizedBox(height: 4),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text('Appuyez sur la photo pour l\'agrandir',
                style: const TextStyle(fontSize: 10, color: _greyText))),
          const SizedBox(height: 12),
        ] else
          Padding(padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: Colors.orange.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.orange.withOpacity(0.2))),
              child: Row(children: [
                const Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 16),
                const SizedBox(width: 8),
                const Text('Aucune photo de permis fournie', style: TextStyle(fontSize: 12, color: Colors.orange)),
              ]))),

        // ── Date validation ──
        if (valide && valideAt != null)
          Padding(padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            child: Row(children: [
              const Icon(Icons.schedule_rounded, size: 12, color: _greyText),
              const SizedBox(width: 4),
              Text('Validé le ${_formatDate(valideAt)}',
                  style: const TextStyle(fontSize: 11, color: _greyText)),
            ])),

        const SizedBox(height: 12),

        // ── Actions ──
        if (!valide)
          Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Row(children: [
              Expanded(child: OutlinedButton.icon(
                onPressed: () => _rejeterPermis(acteurId),
                icon: const Icon(Icons.close_rounded, color: Colors.red, size: 16),
                label: const Text('Rejeter', style: TextStyle(color: Colors.red, fontWeight: FontWeight.w600)),
                style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.red),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(vertical: 10)))),
              const SizedBox(width: 10),
              Expanded(child: ElevatedButton.icon(
                onPressed: () => _validerPermis(acteurId),
                icon: const Icon(Icons.check_rounded, color: Colors.white, size: 16),
                label: const Text('Valider', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF16A34A),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(vertical: 10)))),
            ])),
        if (valide)
          Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: SizedBox(width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => _rejeterPermis(acteurId),
                icon: const Icon(Icons.block_rounded, color: Colors.red, size: 16),
                label: const Text('Révoquer le permis', style: TextStyle(color: Colors.red)),
                style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.red),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)))))),
      ]),
    );
  }

  Widget _badgeCap(String label, IconData icon, Color couleur) {
    return Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: couleur.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 12, color: couleur),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(fontSize: 11, color: couleur, fontWeight: FontWeight.w600)),
      ]));
  }

  void _voirPermis(String url) {
    showDialog(context: context,
      builder: (_) => Dialog(child: ClipRRect(borderRadius: BorderRadius.circular(12),
        child: url.startsWith('http')
            ? Image.network(url, fit: BoxFit.contain)
            : const Padding(padding: EdgeInsets.all(40),
                child: Icon(Icons.picture_as_pdf_rounded, size: 80, color: _bleu)))));
  }

  String _formatDate(String iso) {
    try {
      final d = DateTime.parse(iso);
      return '${d.day.toString().padLeft(2,'0')}/${d.month.toString().padLeft(2,'0')}/${d.year}';
    } catch (_) { return iso; }
  }
}
