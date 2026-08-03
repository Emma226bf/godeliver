import 'package:flutter/material.dart';
import '../../services/supabase_service.dart';
import 'nouvelle_annonce_screen.dart';

class InterfaceVendeurScreen extends StatefulWidget {
  const InterfaceVendeurScreen({super.key});

  @override
  State<InterfaceVendeurScreen> createState() => _InterfaceVendeurScreenState();
}

class _InterfaceVendeurScreenState extends State<InterfaceVendeurScreen>
    with SingleTickerProviderStateMixin {
  // ─── Couleurs (Design bleu-vert dégradé) ──────────────────────
  static const Color _teal      = Color(0xFF00BFA5);
  static const Color _blue      = Color(0xFF1A56DB);
  static const Color _surface   = Color(0xFFF0F4FF);
  
  static const Color _green     = Color(0xFF3B6D11);
  static const Color _green50   = Color(0xFFEAF3DE);
  static const Color _amber     = Color(0xFF854F0B);
  static const Color _amber50   = Color(0xFFFAEEDA);
  static const Color _red       = Color(0xFFA32D2D);
  static const Color _red50     = Color(0xFFFCEBEB);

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
  List<Map<String, dynamic>> _promos = [];

  // ─── Stats catégories ─────────────────────────────────────────
  final List<Map<String, dynamic>> _statsCategories = [
    {'label': 'Textile',    'pct': 0.72},
    {'label': 'Vêtements',  'pct': 0.55},
    {'label': 'Aliments',   'pct': 0.38},
    {'label': 'Habitation', 'pct': 0.20},
  ];

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnim = CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _animController.forward();
    
    _loadData();
  }
  
  Future<void> _loadData() async {
    setState(() => _isLoading = true);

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
    List<Map<String, dynamic>> tempPromos = [];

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

      try {
        tempCommandes = await SupabaseService.client
            .from('orders')
            .select()
            .eq('shop_id', tempShopId)
            .order('created_at', ascending: false);
        print('  ✓ ${tempCommandes.length} commande(s)');
      } catch (e) {
        print('  ❌ Erreur commandes (table orders manquante ou shop_id absent?): $e');
      }

      try {
        tempPromos = await SupabaseService.client
            .from('promos')
            .select()
            .eq('shop_id', tempShopId)
            .order('created_at', ascending: false);
        print('  ✓ ${tempPromos.length} promo(s)');
      } catch (e) {
        print('  ❌ Erreur promos (table promos manquante?): $e');
      }
    }

    print('═══════════════════════════════════════════');

    if (mounted) {
      setState(() {
        _shopId = tempShopId;
        _shopDetails = tempShopDetails;
        _produits = tempProduits;
        _commandes = tempCommandes;
        _promos = tempPromos;
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  // ─── BUILD ────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _surface,
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator(color: _teal))
        : FadeTransition(
            opacity: _fadeAnim,
            child: SafeArea(
              child: Column(
                children: [
                  _buildTopBar(),
                  _buildOnglets(),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      physics: const BouncingScrollPhysics(),
                      child: _buildContenu(),
                    ),
                  ),
                ],
              ),
            ),
          ),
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
                const Text('Ma boutique',
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Colors.white)),
                Text(_shopDetails?['name'] ?? 'Boutique sans nom',
                    style: const TextStyle(
                        fontSize: 11, color: Colors.white70)),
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
                    gradient: actif ? const LinearGradient(
                      colors: [_teal, _blue],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ) : null,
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
      case 0: return _buildTableau();
      case 1: return _buildProduits();
      case 2: return _buildCommandes();
      case 3: return _buildPromos();
      default: return _buildTableau();
    }
  }

  // ══════════════════════════════════════════════════════════════
  // ONGLET 1 — TABLEAU DE BORD
  // ══════════════════════════════════════════════════════════════
  Widget _buildTableau() {
    // Calcul simple pour la démo
    int ca = _commandes.fold(0, (sum, c) => sum + ((c['montant_total'] as int?) ?? 0));
    
    return Column(
      children: [
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: 1.8,
          children: [
            _kpiCard('Ventes globales', '${ca} F', '', true),
            _kpiCard('Commandes', '${_commandes.length}', '', true),
            _kpiCard('Produits actifs','${_produits.length}', '', false),
            _kpiCard('Note boutique',  '4.7 ⭐',   'sur 5', true),
          ],
        ),
        const SizedBox(height: 14),
        _card(
          titre: 'Ventes par catégorie',
          child: Column(
            children: _statsCategories.map((s) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    SizedBox(
                      width: 72,
                      child: Text(s['label'] as String,
                          style: TextStyle(fontSize: 12, color: Colors.grey[600])),
                    ),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: s['pct'] as double,
                          minHeight: 8,
                          backgroundColor: Colors.grey.shade200,
                          valueColor: const AlwaysStoppedAnimation<Color>(_teal),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${((s['pct'] as double) * 100).toInt()}%',
                      style: const TextStyle(fontSize: 11, color: _blue, fontWeight: FontWeight.bold),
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
          Text(valeur, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: _blue)),
          if(sub.isNotEmpty)
          Row(
            children: [
              Icon(
                hausse ? Icons.arrow_upward : Icons.arrow_downward,
                size: 11,
                color: hausse ? _green : _red,
              ),
              const SizedBox(width: 2),
              Text(sub, style: TextStyle(fontSize: 11, color: hausse ? _green : _red)),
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
    return _card(
      titre: 'Mes produits (${_produits.length})',
      action: _boutonAjouter('Ajouter', () async {
        await Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const NouvelleAnnonceScreen()),
        );
        _loadData();
      }),
      child: Column(
        children: _produits.map((p) => _ligneProduit(p)).toList(),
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
      stockLabel = 'Stock: ';
      stockColor = _amber;
      stockBg = _amber50;
    } else {
      stockLabel = 'Stock: ';
      stockColor = _green;
      stockBg = _green50;
    }

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: Colors.grey.shade100))),
      child: Row(
        children: [
          Container(
            width: 45,
            height: 45,
            decoration: BoxDecoration(
              color: _surface, 
              borderRadius: BorderRadius.circular(8),
              image: imageUrl.isNotEmpty 
                ? DecorationImage(image: NetworkImage(imageUrl), fit: BoxFit.cover)
                : null,
            ),
            child: imageUrl.isEmpty ? const Center(child: Icon(Icons.inventory_2, color: _blue, size: 20)) : null,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(nom, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
                Text(categorie, style: TextStyle(fontSize: 11, color: Colors.grey[600])),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            decoration: BoxDecoration(color: stockBg, borderRadius: BorderRadius.circular(10)),
            child: Text(stockLabel, style: TextStyle(fontSize: 10, color: stockColor, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(width: 6),
          Text(prix, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: _blue)),
          const SizedBox(width: 6),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, size: 18, color: Colors.grey),
            onSelected: (val) {
              if (val == 'modifier') _dialogModifierProduit(p);
              if (val == 'supprimer') _confirmerSuppression(id, nom, 'produits');
            },
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'modifier', child: Text('Modifier', style: TextStyle(fontSize: 13))),
              const PopupMenuItem(value: 'supprimer', child: Text('Supprimer', style: TextStyle(fontSize: 13, color: Colors.red))),
            ],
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
    String id = c['id']?.toString() ?? 'N/A';
    if (id.length > 8) id = id.substring(0, 8);
    String acheteur = c['acheteur_nom'] ?? 'Inconnu';
    String statut = c['statut'] ?? 'enAttente';
    String prix = '${c['montant_total'] ?? 0} F';

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: Colors.grey.shade100))),
      child: Row(
        children: [
          Text('#$id', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: _teal)),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(acheteur, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          _badgeStatut(statut),
          const SizedBox(width: 8),
          Text(prix, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _badgeStatut(String statut) {
    Color color;
    Color bg;
    switch (statut) {
      case 'enAttente': color = _amber; bg = _amber50; break;
      case 'acceptee':  color = _blue; bg = _surface; break;
      case 'enCours':   color = _blue; bg = _surface; break;
      case 'terminee':  color = _green; bg = _green50; break;
      case 'livre':     color = _green; bg = _green50; break;
      case 'refusee':   color = _red; bg = _red50; break;
      case 'annulee':   color = _red; bg = _red50; break;
      default:          color = Colors.grey; bg = Colors.grey.shade100;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
      child: Text(statut, style: TextStyle(fontSize: 10, color: color, fontWeight: FontWeight.bold)),
    );
  }

  // ══════════════════════════════════════════════════════════════
  // ONGLET 4 — PROMOTIONS
  // ══════════════════════════════════════════════════════════════
  Widget _buildPromos() {
    return _card(
      titre: 'Promotions (${_promos.length})',
      action: _boutonAjouter('Créer', () => _dialogCreerPromo()),
      child: Column(
        children: _promos.map((p) => _lignePromo(p)).toList(),
      ),
    );
  }

  Widget _lignePromo(Map<String, dynamic> p) {
    String id = p['id'].toString();
    String titre = p['titre'] ?? '';
    String description = p['description'] ?? '';
    bool active = p['active'] ?? true;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: Colors.grey.shade100))),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(titre, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                const SizedBox(height: 2),
                Text(description, style: TextStyle(fontSize: 11, color: Colors.grey[600])),
              ],
            ),
          ),
          Switch(
            value: active,
            activeColor: _teal,
            onChanged: (val) async {
              await SupabaseService.updatePromo(id, {'active': val});
              _loadData();
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete, color: Colors.red, size: 18),
            onPressed: () => _confirmerSuppression(id, titre, 'promos'),
          )
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════
  // DIALOGS
  // ══════════════════════════════════════════════════════════════

  void _dialogAjouterProduit() {
    final nomCtrl   = TextEditingController();
    final prixCtrl  = TextEditingController();
    final stockCtrl = TextEditingController();
    String categorie = 'Textile';

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Nouveau produit', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        content: StatefulBuilder(
          builder: (ctx, setStateDialog) => SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _dialogField(nomCtrl, 'Nom du produit'),
                const SizedBox(height: 10),
                _dialogField(prixCtrl, 'Prix (ex: 4500)', type: TextInputType.number),
                const SizedBox(height: 10),
                _dialogField(stockCtrl, 'Stock initial', type: TextInputType.number),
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
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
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
    final nomCtrl   = TextEditingController(text: p['name']);
    final prixCtrl  = TextEditingController(text: p['price']?.toString() ?? '');
    final stockCtrl = TextEditingController(text: p['stock']?.toString() ?? '');

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Modifier produit', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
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
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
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
            child: const Text('Sauvegarder', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _confirmerSuppression(String id, String nom, String type) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Supprimer', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        content: Text('Voulez-vous supprimer "$nom" ?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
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
            child: const Text('Supprimer', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _dialogCreerPromo() {
    final titreCtrl = TextEditingController();
    final descCtrl  = TextEditingController();

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Nouvelle promotion', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _dialogField(titreCtrl, 'Titre (ex: -20% Textile)'),
            const SizedBox(height: 10),
            _dialogField(descCtrl, 'Description'),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: _teal),
            onPressed: () async {
              if (titreCtrl.text.isNotEmpty) {
                Navigator.pop(context);
                setState(() => _isLoading = true);
                await SupabaseService.addPromo({
                  'shop_id': _shopId,
                  'titre': titreCtrl.text,
                  'description': descCtrl.text,
                  'active': true,
                });
                _snack('Promotion créée !', _green);
                _loadData();
              }
            },
            child: const Text('Créer', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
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
              Text(titre, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: _blue)),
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
        child: Text('+ $label', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
      ),
    );
  }

  TextField _dialogField(TextEditingController ctrl, String hint, {TextInputType type = TextInputType.text}) {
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
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Colors.grey)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: _blue, width: 1.5)),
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
