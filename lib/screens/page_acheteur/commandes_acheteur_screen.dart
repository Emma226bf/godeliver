import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../services/supabase_service.dart';
import 'receipt_screen.dart';
import '../page_livreur/detail_suivi_livraison_screen.dart';

// ─── Modèle Article Acheté ──────────────────────────────────────────────────
class ArticleAchete {
  final String nom;
  final int quantite;
  final int prix;
  final String? imageUrl;
  final String? productId;

  const ArticleAchete({
    required this.nom,
    required this.quantite,
    required this.prix,
    this.imageUrl,
    this.productId,
  });

  factory ArticleAchete.fromMap(Map<String, dynamic> map) {
    return ArticleAchete(
      nom: map['name']?.toString() ?? map['nom']?.toString() ?? 'Article',
      quantite: (map['quantity'] ?? map['quantite'] ?? 1) as int? ?? 1,
      prix: (map['price'] ?? map['prix'] ?? 0) as int? ?? 0,
      imageUrl: map['image_url']?.toString() ?? map['imageUrl']?.toString(),
      productId: map['product_id']?.toString() ?? map['productId']?.toString(),
    );
  }
}

// ─── Modèle Achat ───────────────────────────────────────────────────────────
class AchatCommande {
  final String id;
  final String numeroCommande;
  final String date;
  final DateTime? dateBrute;
  final String statut;
  final String paiementStatut;
  final String moyenPaiement;
  final String nomBoutique;
  final String adresseArrivee;
  final bool isRetraitBoutique;
  final double montantTotal;
  final double fraisLivraison;
  final List<ArticleAchete> articles;
  final String? livreurNom;
  final String? livreurId;
  final String? acheteurNom;
  final String? acheteurTel;

  // Codes de sécurité
  String codeCollecte;
  String codeLivraison;

  AchatCommande({
    required this.id,
    required this.numeroCommande,
    required this.date,
    this.dateBrute,
    required this.statut,
    required this.paiementStatut,
    required this.moyenPaiement,
    required this.nomBoutique,
    required this.adresseArrivee,
    required this.isRetraitBoutique,
    required this.montantTotal,
    required this.fraisLivraison,
    required this.articles,
    this.livreurNom,
    this.livreurId,
    this.acheteurNom,
    this.acheteurTel,
    this.codeCollecte = '',
    this.codeLivraison = '',
  });

  bool get estPaye =>
      paiementStatut == 'paye' ||
      (paiementStatut.isEmpty && statut != 'annule');

  bool get enAttentePaiement =>
      paiementStatut == 'en_attente' || paiementStatut == 'non_paye';
}

// ─── Écran Mes Achats ────────────────────────────────────────────────────────
class CommandesAcheteurScreen extends StatefulWidget {
  final String? titre;
  final String? initialFiltre;

  const CommandesAcheteurScreen({
    super.key,
    this.titre,
    this.initialFiltre,
  });

  @override
  State<CommandesAcheteurScreen> createState() => _CommandesAcheteurScreenState();
}

class _CommandesAcheteurScreenState extends State<CommandesAcheteurScreen> {
  static const _blue = Color(0xFF1A56DB);
  static const _dark = Color(0xFF0F172A);
  static const _grey = Color(0xFF64748B);
  static const _bg = Color(0xFFF8FAFC);
  static const _white = Colors.white;
  static const _orange = Color(0xFFF59E0B);
  static const _green = Color(0xFF16A34A);
  static const _purple = Color(0xFF7C3AED);

  List<AchatCommande> _achats = [];
  bool _isLoading = true;
  String? _erreur;
  StreamSubscription<List<Map<String, dynamic>>>? _subRealtime;

  // Filtre d'affichage : 'tous', 'en_cours', 'payes', 'termines'
  String _filtreActif = 'tous';

  // Visibilité des codes masqués (idCommande -> bool)
  final Set<String> _codesVisibles = {};

  @override
  void initState() {
    super.initState();
    if (widget.initialFiltre != null) {
      _filtreActif = widget.initialFiltre!;
    }
    _chargerAchats();
    _ecouterRealtime();
  }

  @override
  void dispose() {
    _subRealtime?.cancel();
    super.dispose();
  }

  void _ecouterRealtime() {
    _subRealtime?.cancel();
    _subRealtime = SupabaseService.streamMesCommandesAcheteur().listen(
      (rows) => _traiterLignesCommandes(rows, silenceLoading: true),
      onError: (err) => debugPrint('Realtime achats stream error: $err'),
    );
  }

  Future<void> _chargerAchats() async {
    setState(() => _isLoading = true);
    try {
      final rows = await SupabaseService.fetchMesCommandesAcheteur();
      await _traiterLignesCommandes(rows);
    } catch (e) {
      debugPrint('Erreur chargement achats: $e');
      if (mounted) {
        setState(() {
          _erreur = 'Impossible de charger vos achats.';
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _traiterLignesCommandes(
    List<Map<String, dynamic>> rows, {
    bool silenceLoading = false,
  }) async {
    final List<AchatCommande> liste = [];
    final List<String> idsPourCodes = [];

    for (final r in rows) {
      dynamic rawArticles = r['articles'];
      if (rawArticles is String && rawArticles.trim().isNotEmpty) {
        try {
          rawArticles = jsonDecode(rawArticles);
        } catch (_) {}
      }

      List<ArticleAchete> articles = [];

      if (rawArticles is List && rawArticles.isNotEmpty) {
        for (final item in rawArticles) {
          if (item is Map) {
            articles.add(ArticleAchete.fromMap(Map<String, dynamic>.from(item)));
          }
        }
      }

      // Si le champ 'articles' est vide mais qu'il y a 'nature_colis'
      if (articles.isEmpty) {
        final nature = r['nature_colis']?.toString();
        if (nature != null && nature.trim().isNotEmpty) {
          final pieces = nature.split(',');
          for (final p in pieces) {
            final str = p.trim();
            if (str.isNotEmpty) {
              articles.add(ArticleAchete(
                nom: str,
                quantite: 1,
                prix: (r['montant_total'] ?? r['montant'] ?? 0) ~/ (pieces.length.clamp(1, 100)),
              ));
            }
          }
        }
      }

      final id = r['id']?.toString() ?? '';
      final numero = r['numero_commande']?.toString();
      final shortId = id.length > 8 ? id.substring(0, 8) : id;
      final numAffiche = (numero != null && numero.isNotEmpty)
          ? numero
          : 'GD-${shortId.toUpperCase()}';

      // Fallback si toujours aucun article : nom descriptif de la livraison
      if (articles.isEmpty) {
        final nomColis = (r['nature_colis'] ?? r['type_colis'] ?? 'Commande $numAffiche').toString();
        articles.add(ArticleAchete(
          nom: nomColis,
          quantite: 1,
          prix: ((r['montant_total'] ?? r['montant'] ?? 0) as num).toInt(),
        ));
      }

      // Date formatée
      String dateFormatted = '';
      DateTime? dt;
      final rawDate = r['created_at']?.toString();
      if (rawDate != null) {
        dt = DateTime.tryParse(rawDate)?.toLocal();
        if (dt != null) {
          dateFormatted =
              '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year} à ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
        }
      }

      final adresse = r['adresse_arrivee']?.toString() ?? '';
      final statut = r['statut']?.toString() ?? 'en_attente';
      final isRetrait = statut == 'retrait_boutique' ||
          adresse.toLowerCase().contains('retrait');

      final codeColRow = (r['code_collecte'] ?? r['code_pin'])?.toString() ?? '';
      final codeLivRow = (r['code_confirmation'] ?? r['code_livraison'] ?? r['code_reception'])?.toString() ?? '';

      final achat = AchatCommande(
        id: id,
        numeroCommande: numAffiche,
        date: dateFormatted.isNotEmpty ? dateFormatted : 'Récemment',
        dateBrute: dt,
        statut: statut,
        paiementStatut: r['paiement_statut']?.toString() ?? 'paye',
        moyenPaiement: r['moyen_paiement']?.toString() ?? 'Mobile Money',
        nomBoutique: r['nom_boutique']?.toString() ?? 'Boutique GoDeliver',
        adresseArrivee: adresse.isNotEmpty ? adresse : 'Retrait en boutique',
        isRetraitBoutique: isRetrait,
        montantTotal: ((r['montant_total'] ?? r['montant'] ?? 0) as num).toDouble(),
        fraisLivraison: ((r['frais_livraison'] ?? 0) as num).toDouble(),
        articles: articles,
        livreurNom: r['livreur_nom']?.toString(),
        livreurId: r['livreur_id']?.toString(),
        acheteurNom: r['acheteur_nom']?.toString(),
        acheteurTel: r['acheteur_tel']?.toString(),
        codeCollecte: codeColRow,
        codeLivraison: codeLivRow,
      );

      if (achat.codeCollecte.isEmpty || (!isRetrait && achat.codeLivraison.isEmpty)) {
        idsPourCodes.add(id);
      }

      liste.add(achat);
    }

    // Récupération asynchrone des codes de sécurité depuis livraison_codes
    if (idsPourCodes.isNotEmpty) {
      try {
        final codesMap = await SupabaseService.fetchCodesLivraisons(idsPourCodes);
        for (final achat in liste) {
          if (codesMap.containsKey(achat.id)) {
            final c = codesMap[achat.id]!;
            if (achat.codeCollecte.isEmpty) achat.codeCollecte = c['code_collecte'] ?? '';
            if (achat.codeLivraison.isEmpty) achat.codeLivraison = c['code_livraison'] ?? '';
          }
        }
      } catch (e) {
        debugPrint('Erreur récupération codes sécurisés: $e');
      }
    }

    if (mounted) {
      setState(() {
        _achats = liste;
        _isLoading = false;
        _erreur = null;
      });
    }
  }

  void _copierTexte(String texte, String message) {
    if (texte.isEmpty || texte == '—') return;
    Clipboard.setData(ClipboardData(text: texte));
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle_rounded, color: Colors.white, size: 18),
            const SizedBox(width: 8),
            Expanded(child: Text(message, style: const TextStyle(fontWeight: FontWeight.w600))),
          ],
        ),
        backgroundColor: const Color(0xFF0F172A),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _ouvrirRecu(AchatCommande achat) {
    final sousTotal = achat.articles.fold<int>(0, (sum, a) => sum + (a.prix * a.quantite));
    final receipt = ReceiptData(
      numeroCommande: achat.numeroCommande,
      codePIN: achat.codeCollecte,
      codeReception: achat.isRetraitBoutique ? '' : achat.codeLivraison,
      retraitEnBoutique: achat.isRetraitBoutique,
      heuresPaiement: achat.dateBrute ?? DateTime.now(),
      acheteurNom: achat.acheteurNom ?? 'Acheteur',
      acheteurTel: achat.acheteurTel ?? '-',
      boutique: achat.nomBoutique,
      livreurNom: achat.isRetraitBoutique
          ? 'Aucun (retrait en boutique)'
          : (achat.livreurNom ?? 'Livreur assigné'),
      adresseLivraison: achat.adresseArrivee,
      modePaiement: achat.moyenPaiement,
      articles: achat.articles
          .map((a) => ReceiptItem(
                nom: a.nom,
                detail: 'Qté: ${a.quantite}',
                prix: a.prix,
                quantite: a.quantite,
              ))
          .toList(),
      sousTotal: sousTotal > 0 ? sousTotal : achat.montantTotal.toInt(),
      remise: 0,
      fraisLivraison: achat.fraisLivraison.toInt(),
      total: achat.montantTotal.toInt(),
    );

    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ReceiptScreen(data: receipt)),
    );
  }

  List<AchatCommande> get _achatsFiltres {
    switch (_filtreActif) {
      case 'en_cours':
        return _achats.where((a) {
          final s = a.statut;
          return s == 'en_attente' ||
              s == 'acceptee' ||
              s == 'en_attente_recuperation' ||
              s == 'livreur_present' ||
              s == 'en_cours' ||
              s == 'retrait_boutique';
        }).toList();
      case 'payes':
        return _achats.where((a) => a.estPaye).toList();
      case 'termines':
        return _achats.where((a) => a.statut == 'termine' || a.statut == 'livre').toList();
      default:
        return _achats;
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = _achatsFiltres;

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _white,
        elevation: 0,
        surfaceTintColor: _white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded, color: _dark, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          children: [
            Text(
              widget.titre ?? 'Mes Achats',
              style: const TextStyle(
                color: _dark,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              '${_achats.length} commande(s) d\'articles',
              style: const TextStyle(
                color: _grey,
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: _blue),
            tooltip: 'Rafraîchir',
            onPressed: _chargerAchats,
          ),
        ],
      ),
      body: Column(
        children: [
          _buildFiltresBar(),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: _blue))
                : _erreur != null && _achats.isEmpty
                    ? _buildErrorState()
                    : list.isEmpty
                        ? _buildEmptyState()
                        : RefreshIndicator(
                            color: _blue,
                            onRefresh: _chargerAchats,
                            child: ListView.separated(
                              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                              physics: const AlwaysScrollableScrollPhysics(
                                parent: BouncingScrollPhysics(),
                              ),
                              itemCount: list.length,
                              separatorBuilder: (ctx, index) => const SizedBox(height: 16),
                              itemBuilder: (ctx, i) => _buildCarteAchat(list[i]),
                            ),
                          ),
          ),
        ],
      ),
    );
  }

  Widget _buildFiltresBar() {
    final filtres = [
      {'key': 'tous', 'label': 'Tous (${_achats.length})'},
      {
        'key': 'en_cours',
        'label': 'En cours (${_achats.where((a) => a.statut != 'termine' && a.statut != 'livre' && a.statut != 'annule').length})',
      },
      {'key': 'payes', 'label': 'Payés (${_achats.where((a) => a.estPaye).length})'},
      {'key': 'termines', 'label': 'Livrés (${_achats.where((a) => a.statut == 'termine' || a.statut == 'livre').length})'},
    ];

    return Container(
      color: _white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        child: Row(
          children: filtres.map((f) {
            final active = _filtreActif == f['key'];
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: GestureDetector(
                onTap: () => setState(() => _filtreActif = f['key'] as String),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                  decoration: BoxDecoration(
                    color: active ? _blue : const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: active ? _blue : const Color(0xFFE2E8F0),
                    ),
                  ),
                  child: Text(
                    f['label'] as String,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: active ? FontWeight.bold : FontWeight.w600,
                      color: active ? _white : _dark,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildCarteAchat(AchatCommande achat) {
    final bool estVisible = _codesVisibles.contains(achat.id);

    return Container(
      decoration: BoxDecoration(
        color: _white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── En-tête : Numéro de commande, Date et Badges Statut ──
          Container(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            decoration: const BoxDecoration(
              color: Color(0xFFF8FAFC),
              borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
              border: Border(bottom: BorderSide(color: Color(0xFFF1F5F9))),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Numéro de commande avec bouton copie rapide
                    GestureDetector(
                      onTap: () => _copierTexte(
                        achat.numeroCommande,
                        'Numéro de commande copié : ${achat.numeroCommande}',
                      ),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: _blue.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: _blue.withValues(alpha: 0.2)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.tag_rounded, size: 14, color: _blue),
                            const SizedBox(width: 4),
                            Text(
                              achat.numeroCommande,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: _blue,
                                letterSpacing: 0.5,
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Icon(Icons.copy_rounded, size: 13, color: _blue),
                          ],
                        ),
                      ),
                    ),

                    // Badge Statut de paiement (Payé ou Pas)
                    _buildBadgePaiement(achat),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Boutique & Date
                    Expanded(
                      child: Row(
                        children: [
                          const Icon(Icons.storefront_rounded, size: 14, color: _grey),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              '${achat.nomBoutique} • ${achat.date}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                color: _grey,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Badge État de la commande (ex: Chez la vendeuse, En chemin...)
                    _buildBadgeStatut(achat.statut, achat.isRetraitBoutique),
                  ],
                ),
              ],
            ),
          ),

          // ── Liste des articles achetés ──
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.shopping_bag_outlined, size: 15, color: _dark),
                    const SizedBox(width: 6),
                    Text(
                      'Articles achetés (${achat.articles.length})',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: _dark,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                // Articles items
                ...achat.articles.map((art) => _buildArticleRow(art)),

                const SizedBox(height: 12),
                // Ligne de récapitulatif montant
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        achat.isRetraitBoutique
                            ? 'Retrait en magasin'
                            : 'Livraison (${achat.fraisLivraison.toInt()} FCFA)',
                        style: const TextStyle(fontSize: 11, color: _grey, fontWeight: FontWeight.w500),
                      ),
                      Row(
                        children: [
                          const Text(
                            'Total réglé : ',
                            style: TextStyle(fontSize: 12, color: _dark, fontWeight: FontWeight.w600),
                          ),
                          Text(
                            '${achat.montantTotal.toInt()} FCFA',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: _green,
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

          // ── SECTION MAÎTRESSE : CODES DE RÉCUPÉRATION & DE LIVRAISON ──
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9).withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.lock_outline_rounded, size: 16, color: _dark),
                          SizedBox(width: 6),
                          Text(
                            'Codes de sécurité',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: _dark,
                            ),
                          ),
                        ],
                      ),
                      // Bouton Afficher/Masquer les codes
                      GestureDetector(
                        onTap: () {
                          setState(() {
                            if (estVisible) {
                              _codesVisibles.remove(achat.id);
                            } else {
                              _codesVisibles.add(achat.id);
                            }
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: _white,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: const Color(0xFFCBD5E1)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                estVisible
                                    ? Icons.visibility_off_rounded
                                    : Icons.visibility_rounded,
                                size: 13,
                                color: _grey,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                estVisible ? 'Masquer' : 'Révéler',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: _grey,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // 1. CODE DE RÉCUPÉRATION / RETRAIT
                  _buildCodeBox(
                    label: achat.isRetraitBoutique
                        ? 'Code de retrait boutique'
                        : 'Code de collecte vendeur',
                    sousLabel: achat.isRetraitBoutique
                        ? 'À présenter à la caisse du magasin'
                        : 'Le livreur le présente au vendeur pour retirer le colis',
                    code: achat.codeCollecte,
                    estMasque: !estVisible,
                    accentColor: const Color(0xFF4F46E5),
                    bgLight: const Color(0xFFEEF2FF),
                    onCopy: () => _copierTexte(
                      achat.codeCollecte,
                      'Code de récupération copié : ${achat.codeCollecte}',
                    ),
                  ),

                  const SizedBox(height: 8),

                  // 2. CODE DE LIVRAISON (À donner au livreur à la réception)
                  if (!achat.isRetraitBoutique)
                    _buildCodeBox(
                      label: 'Code de livraison (Remise client)',
                      sousLabel: 'À donner au livreur UNIQUEMENT lors de la réception',
                      code: achat.codeLivraison,
                      estMasque: !estVisible,
                      accentColor: const Color(0xFF059669),
                      bgLight: const Color(0xFFECFDF5),
                      onCopy: () => _copierTexte(
                        achat.codeLivraison,
                        'Code de livraison copié : ${achat.codeLivraison}',
                      ),
                    )
                  else
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.info_outline_rounded, size: 15, color: _grey),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Retrait direct en boutique — pas de code livreur requis.',
                              style: TextStyle(
                                fontSize: 11,
                                color: _grey,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),

          // ── Pied de carte : Reçu & Suivi ──
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: const BoxDecoration(
              color: Color(0xFFF8FAFC),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(18)),
              border: Border(top: BorderSide(color: Color(0xFFF1F5F9))),
            ),
            child: Row(
              children: [
                // Bouton Reçu d'achat
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _ouvrirRecu(achat),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _dark,
                      side: const BorderSide(color: Color(0xFFCBD5E1)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                    icon: const Icon(Icons.receipt_long_rounded, size: 16),
                    label: const Text(
                      'Reçu d\'achat',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                // Bouton Suivi livreur (si en chemin)
                if (achat.statut == 'en_cours' ||
                    achat.statut == 'en_attente_recuperation' ||
                    achat.statut == 'livreur_present') ...[
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => DetailSuiviLivraisonScreen(livraisonId: achat.id),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _blue,
                        foregroundColor: _white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                      ),
                      icon: const Icon(Icons.delivery_dining_rounded, size: 17),
                      label: const Text(
                        'Suivre en direct',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
                // Bouton Noter le livreur (si commande livrée avec livreur)
                if ((achat.statut == 'livre' || achat.statut == 'termine' || achat.statut == 'livré') &&
                    achat.livreurId != null &&
                    achat.livreurId!.isNotEmpty &&
                    !achat.isRetraitBoutique) ...[
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _ouvrirNotationAchat(achat),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFF59E0B),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                      ),
                      icon: const Icon(Icons.star_rounded, size: 17),
                      label: const Text(
                        'Noter',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBadgePaiement(AchatCommande achat) {
    if (achat.estPaye) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0xFFECFDF5),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.3)),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.check_circle_rounded, size: 13, color: Color(0xFF059669)),
            SizedBox(width: 4),
            Text(
              'Payé',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: Color(0xFF059669),
              ),
            ),
          ],
        ),
      );
    } else {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0xFFFFFBEB),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFF59E0B).withValues(alpha: 0.4)),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.hourglass_top_rounded, size: 13, color: Color(0xFFD97706)),
            SizedBox(width: 4),
            Text(
              'En attente',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: Color(0xFFD97706),
              ),
            ),
          ],
        ),
      );
    }
  }

  Widget _buildBadgeStatut(String statut, bool isRetrait) {
    Color bg;
    Color color;
    String label;
    IconData icon;

    switch (statut) {
      case 'retrait_boutique':
        bg = const Color(0xFFEFF6FF);
        color = _blue;
        label = 'Retrait boutique';
        icon = Icons.storefront_rounded;
        break;
      case 'en_cours':
        bg = const Color(0xFFF3F0FF);
        color = _purple;
        label = 'En livraison';
        icon = Icons.delivery_dining_rounded;
        break;
      case 'livre':
      case 'termine':
        bg = const Color(0xFFECFDF5);
        color = _green;
        label = isRetrait ? 'Retiré' : 'Livré';
        icon = Icons.done_all_rounded;
        break;
      case 'annule':
      case 'refuse':
        bg = const Color(0xFFFEF2F2);
        color = Colors.red;
        label = 'Annulé';
        icon = Icons.cancel_rounded;
        break;
      default:
        bg = const Color(0xFFFFF7ED);
        color = _orange;
        label = 'Chez le vendeur';
        icon = Icons.inventory_2_outlined;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildArticleRow(ArticleAchete article) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          // Vignette Image ou Icône de substitution soignée
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: article.imageUrl != null && article.imageUrl!.isNotEmpty
                  ? Image.network(
                      article.imageUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stack) => const Icon(
                        Icons.shopping_bag_outlined,
                        size: 20,
                        color: _blue,
                      ),
                    )
                  : const Icon(
                      Icons.shopping_bag_outlined,
                      size: 20,
                      color: _blue,
                    ),
            ),
          ),
          const SizedBox(width: 10),
          // Nom & Quantité
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  article.nom,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: _dark,
                  ),
                ),
                Text(
                  'Qté : ${article.quantite} × ${article.prix} FCFA',
                  style: const TextStyle(
                    fontSize: 11,
                    color: _grey,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          // Montant de la ligne
          Text(
            '${article.prix * article.quantite} FCFA',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: _dark,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCodeBox({
    required String label,
    required String sousLabel,
    required String code,
    required bool estMasque,
    required Color accentColor,
    required Color bgLight,
    required VoidCallback onCopy,
  }) {
    final bool aCode = code.trim().isNotEmpty && code != '—';
    final String affichage = !aCode
        ? 'En attente...'
        : estMasque
            ? '••••••••'
            : code;

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: bgLight,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: accentColor.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: accentColor,
                ),
              ),
              if (aCode)
                GestureDetector(
                  onTap: onCopy,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: _white,
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: accentColor.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.copy_rounded, size: 12, color: accentColor),
                        const SizedBox(width: 3),
                        Text(
                          'Copier',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: accentColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: Text(
                  affichage,
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: aCode ? accentColor : _grey,
                    letterSpacing: estMasque ? 2 : 2.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            sousLabel,
            style: TextStyle(
              fontSize: 9.5,
              color: accentColor.withValues(alpha: 0.85),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: _blue.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.shopping_bag_outlined,
                size: 40,
                color: _blue,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Aucun article acheté',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: _dark,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Vos commandes passées auprès des boutiques apparaîtront ici avec vos codes de récupération et de livraison.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: _grey, height: 1.4),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: _blue,
                foregroundColor: _white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              ),
              icon: const Icon(Icons.storefront_rounded, size: 18),
              label: const Text('Découvrir les boutiques', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline_rounded, size: 48, color: Colors.red),
            const SizedBox(height: 12),
            Text(
              _erreur ?? 'Une erreur est survenue',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, color: _grey),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _chargerAchats,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Réessayer'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _ouvrirNotationAchat(AchatCommande achat) async {
    final livreurId = achat.livreurId;
    if (livreurId == null || livreurId.isEmpty) return;

    final noteResult = await showDialog<double>(
      context: context,
      builder: (ctx) => _DialogNotationAchat(
        nomLivreur: achat.livreurNom ?? 'Livreur',
        livreurId: livreurId,
        commandeId: achat.id,
      ),
    );
    if (noteResult != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Merci ! Note de ${noteResult.toInt()} ★ enregistrée pour ${achat.livreurNom ?? 'le livreur'}.'),
          backgroundColor: const Color(0xFF16A34A),
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }
}

class _DialogNotationAchat extends StatefulWidget {
  final String nomLivreur;
  final String livreurId;
  final String commandeId;

  const _DialogNotationAchat({
    required this.nomLivreur,
    required this.livreurId,
    required this.commandeId,
  });

  @override
  State<_DialogNotationAchat> createState() => _DialogNotationAchatState();
}

class _DialogNotationAchatState extends State<_DialogNotationAchat> {
  int _etoiles = 5;
  final _commentaireCtrl = TextEditingController();
  bool _envoi = false;
  String? _erreur;

  @override
  void dispose() {
    _commentaireCtrl.dispose();
    super.dispose();
  }

  String get _labelEtoiles {
    switch (_etoiles) {
      case 1: return 'Très mauvais 😞';
      case 2: return 'Mauvais 😕';
      case 3: return 'Correct 😐';
      case 4: return 'Bien 😊';
      case 5: return 'Excellent ! 🌟';
      default: return 'Appuyez sur une étoile';
    }
  }

  Future<void> _envoyer() async {
    if (_etoiles == 0) {
      setState(() => _erreur = 'Sélectionnez au moins une étoile.');
      return;
    }
    setState(() { _envoi = true; _erreur = null; });
    final err = await SupabaseService.noterLivreurDirect(
      livreurId: widget.livreurId,
      commandeId: widget.commandeId,
      note: _etoiles.toDouble(),
      commentaire: _commentaireCtrl.text.trim(),
    );
    if (!mounted) return;
    if (err != null) {
      setState(() { _envoi = false; _erreur = err; });
    } else {
      Navigator.of(context).pop(_etoiles.toDouble());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 60, height: 60,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [Color(0xFFF59E0B), Color(0xFFEF4444)],
                begin: Alignment.topLeft, end: Alignment.bottomRight,
              ),
            ),
            child: const Icon(Icons.star_rounded, color: Colors.white, size: 34),
          ),
          const SizedBox(height: 16),
          const Text('Noter le livreur',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
          const SizedBox(height: 4),
          Text(widget.nomLivreur,
              style: const TextStyle(fontSize: 14, color: Color(0xFF64748B))),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(5, (i) {
              final filled = i < _etoiles;
              return GestureDetector(
                onTap: () => setState(() => _etoiles = i + 1),
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(
                    filled ? Icons.star_rounded : Icons.star_border_rounded,
                    size: 38,
                    color: filled ? const Color(0xFFF59E0B) : const Color(0xFFCBD5E1),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 6),
          Text(_labelEtoiles,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF0F172A))),
          const SizedBox(height: 16),
          TextField(
            controller: _commentaireCtrl,
            maxLines: 2,
            maxLength: 200,
            decoration: InputDecoration(
              hintText: 'Commentaire sur la livraison (facultatif)…',
              hintStyle: const TextStyle(fontSize: 12, color: Colors.grey),
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFF59E0B), width: 1.5)),
            ),
          ),
          if (_erreur != null) ...[
            const SizedBox(height: 8),
            Text(_erreur!, style: const TextStyle(color: Colors.red, fontSize: 12), textAlign: TextAlign.center),
          ],
          const SizedBox(height: 16),
          Row(children: [
            Expanded(
              child: TextButton(
                onPressed: _envoi ? null : () => Navigator.of(context).pop(),
                child: const Text('Annuler', style: TextStyle(color: Colors.grey)),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ElevatedButton(
                onPressed: _envoi ? null : _envoyer,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFF59E0B),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                child: _envoi
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Text('Envoyer', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ]),
        ]),
      ),
    );
  }
}
