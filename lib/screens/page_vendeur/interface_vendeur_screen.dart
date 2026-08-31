import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../services/supabase_service.dart';
import 'nouvelle_annonce_screen.dart';
import '../page_acheteur/detail_produit_screen.dart';

class InterfaceVendeurScreen extends StatefulWidget {
  final bool isEmbedded;
  const InterfaceVendeurScreen({super.key, this.isEmbedded = false});

  @override
  State<InterfaceVendeurScreen> createState() => InterfaceVendeurScreenState();
}

class InterfaceVendeurScreenState extends State<InterfaceVendeurScreen>
    with SingleTickerProviderStateMixin {
  // ─── Couleurs (Design bleu-vert dégradé) ──────────────────────
  static const Color _teal = Color(0xFF00BFA5);
  static const Color _blue = Color(0xFF1A56DB);
  static const Color _surface = Color(0xFFF0F4FF);

  static const Color _green = Color(0xFF3B6D11);
  static const Color _green50 = Color(0xFFEAF3DE);
  static const Color _amber = Color(0xFF854F0B);
  static const Color _amber50 = Color(0xFFFAEEDA);
  static const Color _red = Color(0xFFA32D2D);
  static const Color _red50 = Color(0xFFFCEBEB);

  // ─── Navigation ───────────────────────────────────────────────
  int _ongletActif = 0;
  final List<String> _onglets = ['Tableau', 'Produits', 'Commandes', 'Promos'];

  late AnimationController _animController;
  late Animation<double> _fadeAnim;

  // ─── Données depuis Supabase ──────────────────────────────────
  bool _isLoading = true;
  String _shopId = '';
  Map<String, dynamic>? _shopDetails;
  List<Map<String, dynamic>> _produits = [];
  List<Map<String, dynamic>> _commandes = [];
  // Livraisons réelles (checkout → table livraisons)
  List<Map<String, dynamic>> _livraisons = [];
  List<Map<String, dynamic>> _promos = [];
  String _rechercheProduit = '';
  List<Map<String, dynamic>> _shopRatings = [];
  RealtimeChannel? _realtimeChannel;

  List<dynamic>? _parseArticlesList(dynamic rawArticles) {
    if (rawArticles == null) return null;
    if (rawArticles is List) return rawArticles;
    if (rawArticles is String) {
      final trimmed = rawArticles.trim();
      if (trimmed.startsWith('[') || trimmed.startsWith('{')) {
        try {
          final decoded = jsonDecode(trimmed);
          if (decoded is List) return decoded;
          if (decoded is Map) return [decoded];
        } catch (_) {}
      }
      if (trimmed.isNotEmpty) {
        return [
          {'name': trimmed, 'quantity': 1},
        ];
      }
    }
    if (rawArticles is Map) return [rawArticles];
    return null;
  }

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnim = CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _animController.forward();

    loadData();
    _subscribeToRealtime();
  }

  void _subscribeToRealtime() {
    final userId = SupabaseService.client.auth.currentUser?.id;
    if (userId == null) return;
    _realtimeChannel?.unsubscribe();
    _realtimeChannel = SupabaseService.client
        .channel('public:seller_dashboard_realtime')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'products',
          callback: (payload) {
            if (mounted) loadData(showLoading: false);
          },
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'livraisons',
          callback: (payload) {
            if (mounted) loadData(showLoading: false);
          },
        )
        .subscribe();
  }

  Future<void> _loadData() => loadData();

  Future<void> loadData({bool showLoading = true}) async {
    if (showLoading && mounted) setState(() => _isLoading = true);

    // 1. Récupérer l'utilisateur connecté
    final userId = SupabaseService.client.auth.currentUser?.id;
    print('═══════════════════════════════════════════');
    print('INTERFACE VENDEUR — _loadData');
    print('  userId courant = $userId');

    if (userId == null) {
      print('  ⚠️ Pas de user connecté !');
      if (mounted) setState(() => _isLoading = false);
      return;
    }

    String tempShopId = '';
    Map<String, dynamic>? tempShopDetails;
    List<Map<String, dynamic>> tempProduits = [];
    List<Map<String, dynamic>> tempCommandes = [];
    List<Map<String, dynamic>> tempLivraisons = [];
    List<Map<String, dynamic>> tempPromos = [];
    List<Map<String, dynamic>> tempRatings = [];

    // 2. Chercher LA boutique dont owner_id = userId
    try {
      final shops = await SupabaseService.client
          .from('shops')
          .select()
          .eq('owner_id', userId)
          .order('created_at', ascending: true);
      print('  Boutiques trouvées pour ce user: ${shops.length}');
      for (final s in shops) {
        print('    - id=${s['id']} name=${s['name']}');
      }
      if (shops.isNotEmpty) {
        tempShopDetails = shops[0];
        tempShopId = shops[0]['id'];
        print('  ✓ Boutique retenue: id=$tempShopId name=${shops[0]['name']}');
      } else {
        print('  ⚠️ Aucune boutique pour ce vendeur');
      }
    } catch (e) {
      print('  ❌ Erreur recherche boutique: $e');
    }

    // 3. Récupérer produits, commandes, promos liés à CETTE boutique
    if (tempShopId.isNotEmpty) {
      try {
        tempProduits = await SupabaseService.client
            .from('products')
            .select()
            .eq('shop_id', tempShopId)
            .order('created_at', ascending: false);
        print('  ✓ ${tempProduits.length} produit(s) pour shop=$tempShopId');
      } catch (e) {
        print('  ❌ Erreur produits: $e');
      }

      // ─── Charger les livraisons réelles (achats via checkout) ───
      try {
        final shopName = tempShopDetails?['name'] ?? '';
        final livQuery = SupabaseService.client.from('livraisons').select('*');

        final List<dynamic> rawLivs;
        if (shopName.isNotEmpty) {
          rawLivs = await livQuery
              .or('nom_boutique.eq.$tempShopId,nom_boutique.eq.$shopName')
              .order('created_at', ascending: false);
        } else {
          rawLivs = await livQuery
              .eq('nom_boutique', tempShopId)
              .order('created_at', ascending: false);
        }

        tempLivraisons = List<Map<String, dynamic>>.from(rawLivs);
        print('  ✓ ${tempLivraisons.length} livraison(s) pour cette boutique');
      } catch (e) {
        print('  ❌ Erreur livraisons boutique: $e');
      }

      try {
        final rawOrders = await SupabaseService.client
            .from('orders')
            .select()
            .eq('shop_id', tempShopId)
            .order('created_at', ascending: false);
        tempCommandes = List<Map<String, dynamic>>.from(rawOrders);
        print('  ✓ ${tempCommandes.length} commande(s) dans orders');
      } catch (e) {
        print('  ❌ Erreur commandes (table orders): $e');
      }

      // Unifier les livraisons dans la liste des commandes pour affichage complet
      final Map<String, Map<String, dynamic>> mapCmds = {};

      // 1. Ajouter d'abord les livraisons réelles (format normalisé)
      for (final l in tempLivraisons) {
        final id = l['id']?.toString() ?? '';
        if (id.isEmpty) continue;

        String st = l['statut']?.toString() ?? 'en_attente';
        if (st == 'en_attente')
          st = 'enAttente';
        else if (st == 'en_cours')
          st = 'acceptee';
        else if (st == 'livre')
          st = 'terminee';
        else if (st == 'refuse' || st == 'annule')
          st = 'refusee';

        final String rawNum = l['numero_commande']?.toString() ?? '';
        final String formattedNum = rawNum.isNotEmpty
            ? rawNum
            : (id.isNotEmpty
                  ? 'GD-${id.substring(0, id.length > 8 ? 8 : id.length).toUpperCase()}'
                  : '');

        mapCmds[id] = {
          'id': id,
          'numero_commande': formattedNum,
          'acheteur_nom': l['acheteur_nom'] ?? 'Client',
          'acheteur_tel':
              l['acheteur_tel'] ?? l['tel_recepteur'] ?? l['telephone'],
          'adresse_livraison':
              l['adresse_arrivee'] ?? l['adresse_livraison'] ?? 'Ouagadougou',
          'montant_total': l['montant_total'] ?? l['montant'] ?? 0,
          'statut': st,
          'articles': l['articles'] ?? l['nature_colis'],
          'nature_colis': l['nature_colis'],
          'code_pin': l['code_pin'] ?? l['code_confirmation'],
          'code_confirmation': l['code_confirmation'] ?? l['code_pin'],
          'created_at': l['created_at'],
        };
      }

      // 2. Ajouter les orders existantes si non présentes
      for (final o in tempCommandes) {
        final id = o['id']?.toString() ?? '';
        if (id.isNotEmpty && !mapCmds.containsKey(id)) {
          mapCmds[id] = o;
        }
      }

      tempCommandes = mapCmds.values.toList()
        ..sort(
          (a, b) => (b['created_at']?.toString() ?? '').compareTo(
            a['created_at']?.toString() ?? '',
          ),
        );

      try {
        tempPromos = await SupabaseService.client
            .from('promos')
            .select()
            .eq('shop_id', tempShopId)
            .order('created_at', ascending: false);
        print('  ✓ ${tempPromos.length} promo(s)');
      } catch (e) {
        tempPromos = [];
        print(
          '  ⚠️ Table promos indisponible ($e). Créez la table avec le script SQL.',
        );
      }

      try {
        final List<dynamic> ratingsRes = await SupabaseService.client
            .from('shop_ratings')
            .select('*, profiles:user_id(first_name, last_name, avatar_url)')
            .eq('shop_id', tempShopId)
            .order('created_at', ascending: false);
        tempRatings = List<Map<String, dynamic>>.from(ratingsRes);
        print('  ✓ ${tempRatings.length} avis client(s)');
      } catch (e) {
        print('  ❌ Erreur avis client: $e. Tentative brute...');
        try {
          final List<dynamic> ratingsRes = await SupabaseService.client
              .from('shop_ratings')
              .select()
              .eq('shop_id', tempShopId);
          tempRatings = List<Map<String, dynamic>>.from(ratingsRes);
        } catch (_) {}
      }
    }

    print('═══════════════════════════════════════════');

    if (mounted) {
      setState(() {
        _shopId = tempShopId;
        _shopDetails = tempShopDetails;
        _produits = tempProduits;
        _commandes = tempCommandes;
        _livraisons = tempLivraisons;
        _promos = tempPromos;
        _shopRatings = tempRatings;
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _realtimeChannel?.unsubscribe();
    _animController.dispose();
    super.dispose();
  }

  // ─── BUILD ────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: _teal));
    }

    final contentWidget = FadeTransition(
      opacity: _fadeAnim,
      child: Column(
        children: [
          if (!widget.isEmbedded) _buildTopBar(),
          _buildOnglets(),
          Expanded(
            child: RefreshIndicator(
              color: _teal,
              onRefresh: () => loadData(showLoading: false),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                child: _buildContenu(),
              ),
            ),
          ),
        ],
      ),
    );

    if (widget.isEmbedded) {
      return contentWidget;
    }

    return Scaffold(
      backgroundColor: _surface,
      body: SafeArea(child: contentWidget),
    );
  }

  // ─── TOP BAR ──────────────────────────────────────────────────
  Widget _buildTopBar() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [_teal, _blue],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back, size: 20, color: Colors.white),
            onPressed: () => Navigator.pop(context),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Ma boutique',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                Text(
                  _shopDetails?['name'] ?? 'Boutique sans nom',
                  style: const TextStyle(fontSize: 11, color: Colors.white70),
                ),
              ],
            ),
          ),
          const CircleAvatar(
            radius: 16,
            backgroundColor: Colors.white24,
            child: Icon(Icons.storefront, color: Colors.white, size: 16),
          ),
        ],
      ),
    );
  }

  // ─── ONGLETS ──────────────────────────────────────────────────
  Widget _buildOnglets() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: _surface,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: List.generate(_onglets.length, (i) {
            final actif = _ongletActif == i;
            return Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _ongletActif = i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    gradient: actif
                        ? const LinearGradient(
                            colors: [_teal, _blue],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          )
                        : null,
                    color: actif ? null : Colors.transparent,
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Text(
                    _onglets[i],
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: actif ? FontWeight.bold : FontWeight.normal,
                      color: actif ? Colors.white : Colors.grey,
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }

  // ─── CONTENU SELON ONGLET ─────────────────────────────────────
  Widget _buildContenu() {
    switch (_ongletActif) {
      case 0:
        return _buildTableau();
      case 1:
        return _buildProduits();
      case 2:
        return _buildCommandes();
      case 3:
        return _buildPromos();
      default:
        return _buildTableau();
    }
  }

  // ══════════════════════════════════════════════════════════════
  // ONGLET 1 — TABLEAU DE BORD  (statistiques réelles)
  // ══════════════════════════════════════════════════════════════
  Widget _buildTableau() {
    // ── Calculs réels depuis les données ──

    // CA depuis les stocks (méthode la plus fiable : initial_stock - stock) * prix
    int caStock = 0;
    for (final prod in _produits) {
      final int initStock = (prod['initial_stock'] as num?)?.toInt() ?? 0;
      final int curStock = (prod['stock'] as num?)?.toInt() ?? 0;
      final int prix = (prod['price'] as num?)?.toInt() ?? 0;
      final int vendu = (initStock > 0)
          ? (initStock - curStock).clamp(0, initStock)
          : 0;
      caStock += vendu * prix;
    }

    // CA depuis livraisons (achats réels via checkout)
    final int caLivraisons = _livraisons.fold(
      0,
      (sum, l) => sum + ((l['montant'] as num?)?.toInt() ?? 0),
    );

    // CA depuis orders (commandes avec articles JSON)
    final int caOrders = _commandes.fold(
      0,
      (sum, c) => sum + ((c['montant_total'] as num?)?.toInt() ?? 0),
    );

    // Prendre le CA le plus élevé (évite les doublons de comptage)
    final int ca = [
      caStock,
      caLivraisons + caOrders,
    ].reduce((a, b) => a > b ? a : b);

    final int nbTotal = _commandes.length + _livraisons.length;
    final int nbEnAttente =
        _commandes.where((c) => c['statut'] == 'enAttente').length +
        _livraisons.where((l) => l['statut'] == 'en_attente').length;
    final int nbAcceptees =
        _commandes.where((c) => c['statut'] == 'acceptee').length +
        _livraisons.where((l) => l['statut'] == 'en_cours').length;
    final int nbTerminees =
        _commandes
            .where((c) => (c['statut'] == 'terminee' || c['statut'] == 'livre'))
            .length +
        _livraisons.where((l) => l['statut'] == 'livre').length;
    final int nbRefusees =
        _commandes
            .where(
              (c) => (c['statut'] == 'refusee' || c['statut'] == 'annulee'),
            )
            .length +
        _livraisons
            .where((l) => (l['statut'] == 'annule' || l['statut'] == 'refuse'))
            .length;
    final double tauxAccept = nbTotal > 0
        ? (nbAcceptees + nbTerminees) / nbTotal
        : 0.0;

    // ── Calcul note moyenne boutique ──
    double noteMoyenne = 0.0;
    if (_shopRatings.isNotEmpty) {
      final double totalNotes = _shopRatings.fold(
        0.0,
        (sum, r) => sum + ((r['rating'] as num?)?.toDouble() ?? 0.0),
      );
      noteMoyenne = totalNotes / _shopRatings.length;
    } else {
      // Fallback sur la note globale de la boutique
      noteMoyenne = (_shopDetails?['rating'] as num?)?.toDouble() ?? 0.0;
    }

    // ── Produit le plus vendu : méthode 1 = différence de stock (la plus fiable) ──
    final Map<String, int> ventesParProduit = {};
    for (final prod in _produits) {
      final nom = prod['name']?.toString() ?? 'Inconnu';
      final int initStock = (prod['initial_stock'] as num?)?.toInt() ?? 0;
      final int curStock = (prod['stock'] as num?)?.toInt() ?? 0;
      final int vendu = (initStock > 0)
          ? (initStock - curStock).clamp(0, initStock)
          : 0;
      if (vendu > 0) ventesParProduit[nom] = vendu;
    }
    // Méthode 2 = livraisons (si stock non disponible)
    for (final l in _livraisons) {
      final natureColis = (l['nature_colis'] ?? '').toString();
      for (final prod in _produits) {
        final nom = prod['name']?.toString() ?? '';
        if (nom.isNotEmpty && natureColis.contains(nom)) {
          ventesParProduit[nom] = (ventesParProduit[nom] ?? 0) + 1;
        }
      }
    }
    // Méthode 3 = articles JSON des commandes orders (fallback)
    for (final c in _commandes) {
      final articles = _parseArticlesList(c['articles']);
      if (articles != null) {
        for (final a in articles) {
          if (a is Map) {
            final nom =
                a['name']?.toString() ?? a['nom']?.toString() ?? 'Inconnu';
            final qty =
                (a['quantity'] as num?)?.toInt() ??
                (a['quantite'] as num?)?.toInt() ??
                1;
            ventesParProduit[nom] = (ventesParProduit[nom] ?? 0) + qty;
          } else if (a is String) {
            ventesParProduit[a] = (ventesParProduit[a] ?? 0) + 1;
          }
        }
      }
    }
    final topProduit = ventesParProduit.isEmpty
        ? 'Aucune vente'
        : ventesParProduit.entries
              .reduce((a, b) => a.value > b.value ? a : b)
              .key;

    return Column(
      children: [
        // ── KPIs principaux ──
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: 1.8,
          children: [
            _kpiCard('Chiffre d\'affaires', '$ca F', '', true),
            _kpiCard('Commandes totales', '$nbTotal', '', true),
            _kpiCard(
              'Note boutique',
              noteMoyenne > 0
                  ? '${noteMoyenne.toStringAsFixed(1)} ⭐'
                  : 'Aucun avis',
              _shopRatings.isNotEmpty ? '${_shopRatings.length} avis' : 'sur 5',
              noteMoyenne >= 4.0,
            ),
            _kpiCard('En attente', '$nbEnAttente', '', nbEnAttente == 0),
          ],
        ),
        const SizedBox(height: 14),

        // ── Répartition des statuts ──
        _card(
          titre: '📊 Répartition des commandes',
          child: Column(
            children: [
              _barreStatut(
                'En attente',
                nbEnAttente,
                nbTotal,
                _amber,
                _amber50,
              ),
              _barreStatut('Acceptées', nbAcceptees, nbTotal, _blue, _surface),
              _barreStatut('Terminées', nbTerminees, nbTotal, _green, _green50),
              _barreStatut('Refusées', nbRefusees, nbTotal, _red, _red50),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // ── Taux d'acceptation et top produit ──
        Row(
          children: [
            Expanded(
              child: _miniStat(
                '✅ Taux d\'acceptation',
                '${(tauxAccept * 100).toStringAsFixed(0)}%',
                _green,
                _green50,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _miniStat('🏆 Top produit', topProduit, _blue, _surface),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // ── Dernières commandes en attente ──
        if (nbEnAttente > 0) ...[
          _card(
            titre: '🔔 En attente de traitement ($nbEnAttente)',
            child: Column(
              children: _commandes
                  .where((c) => c['statut'] == 'enAttente')
                  .take(3)
                  .map((c) {
                    String id = (c['id']?.toString() ?? '').substring(0, 8);
                    String acheteur = c['acheteur_nom'] ?? 'Inconnu';
                    String montant = '${c['montant_total'] ?? 0} F';
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: _amber,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '#$id — $acheteur',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(
                            montant,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: _blue,
                            ),
                          ),
                          const SizedBox(width: 6),
                          GestureDetector(
                            onTap: () => setState(() => _ongletActif = 2),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: _amber50,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Text(
                                'Traiter',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: _amber,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  })
                  .toList(),
            ),
          ),
          const SizedBox(height: 14),
        ],

        // ── Section Avis Clients ──
        _card(
          titre: '⭐ Avis & Commentaires (${_shopRatings.length})',
          child: _shopRatings.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Center(
                    child: Text(
                      'Aucun commentaire laissé pour le moment.',
                      style: TextStyle(color: Colors.grey[500], fontSize: 12),
                    ),
                  ),
                )
              : Column(
                  children: _shopRatings.take(5).map((r) {
                    final note = (r['rating'] as num?)?.toDouble() ?? 0.0;
                    final comm = r['comment'] ?? 'Pas de commentaire';
                    final date =
                        r['created_at']?.toString().substring(0, 10) ?? '';

                    // Résoudre le nom d'utilisateur
                    String auteur = 'Acheteur anonyme';
                    final prof = r['profiles'];
                    if (prof is Map) {
                      final fn = prof['first_name'] ?? '';
                      final ln = prof['last_name'] ?? '';
                      if (fn.isNotEmpty || ln.isNotEmpty) {
                        auteur = '$fn $ln'.trim();
                      }
                    }

                    return Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(color: Colors.grey.shade100),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                auteur,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                date,
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Colors.grey[500],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Row(
                                children: List.generate(5, (starIdx) {
                                  return Icon(
                                    starIdx < note
                                        ? Icons.star
                                        : Icons.star_border,
                                    size: 14,
                                    color: Colors.amber,
                                  );
                                }),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '${note.toStringAsFixed(0)} / 5',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Colors.grey[600],
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            comm,
                            style: const TextStyle(
                              fontSize: 11,
                              color: Colors.black87,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
        ),
      ],
    );
  }

  Widget _barreStatut(String label, int val, int total, Color color, Color bg) {
    final double pct = total > 0 ? val / total : 0.0;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          SizedBox(
            width: 80,
            child: Text(
              label,
              style: TextStyle(fontSize: 11, color: Colors.grey[600]),
            ),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: pct,
                minHeight: 8,
                backgroundColor: Colors.grey.shade200,
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '$val',
            style: TextStyle(
              fontSize: 11,
              color: color,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _miniStat(String label, String valeur, Color color, Color bg) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 10, color: Colors.grey[600])),
          const SizedBox(height: 6),
          Text(
            valeur,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: color,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _kpiCard(String label, String valeur, String sub, bool hausse) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: 11, color: Colors.grey[600])),
          Text(
            valeur,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: _blue,
            ),
          ),
          if (sub.isNotEmpty)
            Row(
              children: [
                Icon(
                  hausse ? Icons.arrow_upward : Icons.arrow_downward,
                  size: 11,
                  color: hausse ? _green : _red,
                ),
                const SizedBox(width: 2),
                Text(
                  sub,
                  style: TextStyle(fontSize: 11, color: hausse ? _green : _red),
                ),
              ],
            ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════
  // ONGLET 2 — PRODUITS
  // ══════════════════════════════════════════════════════════════
  Widget _buildProduits() {
    // ─── Calcul des compteurs de stock ───
    final int total = _produits.length;
    final int enRupture = _produits
        .where((p) => ((p['stock'] as num?)?.toInt() ?? 0) == 0)
        .length;
    final int stockFaible = _produits.where((p) {
      final s = (p['stock'] as num?)?.toInt() ?? 0;
      return s > 0 && s <= 5;
    }).length;

    // ─── Filtrer selon la recherche ───
    final query = _rechercheProduit.trim().toLowerCase();
    final produitsFiltres = _produits.where((p) {
      final nom = (p['name']?.toString() ?? '').toLowerCase();
      final cat = (p['category']?.toString() ?? '').toLowerCase();
      return nom.contains(query) || cat.contains(query);
    }).toList();

    return Column(
      children: [
        // ─── Ligne de résumé des stocks ───
        Row(
          children: [
            Expanded(child: _miniStatStock('Tous', '$total', _blue, _surface)),
            const SizedBox(width: 8),
            Expanded(
              child: _miniStatStock('Rupture', '$enRupture', _red, _red50),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _miniStatStock('Faible', '$stockFaible', _amber, _amber50),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // ─── Barre de Recherche ───
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.grey.shade200),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              const Icon(Icons.search, color: Colors.grey, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  onChanged: (val) => setState(() => _rechercheProduit = val),
                  decoration: const InputDecoration(
                    hintText: 'Rechercher un produit...',
                    border: InputBorder.none,
                    hintStyle: TextStyle(fontSize: 13, color: Colors.grey),
                  ),
                  style: const TextStyle(fontSize: 13),
                ),
              ),
              if (_rechercheProduit.isNotEmpty)
                IconButton(
                  icon: const Icon(Icons.clear, color: Colors.grey, size: 18),
                  onPressed: () => setState(() => _rechercheProduit = ''),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // ─── Carte principale de la liste ───
        _card(
          titre: 'Mes produits (${produitsFiltres.length})',
          action: _boutonAjouter('Ajouter', () async {
            await Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const NouvelleAnnonceScreen()),
            );
            _loadData();
          }),
          child: produitsFiltres.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Center(
                    child: Text(
                      _rechercheProduit.isNotEmpty
                          ? 'Aucun produit correspondant'
                          : 'Aucun produit enregistré.',
                      style: TextStyle(color: Colors.grey[500], fontSize: 12),
                    ),
                  ),
                )
              : Column(
                  children: produitsFiltres
                      .map((p) => _ligneProduit(p))
                      .toList(),
                ),
        ),
      ],
    );
  }

  Widget _miniStatStock(String title, String val, Color color, Color bg) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Column(
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 10,
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            val,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _ligneProduit(Map<String, dynamic> p) {
    int stock = (p['stock'] as num?)?.toInt() ?? 0;
    String nom = p['name'] ?? 'Sans nom';
    String categorie = p['category'] ?? 'Divers';
    String prix = '${p['price'] ?? 0} F';
    String id = p['id'].toString();
    String imageUrl = p['image_url'] ?? p['photo_url'] ?? '';

    String stockLabel;
    Color stockColor;
    Color stockBg;

    if (stock == 0) {
      stockLabel = 'Rupture';
      stockColor = _red;
      stockBg = _red50;
    } else if (stock <= 5) {
      stockLabel = 'Stock: $stock';
      stockColor = _amber;
      stockBg = _amber50;
    } else {
      stockLabel = 'Stock: $stock';
      stockColor = _green;
      stockBg = _green50;
    }

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Colors.grey.shade100)),
      ),
      child: Row(
        children: [
          // Image + Détails du produit rendus cliquables pour voir les stats
          Expanded(
            child: InkWell(
              onTap: () => _voirStatsProduit(p),
              borderRadius: BorderRadius.circular(8),
              child: Row(
                children: [
                  // Image du produit
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: _surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.grey.shade200),
                      image: SupabaseService.safeImageProvider(imageUrl) != null
                          ? DecorationImage(
                              image: SupabaseService.safeImageProvider(
                                imageUrl,
                              )!,
                              fit: BoxFit.cover,
                            )
                          : null,
                    ),
                    child: SupabaseService.safeImageProvider(imageUrl) == null
                        ? const Center(
                            child: Icon(
                              Icons.inventory_2,
                              color: _blue,
                              size: 20,
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(width: 12),

                  // Détails textuels
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          nom,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          categorie,
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.grey[500],
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          prix,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: _blue,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),

          // Ajustement rapide de stock
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Bouton Moins
              GestureDetector(
                onTap: () async {
                  if (stock > 0) {
                    final newStock = stock - 1;
                    setState(() {
                      p['stock'] = newStock;
                    });
                    try {
                      await SupabaseService.updateProduct(id, {
                        'stock': newStock,
                      });
                    } catch (e) {
                      _snack('Erreur mise à jour : $e', _red);
                    }
                  }
                },
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: const Icon(Icons.remove, size: 14, color: Colors.grey),
                ),
              ),
              const SizedBox(width: 6),

              // Badge quantité
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: stockBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  stockLabel,
                  style: TextStyle(
                    fontSize: 10,
                    color: stockColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 6),

              // Bouton Plus
              GestureDetector(
                onTap: () async {
                  final newStock = stock + 1;
                  setState(() {
                    p['stock'] = newStock;
                  });
                  try {
                    await SupabaseService.updateProduct(id, {
                      'stock': newStock,
                    });
                  } catch (e) {
                    _snack('Erreur mise à jour : $e', _red);
                  }
                },
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: const Icon(Icons.add, size: 14, color: Colors.grey),
                ),
              ),
            ],
          ),

          const SizedBox(width: 8),

          // Menu d'options (Modifier / Supprimer)
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, size: 18, color: Colors.grey),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
            onSelected: (val) {
              if (val == 'modifier') _dialogModifierProduit(p);
              if (val == 'supprimer')
                _confirmerSuppression(id, nom, 'produits');
            },
            itemBuilder: (_) => [
              const PopupMenuItem(
                value: 'modifier',
                child: Text('Modifier', style: TextStyle(fontSize: 13)),
              ),
              const PopupMenuItem(
                value: 'supprimer',
                child: Text(
                  'Supprimer',
                  style: TextStyle(fontSize: 13, color: Colors.red),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _voirStatsProduit(Map<String, dynamic> p) async {
    final String productId = p['id'].toString();
    final String nom = p['name'] ?? 'Sans nom';
    final String priceStr = '${p['price'] ?? 0}';
    final String category = p['category'] ?? 'Autre';
    final String description =
        p['description'] ?? 'Aucune description fournie.';
    final String imageUrl = p['image_url'] ?? p['photo_url'] ?? '';

    // Afficher un indicateur de chargement
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          const Center(child: CircularProgressIndicator(color: _teal)),
    );

    // ─── Requête directe Supabase pour données fraîches ───────────────────────
    int views = 0;
    int interets = 0;
    int quantiteVendue = 0;
    int caGenere = 0;

    try {
      // 1. Récupérer le produit frais (avec tous les champs à jour)
      final prodFrais = await SupabaseService.client
          .from('products')
          .select('views_count, likes_count, stock, initial_stock, price')
          .eq('id', productId)
          .maybeSingle();

      if (prodFrais != null) {
        views = (prodFrais['views_count'] as num?)?.toInt() ?? 0;
        interets = (prodFrais['likes_count'] as num?)?.toInt() ?? 0;

        final int prix = (prodFrais['price'] as num?)?.toInt() ?? 0;
        final int initStock =
            (prodFrais['initial_stock'] as num?)?.toInt() ?? 0;
        final int curStock = (prodFrais['stock'] as num?)?.toInt() ?? 0;

        print(
          '🔍 Produit $nom → price=$prix initStock=$initStock curStock=$curStock likes=$interets views=$views',
        );

        // Ventes = unités vendues depuis la création (méthode stock)
        if (initStock > 0) {
          quantiteVendue = (initStock - curStock).clamp(0, initStock);
          caGenere = quantiteVendue * prix;
          print('  → venteStock=$quantiteVendue caGenere=$caGenere');
        }
      }

      // 2. Si stock non disponible, chercher dans product_views (nombre de vues uniques)
      //    ET chercher dans livraisons par nom produit
      if (quantiteVendue == 0) {
        // Chercher toutes les livraisons livrées contenant ce produit
        final List<dynamic> livs = await SupabaseService.client
            .from('livraisons')
            .select('montant, nature_colis, statut')
            .neq('statut', 'annule');

        for (final l in livs) {
          final nature = (l['nature_colis'] ?? '').toString();
          if (nature.contains(nom)) {
            quantiteVendue += 1;
            caGenere += (l['montant'] as num?)?.toInt() ?? 0;
            print(
              '  → livraison trouvée: nature_colis=$nature montant=${l['montant']}',
            );
          }
        }
        print('  → ventesLivraisons=$quantiteVendue');
      }

      // 3. Fallback orders
      if (quantiteVendue == 0) {
        for (final c in _commandes) {
          final statut = c['statut'] ?? '';
          if (statut == 'terminee' ||
              statut == 'livre' ||
              statut == 'acceptee') {
            final articles = _parseArticlesList(c['articles']);
            if (articles != null) {
              for (final a in articles) {
                if (a is Map && (a['name'] == nom || a['nom'] == nom)) {
                  final int qty =
                      int.tryParse(a['quantity']?.toString() ?? '') ??
                      int.tryParse(a['quantite']?.toString() ?? '') ??
                      1;
                  quantiteVendue += qty;
                } else if (a is String && a == nom) {
                  quantiteVendue += 1;
                }
              }
            }
          }
        }
        if (quantiteVendue > 0) {
          caGenere = quantiteVendue * ((p['price'] as num?)?.toInt() ?? 0);
          print('  → ventesOrders=$quantiteVendue');
        }
      }
    } catch (e) {
      print('❌ Erreur _voirStatsProduit: $e');
    }

    // Fermer l'indicateur de chargement
    if (mounted) Navigator.of(context, rootNavigator: true).pop();

    showDialog(
      context: context,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // --- En-tête ---
              Row(
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: _surface,
                      borderRadius: BorderRadius.circular(10),
                      image: imageUrl.isNotEmpty
                          ? DecorationImage(
                              image: NetworkImage(imageUrl),
                              fit: BoxFit.cover,
                            )
                          : null,
                    ),
                    child: imageUrl.isEmpty
                        ? const Center(
                            child: Icon(
                              Icons.inventory_2,
                              color: _blue,
                              size: 28,
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          nom,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: _blue,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          category,
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey[600],
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '$priceStr F',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: _teal,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Divider(height: 24),

              // --- Section Statistiques ---
              const Text(
                '📈 Performances du produit',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: _blue,
                ),
              ),
              const SizedBox(height: 10),
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                childAspectRatio: 2.2,
                children: [
                  _statItem('👁️ Vues acheteurs', '$views'),
                  _statItem('❤️ Intérêts', '$interets'),
                  _statItem('🛒 Ventes totales', '$quantiteVendue u'),
                  _statItem('💰 Revenus générés', '$caGenere F'),
                ],
              ),
              const SizedBox(height: 16),

              // --- Description ---
              const Text(
                '📝 Description',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: _blue,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: _surface,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  description,
                  style: const TextStyle(fontSize: 11, height: 1.5),
                ),
              ),
              const SizedBox(height: 16),

              // --- Boutons d'Action ---
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _surface,
                        foregroundColor: _blue,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                          side: const BorderSide(color: _blue),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                      ),
                      onPressed: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => DetailProduitScreen(
                              productName: nom,
                              productPrice: priceStr,
                              category: category,
                              icon: Icons.inventory_2,
                              imageUrl: imageUrl,
                              productId: productId,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.visibility, size: 16),
                      label: const Text(
                        'Fiche Acheteur',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _blue,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 11),
                      ),
                      onPressed: () => Navigator.pop(context),
                      child: const Text(
                        'Fermer',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statItem(String label, String value) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(label, style: TextStyle(fontSize: 9, color: Colors.grey[600])),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: _blue,
            ),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════
  // ONGLET 3 — COMMANDES
  // ══════════════════════════════════════════════════════════════
  Widget _buildCommandes() {
    return _card(
      titre: 'Commandes reçues (${_commandes.length})',
      child: Column(
        children: _commandes.map((c) => _ligneCommandeComplete(c)).toList(),
      ),
    );
  }

  Widget _ligneCommandeComplete(Map<String, dynamic> c) {
    String numCmd = c['numero_commande']?.toString() ?? '';
    String orderId = c['id']?.toString() ?? '';
    String displayId = numCmd.isNotEmpty
        ? numCmd
        : (orderId.length > 8
              ? 'GD-${orderId.substring(0, 8).toUpperCase()}'
              : orderId);
    String acheteur = c['acheteur_nom'] ?? 'Inconnu';
    String statut = c['statut'] ?? 'enAttente';
    String prix = '${c['montant_total'] ?? 0} F';

    return Container(
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '#$displayId',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: _teal,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  acheteur,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              _badgeStatut(statut),
              const SizedBox(width: 8),
              Text(
                prix,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 6),
              GestureDetector(
                onTap: () => _voirDetailsCommande(c),
                child: Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: _surface,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Icon(Icons.info_outline, size: 16, color: _blue),
                ),
              ),
            ],
          ),
          // Actions rapides selon le statut de la commande
          if (statut == 'enAttente' || statut == 'acceptee') ...[
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (statut == 'enAttente') ...[
                  TextButton.icon(
                    onPressed: () async {
                      setState(() => _isLoading = true);
                      try {
                        await SupabaseService.client
                            .from('livraisons')
                            .update({'statut': 'refusee'})
                            .eq('id', orderId);
                        _snack('Commande refusée', _red);
                      } catch (e) {
                        _snack('Erreur: $e', _red);
                      }
                      _loadData();
                    },
                    icon: const Icon(Icons.close, size: 14, color: _red),
                    label: const Text(
                      'Refuser',
                      style: TextStyle(fontSize: 11, color: _red),
                    ),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      backgroundColor: _red50,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  TextButton.icon(
                    onPressed: () async {
                      setState(() => _isLoading = true);
                      try {
                        await SupabaseService.client
                            .from('livraisons')
                            .update({'statut': 'acceptee'})
                            .eq('id', orderId);
                        _snack('Commande acceptée !', _green);
                      } catch (e) {
                        _snack('Erreur: $e', _red);
                      }
                      _loadData();
                    },
                    icon: const Icon(
                      Icons.check,
                      size: 14,
                      color: Colors.white,
                    ),
                    label: const Text(
                      'Accepter',
                      style: TextStyle(fontSize: 11, color: Colors.white),
                    ),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      backgroundColor: _teal,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  ),
                ],
                if (statut == 'acceptee') ...[
                  TextButton.icon(
                    onPressed: () async {
                      setState(() => _isLoading = true);
                      try {
                        await SupabaseService.client
                            .from('livraisons')
                            .update({'statut': 'en_attente_recuperation'})
                            .eq('id', orderId);
                        _snack(
                          'Commande prête ! En attente de récupération par le livreur.',
                          _green,
                        );
                      } catch (e) {
                        _snack('Erreur: $e', _red);
                      }
                      _loadData();
                    },
                    icon: const Icon(
                      Icons.delivery_dining_rounded,
                      size: 14,
                      color: Colors.white,
                    ),
                    label: const Text(
                      'Prêt pour le livreur',
                      style: TextStyle(fontSize: 11, color: Colors.white),
                    ),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      backgroundColor: const Color(0xFF6366F1),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _badgeStatut(String statut) {
    Color color;
    Color bg;
    String label = statut;
    switch (statut) {
      case 'enAttente':
      case 'en_attente':
        color = _amber;
        bg = _amber50;
        label = 'En attente';
        break;
      case 'acceptee':
        color = _blue;
        bg = _surface;
        label = 'Acceptée';
        break;
      case 'en_attente_recuperation':
        color = const Color(0xFF6366F1);
        bg = const Color(0xFFEEF2FF);
        label = 'Attente livreur';
        break;
      case 'livreur_present':
        color = const Color(0xFF6366F1);
        bg = const Color(0xFFEEF2FF);
        label = 'Livreur sur place';
        break;
      case 'enCours':
      case 'en_cours':
        color = _blue;
        bg = _surface;
        label = 'En cours';
        break;
      case 'terminee':
      case 'livre':
        color = _green;
        bg = _green50;
        label = 'Remis / Terminé';
        break;
      case 'refusee':
        color = _red;
        bg = _red50;
        label = 'Refusée';
        break;
      case 'annulee':
      case 'annule':
        color = _red;
        bg = _red50;
        label = 'Annulée';
        break;
      default:
        color = Colors.grey;
        bg = Colors.grey.shade100;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          color: color,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════
  // ONGLET 4 — PROMOTIONS
  // ══════════════════════════════════════════════════════════════
  Widget _buildPromos() {
    if (_produits.isEmpty) {
      return _card(
        titre: 'Promotions sur vos produits',
        child: Center(
          child: Column(
            children: [
              const SizedBox(height: 24),
              Icon(
                Icons.local_offer_outlined,
                size: 48,
                color: Colors.grey.shade300,
              ),
              const SizedBox(height: 12),
              const Text(
                'Aucun produit trouvé.\nAjoutez des produits pour leur appliquer des promos.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey, fontSize: 13),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      );
    }

    final avecPromo = _produits.where((p) {
      final d = p['discount_percent'];
      return d != null && (d as num) > 0;
    }).length;

    return Column(
      children: [
        // Bannière informative
        Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFDC2626), Color(0xFFEA580C)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              const Text('🔥', style: TextStyle(fontSize: 28)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Gérer vos promotions',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      '$avecPromo produit(s) en promo sur ${_produits.length}',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Liste des produits
        _card(
          titre: 'Vos produits (${_produits.length})',
          child: Column(
            children: _produits.map((p) => _lignePromoSurProduit(p)).toList(),
          ),
        ),
      ],
    );
  }

  Widget _lignePromoSurProduit(Map<String, dynamic> p) {
    final String productId = p['id']?.toString() ?? '';
    final String nom = p['name'] ?? 'Produit sans nom';
    final int prix = (p['price'] as num?)?.toInt() ?? 0;
    final int? discountPercent = p['discount_percent'] != null
        ? (p['discount_percent'] as num).toInt()
        : null;
    final bool hasPromo = discountPercent != null && discountPercent > 0;
    final int prixReduit = hasPromo
        ? (prix * (1 - discountPercent / 100)).round()
        : prix;
    final String? imageUrl = p['image_url'];

    return GestureDetector(
      onTap: () => _dialogPromoSurProduit(p),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: hasPromo ? const Color(0xFFFFF7F7) : const Color(0xFFF9FAFB),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: hasPromo
                ? const Color(0xFFDC2626).withValues(alpha: 0.3)
                : Colors.grey.shade200,
            width: hasPromo ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            // Image produit
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                width: 52,
                height: 52,
                child: imageUrl != null && imageUrl.isNotEmpty
                    ? Image.network(
                        imageUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          color: Colors.grey.shade100,
                          child: const Icon(
                            Icons.shopping_bag_outlined,
                            color: Colors.grey,
                            size: 24,
                          ),
                        ),
                      )
                    : Container(
                        color: Colors.grey.shade100,
                        child: const Icon(
                          Icons.shopping_bag_outlined,
                          color: Colors.grey,
                          size: 24,
                        ),
                      ),
              ),
            ),
            const SizedBox(width: 12),

            // Infos produit
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    nom,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  if (hasPromo)
                    Row(
                      children: [
                        Text(
                          '$prix FCFA',
                          style: const TextStyle(
                            fontSize: 11,
                            color: Colors.grey,
                            decoration: TextDecoration.lineThrough,
                            decorationColor: Color(0xFFDC2626),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '$prixReduit FCFA',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFFDC2626),
                          ),
                        ),
                      ],
                    )
                  else
                    Text(
                      '$prix FCFA',
                      style: const TextStyle(
                        fontSize: 12,
                        color: _blue,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                ],
              ),
            ),

            // Badge promo ou bouton
            if (hasPromo)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFDC2626), Color(0xFFEA580C)],
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '-$discountPercent%',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              )
            else
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  '+ Promo',
                  style: TextStyle(
                    color: Colors.grey,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right, color: Colors.grey, size: 16),
          ],
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════
  // DIALOGS
  // ══════════════════════════════════════════════════════════════

  void _voirDetailsCommande(Map<String, dynamic> c) {
    final String numCmd = c['numero_commande']?.toString() ?? '';
    final String orderId = c['id']?.toString() ?? '';
    final String displayId = numCmd.isNotEmpty
        ? numCmd
        : (orderId.length > 8
              ? 'GD-${orderId.substring(0, 8).toUpperCase()}'
              : orderId);
    final String acheteur =
        c['acheteur_nom'] ?? c['nom_acheteur'] ?? c['acheteur'] ?? 'Inconnu';
    final String statut = c['statut'] ?? 'enAttente';
    final int montant =
        (c['montant_total'] as num?)?.toInt() ??
        (c['montant'] as num?)?.toInt() ??
        0;
    final String telephone =
        c['acheteur_phone'] ??
        c['phone'] ??
        c['tel'] ??
        c['acheteur_tel'] ??
        'Non renseigné';
    final String adresse =
        c['adresse_livraison'] ??
        c['delivery_address'] ??
        c['adresse_arrivee'] ??
        c['adresse'] ??
        'Non renseignée';
    final String createdAt = (() {
      final raw = c['created_at']?.toString() ?? '';
      return raw.length >= 16 ? raw.substring(0, 16).replaceAll('T', ' ') : raw;
    })();

    // ── Résolution des articles selon le format stocké en base ──
    // Format 1: JSON list dans 'articles'  → [{"name":..,"quantity":..,"price":..}]
    // Format 2: Texte dans 'nature_colis'  → "Produit A, Produit B x2"
    // Format 3: JSON stringifié            → "[{...}]"
    List<Map<String, dynamic>> articlesStrucutres = [];
    List<String> articlesTexte = [];

    dynamic rawArticles = c['articles'] ?? c['items'] ?? c['produits'];
    String natureColis =
        c['nature_colis']?.toString() ?? c['nature']?.toString() ?? '';

    if (rawArticles is List && rawArticles.isNotEmpty) {
      for (final a in rawArticles) {
        if (a is Map<String, dynamic>) {
          articlesStrucutres.add(a);
        } else if (a is Map) {
          articlesStrucutres.add(Map<String, dynamic>.from(a));
        } else if (a is String) {
          articlesTexte.add(a);
        }
      }
    } else if (rawArticles is String && rawArticles.trim().isNotEmpty) {
      final parsed = rawArticles.trim();
      if (parsed.startsWith('[')) {
        try {
          final decoded = jsonDecode(parsed) as List;
          for (final a in decoded) {
            if (a is Map) articlesStrucutres.add(Map<String, dynamic>.from(a));
          }
        } catch (_) {
          articlesTexte.addAll(
            parsed.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty),
          );
        }
      } else {
        articlesTexte.addAll(
          parsed.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty),
        );
      }
    }

    // Fallback : nature_colis
    if (articlesStrucutres.isEmpty &&
        articlesTexte.isEmpty &&
        natureColis.isNotEmpty) {
      articlesTexte = natureColis
          .split(',')
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList();
    }

    showDialog(
      context: context,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // ── En-tête ──
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [_teal, _blue]),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.receipt_long,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Commande #$displayId',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: _blue,
                          ),
                        ),
                        if (createdAt.isNotEmpty)
                          Text(
                            createdAt,
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey[500],
                            ),
                          ),
                      ],
                    ),
                  ),
                  _badgeStatut(statut),
                ],
              ),
              const Divider(height: 24),

              // ── Identification Commande ──
              _detailSection('🔍 Identification commande', [
                _detailRow('N° Commande', displayId),
              ]),
              const SizedBox(height: 14),

              // ── Acheteur ──
              _detailSection('👤 Acheteur', [
                _detailRow('Nom', acheteur),
                _detailRow('Téléphone', telephone),
                _detailRow('Adresse livraison', adresse),
              ]),
              const SizedBox(height: 14),

              // ── Articles ──
              const Text(
                '🛍️ Articles commandés',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: _blue,
                ),
              ),
              const SizedBox(height: 8),
              if (articlesStrucutres.isEmpty && articlesTexte.isEmpty)
                Text(
                  'Aucun article enregistré.',
                  style: TextStyle(color: Colors.grey[500], fontSize: 12),
                )
              else ...[
                // Articles structurés
                ...articlesStrucutres.map((a) {
                  final nom = a['name'] ?? a['nom'] ?? 'Produit';
                  final qty =
                      (a['quantity'] ?? a['quantite'] as num?)?.toInt() ?? 1;
                  final price = (a['price'] ?? a['prix'] as num?)?.toInt() ?? 0;
                  final total = qty * price;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: _surface,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.circle, size: 8, color: _teal),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                nom,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                'Qté: $qty × $price F',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.grey[600],
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          '$total F',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: _blue,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
                // Articles texte (format nature_colis)
                ...articlesTexte.map((text) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: _surface,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.circle, size: 8, color: _teal),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            text,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
              const Divider(height: 20),

              // ── Total ──
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'TOTAL',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    '$montant F',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: _teal,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // ── Bouton fermer ──
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _blue,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  onPressed: () => Navigator.pop(context),
                  child: const Text(
                    'Fermer',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _detailSection(String titre, List<Widget> rows) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          titre,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: _blue,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: _surface,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(children: rows),
        ),
      ],
    );
  }

  Widget _detailRow(String label, String valeur) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 90,
            child: Text(
              label,
              style: TextStyle(fontSize: 11, color: Colors.grey[600]),
            ),
          ),
          Expanded(
            child: Text(
              valeur,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  void _dialogAjouterProduit() {
    final nomCtrl = TextEditingController();
    final prixCtrl = TextEditingController();
    final stockCtrl = TextEditingController();
    String categorie = 'Textile';

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text(
          'Nouveau produit',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        content: StatefulBuilder(
          builder: (ctx, setStateDialog) => SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _dialogField(nomCtrl, 'Nom du produit'),
                const SizedBox(height: 10),
                _dialogField(
                  prixCtrl,
                  'Prix (ex: 4500)',
                  type: TextInputType.number,
                ),
                const SizedBox(height: 10),
                _dialogField(
                  stockCtrl,
                  'Stock initial',
                  type: TextInputType.number,
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: categorie,
                  decoration: _inputDeco('Catégorie'),
                  items: ['Textile', 'Vêtements', 'Aliments', 'Habitation']
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (val) => setStateDialog(() => categorie = val!),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: _teal),
            onPressed: () async {
              if (nomCtrl.text.isNotEmpty && prixCtrl.text.isNotEmpty) {
                Navigator.pop(context);
                setState(() => _isLoading = true);
                await SupabaseService.addAnnonce({
                  'shop_id': _shopId,
                  'name': nomCtrl.text,
                  'price': int.tryParse(prixCtrl.text) ?? 0,
                  'stock': int.tryParse(stockCtrl.text) ?? 0,
                  'category': categorie,
                });
                _snack('Annonce soumise pour validation !', _green);
                _loadData();
              }
            },
            child: const Text('Ajouter', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _dialogModifierProduit(Map<String, dynamic> p) {
    final nomCtrl = TextEditingController(text: p['name']);
    final prixCtrl = TextEditingController(text: p['price']?.toString() ?? '');
    final stockCtrl = TextEditingController(text: p['stock']?.toString() ?? '');

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text(
          'Modifier produit',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _dialogField(nomCtrl, 'Nom du produit'),
              const SizedBox(height: 10),
              _dialogField(prixCtrl, 'Prix', type: TextInputType.number),
              const SizedBox(height: 10),
              _dialogField(stockCtrl, 'Stock', type: TextInputType.number),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: _blue),
            onPressed: () async {
              Navigator.pop(context);
              setState(() => _isLoading = true);
              await SupabaseService.updateProduct(p['id'].toString(), {
                'name': nomCtrl.text,
                'price': int.tryParse(prixCtrl.text) ?? p['price'],
                'stock': int.tryParse(stockCtrl.text) ?? p['stock'],
              });
              _snack('Produit modifié !', _blue);
              _loadData();
            },
            child: const Text(
              'Sauvegarder',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  void _confirmerSuppression(String id, String nom, String type) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text(
          'Supprimer',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        content: Text('Voulez-vous supprimer "$nom" ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: _red),
            onPressed: () async {
              Navigator.pop(context);
              setState(() => _isLoading = true);
              if (type == 'produits') {
                await SupabaseService.deleteProduct(id);
              } else {
                await SupabaseService.deletePromo(id);
              }
              _snack('$nom supprimé.', _red);
              _loadData();
            },
            child: const Text(
              'Supprimer',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  /// Dialog pour appliquer ou modifier une promo sur UN produit spécifique
  void _dialogPromoSurProduit(Map<String, dynamic> produit) {
    final String productId = produit['id']?.toString() ?? '';
    final String nom = produit['name'] ?? 'Produit';
    final int prix = (produit['price'] as num?)?.toInt() ?? 0;
    final int currentDiscount = produit['discount_percent'] != null
        ? (produit['discount_percent'] as num).toInt()
        : 0;
    final bool hasPromo = currentDiscount > 0;

    final discountCtrl = TextEditingController(
      text: hasPromo ? currentDiscount.toString() : '',
    );
    int previewDiscount = currentDiscount;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Container(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
            top: 24,
            left: 24,
            right: 24,
          ),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Handle
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Titre
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFDC2626), Color(0xFFEA580C)],
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Text('🔥', style: TextStyle(fontSize: 18)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Promo sur ce produit',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: _blue,
                          ),
                        ),
                        Text(
                          nom,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.grey,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Prévisualisation du prix
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: previewDiscount > 0
                      ? const Color(0xFFFFF7F7)
                      : const Color(0xFFF0F4FF),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: previewDiscount > 0
                        ? const Color(0xFFDC2626).withValues(alpha: 0.3)
                        : const Color(0xFF1A56DB).withValues(alpha: 0.2),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Aperçu du prix',
                            style: TextStyle(fontSize: 11, color: Colors.grey),
                          ),
                          const SizedBox(height: 4),
                          if (previewDiscount > 0) ...[
                            Text(
                              '$prix FCFA',
                              style: const TextStyle(
                                fontSize: 13,
                                color: Colors.grey,
                                decoration: TextDecoration.lineThrough,
                                decorationColor: Color(0xFFDC2626),
                              ),
                            ),
                            Text(
                              '${(prix * (1 - previewDiscount / 100)).round()} FCFA',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFFDC2626),
                              ),
                            ),
                            Text(
                              'Vous économisez : ${prix - (prix * (1 - previewDiscount / 100)).round()} FCFA (-$previewDiscount%)',
                              style: const TextStyle(
                                fontSize: 11,
                                color: Color(0xFF16A34A),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ] else
                            Text(
                              '$prix FCFA',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: _blue,
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (previewDiscount > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFDC2626), Color(0xFFEA580C)],
                          ),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '-$previewDiscount%',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Champ % réduction
              const Text(
                '«Taux de réduction (%)»',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: _blue,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: discountCtrl,
                keyboardType: TextInputType.number,
                decoration: _inputDeco('Ex: 15 pour une réduction de -15%')
                    .copyWith(
                      prefixIcon: const Icon(
                        Icons.percent,
                        color: Color(0xFFDC2626),
                        size: 18,
                      ),
                      suffixText: '%',
                    ),
                onChanged: (val) {
                  final v = int.tryParse(val) ?? 0;
                  setModal(() => previewDiscount = v.clamp(0, 100));
                },
              ),
              const SizedBox(height: 6),
              const Text(
                'Laissez vide ou mettez 0 pour supprimer la promo.',
                style: TextStyle(fontSize: 11, color: Colors.grey),
              ),
              const SizedBox(height: 20),

              // Boutons
              Row(
                children: [
                  if (hasPromo)
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(
                          Icons.delete_outline,
                          size: 16,
                          color: Colors.red,
                        ),
                        label: const Text(
                          'Supprimer promo',
                          style: TextStyle(color: Colors.red, fontSize: 12),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Colors.red),
                        ),
                        onPressed: () async {
                          Navigator.pop(ctx);
                          await _appliquerPromoSurProduit(productId, null);
                        },
                      ),
                    ),
                  if (hasPromo) const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.check, size: 16),
                      label: const Text(
                        'Appliquer',
                        style: TextStyle(fontSize: 13),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFDC2626),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      onPressed: () async {
                        final v = int.tryParse(discountCtrl.text);
                        Navigator.pop(ctx);
                        await _appliquerPromoSurProduit(
                          productId,
                          (v != null && v > 0 && v <= 100) ? v : null,
                        );
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Met à jour discount_percent dans la table products
  Future<void> _appliquerPromoSurProduit(String productId, int? percent) async {
    try {
      await SupabaseService.client
          .from('products')
          .update({'discount_percent': percent})
          .eq('id', productId);
      _snack(
        percent != null && percent > 0
            ? 'Promo de -$percent% appliquée !'
            : 'Promo supprimée.',
        percent != null && percent > 0 ? const Color(0xFFDC2626) : _green,
      );
      _loadData();
    } catch (e) {
      _snack('Erreur : $e', _red);
    }
  }

  // ══════════════════════════════════════════════════════════════
  // HELPERS
  // ══════════════════════════════════════════════════════════════
  Widget _card({required String titre, required Widget child, Widget? action}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                titre,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: _blue,
                ),
              ),
              if (action != null) action,
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  Widget _boutonAjouter(String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [_teal, _blue]),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          '+ $label',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  TextField _dialogField(
    TextEditingController ctrl,
    String hint, {
    TextInputType type = TextInputType.text,
  }) {
    return TextField(
      controller: ctrl,
      keyboardType: type,
      decoration: _inputDeco(hint),
      style: const TextStyle(fontSize: 13),
    );
  }

  InputDecoration _inputDeco(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(fontSize: 13, color: Colors.grey[400]),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Colors.grey),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: _blue, width: 1.5),
      ),
    );
  }

  void _snack(String msg, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        duration: const Duration(seconds: 2),
      ),
    );
  }
}
