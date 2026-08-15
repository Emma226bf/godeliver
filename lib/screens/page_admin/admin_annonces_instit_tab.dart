part of '../admin_dashboard_screen.dart';

extension _AdminAnnoncesInstitTab on _AdminDashboardScreenState {
  Widget _buildAnnoncesInstitView(bool isDesktop) {
    _institutFuture ??= SupabaseService.fetchAnnoncesInstitutionnelles();

    final List<Map<String, String>> typeOptions = [
      {'value': 'ministere', 'label': 'Ministère'},
      {'value': 'banque', 'label': 'Banque'},
      {'value': 'ong', 'label': 'ONG'},
      {'value': 'institution_publique', 'label': 'Institution publique'},
      {'value': 'entreprise', 'label': 'Entreprise'},
      {'value': 'autre', 'label': 'Autre'},
    ];

    final List<Map<String, dynamic>> gradientPresets = [
      {'label': 'Bleu-Teal', 'debut': '#1A56DB', 'fin': '#00BFA5'},
      {'label': 'Orange-Rouge', 'debut': '#E65100', 'fin': '#EF5350'},
      {'label': 'Vert-Émeraude', 'debut': '#1B5E20', 'fin': '#00BFA5'},
      {'label': 'Violet-Rose', 'debut': '#4A148C', 'fin': '#E91E63'},
      {'label': 'Doré-Ambre', 'debut': '#F57F17', 'fin': '#FF8F00'},
      {'label': 'Ardoise-Gris', 'debut': '#263238', 'fin': '#546E7A'},
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Header ──
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                    colors: [Color(0xFF1A56DB), Color(0xFF00BFA5)]),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.account_balance,
                  color: Colors.white, size: 22),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Annonces Institutionnelles',
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1A1A2E)),
                  ),
                  Text(
                    'Grandes institutions du pays — Annonces payantes',
                    style: TextStyle(fontSize: 11, color: Color(0xFF6B7280)),
                  ),
                ],
              ),
            ),
            GestureDetector(
              onTap: () => _mutate(() {
                _institutFuture =
                    SupabaseService.fetchAnnoncesInstitutionnelles();
              }),
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                    color: const Color(0xFFEDF6FB),
                    borderRadius: BorderRadius.circular(10)),
                child: const Icon(Icons.refresh_rounded,
                    color: Color(0xFF2196F3), size: 20),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),

        // ── Statistiques & Contenu ──
        FutureBuilder<List<Map<String, dynamic>>>(
          future: _institutFuture,
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const Center(
                  child: Padding(
                      padding: EdgeInsets.all(30),
                      child: CircularProgressIndicator()));
            }
            if (snap.hasError) {
              return Center(
                  child: Text('Erreur: ${snap.error}',
                      style: const TextStyle(color: Colors.red)));
            }

            final list = snap.data ?? [];
            final actives = list.where((a) => a['is_active'] == true).length;
            final enAttente =
                list.where((a) => a['is_approved'] != true).length;
            final revenus = list.fold<double>(0, (sum, a) {
              final m = a['montant_paye'];
              if (m == null) return sum;
              return sum + (m as num).toDouble();
            });

            return Column(
              children: [
                // Stat cards
                GridView.count(
                  crossAxisCount: isDesktop ? 4 : 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  childAspectRatio: 1.6,
                  children: [
                    _institutStatCard('Total', '${list.length}',
                        Icons.account_balance,
                        const [Color(0xFF1A56DB), Color(0xFF00BFA5)]),
                    _institutStatCard(
                        'Actives',
                        '$actives',
                        Icons.check_circle_rounded,
                        const [Color(0xFF1B5E20), Color(0xFF43A047)]),
                    _institutStatCard(
                        'En attente',
                        '$enAttente',
                        Icons.hourglass_top_rounded,
                        const [Color(0xFF7C4DFF), Color(0xFFAB47BC)]),
                    _institutStatCard(
                        'Revenus',
                        '${revenus.toStringAsFixed(0)} F',
                        Icons.attach_money_rounded,
                        const [Color(0xFFE65100), Color(0xFFFF8A65)]),
                  ],
                ),
                const SizedBox(height: 24),

                // ── Formulaire création ──
                _buildFormulaireInstitut(typeOptions, gradientPresets),
                const SizedBox(height: 20),

                // ── Barre de recherche ──
                TextField(
                  onChanged: (v) => _mutate(() => _institutSearch = v),
                  decoration: InputDecoration(
                    hintText: 'Rechercher une annonce institutionnelle...',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                ),
                const SizedBox(height: 16),

                // ── Liste des annonces ──
                if (list.isEmpty)
                  _buildEmptyInstitut()
                else
                  _buildListeInstitut(list),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _institutStatCard(
      String label, String value, IconData icon, List<Color> gradient) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: gradient),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: gradient.first.withValues(alpha: 0.3),
              blurRadius: 10,
              offset: const Offset(0, 4))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.25),
                borderRadius: BorderRadius.circular(8)),
            child: Icon(icon, color: Colors.white, size: 18),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold)),
              Text(label,
                  style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.85), fontSize: 11)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFormulaireInstitut(
      List<Map<String, String>> typeOptions,
      List<Map<String, dynamic>> gradientPresets) {
    Color _parsePreview(String hex, Color fallback) {
      try {
        return Color(int.parse('FF${hex.replaceAll('#', '')}', radix: 16));
      } catch (_) {
        return fallback;
      }
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFEDF6FB),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF1A56DB).withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                      colors: [Color(0xFF1A56DB), Color(0xFF00BFA5)]),
                  borderRadius: BorderRadius.circular(10),
                ),
                child:
                    const Icon(Icons.add_business, color: Colors.white, size: 18),
              ),
              const SizedBox(width: 10),
              const Text(
                'Nouvelle annonce institutionnelle',
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: Color(0xFF1A1A2E)),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Ligne 1 : Titre + Nom institution
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _institutTitreCtrl,
                  decoration: InputDecoration(
                    labelText: 'Titre de l\'annonce *',
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10)),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _institutNomCtrl,
                  decoration: InputDecoration(
                    labelText: 'Nom de l\'institution *',
                    prefixIcon:
                        const Icon(Icons.account_balance, size: 18),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10)),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Ligne 2 : Type + Montant payé
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _institutType,
                  decoration: InputDecoration(
                    labelText: 'Type d\'institution',
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10)),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  items: typeOptions
                      .map((t) => DropdownMenuItem<String>(
                            value: t['value'],
                            child: Text(t['label']!,
                                style: const TextStyle(fontSize: 13)),
                          ))
                      .toList(),
                  onChanged: (v) => _mutate(() => _institutType = v ?? 'autre'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _institutMontantCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Montant payé (FCFA)',
                    prefixIcon: const Icon(Icons.attach_money, size: 18),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10)),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Description
          TextField(
            controller: _institutDescCtrl,
            maxLines: 2,
            decoration: InputDecoration(
              labelText: 'Description / message de l\'annonce',
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              filled: true,
              fillColor: Colors.white,
            ),
          ),
          const SizedBox(height: 12),

          // Ligne 3 : Image URL + Lien URL
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _institutImageCtrl,
                  decoration: InputDecoration(
                    labelText: 'URL du logo/image',
                    prefixIcon:
                        const Icon(Icons.image_outlined, size: 18),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10)),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _institutLienCtrl,
                  decoration: InputDecoration(
                    labelText: 'Lien (URL optionnel)',
                    prefixIcon: const Icon(Icons.link, size: 18),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10)),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Ligne 4 : Dates
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () async {
                    final d = await showDatePicker(
                      context: context,
                      initialDate: DateTime.now(),
                      firstDate: DateTime.now().subtract(const Duration(days: 30)),
                      lastDate: DateTime.now().add(const Duration(days: 365 * 2)),
                    );
                    if (d != null) _mutate(() => _institutDateDebut = d);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: Colors.grey.shade400),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.calendar_today,
                            size: 16, color: Color(0xFF6B7280)),
                        const SizedBox(width: 8),
                        Text(
                          _institutDateDebut != null
                              ? 'Début: ${_institutDateDebut!.day}/${_institutDateDebut!.month}/${_institutDateDebut!.year}'
                              : 'Date de début *',
                          style: TextStyle(
                              fontSize: 13,
                              color: _institutDateDebut != null
                                  ? const Color(0xFF1A1A2E)
                                  : Colors.grey),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GestureDetector(
                  onTap: () async {
                    final d = await showDatePicker(
                      context: context,
                      initialDate:
                          _institutDateDebut ?? DateTime.now(),
                      firstDate:
                          _institutDateDebut ?? DateTime.now().subtract(const Duration(days: 30)),
                      lastDate: DateTime.now().add(const Duration(days: 365 * 2)),
                    );
                    if (d != null) _mutate(() => _institutDateFin = d);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: Colors.grey.shade400),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.event,
                            size: 16, color: Color(0xFF6B7280)),
                        const SizedBox(width: 8),
                        Text(
                          _institutDateFin != null
                              ? 'Fin: ${_institutDateFin!.day}/${_institutDateFin!.month}/${_institutDateFin!.year}'
                              : 'Date de fin *',
                          style: TextStyle(
                              fontSize: 13,
                              color: _institutDateFin != null
                                  ? const Color(0xFF1A1A2E)
                                  : Colors.grey),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Gradient presets
          const Text('Couleurs du bandeau :',
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF374151))),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: gradientPresets.map((preset) {
                final debut = preset['debut'] as String;
                final fin = preset['fin'] as String;
                final isSelected = _institutCouleurDebut == debut &&
                    _institutCouleurFin == fin;
                return GestureDetector(
                  onTap: () => _mutate(() {
                    _institutCouleurDebut = debut;
                    _institutCouleurFin = fin;
                  }),
                  child: Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [
                        _parsePreview(debut, const Color(0xFF1A56DB)),
                        _parsePreview(fin, const Color(0xFF00BFA5)),
                      ]),
                      borderRadius: BorderRadius.circular(20),
                      border: isSelected
                          ? Border.all(
                              color: Colors.white, width: 2.5)
                          : null,
                      boxShadow: isSelected
                          ? [
                              BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.2),
                                  blurRadius: 6)
                            ]
                          : null,
                    ),
                    child: Text(
                      preset['label'] as String,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 16),

          // Bouton publier
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _isSendingInstit ? null : _publierAnnonceInstitut,
              icon: _isSendingInstit
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.account_balance),
              label: Text(_isSendingInstit
                  ? 'Publication en cours...'
                  : 'Publier l\'annonce institutionnelle'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1A56DB),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _publierAnnonceInstitut() async {
    if (_institutTitreCtrl.text.trim().isEmpty ||
        _institutNomCtrl.text.trim().isEmpty ||
        _institutDateDebut == null ||
        _institutDateFin == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Veuillez remplir les champs obligatoires (*)'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    _mutate(() => _isSendingInstit = true);
    try {
      await SupabaseService.createAnnonceInstitutionnelle({
        'titre': _institutTitreCtrl.text.trim(),
        'institution_nom': _institutNomCtrl.text.trim(),
        'institution_type': _institutType,
        'description': _institutDescCtrl.text.trim(),
        'image_url': _institutImageCtrl.text.trim().isEmpty
            ? null
            : _institutImageCtrl.text.trim(),
        'lien_url': _institutLienCtrl.text.trim().isEmpty
            ? null
            : _institutLienCtrl.text.trim(),
        'montant_paye': _institutMontantCtrl.text.trim().isEmpty
            ? null
            : double.tryParse(_institutMontantCtrl.text.trim()),
        'couleur_debut': _institutCouleurDebut,
        'couleur_fin': _institutCouleurFin,
        'date_debut': DateTime(_institutDateDebut!.year, _institutDateDebut!.month, _institutDateDebut!.day, 0, 0, 0).toUtc().toIso8601String(),
        'date_fin': DateTime(_institutDateFin!.year, _institutDateFin!.month, _institutDateFin!.day, 23, 59, 59).toUtc().toIso8601String(),
      });

      // Reset formulaire
      _institutTitreCtrl.clear();
      _institutNomCtrl.clear();
      _institutDescCtrl.clear();
      _institutImageCtrl.clear();
      _institutLienCtrl.clear();
      _institutMontantCtrl.clear();
      _mutate(() {
        _institutDateDebut = null;
        _institutDateFin = null;
        _institutType = 'autre';
        _institutCouleurDebut = '#1A56DB';
        _institutCouleurFin = '#00BFA5';
        _institutFuture =
            SupabaseService.fetchAnnoncesInstitutionnelles();
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Annonce institutionnelle créée ! En attente d\'activation.'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur : $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      _mutate(() => _isSendingInstit = false);
    }
  }

  Widget _buildEmptyInstitut() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(50),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: const Column(
        children: [
          Icon(Icons.account_balance_outlined, size: 56, color: Colors.grey),
          SizedBox(height: 14),
          Text('Aucune annonce institutionnelle',
              style: TextStyle(
                  color: Colors.grey,
                  fontSize: 16,
                  fontWeight: FontWeight.w600)),
          SizedBox(height: 8),
          Text(
              'Les annonces payantes des grandes institutions du pays apparaîtront ici.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey, fontSize: 13)),
        ],
      ),
    );
  }

  Widget _buildListeInstitut(List<Map<String, dynamic>> list) {
    var filtered = list;
    if (_institutSearch.isNotEmpty) {
      filtered = list
          .where((a) =>
              (a['titre'] ?? '')
                  .toString()
                  .toLowerCase()
                  .contains(_institutSearch.toLowerCase()) ||
              (a['institution_nom'] ?? '')
                  .toString()
                  .toLowerCase()
                  .contains(_institutSearch.toLowerCase()))
          .toList();
    }

    if (filtered.isEmpty) {
      return const Center(
          child: Padding(
              padding: EdgeInsets.all(30),
              child: Text('Aucun résultat',
                  style: TextStyle(color: Colors.grey))));
    }

    return Column(
      children: filtered.map((a) => _buildCarteInstit(a)).toList(),
    );
  }

  Widget _buildCarteInstit(Map<String, dynamic> a) {
    final isActive = a['is_active'] == true;
    final isApproved = a['is_approved'] == true;
    final titre = (a['titre'] ?? 'Sans titre').toString();
    final institution = (a['institution_nom'] ?? '').toString();
    final type = (a['institution_type'] ?? 'autre').toString();
    final imageUrl = a['image_url'] as String?;
    final montant = a['montant_paye'];
    final dateDebut = a['date_debut'] != null
        ? DateTime.tryParse(a['date_debut'])
        : null;
    final dateFin =
        a['date_fin'] != null ? DateTime.tryParse(a['date_fin']) : null;
    final bool isExpired =
        dateFin != null && dateFin.isBefore(DateTime.now());

    String statutLabel = 'En attente';
    Color statutColor = const Color(0xFF7C4DFF);
    Color statutBg = const Color(0xFFF3E5F5);

    if (isExpired) {
      statutLabel = 'Expirée';
      statutColor = Colors.grey;
      statutBg = Colors.grey.shade100;
    } else if (isActive && isApproved) {
      statutLabel = 'Active';
      statutColor = const Color(0xFF1B5E20);
      statutBg = const Color(0xFFE8F5E9);
    } else if (isApproved) {
      statutLabel = 'Approuvée';
      statutColor = const Color(0xFF1A56DB);
      statutBg = const Color(0xFFEDF6FB);
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2)),
        ],
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          leading: Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [Color(0xFF1A56DB), Color(0xFF00BFA5)]),
              borderRadius: BorderRadius.circular(10),
            ),
            child: imageUrl != null && imageUrl.isNotEmpty
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.network(imageUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const Icon(
                            Icons.account_balance,
                            color: Colors.white,
                            size: 22)),
                  )
                : const Icon(Icons.account_balance,
                    color: Colors.white, size: 22),
          ),
          title: Text(titre,
              style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: Color(0xFF1A1A2E))),
          subtitle: Row(
            children: [
              Expanded(
                child: Text(
                  institution.isNotEmpty ? '$institution • $type' : type,
                  style: const TextStyle(
                      fontSize: 11, color: Color(0xFF6B7280)),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (montant != null)
                Container(
                  margin: const EdgeInsets.only(left: 6),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                      color: const Color(0xFFFFF8E1),
                      borderRadius: BorderRadius.circular(10)),
                  child: Text(
                    '${(montant as num).toStringAsFixed(0)} FCFA',
                    style: const TextStyle(
                        fontSize: 10,
                        color: Color(0xFFE65100),
                        fontWeight: FontWeight.bold),
                  ),
                ),
            ],
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                    color: statutBg,
                    borderRadius: BorderRadius.circular(20)),
                child: Text(statutLabel,
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: statutColor)),
              ),
              const SizedBox(width: 6),
              const Icon(Icons.keyboard_arrow_down_rounded),
            ],
          ),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Divider(),
                  const SizedBox(height: 8),

                  // Infos dates
                  if (dateDebut != null || dateFin != null)
                    Wrap(
                      spacing: 16,
                      children: [
                        if (dateDebut != null)
                          Row(mainAxisSize: MainAxisSize.min, children: [
                            const Icon(Icons.play_circle_outline,
                                size: 14, color: Color(0xFF6B7280)),
                            const SizedBox(width: 4),
                            Text(
                                'Début : ${dateDebut.day}/${dateDebut.month}/${dateDebut.year}',
                                style: const TextStyle(
                                    fontSize: 12, color: Color(0xFF374151))),
                          ]),
                        if (dateFin != null)
                          Row(mainAxisSize: MainAxisSize.min, children: [
                            Icon(Icons.stop_circle_outlined,
                                size: 14,
                                color: isExpired
                                    ? Colors.red
                                    : const Color(0xFF6B7280)),
                            const SizedBox(width: 4),
                            Text(
                                'Fin : ${dateFin.day}/${dateFin.month}/${dateFin.year}',
                                style: TextStyle(
                                    fontSize: 12,
                                    color: isExpired
                                        ? Colors.red
                                        : const Color(0xFF374151))),
                          ]),
                      ],
                    ),
                  const SizedBox(height: 14),

                  // Actions
                  Row(
                    children: [
                      // Activer/Désactiver
                      Expanded(
                        child: GestureDetector(
                          onTap: () async {
                            try {
                              await SupabaseService
                                  .toggleAnnonceInstitutionnelle(
                                      a['id'].toString(), !isActive);
                              _mutate(() {
                                _institutFuture = SupabaseService
                                    .fetchAnnoncesInstitutionnelles();
                              });
                              if (mounted) {
                                ScaffoldMessenger.of(context)
                                    .showSnackBar(SnackBar(
                                  content: Text(isActive
                                      ? 'Annonce désactivée'
                                      : 'Annonce activée'),
                                  backgroundColor:
                                      isActive ? Colors.orange : Colors.green,
                                ));
                              }
                            } catch (e) {
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                        content: Text('Erreur : $e'),
                                        backgroundColor: Colors.red));
                              }
                            }
                          },
                          child: Container(
                            padding:
                                const EdgeInsets.symmetric(vertical: 11),
                            decoration: BoxDecoration(
                                color: const Color(0xFFF3F4F6),
                                borderRadius: BorderRadius.circular(10)),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                    isActive
                                        ? Icons.pause_circle_outline
                                        : Icons.play_circle_outline,
                                    size: 16,
                                    color: const Color(0xFF374151)),
                                const SizedBox(width: 6),
                                Text(isActive ? 'Désactiver' : 'Activer',
                                    style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF374151))),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),

                      // Approuver
                      if (!isApproved)
                        Expanded(
                          child: ElevatedButton.icon(
                            icon: const Icon(Icons.check, size: 16),
                            label: const Text('Approuver',
                                style: TextStyle(fontSize: 12)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green,
                              foregroundColor: Colors.white,
                              padding:
                                  const EdgeInsets.symmetric(vertical: 11),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10)),
                            ),
                            onPressed: () async {
                              try {
                                await SupabaseService
                                    .approveAnnonceInstitutionnelle(
                                        a['id'].toString());
                                _mutate(() {
                                  _institutFuture = SupabaseService
                                      .fetchAnnoncesInstitutionnelles();
                                });
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                          content: Text(
                                              'Annonce approuvée et activée ✅'),
                                          backgroundColor: Colors.green));
                                }
                              } catch (e) {
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                          content: Text('Erreur : $e'),
                                          backgroundColor: Colors.red));
                                }
                              }
                            },
                          ),
                        ),
                      const SizedBox(width: 10),

                      // Supprimer
                      Expanded(
                        child: GestureDetector(
                          onTap: () => _supprimerInstit(a),
                          child: Container(
                            padding:
                                const EdgeInsets.symmetric(vertical: 11),
                            decoration: BoxDecoration(
                                color: const Color(0xFFFEF2F2),
                                borderRadius: BorderRadius.circular(10)),
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.delete_outline,
                                    size: 16,
                                    color: Color(0xFFEF4444)),
                                SizedBox(width: 6),
                                Text('Supprimer',
                                    style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFFEF4444))),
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

  Future<void> _supprimerInstit(Map<String, dynamic> a) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer cette annonce ?'),
        content:
            const Text('Cette action est irréversible.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Annuler')),
          ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red),
              child: const Text('Supprimer',
                  style: TextStyle(color: Colors.white))),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      await SupabaseService.deleteAnnonceInstitutionnelle(
          a['id'].toString());
      _mutate(() {
        _institutFuture =
            SupabaseService.fetchAnnoncesInstitutionnelles();
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Annonce supprimée'),
            backgroundColor: Colors.green));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content: Text('Erreur : $e'),
                backgroundColor: Colors.red));
      }
    }
  }
}
