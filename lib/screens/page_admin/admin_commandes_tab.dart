part of '../admin_dashboard_screen.dart';

extension _AdminCommandesTab on _AdminDashboardScreenState {
  // ── Couleur du statut ──
  Color _statutCouleur(String statut) {
    switch (statut) {
      case 'En cours':   return _bleu;
      case 'En attente': return _orange;
      case 'Livré':      return _vert;
      case 'Annulé':     return _rouge;
      default:           return _greyText;
    }
  }

  // ── Gradient du statut (pour les cartes) ──
  LinearGradient _statutGradient(String statut) {
    switch (statut) {
      case 'En cours':
        return const LinearGradient(colors: [Color(0xFF7C4DFF), Color(0xFFAB74FF)]);
      case 'En attente':
        return const LinearGradient(colors: [Color(0xFFFF9800), Color(0xFFFFB74D)]);
      case 'Livré':
        return const LinearGradient(colors: [Color(0xFF00BFA5), Color(0xFF4DB6AC)]);
      case 'Annulé':
        return const LinearGradient(colors: [Color(0xFFEF4444), Color(0xFFF87171)]);
      default:
        return const LinearGradient(colors: [_bleu, _vert]);
    }
  }

  Widget _buildCommandesView() {
    _commandesFuture ??= _fetchOrdersSafely();
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _commandesFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator()),
          );
        }

        final commandes = snapshot.data ?? [];

        String getStatut(Map<String, dynamic> c) {
          final s = c['statut'] as String? ?? c['status'] as String? ?? 'enAttente';
          if (s == 'enAttente' || s == 'pending') return 'En attente';
          if (s == 'en_cours' || s == 'in_progress') return 'En cours';
          if (s == 'livre' || s == 'delivered') return 'Livré';
          if (s == 'annule' || s == 'cancelled') return 'Annulé';
          return s;
        }

        final filtrees = _commandesFiltreIndex == 0
            ? commandes
            : commandes.where((c) => getStatut(c) == _commandesFiltres[_commandesFiltreIndex]).toList();

        final total     = commandes.length;
        final enAttente = commandes.where((c) => getStatut(c) == 'En attente').length;
        final enCours   = commandes.where((c) => getStatut(c) == 'En cours').length;
        final livrees   = commandes.where((c) => getStatut(c) == 'Livré').length;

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
                  child: const Icon(Icons.layers_rounded, color: Colors.white, size: 22),
                ),
                const SizedBox(width: 12),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Commandes',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: _darkText)),
                    Text('Gestion des commandes en cours',
                        style: TextStyle(fontSize: 12, color: _greyText)),
                  ],
                ),
                const Spacer(),
                GestureDetector(
                  onTap: () => _mutate(() {
                    _commandesFuture = _fetchOrdersSafely();
                  }),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: const Color(0xFFEDF6FB), borderRadius: BorderRadius.circular(10)),
                    child: const Icon(Icons.refresh_rounded, color: _bleu, size: 20),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),

            // ── 4 cartes colorées (exactement comme la capture) ──
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _cmdCard('Total Commandes', '$total',    Icons.layers_rounded,        const LinearGradient(colors: [_bleu, _vert])),
                  const SizedBox(width: 14),
                  _cmdCard('En attente',      '$enAttente', Icons.hourglass_top_rounded, const LinearGradient(colors: [Color(0xFFFF9800), Color(0xFFFFB74D)])),
                  const SizedBox(width: 14),
                  _cmdCard('En cours',        '$enCours',  Icons.delivery_dining_rounded,const LinearGradient(colors: [Color(0xFF7C4DFF), Color(0xFFAB74FF)])),
                  const SizedBox(width: 14),
                  _cmdCard('Livrées',         '$livrees',  Icons.check_circle_rounded,   const LinearGradient(colors: [Color(0xFF00BFA5), Color(0xFF26D0B5)])),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // ── Filtres ──
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: List.generate(_commandesFiltres.length, (i) {
                  final actif = _commandesFiltreIndex == i;
                  return GestureDetector(
                    onTap: () => _mutate(() => _commandesFiltreIndex = i),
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
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Text(
                        _commandesFiltres[i],
                        style: TextStyle(
                          color: actif ? Colors.white : _greyText,
                          fontWeight: actif ? FontWeight.bold : FontWeight.normal,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),

            const SizedBox(height: 16),

            // ── Liste des commandes ──
            if (filtrees.isEmpty)
              _emptyState(Icons.inbox_rounded, 'Aucune commande')
            else
              Column(
                children: filtrees.map((cmd) {
                  final statutNom = getStatut(cmd);
                  final montant   = cmd['montant_total'] ?? cmd['montant'] ?? 0;
                  final adresse   = cmd['adresse_arrivee'] ?? cmd['adresse_livraison'] ?? cmd['adresse'] ?? 'Non renseignée';
                  final shortId   = cmd['id'].toString().length > 12
                      ? '#${cmd['id'].toString().substring(0, 12)}...'
                      : '#${cmd['id']}';
                  final createdAt = cmd['created_at'] != null
                      ? DateTime.tryParse(cmd['created_at'].toString())
                      : null;
                  final dateStr = createdAt != null
                      ? '${createdAt.day.toString().padLeft(2,'0')}/${createdAt.month.toString().padLeft(2,'0')}/${createdAt.year} ${createdAt.hour.toString().padLeft(2,'0')}:${createdAt.minute.toString().padLeft(2,'0')}'
                      : '--/--/----';

                  return _CommandeCard(
                    shortId: shortId,
                    dateStr: dateStr,
                    montant: '$montant FCFA',
                    statutNom: statutNom,
                    statutColor: _statutCouleur(statutNom),
                    adresse: adresse,
                    onVoirDetails: () => _showCommandeDetails(cmd),
                    onChangerStatut: () => _showChangerStatutDialog(cmd, getStatut),
                  );
                }).toList(),
              ),
          ],
        );
      },
    );
  }

  // ── Carte stat colorée ──
  Widget _cmdCard(String label, String valeur, IconData icon, LinearGradient gradient) {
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

  // ── Dialog changer statut ──
  void _showChangerStatutDialog(Map<String, dynamic> cmd, String Function(Map<String, dynamic>) getStatut) {
    showDialog(
      context: context,
      builder: (context) {
        String current = getStatut(cmd);
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Changer le statut', style: TextStyle(fontWeight: FontWeight.bold)),
          content: StatefulBuilder(
            builder: (context, setStateDialog) => Column(
              mainAxisSize: MainAxisSize.min,
              children: ['En attente', 'En cours', 'Livré', 'Annulé'].map((s) {
                return RadioListTile<String>(
                  value: s,
                  groupValue: current,
                  title: Text(s, style: TextStyle(color: _statutCouleur(s), fontWeight: FontWeight.w600)),
                  activeColor: _statutCouleur(s),
                  onChanged: (v) => setStateDialog(() => current = v!),
                );
              }).toList(),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                _updateOrderStatus(cmd['id'].toString(), current);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: _vert,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: const Text('Confirmer'),
            ),
          ],
        );
      },
    );
  }

  // ── Dialog détails ──
  void _showCommandeDetails(Map<String, dynamic> cmd) {
    final rawAcheteur = cmd['acheteur_nom']?.toString();
    final acheteurId  = cmd['acheteur_id']?.toString();
    final rawLivreur  = cmd['livreur_nom']?.toString();
    final livreurId   = cmd['livreur_id']?.toString();

    Future<Map<String, String>> loadNames() async {
      String acheteurNom = rawAcheteur ?? 'Inconnu';
      if ((rawAcheteur == null || rawAcheteur == acheteurId) && acheteurId != null) {
        try {
          final res = await SupabaseService.client
              .from('profiles')
              .select('first_name, last_name')
              .eq('id', acheteurId)
              .maybeSingle();
          if (res != null) {
            acheteurNom = '${res['first_name'] ?? ''} ${res['last_name'] ?? ''}'.trim();
            if (acheteurNom.isEmpty) acheteurNom = acheteurId;
          }
        } catch (_) {}
      }

      String livreurNom = rawLivreur ?? 'Aucun livreur assigné';
      if ((rawLivreur == null || rawLivreur == livreurId) && livreurId != null) {
        try {
          final res = await SupabaseService.client
              .from('profiles')
              .select('first_name, last_name')
              .eq('id', livreurId)
              .maybeSingle();
          if (res != null) {
            livreurNom = '${res['first_name'] ?? ''} ${res['last_name'] ?? ''}'.trim();
            if (livreurNom.isEmpty) livreurNom = livreurId;
          }
        } catch (_) {}
      }

      return {'acheteur': acheteurNom, 'livreur': livreurNom};
    }

    showDialog(
      context: context,
      builder: (context) {
        final articlesRaw = cmd['articles'];
        List<dynamic> articlesList = articlesRaw is List ? articlesRaw : [];
        final natureColis = cmd['nature_colis'] as String?;
        final montant  = cmd['montant_total'] ?? cmd['montant'] ?? 0;
        final frais    = cmd['frais_livraison'] ?? cmd['frais'] ?? 0;
        final adresse  = cmd['adresse_arrivee'] ?? cmd['adresse_livraison'] ?? cmd['adresse'] ?? 'Non spécifiée';

        return FutureBuilder<Map<String, String>>(
          future: loadNames(),
          builder: (context, snapshot) {
            final names = snapshot.data ?? {
              'acheteur': rawAcheteur ?? acheteurId ?? 'Inconnu',
              'livreur': rawLivreur ?? livreurId ?? 'Aucun livreur assigné',
            };

            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: Text('Commande #${cmd['id'].toString().substring(0, 8)}...',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              content: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _detailRow2('Acheteur', names['acheteur']!),
                    _detailRow2('Adresse', adresse),
                    _detailRow2('Livreur', names['livreur']!),
                const Divider(height: 24),
                const Text('Articles :', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                const SizedBox(height: 8),
                if (articlesList.isNotEmpty)
                  ...articlesList.map((a) {
                    if (a is Map) {
                      final nom  = a['name'] ?? a['nom'] ?? 'Article';
                      final qty  = a['quantity'] ?? a['quantite'] ?? 1;
                      final prix = a['price'] ?? a['prix'] ?? 0;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: _bleu.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                '${qty}x',
                                style: const TextStyle(
                                  color: _bleu,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                '$nom',
                                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: _darkText),
                              ),
                            ),
                            if (prix > 0)
                              Text('${(prix * qty)} FCFA', style: const TextStyle(color: _greyText, fontSize: 12)),
                          ],
                        ),
                      );
                    }
                    return Text(a.toString());
                  })
                else if (natureColis != null && natureColis.isNotEmpty)
                  ...natureColis.split(',').map((item) {
                    final cleanItem = item.trim();
                    final match = RegExp(r'^(\d+x)\s*(.*)$').firstMatch(cleanItem);
                    final qtyStr = match != null ? match.group(1)! : '1x';
                    final nameStr = match != null ? match.group(2)! : cleanItem;

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: _bleu.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              qtyStr,
                              style: const TextStyle(
                                color: _bleu,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              nameStr.isNotEmpty ? nameStr : cleanItem,
                              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: _darkText),
                            ),
                          ),
                        ],
                      ),
                    );
                  })
                else
                  const Text('Aucun article', style: TextStyle(color: _greyText)),
                const Divider(height: 24),
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  const Text('Frais livraison :'),
                  Text('$frais FCFA'),
                ]),
                const SizedBox(height: 8),
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  const Text('Total :', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  Text('$montant FCFA', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: _bleu)),
                ]),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Fermer')),
          ],
        );
          },
        );
      },
    );
  }

  Widget _detailRow2(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('$label : ', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
      Expanded(child: Text(value, style: const TextStyle(fontSize: 13))),
    ]),
  );

  Future<void> _updateOrderStatus(String orderId, String newStatus) async {
    try {
      await SupabaseService.client.from('orders').update({'status': newStatus}).eq('id', orderId);
      _mutate(() {
        _commandesFuture = _fetchOrdersSafely();
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Statut mis à jour'), backgroundColor: _vert),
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

// ═══════════════════════════════════════════════════════════
// Widget carte commande (expand/collapse — même design capture)
// ═══════════════════════════════════════════════════════════
class _CommandeCard extends StatefulWidget {
  final String shortId;
  final String dateStr;
  final String montant;
  final String statutNom;
  final Color statutColor;
  final String adresse;
  final VoidCallback onVoirDetails;
  final VoidCallback onChangerStatut;

  const _CommandeCard({
    required this.shortId,
    required this.dateStr,
    required this.montant,
    required this.statutNom,
    required this.statutColor,
    required this.adresse,
    required this.onVoirDetails,
    required this.onChangerStatut,
  });

  @override
  State<_CommandeCard> createState() => _CommandeCardState();
}

class _CommandeCardState extends State<_CommandeCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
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
                // Icône commande
                Container(
                  width: 44, height: 44,
                  decoration: BoxDecoration(
                    color: widget.statutColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.receipt_long_rounded, color: widget.statutColor, size: 22),
                ),
                const SizedBox(width: 12),
                // ID + date
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.shortId,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: _darkText)),
                      const SizedBox(height: 3),
                      Text(widget.dateStr, style: const TextStyle(fontSize: 12, color: _greyText)),
                    ],
                  ),
                ),
                // Montant + statut
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(widget.montant,
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: widget.statutColor)),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: widget.statutColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(widget.statutNom,
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: widget.statutColor)),
                    ),
                  ],
                ),
                const SizedBox(width: 8),
                // Toggle expand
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
                    Expanded(
                      child: Text('Livraison : ${widget.adresse}',
                          style: const TextStyle(fontSize: 13, color: _greyText)),
                    ),
                  ]),
                  const SizedBox(height: 14),
                  Row(children: [
                    // Voir Détails
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: widget.onVoirDetails,
                        icon: const Icon(Icons.visibility_outlined, size: 16),
                        label: const Text('Voir Détails'),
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
                    // Changer Statut
                    Expanded(
                      flex: 2,
                      child: ElevatedButton.icon(
                        onPressed: widget.onChangerStatut,
                        icon: const Icon(Icons.edit_outlined, size: 16),
                        label: const Text('Changer Statut'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF00BFA5),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ]),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// Helper partagé empty state
Widget _emptyState(IconData icon, String msg) {
  return Container(
    width: double.infinity,
    padding: const EdgeInsets.all(48),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
    child: Column(children: [
      Icon(icon, size: 48, color: _greyText),
      const SizedBox(height: 12),
      Text(msg, style: const TextStyle(color: _greyText, fontSize: 14)),
    ]),
  );
}