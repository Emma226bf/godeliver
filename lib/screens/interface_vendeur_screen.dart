import 'package:flutter/material.dart';

// ─── Modèles ───────────────────────────────────────────────────────────────
class ProduitVendeur {
  final String id;
  final String nom;
  final String categorie;
  final String prix;
  final String emoji;
  int stock;

  ProduitVendeur({
    required this.id,
    required this.nom,
    required this.categorie,
    required this.prix,
    required this.emoji,
    required this.stock,
  });
}

class CommandeVendeur {
  final String id;
  final String produit;
  final String client;
  final String prix;
  String statut;

  CommandeVendeur({
    required this.id,
    required this.produit,
    required this.client,
    required this.prix,
    required this.statut,
  });
}

class PromoVendeur {
  final String titre;
  final String description;
  bool active;

  PromoVendeur({
    required this.titre,
    required this.description,
    required this.active,
  });
}

// ─── Écran principal ───────────────────────────────────────────────────────
class InterfaceVendeurScreen extends StatefulWidget {
  const InterfaceVendeurScreen({super.key});

  @override
  State<InterfaceVendeurScreen> createState() => _InterfaceVendeurScreenState();
}

class _InterfaceVendeurScreenState extends State<InterfaceVendeurScreen>
    with SingleTickerProviderStateMixin {
  // ─── Couleurs ─────────────────────────────────────────────────
  static const Color _primary   = Color(0xFF185FA5);
  static const Color _blue50    = Color(0xFFE6F1FB);
  static const Color _green     = Color(0xFF3B6D11);
  static const Color _green50   = Color(0xFFEAF3DE);
  static const Color _amber     = Color(0xFF854F0B);
  static const Color _amber50   = Color(0xFFFAEEDA);
  static const Color _red       = Color(0xFFA32D2D);
  static const Color _red50     = Color(0xFFFCEBEB);
  static const Color _surface   = Color(0xFFF4F7FB);

  // ─── Navigation ───────────────────────────────────────────────
  int _ongletActif = 0;
  final List<String> _onglets = ['Tableau', 'Produits', 'Commandes', 'Promos'];

  late AnimationController _animController;
  late Animation<double> _fadeAnim;

  // ─── Données produits ─────────────────────────────────────────
  final List<ProduitVendeur> _produits = [
    ProduitVendeur(id: 'P1', nom: 'Faso Danfani',     categorie: 'Textile',    prix: '4 500 F/m',  emoji: '🧵', stock: 24),
    ProduitVendeur(id: 'P2', nom: 'Robe en laine',    categorie: 'Vêtements',  prix: '3 000 F',    emoji: '👗', stock: 3),
    ProduitVendeur(id: 'P3', nom: 'Foutou banane',    categorie: 'Aliments',   prix: '2 000 F',    emoji: '🍌', stock: 15),
    ProduitVendeur(id: 'P4', nom: 'Fauteuil 3 places',categorie: 'Habitation', prix: '90 000 F',   emoji: '🛋', stock: 0),
  ];

  // ─── Données commandes ────────────────────────────────────────
  final List<CommandeVendeur> _commandes = [
    CommandeVendeur(id: '#312', produit: 'Faso Danfani x2',    client: 'Konaté I.',  prix: '9 000 F',  statut: 'Nouvelle'),
    CommandeVendeur(id: '#311', produit: 'Robe en laine x1',   client: 'Traoré F.',  prix: '3 000 F',  statut: 'En prépa'),
    CommandeVendeur(id: '#310', produit: 'Foutou banane x3',   client: 'Diallo H.',  prix: '6 000 F',  statut: 'Livré'),
    CommandeVendeur(id: '#309', produit: 'Faso Danfani x1',    client: 'Kaboré A.',  prix: '4 500 F',  statut: 'Livré'),
    CommandeVendeur(id: '#308', produit: 'Fauteuil 3pl x1',    client: 'Zerbo M.',   prix: '90 000 F', statut: 'Annulé'),
  ];

  // ─── Données promos ───────────────────────────────────────────
  final List<PromoVendeur> _promos = [
    PromoVendeur(titre: '-20% Textile',      description: 'Sur tout le Faso Danfani — expire 30 avr.', active: true),
    PromoVendeur(titre: 'Livraison offerte', description: 'Commandes > 10 000 F — expire 25 avr.',     active: true),
    PromoVendeur(titre: '-10% Aliments',     description: 'Sur le Foutou banane — expiré',             active: false),
  ];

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
    _fadeAnim =
        CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _animController.forward();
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
      body: FadeTransition(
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
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back, size: 20),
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
                        color: _primary)),
                Text('Bienvenue, Moussa Sawadogo',
                    style: TextStyle(
                        fontSize: 11, color: Colors.grey[600])),
              ],
            ),
          ),
          CircleAvatar(
            radius: 16,
            backgroundColor: _blue50,
            child: const Text('MS',
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: _primary)),
          ),
        ],
      ),
    );
  }

  // ─── ONGLETS ──────────────────────────────────────────────────
  Widget _buildOnglets() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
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
                    color: actif ? Colors.white : Colors.transparent,
                    borderRadius: BorderRadius.circular(7),
                    border: actif
                        ? Border.all(color: Colors.grey.shade200)
                        : null,
                  ),
                  child: Text(
                    _onglets[i],
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: actif
                          ? FontWeight.bold
                          : FontWeight.normal,
                      color: actif ? _primary : Colors.grey,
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
    return Column(
      children: [
        // KPIs
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: 1.8,
          children: [
            _kpiCard('Ventes du jour', '18 500 F', '+12% vs hier', true),
            _kpiCard('Commandes',      '7',        '3 nouvelles',  true),
            _kpiCard('Produits actifs','12',        '2 en rupture', false),
            _kpiCard('Note boutique',  '4.7 ⭐',   'sur 5',        true),
          ],
        ),
        const SizedBox(height: 14),
        // Stats catégories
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
                          style: TextStyle(
                              fontSize: 12, color: Colors.grey[600])),
                    ),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: s['pct'] as double,
                          minHeight: 8,
                          backgroundColor: Colors.grey.shade200,
                          valueColor:
                              const AlwaysStoppedAnimation<Color>(_primary),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${((s['pct'] as double) * 100).toInt()}%',
                      style: const TextStyle(
                          fontSize: 11, color: _primary),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 14),
        // Dernières commandes
        _card(
          titre: 'Dernières commandes',
          child: Column(
            children: _commandes.take(3).map((c) => _ligneCommandeSimple(c)).toList(),
          ),
        ),
      ],
    );
  }

  Widget _kpiCard(String label, String valeur, String sub, bool hausse) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style:
                  TextStyle(fontSize: 11, color: Colors.grey[600])),
          Text(valeur,
              style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: _primary)),
          Row(
            children: [
              Icon(
                hausse ? Icons.arrow_upward : Icons.arrow_downward,
                size: 11,
                color: hausse ? _green : _red,
              ),
              const SizedBox(width: 2),
              Text(sub,
                  style: TextStyle(
                      fontSize: 11,
                      color: hausse ? _green : _red)),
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
      action: _boutonAjouter('Ajouter', () => _dialogAjouterProduit()),
      child: Column(
        children: _produits.map((p) => _ligneProduit(p)).toList(),
      ),
    );
  }

  Widget _ligneProduit(ProduitVendeur p) {
    String stockLabel;
    Color stockColor;
    Color stockBg;

    if (p.stock == 0) {
      stockLabel = 'Rupture';
      stockColor = _red;
      stockBg = _red50;
    } else if (p.stock <= 5) {
      stockLabel = 'Stock: ${p.stock}';
      stockColor = _amber;
      stockBg = _amber50;
    } else {
      stockLabel = 'Stock: ${p.stock}';
      stockColor = _green;
      stockBg = _green50;
    }

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        border: Border(
            bottom: BorderSide(color: Colors.grey.shade100)),
      ),
      child: Row(
        children: [
          // Emoji icône
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: _blue50,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Center(
              child: Text(p.emoji, style: const TextStyle(fontSize: 18)),
            ),
          ),
          const SizedBox(width: 10),
          // Infos
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.nom,
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.bold),
                    overflow: TextOverflow.ellipsis),
                Text(p.categorie,
                    style: TextStyle(
                        fontSize: 11, color: Colors.grey[600])),
              ],
            ),
          ),
          // Stock badge
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            decoration: BoxDecoration(
              color: stockBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(stockLabel,
                style: TextStyle(
                    fontSize: 10,
                    color: stockColor,
                    fontWeight: FontWeight.bold)),
          ),
          const SizedBox(width: 6),
          // Prix
          Text(p.prix,
              style: const TextStyle(
                  fontSize: 12, fontWeight: FontWeight.bold)),
          const SizedBox(width: 6),
          // Actions
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, size: 18, color: Colors.grey),
            onSelected: (val) {
              if (val == 'modifier') _dialogModifierProduit(p);
              if (val == 'supprimer') _confirmerSuppression(p);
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

  Widget _ligneCommandeSimple(CommandeVendeur c) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Colors.grey.shade100)),
      ),
      child: Row(
        children: [
          Text(c.id,
              style: const TextStyle(
                  fontSize: 12, fontWeight: FontWeight.bold, color: _primary)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(c.produit,
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                overflow: TextOverflow.ellipsis),
          ),
          _badgeStatut(c.statut),
          const SizedBox(width: 8),
          Text(c.prix,
              style: const TextStyle(
                  fontSize: 12, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _ligneCommandeComplete(CommandeVendeur c) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Colors.grey.shade100)),
      ),
      child: Row(
        children: [
          Text(c.id,
              style: const TextStyle(
                  fontSize: 12, fontWeight: FontWeight.bold, color: _primary)),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(c.produit,
                    style: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.bold),
                    overflow: TextOverflow.ellipsis),
                Text(c.client,
                    style: TextStyle(
                        fontSize: 11, color: Colors.grey[600])),
              ],
            ),
          ),
          // Changer statut
          PopupMenuButton<String>(
            child: _badgeStatut(c.statut),
            onSelected: (val) => setState(() => c.statut = val),
            itemBuilder: (_) => [
              'Nouvelle',
              'En prépa',
              'Livré',
              'Annulé',
            ].map((s) => PopupMenuItem(value: s, child: Text(s, style: const TextStyle(fontSize: 13)))).toList(),
          ),
          const SizedBox(width: 8),
          Text(c.prix,
              style: const TextStyle(
                  fontSize: 12, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _badgeStatut(String statut) {
    Color color;
    Color bg;
    switch (statut) {
      case 'Nouvelle':  color = _primary; bg = _blue50;  break;
      case 'En prépa':  color = _amber;   bg = _amber50; break;
      case 'Livré':     color = _green;   bg = _green50; break;
      case 'Annulé':    color = _red;     bg = _red50;   break;
      default:          color = Colors.grey; bg = Colors.grey.shade100;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(statut,
          style: TextStyle(
              fontSize: 10, color: color, fontWeight: FontWeight.bold)),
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

  Widget _lignePromo(PromoVendeur p) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Colors.grey.shade100)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.titre,
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.bold)),
                const SizedBox(height: 2),
                Text(p.description,
                    style: TextStyle(
                        fontSize: 11, color: Colors.grey[600])),
              ],
            ),
          ),
          Switch(
            value: p.active,
            activeColor: _primary,
            onChanged: (val) => setState(() => p.active = val),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════
  // DIALOGS
  // ══════════════════════════════════════════════════════════════

  // ─── Dialog ajouter produit ───────────────────────────────────
  void _dialogAjouterProduit() {
    final nomCtrl   = TextEditingController();
    final prixCtrl  = TextEditingController();
    final stockCtrl = TextEditingController();
    String categorie = 'Textile';

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Nouveau produit',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        content: StatefulBuilder(
          builder: (ctx, setStateDialog) => SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _dialogField(nomCtrl,   'Nom du produit'),
                const SizedBox(height: 10),
                _dialogField(prixCtrl,  'Prix (ex: 4 500 F/m)'),
                const SizedBox(height: 10),
                _dialogField(stockCtrl, 'Stock initial',
                    type: TextInputType.number),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: categorie,
                  decoration: _inputDeco('Catégorie'),
                  items: ['Textile', 'Vêtements', 'Aliments', 'Habitation']
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (val) =>
                      setStateDialog(() => categorie = val!),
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
            style: ElevatedButton.styleFrom(backgroundColor: _primary),
            onPressed: () {
              if (nomCtrl.text.isNotEmpty && prixCtrl.text.isNotEmpty) {
                setState(() {
                  _produits.add(ProduitVendeur(
                    id: 'P${_produits.length + 1}',
                    nom: nomCtrl.text,
                    categorie: categorie,
                    prix: prixCtrl.text,
                    emoji: '📦',
                    stock: int.tryParse(stockCtrl.text) ?? 0,
                  ));
                });
                Navigator.pop(context);
                _snack('Produit ajouté avec succès !', _green);
              }
            },
            child: const Text('Ajouter',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // ─── Dialog modifier produit ──────────────────────────────────
  void _dialogModifierProduit(ProduitVendeur p) {
    final nomCtrl   = TextEditingController(text: p.nom);
    final prixCtrl  = TextEditingController(text: p.prix);
    final stockCtrl = TextEditingController(text: p.stock.toString());

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Modifier produit',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _dialogField(nomCtrl,   'Nom du produit'),
              const SizedBox(height: 10),
              _dialogField(prixCtrl,  'Prix'),
              const SizedBox(height: 10),
              _dialogField(stockCtrl, 'Stock',
                  type: TextInputType.number),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: _primary),
            onPressed: () {
              setState(() {
                p.nom   = nomCtrl.text;
                p.prix  = prixCtrl.text; // ignore: invalid_use_of_protected_member
                p.stock = int.tryParse(stockCtrl.text) ?? p.stock;
              });
              Navigator.pop(context);
              _snack('Produit modifié !', _primary);
            },
            child: const Text('Sauvegarder',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // ─── Dialog supprimer produit ─────────────────────────────────
  void _confirmerSuppression(ProduitVendeur p) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Supprimer le produit',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        content: Text('Voulez-vous supprimer "${p.nom}" ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: _red),
            onPressed: () {
              setState(() => _produits.remove(p));
              Navigator.pop(context);
              _snack('Produit supprimé.', _red);
            },
            child: const Text('Supprimer',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // ─── Dialog créer promo ───────────────────────────────────────
  void _dialogCreerPromo() {
    final titreCtrl = TextEditingController();
    final descCtrl  = TextEditingController();

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Nouvelle promotion',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _dialogField(titreCtrl, 'Titre (ex: -20% Textile)'),
            const SizedBox(height: 10),
            _dialogField(descCtrl,  'Description'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: _primary),
            onPressed: () {
              if (titreCtrl.text.isNotEmpty) {
                setState(() {
                  _promos.add(PromoVendeur(
                    titre: titreCtrl.text,
                    description: descCtrl.text,
                    active: true,
                  ));
                });
                Navigator.pop(context);
                _snack('Promotion créée !', _green);
              }
            },
            child: const Text('Créer',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════
  // HELPERS
  // ══════════════════════════════════════════════════════════════
  Widget _card({
    required String titre,
    required Widget child,
    Widget? action,
  }) {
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
              Text(titre,
                  style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: _primary)),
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
          color: _primary,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text('+ $label',
            style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.bold)),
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
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Colors.grey),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: _primary, width: 1.5),
      ),
    );
  }

  void _snack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        duration: const Duration(seconds: 2),
      ),
    );
  }
}
