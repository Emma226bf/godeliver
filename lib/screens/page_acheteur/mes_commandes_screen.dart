import 'dart:convert';
import 'package:flutter/material.dart';
import '../../services/supabase_service.dart';
import '../page_livreur/detail_suivi_livraison_screen.dart';
import 'suivi_commande_screen.dart';

// ─── Modèle Commande ────────────────────────────────────────────────────────
enum StatutCommande { chezVendeuse, enChemin, livree, annulee }

class Commande {
  final String id;
  /// Identifiant réel de la ligne `livraisons` (pour ouvrir le suivi).
  final String livraisonId;
  final String date;
  final StatutCommande statut;
  final String boutiqueName;
  final double totalAmount;
  final List<String> productNames;
  final String imageUrl;
  final int itemCount;
  final String? estimatedDelivery;
  /// Achat boutique livré avec paiement après acceptation du livreur
  /// (ouvre SuiviCommandeScreen).
  final bool paiementApresAcceptation;
  /// Étiquette qui remplace celle du statut (ex. « À payer »).
  final String? etiquette;

  const Commande({
    required this.id,
    this.livraisonId = '',
    required this.date,
    required this.statut,
    required this.boutiqueName,
    required this.totalAmount,
    required this.productNames,
    required this.imageUrl,
    this.itemCount = 1,
    this.estimatedDelivery,
    this.paiementApresAcceptation = false,
    this.etiquette,
  });
}

// ─── ÉCRAN MES COMMANDES ────────────────────────────────────────────────────
class MesCommandesScreen extends StatefulWidget {
  const MesCommandesScreen({super.key});
  @override
  State<MesCommandesScreen> createState() => _MesCommandesScreenState();
}

class _MesCommandesScreenState extends State<MesCommandesScreen> {
  static const _blue = Color(0xFF1A56DB);
  static const _teal = Color(0xFF00BFA5);
  static const _dark = Color(0xFF0F172A);
  static const _grey = Color(0xFF64748B);
  static const _bg = Color(0xFFF8FAFF);
  static const _white = Colors.white;
  static const _orange = Color(0xFFF59E0B);
  static const _green = Color(0xFF16A34A);
  static const _purple = Color(0xFF7C3AED);

  List<Commande> _commandes = [];
  bool _isLoading = true;
  String? _erreur;
  StatutCommande? _filtreActif;

  @override
  void initState() {
    super.initState();
    _chargerCommandesReelles();
  }

  Future<void> _chargerCommandesReelles() async {
    try {
      final rows = await SupabaseService.fetchMesCommandesAcheteur();

      // Collecter les shop UUIDs et informations d'articles pour résolution
      final Set<String> shopUuids = {};
      final Set<String> productIds = {};
      final uuidRegex = RegExp(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$');

      for (final r in rows) {
        final bName = r['nom_boutique']?.toString() ?? '';
        if (uuidRegex.hasMatch(bName)) {
          shopUuids.add(bName);
        }
        final rawArticlesData = r['articles'];
        List<dynamic>? parsedArticles;
        if (rawArticlesData is List) {
          parsedArticles = rawArticlesData;
        } else if (rawArticlesData is String && rawArticlesData.trim().startsWith('[')) {
          try {
            final decoded = jsonDecode(rawArticlesData.trim());
            if (decoded is List) parsedArticles = decoded;
          } catch (_) {}
        }
        if (parsedArticles != null) {
          for (final a in parsedArticles) {
            if (a is Map) {
              final pid = a['product_id']?.toString() ?? a['productId']?.toString();
              if (pid != null && pid.isNotEmpty) productIds.add(pid);
            }
          }
        }
      }

      // Résolution des noms réels de boutiques
      final Map<String, String> resolvedShopNames = {};
      if (shopUuids.isNotEmpty) {
        try {
          final sRows = await SupabaseService.client
              .from('shops')
              .select('id, name')
              .inFilter('id', shopUuids.toList());
          for (final s in sRows) {
            final sid = s['id']?.toString();
            final sname = s['name']?.toString();
            if (sid != null && sname != null && sname.isNotEmpty) {
              resolvedShopNames[sid] = sname;
            }
          }
        } catch (e) {
          debugPrint('Erreur résolution shops: $e');
        }
      }

      // Résolution des images de produits réels depuis la base Supabase
      final Map<String, String> resolvedImagesByPid = {};
      final Map<String, String> resolvedImagesByName = {};
      try {
        final pRows = await SupabaseService.client
            .from('products')
            .select('id, name, image_url, photo_url, images');
        for (final p in pRows) {
          final pid = p['id']?.toString();
          final pname = p['name']?.toString()?.trim().toLowerCase();
          String? bestImg;
          final imgUrl = p['image_url']?.toString();
          final photoUrl = p['photo_url']?.toString();
          if (imgUrl != null && imgUrl.isNotEmpty) {
            bestImg = imgUrl;
          } else if (photoUrl != null && photoUrl.isNotEmpty) {
            bestImg = photoUrl;
          } else {
            final imgs = p['images'];
            if (imgs is List && imgs.isNotEmpty) {
              bestImg = imgs.first?.toString();
            } else if (imgs is String && imgs.trim().isNotEmpty) {
              bestImg = imgs.split(',').first.trim();
            }
          }

          if (bestImg != null && bestImg.isNotEmpty) {
            if (pid != null) resolvedImagesByPid[pid] = bestImg;
            if (pname != null) resolvedImagesByName[pname] = bestImg;
          }
        }
      } catch (e) {
        debugPrint('Erreur résolution images produits: $e');
      }

      final List<Commande> list = [];
      for (final r in rows) {
        final id = r['id']?.toString() ?? 'CMD';
        final shortId = id.length > 8 ? id.substring(0, 8) : id;
        final statutStr = r['statut']?.toString() ?? 'en_attente';
        final StatutCommande statut;
        switch (statutStr) {
          case 'en_cours':
          case 'acceptee':
          case 'accepte':
            statut = StatutCommande.enChemin;
            break;
          case 'termine':
          case 'livre':
            statut = StatutCommande.livree;
            break;
          case 'annule':
          case 'refuse':
            statut = StatutCommande.annulee;
            break;
          default:
            statut = StatutCommande.chezVendeuse;
        }
        final numero = r['numero_commande']?.toString();

        // Nouveau parcours : achat boutique livré, payé après acceptation
        final paiement = r['paiement_statut']?.toString();
        final nouveauParcours = r['nom_boutique'] != null &&
            paiement != null &&
            statutStr != 'retrait_boutique';
        String? etiquette;
        if (nouveauParcours && paiement != 'paye') {
          final note = r['note_refus']?.toString();
          if (statutStr == 'en_cours' || statutStr == 'accepte') {
            etiquette = 'À payer';
          } else if (statutStr == 'refuse' ||
              (statutStr == 'annule' && note == 'Délai de paiement dépassé')) {
            etiquette = 'Choisir un livreur';
          } else if (statutStr == 'en_attente') {
            etiquette = 'Attente livreur';
          }
        }

        // Date formatée
        String dateFormatted = '';
        final rawDate = r['created_at']?.toString();
        if (rawDate != null) {
          final dt = DateTime.tryParse(rawDate);
          if (dt != null) {
            dateFormatted = '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';
          }
        }

        // Articles
        List<String> productNames = [];
        String resolvedImageUrl = '';
        final rawArticlesData = r['articles'];
        List<dynamic>? rawArticles;
        if (rawArticlesData is List) {
          rawArticles = rawArticlesData;
        } else if (rawArticlesData is String && rawArticlesData.trim().startsWith('[')) {
          try {
            final decoded = jsonDecode(rawArticlesData.trim());
            if (decoded is List) rawArticles = decoded;
          } catch (_) {}
        }

        if (rawArticles != null && rawArticles.isNotEmpty) {
          for (final a in rawArticles) {
            if (a is Map) {
              final nom = a['name']?.toString() ?? a['nom']?.toString() ?? 'Article';
              productNames.add(nom);

              if (resolvedImageUrl.isEmpty) {
                final img = a['image_url'] ?? a['imageUrl'] ?? a['image'] ?? a['photo_url'];
                if (img != null && img.toString().isNotEmpty) {
                  resolvedImageUrl = img.toString();
                } else {
                  final pid = a['product_id']?.toString() ?? a['productId']?.toString();
                  if (pid != null && resolvedImagesByPid.containsKey(pid)) {
                    resolvedImageUrl = resolvedImagesByPid[pid]!;
                  } else if (resolvedImagesByName.containsKey(nom.trim().toLowerCase())) {
                    resolvedImageUrl = resolvedImagesByName[nom.trim().toLowerCase()]!;
                  }
                }
              }
            } else if (a is String) {
              productNames.add(a);
            }
          }
        }
        if (productNames.isEmpty && r['nature_colis'] != null && r['nature_colis'].toString().trim().isNotEmpty) {
          productNames = r['nature_colis'].toString().split(',').map((s) => s.trim()).toList();
        } else if (productNames.isEmpty && rawArticlesData is String && rawArticlesData.trim().isNotEmpty) {
          productNames = rawArticlesData.toString().split(',').map((s) => s.trim()).toList();
        }
        if (productNames.isEmpty) productNames = ['Commande GoDeliver'];

        // Fallbacks pour l'image
        if (resolvedImageUrl.isEmpty) {
          final colImg = r['photo_url'] ?? r['image_url'];
          if (colImg != null && colImg.toString().isNotEmpty) {
            resolvedImageUrl = colImg.toString();
          }
        }
        if (resolvedImageUrl.isEmpty) {
          for (final pName in productNames) {
            final clean = pName.replaceAll(RegExp(r'^\d+x\s*'), '').trim().toLowerCase();
            if (resolvedImagesByName.containsKey(clean)) {
              resolvedImageUrl = resolvedImagesByName[clean]!;
              break;
            }
          }
        }

        // Nom de la boutique
        final rawBName = r['nom_boutique']?.toString() ?? '';
        String boutiqueAffichee = 'Boutique GoDeliver';
        if (resolvedShopNames.containsKey(rawBName)) {
          boutiqueAffichee = resolvedShopNames[rawBName]!;
        } else if (rawBName.isNotEmpty && !uuidRegex.hasMatch(rawBName)) {
          boutiqueAffichee = rawBName;
        }

        list.add(
          Commande(
            id: (numero != null && numero.isNotEmpty)
                ? numero
                : 'GD-${shortId.toUpperCase()}',
            livraisonId: id,
            date: dateFormatted.isNotEmpty ? dateFormatted : 'Récemment',
            statut: statut,
            boutiqueName: boutiqueAffichee,
            totalAmount: (r['montant_total'] ?? r['montant'] ?? 0).toDouble(),
            productNames: productNames,
            imageUrl: resolvedImageUrl,
            itemCount: productNames.length,
            estimatedDelivery: statut == StatutCommande.enChemin ? 'En livraison' : 'En préparation',
            paiementApresAcceptation: nouveauParcours,
            etiquette: etiquette,
          ),
        );
      }
      if (mounted) {
        setState(() {
          _commandes = list;
          _erreur = null;
          _isLoading = false;
        });
      }
    } catch (e) {
      // Plus de commandes de démo en cas d'erreur : on le dit à l'acheteur.
      debugPrint('Erreur chargement commandes acheteur: $e');
      if (mounted) {
        setState(() {
          _erreur = 'Impossible de charger vos commandes.';
          _isLoading = false;
        });
      }
    }
  }

  List<Commande> get _chezVendeuse =>
      _commandes.where((c) => c.statut == StatutCommande.chezVendeuse).toList();
  List<Commande> get _enChemin =>
      _commandes.where((c) => c.statut == StatutCommande.enChemin).toList();
  List<Commande> get _terminees => _commandes
      .where((c) => c.statut == StatutCommande.livree || c.statut == StatutCommande.annulee)
      .toList();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _white,
        elevation: 0,
        surfaceTintColor: _white,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_rounded,
            color: _dark,
            size: 20,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Suivi des Achats',
          style: TextStyle(
            color: _dark,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          _buildFiltres(),
          Expanded(child: _buildListeCommandes()),
        ],
      ),
    );
  }

  // ── Filtres en haut ─────────────────────────────────────────────
  Widget _buildFiltres() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Row(
        children: [
          Expanded(
            child: _buildFilterCard(
              statut: StatutCommande.chezVendeuse,
              icon: Icons.storefront_rounded,
              title: 'Chez la vendeuse',
              count: _chezVendeuse.length,
              color: _orange,
              bgColor: const Color(0xFFFFF7ED),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _buildFilterCard(
              statut: StatutCommande.enChemin,
              icon: Icons.delivery_dining_rounded,
              title: 'En chemin',
              count: _enChemin.length,
              color: _purple,
              bgColor: const Color(0xFFF3F0FF),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterCard({
    required StatutCommande statut,
    required IconData icon,
    required String title,
    required int count,
    required Color color,
    required Color bgColor,
  }) {
    final bool isAllSelected = _filtreActif == null;
    final bool isThisSelected = _filtreActif == statut;
    final bool isActive = isAllSelected || isThisSelected;

    return GestureDetector(
      onTap: () {
        setState(() {
          if (_filtreActif == statut) {
            _filtreActif = null; // Désactiver le filtre
          } else {
            _filtreActif = statut; // Activer le filtre
          }
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isActive ? bgColor : _white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isActive
                ? color.withValues(alpha: 0.3)
                : const Color(0xFFE2E8F0),
            width: isThisSelected ? 1.5 : 1,
          ),
          boxShadow: isThisSelected
              ? [
                  BoxShadow(
                    color: color.withValues(alpha: 0.2),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ]
              : [],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: isActive
                    ? color.withValues(alpha: 0.15)
                    : const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: isActive ? color : _grey, size: 18),
            ),
            const SizedBox(height: 10),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: isActive ? color : _dark,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '$count commande(s)',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                color: isActive ? color.withValues(alpha: 0.7) : _grey,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Liste des commandes ─────────────────────────────────────────
  Widget _buildListeCommandes() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: _teal),
      );
    }
    if (_erreur != null && _commandes.isEmpty) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(_erreur!, style: const TextStyle(color: _grey, fontSize: 14)),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () {
              setState(() => _isLoading = true);
              _chargerCommandesReelles();
            },
            icon: const Icon(Icons.refresh),
            label: const Text('Réessayer'),
          ),
        ]),
      );
    }
    List<Commande> aAfficher = [];
    if (_filtreActif == null) {
      aAfficher = [..._enChemin, ..._chezVendeuse, ..._terminees];
    } else if (_filtreActif == StatutCommande.chezVendeuse) {
      aAfficher = _chezVendeuse;
    } else if (_filtreActif == StatutCommande.enChemin) {
      aAfficher = _enChemin;
    }

    if (aAfficher.isEmpty) return _buildEmptyState('Aucune commande');

    return RefreshIndicator(
      onRefresh: _chargerCommandesReelles,
      child: ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
      itemCount: aAfficher.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (_, i) => _buildCommandeCard(aAfficher[i]),
      ),
    );
  }

  // ── Carte commande ──────────────────────────────────────────────
  Widget _buildCommandeCard(Commande cmd) {
    final statusInfo = Map<String, dynamic>.from(_getStatusInfo(cmd.statut));
    if (cmd.etiquette != null) {
      statusInfo['label'] = cmd.etiquette;
      statusInfo['icon'] = cmd.etiquette == 'À payer'
          ? Icons.payment_rounded
          : Icons.person_search_rounded;
      statusInfo['color'] = _orange;
    }

    return GestureDetector(
      onTap: () {
        // Suivi réel de la commande (avant : maquette avec le code '0000')
        if (cmd.livraisonId.isEmpty) return;
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => cmd.paiementApresAcceptation
                ? SuiviCommandeScreen(livraisonId: cmd.livraisonId)
                : DetailSuiviLivraisonScreen(livraisonId: cmd.livraisonId),
          ),
        ).then((_) => _chargerCommandesReelles());
      },
      child: Container(
        decoration: BoxDecoration(
          color: _white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header: ID + Date
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        cmd.id,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: _dark,
                        ),
                      ),
                      Text(
                        cmd.date,
                        style: const TextStyle(fontSize: 11, color: _grey),
                      ),
                    ],
                  ),
                  const Divider(
                    height: 20,
                    thickness: 1,
                    color: Color(0xFFF3F4F6),
                  ),

                  // Product row
                  Row(
                    children: [
                      // Image
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          color: const Color(0xFFF0F6FF),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: (cmd.imageUrl.isNotEmpty &&
                                  (cmd.imageUrl.startsWith('http://') ||
                                      cmd.imageUrl.startsWith('https://')))
                              ? Image.network(
                                  cmd.imageUrl,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => _buildArticlePlaceholder(),
                                )
                              : _buildArticlePlaceholder(),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              cmd.boutiqueName,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: _blue,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              cmd.productNames.join(', '),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: _dark,
                                height: 1.3,
                              ),
                            ),
                            if (cmd.itemCount > 1)
                              Text(
                                '${cmd.itemCount} articles',
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: _grey,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Footer: total + statut
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Montant total',
                            style: TextStyle(fontSize: 10, color: _grey),
                          ),
                          Text(
                            '${cmd.totalAmount.toInt()} FCFA',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: _green,
                            ),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: (statusInfo['color'] as Color).withValues(
                            alpha: 0.1,
                          ),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: (statusInfo['color'] as Color).withValues(
                              alpha: 0.3,
                            ),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              statusInfo['icon'] as IconData,
                              color: statusInfo['color'] as Color,
                              size: 13,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              statusInfo['label'] as String,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: statusInfo['color'] as Color,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Estimated delivery for en chemin
            if (cmd.statut == StatutCommande.enChemin &&
                cmd.estimatedDelivery != null)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: _purple.withValues(alpha: 0.05),
                  borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(16),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(Icons.access_time_rounded, color: _purple, size: 14),
                    const SizedBox(width: 6),
                    Text(
                      'Livraison estimée : ${cmd.estimatedDelivery}',
                      style: TextStyle(
                        fontSize: 11,
                        color: _purple,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [_blue, _teal]),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Text(
                        'Suivre',
                        style: TextStyle(
                          color: _white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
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

  Map<String, dynamic> _getStatusInfo(StatutCommande statut) {
    switch (statut) {
      case StatutCommande.chezVendeuse:
        return {
          'label': 'Chez la vendeuse',
          'icon': Icons.storefront_rounded,
          'color': _orange,
        };
      case StatutCommande.enChemin:
        return {
          'label': 'En chemin',
          'icon': Icons.delivery_dining_rounded,
          'color': _purple,
        };
      case StatutCommande.livree:
        return {
          'label': 'Livrée',
          'icon': Icons.check_circle_rounded,
          'color': _green,
        };
      case StatutCommande.annulee:
        return {
          'label': 'Annulée',
          'icon': Icons.cancel_rounded,
          'color': Colors.red,
        };
    }
  }

  Widget _buildArticlePlaceholder() {
    return Container(
      color: const Color(0xFFEFF6FF),
      child: const Center(
        child: Icon(
          Icons.shopping_bag_outlined,
          color: _blue,
          size: 24,
        ),
      ),
    );
  }

  Widget _buildEmptyState(String msg) => Center(
    child: Padding(
      padding: const EdgeInsets.all(40),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.inbox_rounded,
            size: 60,
            color: _grey.withValues(alpha: 0.3),
          ),
          const SizedBox(height: 12),
          Text(
            msg,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: _grey,
            ),
          ),
        ],
      ),
    ),
  );
}
