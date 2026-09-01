import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'checkout_screen.dart';
import '../chat_screen.dart';

import '../../services/supabase_service.dart';
import '../../utils/responsive_utils.dart';

// ─── Palette GoDeliver Premium ────────────────────────────────────────────────
const _blue = Color(0xFF1A56DB);
const _teal = Color(0xFF00BFA5);
const _dark = Color(0xFF0F172A);
const _grey = Color(0xFF64748B);
const _bg = Color(0xFFF0F4FF);
const _white = Color(0xFFFFFFFF);
const _green = Color(0xFF16A34A);
const _orange = Color(0xFFF59E0B);

// ─── Modèles ──────────────────────────────────────────────────────────────────
class CartItem {
  final String name;
  final String brand;
  final String detail;
  final int price;
  final int quantity;
  final IconData icon;
  final String? imageUrl;
  final String? shopId;
  final String? productId;  // ID Supabase du produit
  final int maxStock;       // Stock max disponible

  const CartItem({
    required this.name,
    required this.brand,
    required this.detail,
    required this.price,
    required this.quantity,
    required this.icon,
    this.imageUrl,
    this.shopId,
    this.productId,
    this.maxStock = 9999,
  });

  CartItem copyWith({
    String? name,
    String? brand,
    String? detail,
    int? price,
    int? quantity,
    IconData? icon,
    String? imageUrl,
    String? shopId,
    String? productId,
    int? maxStock,
  }) => CartItem(
    name: name ?? this.name,
    brand: brand ?? this.brand,
    detail: detail ?? this.detail,
    price: price ?? this.price,
    quantity: quantity ?? this.quantity,
    icon: icon ?? this.icon,
    imageUrl: imageUrl ?? this.imageUrl,
    shopId: shopId ?? this.shopId,
    productId: productId ?? this.productId,
    maxStock: maxStock ?? this.maxStock,
  );
}

List<CartItem> globalCartItems = [];

/// Shop ID courant du panier (boutique dont les articles sont achetés)
String? globalCurrentShopId;

class LivreurProche {
  final String id, nom, vehicule, zone;
  final double note, distanceKm;
  final int livraisons, tempsMin, prixLivraison;
  final bool disponible;
  final LatLng position;

  const LivreurProche({
    required this.id,
    required this.nom,
    required this.vehicule,
    required this.zone,
    required this.note,
    required this.distanceKm,
    required this.livraisons,
    required this.tempsMin,
    required this.prixLivraison,
    required this.disponible,
    required this.position,
  });
}

const LatLng _positionBoutique = LatLng(12.3714, -1.5197);

final List<LivreurProche> _livreursProches = [
  const LivreurProche(
    id: 'L001',
    nom: 'Madi Konaté',
    note: 4.8,
    livraisons: 47,
    distanceKm: 1.2,
    tempsMin: 8,
    disponible: true,
    vehicule: 'Moto',
    zone: 'Secteur 15',
    prixLivraison: 500,
    position: LatLng(12.3780, -1.5120),
  ),
  const LivreurProche(
    id: 'L002',
    nom: 'Adama Sawadogo',
    note: 4.6,
    livraisons: 63,
    distanceKm: 2.1,
    tempsMin: 14,
    disponible: true,
    vehicule: 'Moto',
    zone: 'Patte d\'Oie',
    prixLivraison: 750,
    position: LatLng(12.3650, -1.5350),
  ),
  const LivreurProche(
    id: 'L003',
    nom: 'Issouf Compaoré',
    note: 4.3,
    livraisons: 21,
    distanceKm: 3.5,
    tempsMin: 22,
    disponible: true,
    vehicule: 'Vélo',
    zone: 'Wemtenga',
    prixLivraison: 400,
    position: LatLng(12.3820, -1.5050),
  ),
  const LivreurProche(
    id: 'L004',
    nom: 'Fatou Traoré',
    note: 4.9,
    livraisons: 89,
    distanceKm: 0.8,
    tempsMin: 5,
    disponible: false,
    vehicule: 'Moto',
    zone: 'Gounghin',
    prixLivraison: 600,
    position: LatLng(12.3680, -1.5280),
  ),
];

// ═══════════════════════════════════════════════════════════════════════════════
// PANIER SCREEN — Design Premium GoDeliver
// ═══════════════════════════════════════════════════════════════════════════════
class PanierScreen extends StatefulWidget {
  const PanierScreen({super.key});
  @override
  State<PanierScreen> createState() => _PanierScreenState();
}

class _PanierScreenState extends State<PanierScreen> {
  LivreurProche? _livreur;
  Map<String, String> _dernieresInfos = {};
  List<LivreurProche> _livreursDisponibles = [];
  bool _chargementLivreurs = true;

  @override
  void initState() {
    super.initState();
    _chargerLivreurs();
  }

  /// Charge les vrais livreurs depuis Supabase
  Future<void> _chargerLivreurs() async {
    try {
      print('DEBUG Panier: Chargement des livreurs...');
      final livreurs = await SupabaseService.fetchLivreurs();
      print('DEBUG Panier: ${livreurs.length} livreurs récupérés');

      if (mounted) {
        setState(() {
          _livreursDisponibles = livreurs.map((l) {
            final nom =
                '${l['first_name'] ?? 'Livreur'} ${l['last_name'] ?? ''}';
            final vehicles = l['vehicles'] as List? ?? [];
            final vehicule = vehicles.isNotEmpty
                ? (vehicles[0]['vehicle_type'] ?? 'Véhicule')
                : 'Véhicule';

            return LivreurProche(
              id: l['id'] ?? '',
              nom: nom,
              vehicule: vehicule,
              zone: l['city'] ?? 'Ouagadougou',
              note: 4.5, // À améliorer si note est en BD
              distanceKm: 2.5, // Calculé plus tard
              livraisons: 0, // À améliorer
              tempsMin: 15,
              prixLivraison: 500,
              disponible: l['is_active'] == true,
              position: const LatLng(12.3714, -1.5197),
            );
          }).toList();

          // Fallback aux livreurs fictifs si aucun réel
          if (_livreursDisponibles.isEmpty) {
            print('⚠️  Aucun livreur en BD, fallback aux fictifs');
            _livreursDisponibles = _livreursProches;
          }

          _chargementLivreurs = false;
          print(
            'DEBUG Panier: ${_livreursDisponibles.length} livreurs affichés',
          );
        });
      }
    } catch (e) {
      print('ERROR Panier: Erreur chargement livreurs: $e');
      // Fallback aux fictifs en cas d'erreur
      if (mounted) {
        setState(() {
          _livreursDisponibles = _livreursProches;
          _chargementLivreurs = false;
        });
      }
    }
  }

  String _fmt(num n) {
    final s = n.toInt().toString();
    final b = StringBuffer();
    final m = s.length % 3;
    for (int i = 0; i < s.length; i++) {
      if (i != 0 && (i - m) % 3 == 0) b.write('\u202F');
      b.write(s[i]);
    }
    return '${b.toString()} FCFA';
  }

  List<CartItem> get _items => globalCartItems;
  int get _sub => _items.fold(0, (s, i) => s + i.price * i.quantity);
  int get _disc => _sub > 0 ? 500 : 0;
  int get _frais => _livreur?.prixLivraison ?? 0;
  int get _total => _sub - _disc + _frais;

  void _inc(int i) {
    final item = globalCartItems[i];
    if (item.quantity >= item.maxStock) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Stock maximum atteint (${item.maxStock} unité${item.maxStock > 1 ? 's' : ''})'
          ),
          backgroundColor: const Color(0xFFF59E0B),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
      return;
    }
    setState(
      () => globalCartItems[i] = globalCartItems[i].copyWith(
        quantity: globalCartItems[i].quantity + 1,
      ),
    );
  }

  void _dec(int i) {
    if (globalCartItems[i].quantity > 1) {
      setState(
        () => globalCartItems[i] = globalCartItems[i].copyWith(
          quantity: globalCartItems[i].quantity - 1,
        ),
      );
    } else
      _askRemove(i);
  }

  void _del(int i) => setState(() => globalCartItems.removeAt(i));

  Future<void> _askRemove(int i) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Retirer l\'article ?'),
        content: Text('Supprimer "${_items[i].name}" du panier ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (ok == true) _del(i);
  }

  void _choisirLivreur() {
    _afficherChoixModeReception();
  }

  void _afficherChoixModeReception() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 20),
          const Text('Comment souhaitez-vous recevoir votre commande ?', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16), textAlign: TextAlign.center),
          const SizedBox(height: 20),
          Row(children: [
            Expanded(child: GestureDetector(
              onTap: () { Navigator.pop(ctx); showModalBottomSheet(context: context, isScrollControlled: true, backgroundColor: Colors.transparent, builder: (_) => _LivreurSheet(livreurs: _livreursDisponibles, livreurActuel: _livreur, fmt: _fmt, onChoix: (l) => setState(() => _livreur = l), onContinuer: (l) { setState(() => _livreur = l); Navigator.pop(context); WidgetsBinding.instance.addPostFrameCallback((_) { _renseignerLivraison(l); }); })); },
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: const Color(0xFF1A56DB).withOpacity(0.08), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFF1A56DB), width: 2)),
                child: Column(children: [
                  const Icon(Icons.delivery_dining_rounded, color: Color(0xFF1A56DB), size: 36),
                  const SizedBox(height: 8),
                  const Text('Se faire livrer', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1A56DB), fontSize: 14)),
                  const SizedBox(height: 4),
                  const Text('Un livreur vous apporte la commande', style: TextStyle(fontSize: 11, color: Colors.grey), textAlign: TextAlign.center),
                ])))),
            const SizedBox(width: 12),
            Expanded(child: GestureDetector(
              onTap: () { Navigator.pop(ctx); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Commande confirmee. Recuperez-la directement a la boutique avec votre code.'), backgroundColor: Color(0xFF00897B))); },
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: const Color(0xFF00897B).withOpacity(0.08), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFF00897B), width: 2)),
                child: Column(children: [
                  const Icon(Icons.store_rounded, color: Color(0xFF00897B), size: 36),
                  const SizedBox(height: 8),
                  const Text('Retrait en boutique', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF00897B), fontSize: 14)),
                  const SizedBox(height: 4),
                  const Text('Venez chercher votre commande vous-meme', style: TextStyle(fontSize: 11, color: Colors.grey), textAlign: TextAlign.center),
                ])))),
          ]),
          const SizedBox(height: 20),
        ])));
  }
  void _choisirLivreurOld() {
  }

  void _renseignerLivraison(LivreurProche l) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _InfosLivraisonSheet(
        livreur: l,
        boutique: 'Boutique Sahel — Secteur 15, Ouagadougou',
        fmt: _fmt,
        onConfirmer: (infos) {
          Navigator.pop(context);
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _confirmer(infos);
          });
        },
      ),
    );
  }

  void _confirmer(Map<String, String> infos) {
    _dernieresInfos = infos;
    // ⚠️ NE PAS appeler envoyerDemande() ici.
    // La commande est insérée dans Supabase dans CheckoutScreen._placeOrder()
    // lors de la confirmation réelle du paiement par l'acheteur.
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CheckoutScreen(
          items: _items
              .map(
                (i) => CheckoutItem(
                  name: i.name,
                  detail: '${i.brand} • ${i.detail}',
                  price: i.price,
                  quantity: i.quantity,
                  icon: i.icon,
                  productId: i.productId,
                  shopId: i.shopId,
                ),
              )
              .toList(),
          subTotal: _sub,
          discount: _disc,
          total: _total,
          livreurId: _livreur?.id,
          livreurNom: _livreur?.nom,
          adresseLivraison: infos['adresse'],
          nomRecepteur: infos['recepteur'],
          telRecepteur: infos['tel'],
          acheteurNom: infos['acheteurNom'],
          acheteurTel: infos['acheteurTel'],
          shopId: globalCurrentShopId ?? _items.firstWhereOrNull((i) => i.shopId != null)?.shopId,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: _buildAppBar(),
      body: _items.isEmpty ? _empty() : _body(),
    );
  }

  AppBar _buildAppBar() => AppBar(
    backgroundColor: _white,
    elevation: 0,
    surfaceTintColor: _white,
    leading: Padding(
      padding: const EdgeInsets.only(left: 12),
      child: GestureDetector(
        onTap: () => Navigator.pop(context),
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: _bg,
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.arrow_back_rounded, color: _dark, size: 18),
        ),
      ),
    ),
    title: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [_blue, _teal]),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(
            Icons.shopping_basket_rounded,
            color: _white,
            size: 16,
          ),
        ),
        const SizedBox(width: 8),
        const Text(
          'Mon Panier',
          style: TextStyle(
            color: _dark,
            fontWeight: FontWeight.w800,
            fontSize: 17,
          ),
        ),
      ],
    ),
    centerTitle: true,
    actions: [
      if (_items.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: _blue.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${_items.length} article${_items.length > 1 ? "s" : ""}',
                style: const TextStyle(
                  fontSize: 11,
                  color: _blue,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
    ],
  );

  Widget _body() => Column(
    children: [
      Expanded(
        child: ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          itemCount: _items.length,
          physics: const BouncingScrollPhysics(),
          itemBuilder: (_, i) => _card(i, _items[i]),
        ),
      ),
      _summary(),
    ],
  );

  Widget _empty() => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 100,
          height: 100,
          decoration: BoxDecoration(
            color: _blue.withValues(alpha: 0.08),
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.shopping_basket_outlined,
            size: 48,
            color: _blue.withValues(alpha: 0.4),
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          'Votre panier est vide',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: _dark,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Ajoutez des produits pour commencer',
          style: TextStyle(fontSize: 13, color: _grey),
        ),
        const SizedBox(height: 28),
        GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 13),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [_blue, _teal]),
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: _blue.withValues(alpha: 0.3),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: const Text(
              'Découvrir les produits',
              style: TextStyle(
                color: _white,
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
          ),
        ),
      ],
    ),
  );

  // ── Carte article premium ──────────────────────────────────────────────────
  Widget _card(int idx, CartItem item) {
    return Dismissible(
      key: ValueKey('${item.name}_$idx'),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) async =>
          await showDialog<bool>(
            context: context,
            builder: (c) => AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: const Text('Retirer l\'article ?'),
              content: Text('Supprimer "${item.name}" ?'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(c, false),
                  child: const Text('Annuler'),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(c, true),
                  style: TextButton.styleFrom(foregroundColor: Colors.red),
                  child: const Text('Supprimer'),
                ),
              ],
            ),
          ) ??
          false,
      onDismissed: (_) => _del(idx),
      background: Container(
        margin: const EdgeInsets.only(bottom: 14),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFEF4444), Color(0xFFDC2626)],
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.delete_rounded, color: _white, size: 26),
            SizedBox(height: 2),
            Text(
              'Retirer',
              style: TextStyle(
                color: _white,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        height: R.imgH(context, 0.13, min: 90, max: 130),
        decoration: BoxDecoration(
          color: _white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: _blue.withValues(alpha: 0.07),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            // Image pleine hauteur
            ClipRRect(
              borderRadius: const BorderRadius.horizontal(
                left: Radius.circular(20),
              ),
              child: SizedBox(
                width: R.imgH(context, 0.13, min: 90, max: 130),
                height: R.imgH(context, 0.13, min: 90, max: 130),
                child: item.imageUrl != null
                    ? Image.network(
                        item.imageUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          color: _bg,
                          child: Icon(
                            item.icon,
                            color: _blue.withValues(alpha: 0.3),
                            size: 36,
                          ),
                        ),
                      )
                    : Container(
                        color: _bg,
                        child: Icon(
                          item.icon,
                          color: _blue.withValues(alpha: 0.3),
                          size: 36,
                        ),
                      ),
              ),
            ),
            // Contenu
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                            color: _dark,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Icon(
                              Icons.storefront_rounded,
                              size: 11,
                              color: _grey.withValues(alpha: 0.6),
                            ),
                            const SizedBox(width: 3),
                            Text(
                              item.brand,
                              style: TextStyle(
                                fontSize: 11,
                                color: _grey.withValues(alpha: 0.8),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // Prix
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _fmt(item.price),
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 14,
                                color: _blue,
                              ),
                            ),
                            if (item.quantity > 1)
                              Text(
                                '× ${item.quantity} = ${_fmt(item.price * item.quantity)}',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: _grey.withValues(alpha: 0.7),
                                ),
                              ),
                          ],
                        ),
                        // Contrôle quantité
                        Container(
                          height: 32,
                          decoration: BoxDecoration(
                            color: _bg,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: _blue.withValues(alpha: 0.15),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _qb(Icons.remove_rounded, () => _dec(idx)),
                              SizedBox(
                                width: 28,
                                child: Center(
                                  child: Text(
                                    '${item.quantity}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 14,
                                      color: _dark,
                                    ),
                                  ),
                                ),
                              ),
                              _qb(Icons.add_rounded, () => _inc(idx)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _qb(IconData icon, VoidCallback fn) => GestureDetector(
    onTap: fn,
    child: Container(
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        color: _white,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(icon, size: 14, color: _dark),
    ),
  );

  // ── Résumé premium ────────────────────────────────────────────────────────
  Widget _summary() {
    return Container(
      decoration: const BoxDecoration(
        color: _white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: Color(0x141A56DB),
            blurRadius: 24,
            offset: Offset(0, -8),
          ),
        ],
      ),
      child: Column(
        children: [
          // Handle
          Container(
            margin: const EdgeInsets.only(top: 10, bottom: 14),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade200,
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
            child: Column(
              children: [
                // Livreur sélectionné
                if (_livreur != null)
                  Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          _blue.withValues(alpha: 0.05),
                          _teal.withValues(alpha: 0.05),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: _blue.withValues(alpha: 0.15)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [_blue, _teal],
                            ),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.delivery_dining_rounded,
                            color: _white,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _livreur!.nom,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                  color: _dark,
                                ),
                              ),
                              Text(
                                '~${_livreur!.tempsMin} min · '
                                '${_livreur!.distanceKm} km · '
                                '${_fmt(_livreur!.prixLivraison)}',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: _grey.withValues(alpha: 0.8),
                                ),
                              ),
                            ],
                          ),
                        ),
                        GestureDetector(
                          onTap: _choisirLivreur,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: _blue.withValues(alpha: 0.3),
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text(
                              'Changer',
                              style: TextStyle(
                                fontSize: 11,
                                color: _blue,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                // Totaux
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: _bg,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    children: [
                      _srow('Sous-total', _fmt(_sub)),
                      const SizedBox(height: 8),
                      _srow('Remise GoDeliver', '- ${_fmt(_disc)}', disc: true),
                      if (_livreur != null) ...[
                        const SizedBox(height: 8),
                        _srow(
                          'Frais de livraison',
                          _fmt(_livreur!.prixLivraison),
                        ),
                      ],
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Divider(color: _blue.withValues(alpha: 0.1)),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Total à payer',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: _dark,
                            ),
                          ),
                          Text(
                            _fmt(_total),
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              color: _blue,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Bouton principal
                GestureDetector(
                  onTap: _livreur == null
                      ? _choisirLivreur
                      : () => _renseignerLivraison(_livreur!),
                  child: Container(
                    height: 52,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [_blue, _teal],
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                      ),
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: _blue.withValues(alpha: 0.35),
                          blurRadius: 14,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _livreur == null
                                ? Icons.delivery_dining_rounded
                                : Icons.arrow_forward_rounded,
                            color: _white,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _livreur == null
                                ? 'Comment recevoir ma commande ?'
                                : 'Infos de livraison →',
                            style: const TextStyle(
                              color: _white,
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                SizedBox(height: MediaQuery.of(context).padding.bottom + 12),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _srow(String l, String v, {bool disc = false}) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(l, style: TextStyle(fontSize: 13, color: _grey)),
      Text(
        v,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: disc ? _green : _dark,
        ),
      ),
    ],
  );
}

// ═══════════════════════════════════════════════════════════════════════════════
// BOTTOM SHEET A — Sélection livreur carte OSM (Design Premium)
// ═══════════════════════════════════════════════════════════════════════════════
class _LivreurSheet extends StatefulWidget {
  final List<LivreurProche> livreurs;
  final LivreurProche? livreurActuel;
  final String Function(num) fmt;
  final void Function(LivreurProche) onChoix;
  final void Function(LivreurProche) onContinuer;

  const _LivreurSheet({
    required this.livreurs,
    required this.livreurActuel,
    required this.fmt,
    required this.onChoix,
    required this.onContinuer,
  });

  @override
  State<_LivreurSheet> createState() => _LivreurSheetState();
}

class _LivreurSheetState extends State<_LivreurSheet> {
  LivreurProche? _sel;
  final _map = MapController();

  @override
  void initState() {
    super.initState();
    _sel = widget.livreurActuel;
  }

  @override
  Widget build(BuildContext context) {
    final dispo = widget.livreurs.where((l) => l.disponible).length;
    return Container(
      height: MediaQuery.of(context).size.height * 0.92,
      decoration: const BoxDecoration(
        color: _white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        children: [
          _handle(),

          // Header premium
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Livreurs disponibles',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: _dark,
                        ),
                      ),
                      Text(
                        'Autour de la boutique',
                        style: TextStyle(fontSize: 12, color: _grey),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [_green, Color(0xFF22C55E)],
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: const BoxDecoration(
                          color: _white,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        '$dispo actifs',
                        style: const TextStyle(
                          fontSize: 11,
                          color: _white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Carte OSM
          Expanded(
            flex: 5,
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: _blue.withValues(alpha: 0.1),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: FlutterMap(
                  mapController: _map,
                  options: const MapOptions(
                    initialCenter: _positionBoutique,
                    initialZoom: 13.5,
                    interactionOptions: InteractionOptions(
                      flags: InteractiveFlag.all,
                    ),
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.example.godeliver_2026',
                    ),
                    CircleLayer(
                      circles: [
                        CircleMarker(
                          point: _positionBoutique,
                          radius: 2500,
                          color: _blue.withValues(alpha: 0.06),
                          borderColor: _blue.withValues(alpha: 0.25),
                          borderStrokeWidth: 1.5,
                          useRadiusInMeter: true,
                        ),
                      ],
                    ),
                    MarkerLayer(
                      markers: [
                        // Boutique
                        Marker(
                          point: _positionBoutique,
                          width: 56,
                          height: 62,
                          child: Column(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFDC2626),
                                  shape: BoxShape.circle,
                                  border: Border.all(color: _white, width: 2.5),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: 0.2,
                                      ),
                                      blurRadius: 8,
                                    ),
                                  ],
                                ),
                                child: const Icon(
                                  Icons.storefront_rounded,
                                  color: _white,
                                  size: 20,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFDC2626),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Text(
                                  'Boutique',
                                  style: TextStyle(
                                    color: _white,
                                    fontSize: 9,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Livreurs
                        ...widget.livreurs.map((l) {
                          final s = _sel?.id == l.id;
                          return Marker(
                            point: l.position,
                            width: 56,
                            height: 62,
                            child: GestureDetector(
                              onTap: l.disponible
                                  ? () {
                                      setState(() => _sel = l);
                                      widget.onChoix(l);
                                      _map.move(l.position, 14.5);
                                    }
                                  : null,
                              child: Column(
                                children: [
                                  AnimatedContainer(
                                    duration: const Duration(milliseconds: 250),
                                    width: s ? 42 : 36,
                                    height: s ? 42 : 36,
                                    decoration: BoxDecoration(
                                      gradient: s
                                          ? const LinearGradient(
                                              colors: [_blue, _teal],
                                            )
                                          : null,
                                      color: s
                                          ? null
                                          : (l.disponible
                                                ? _white
                                                : Colors.grey.shade200),
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: s
                                            ? _blue
                                            : (l.disponible
                                                  ? _blue
                                                  : Colors.grey),
                                        width: s ? 0 : 2,
                                      ),
                                      boxShadow: s
                                          ? [
                                              BoxShadow(
                                                color: _blue.withValues(
                                                  alpha: 0.4,
                                                ),
                                                blurRadius: 10,
                                              ),
                                            ]
                                          : null,
                                    ),
                                    child: Icon(
                                      Icons.delivery_dining_rounded,
                                      size: s ? 22 : 18,
                                      color: s
                                          ? _white
                                          : (l.disponible
                                                ? _blue
                                                : Colors.grey),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: s ? _blue : _white,
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(
                                        color: s ? _blue : Colors.grey.shade300,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withValues(
                                            alpha: 0.08,
                                          ),
                                          blurRadius: 4,
                                        ),
                                      ],
                                    ),
                                    child: Text(
                                      l.nom.split(' ').first,
                                      style: TextStyle(
                                        fontSize: 9,
                                        fontWeight: FontWeight.w700,
                                        color: s ? _white : _dark,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Légende
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
              children: [
                _leg(
                  const Color(0xFFDC2626),
                  Icons.storefront_rounded,
                  'Boutique',
                ),
                const SizedBox(width: 16),
                _leg(_blue, Icons.delivery_dining_rounded, 'Disponible'),
                const SizedBox(width: 16),
                _leg(Colors.grey, Icons.delivery_dining_rounded, 'Occupé'),
              ],
            ),
          ),

          // Liste livreurs
          Expanded(
            flex: 4,
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              itemCount: widget.livreurs.length,
              physics: const BouncingScrollPhysics(),
              itemBuilder: (_, i) {
                final l = widget.livreurs[i];
                final s = _sel?.id == l.id;
                return GestureDetector(
                  onTap: l.disponible
                      ? () {
                          setState(() => _sel = l);
                          widget.onChoix(l);
                          _map.move(l.position, 14.5);
                        }
                      : null,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      gradient: s
                          ? LinearGradient(
                              colors: [
                                _blue.withValues(alpha: 0.06),
                                _teal.withValues(alpha: 0.04),
                              ],
                            )
                          : null,
                      color: s
                          ? null
                          : (l.disponible ? _white : Colors.grey.shade50),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: s
                            ? _blue.withValues(alpha: 0.3)
                            : Colors.grey.shade200,
                        width: s ? 1.5 : 1,
                      ),
                      boxShadow: s
                          ? [
                              BoxShadow(
                                color: _blue.withValues(alpha: 0.08),
                                blurRadius: 8,
                              ),
                            ]
                          : null,
                    ),
                    child: Row(
                      children: [
                        // Avatar
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            gradient: l.disponible
                                ? LinearGradient(
                                    colors: [
                                      _blue.withValues(alpha: 0.15),
                                      _teal.withValues(alpha: 0.15),
                                    ],
                                  )
                                : null,
                            color: l.disponible ? null : Colors.grey.shade100,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.person_rounded,
                            color: l.disponible ? _blue : Colors.grey,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 12),
                        // Infos
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      l.nom,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: l.disponible
                                            ? _dark
                                            : Colors.grey,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: l.disponible
                                          ? const Color(0xFFDCFCE7)
                                          : Colors.grey.shade100,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      l.disponible ? 'Disponible' : 'Occupé',
                                      style: TextStyle(
                                        fontSize: 9,
                                        color: l.disponible
                                            ? _green
                                            : Colors.grey,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.star_rounded,
                                    size: 12,
                                    color: _orange,
                                  ),
                                  Text(
                                    ' ${l.note}',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: _dark,
                                    ),
                                  ),
                                  Text(
                                    '  ·  ${l.vehicule}  ·  ${l.livraisons} livr.',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: _grey.withValues(alpha: 0.8),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        // Distance + prix
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '${l.distanceKm} km',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: _dark,
                              ),
                            ),
                            Text(
                              '~${l.tempsMin} min',
                              style: TextStyle(
                                fontSize: 11,
                                color: _grey.withValues(alpha: 0.8),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [_blue, _teal],
                                ),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                widget.fmt(l.prixLivraison),
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: _white,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            if (l.disponible) ...[
                              const SizedBox(height: 4),
                              GestureDetector(
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => ChatScreen(
                                      nomInterlocuteur: l.nom,
                                      interlocuteurDisponible: true,
                                    ),
                                  ),
                                ),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    border: Border.all(
                                      color: _blue.withValues(alpha: 0.4),
                                    ),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Text(
                                    'Chat',
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: _blue,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        if (s) ...[
                          const SizedBox(width: 8),
                          Container(
                            width: 22,
                            height: 22,
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(colors: [_blue, _teal]),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.check_rounded,
                              color: _white,
                              size: 13,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          // Bouton
          Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              8,
              16,
              MediaQuery.of(context).padding.bottom + 14,
            ),
            child: GestureDetector(
              onTap: _sel == null ? null : () => widget.onContinuer(_sel!),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                height: 52,
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: _sel != null
                      ? const LinearGradient(colors: [_blue, _teal])
                      : null,
                  color: _sel == null ? Colors.grey.shade200 : null,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: _sel != null
                      ? [
                          BoxShadow(
                            color: _blue.withValues(alpha: 0.35),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ]
                      : null,
                ),
                child: Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _sel == null
                            ? Icons.touch_app_rounded
                            : Icons.arrow_forward_rounded,
                        color: _sel == null ? Colors.grey : _white,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _sel == null
                            ? 'Sélectionnez un livreur'
                            : 'Continuer avec ${_sel!.nom} →',
                        style: TextStyle(
                          color: _sel == null ? Colors.grey : _white,
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _handle() => Container(
    margin: const EdgeInsets.only(top: 12, bottom: 8),
    width: 40,
    height: 4,
    decoration: BoxDecoration(
      color: Colors.grey.shade200,
      borderRadius: BorderRadius.circular(2),
    ),
  );

  Widget _leg(Color c, IconData icon, String label) => Row(
    children: [
      Container(
        width: 14,
        height: 14,
        decoration: BoxDecoration(color: c, shape: BoxShape.circle),
        child: Icon(icon, size: 8, color: _white),
      ),
      const SizedBox(width: 4),
      Text(label, style: TextStyle(fontSize: 10, color: _grey)),
    ],
  );
}

// ═══════════════════════════════════════════════════════════════════════════════
// BOTTOM SHEET B — Formulaire infos livraison (Design Premium)
// ═══════════════════════════════════════════════════════════════════════════════
class _InfosLivraisonSheet extends StatefulWidget {
  final LivreurProche livreur;
  final String boutique;
  final String Function(num) fmt;
  final void Function(Map<String, String>) onConfirmer;

  const _InfosLivraisonSheet({
    required this.livreur,
    required this.boutique,
    required this.fmt,
    required this.onConfirmer,
  });

  @override
  State<_InfosLivraisonSheet> createState() => _InfosLivraisonSheetState();
}

class _InfosLivraisonSheetState extends State<_InfosLivraisonSheet> {
  final _key = GlobalKey<FormState>();
  final _acheteurNomCtrl = TextEditingController();
  final _acheteurTelCtrl = TextEditingController();
  final _nomCtrl = TextEditingController();
  final _telCtrl = TextEditingController();
  final _adrCtrl = TextEditingController();
  final _latCtrl = TextEditingController();
  final _lngCtrl = TextEditingController();

  bool _cEstMoi = true;
  String _mode = 'gps';
  LatLng _point = const LatLng(12.3714, -1.5197);
  final _mapCtrl = MapController();

  @override
  void dispose() {
    _acheteurNomCtrl.dispose();
    _acheteurTelCtrl.dispose();
    _nomCtrl.dispose();
    _telCtrl.dispose();
    _adrCtrl.dispose();
    _latCtrl.dispose();
    _lngCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.94,
      decoration: const BoxDecoration(
        color: _bg,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        children: [
          Container(
            margin: const EdgeInsets.only(top: 12, bottom: 0),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Header
          Container(
            color: _white,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Row(
              children: [
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: _bg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.arrow_back_ios_rounded,
                      size: 16,
                      color: _dark,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Infos de livraison',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: _dark,
                        ),
                      ),
                      Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: _green,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            widget.livreur.nom,
                            style: TextStyle(fontSize: 12, color: _grey),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [_blue, _teal]),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    widget.fmt(widget.livreur.prixLivraison),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: _white,
                    ),
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: Form(
              key: _key,
              child: ListView(
                padding: const EdgeInsets.all(16),
                physics: const BouncingScrollPhysics(),
                children: [
                  // ── Point collecte ─────────────────────────────
                  _sectionHeader('🏪', 'Point de collecte', 'Fixe'),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: _white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: const Color(
                              0xFFDC2626,
                            ).withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.storefront_rounded,
                            color: Color(0xFFDC2626),
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.boutique,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: _dark,
                                ),
                              ),
                              Text(
                                'Point de départ du colis',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: _grey.withValues(alpha: 0.8),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.lock_outline_rounded,
                          size: 14,
                          color: _grey.withValues(alpha: 0.5),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // ── Point de remise ────────────────────────────
                  _sectionHeader('📍', 'Point de livraison', 'Où livrer ?'),
                  const SizedBox(height: 8),
                  _modeSelector(),
                  const SizedBox(height: 10),

                  if (_mode == 'gps') _gpsCard(),
                  if (_mode == 'carte') ...[
                    _infoBox('Appuyez sur la carte pour placer votre point'),
                    const SizedBox(height: 10),
                    _carteWidget(),
                    if (_adrCtrl.text.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      _coordCard(_adrCtrl.text),
                    ],
                  ],
                  if (_mode == 'coordonnees') ...[
                    _champForm(
                      ctrl: _adrCtrl,
                      label: 'Adresse',
                      hint: 'Ex: Secteur 22, face à la mosquée',
                      icon: Icons.location_on_outlined,
                      lines: 2,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: _miniField(_latCtrl, 'Latitude', (v) {
                            final lat = double.tryParse(v);
                            if (lat != null)
                              setState(
                                () => _point = LatLng(lat, _point.longitude),
                              );
                          }),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _miniField(_lngCtrl, 'Longitude', (v) {
                            final lng = double.tryParse(v);
                            if (lng != null)
                              setState(
                                () => _point = LatLng(_point.latitude, lng),
                              );
                          }),
                        ),
                      ],
                    ),
                  ],

                  const SizedBox(height: 20),

                  // ── Vos informations ───────────────────────────
                  _sectionHeader('👤', 'Vos informations', 'Toujours requis'),
                  const SizedBox(height: 8),
                  _champForm(
                    ctrl: _acheteurNomCtrl,
                    label: 'Votre nom',
                    hint: 'Ex: Ibrahim Konaté',
                    icon: Icons.person_outline_rounded,
                    validator: (v) => v!.isEmpty ? 'Requis' : null,
                  ),
                  const SizedBox(height: 10),
                  _champForm(
                    ctrl: _acheteurTelCtrl,
                    label: 'Votre téléphone',
                    hint: '+226 70 00 00 00',
                    icon: Icons.phone_outlined,
                    type: TextInputType.phone,
                    validator: (v) => v!.isEmpty ? 'Requis' : null,
                  ),

                  const SizedBox(height: 20),

                  // ── Qui reçoit ─────────────────────────────────
                  _sectionHeader('📦', 'Qui reçoit le colis ?', ''),
                  const SizedBox(height: 8),
                  Container(
                    decoration: BoxDecoration(
                      color: _white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Column(
                      children: [
                        _recepteurBtn(
                          true,
                          Icons.person_rounded,
                          'Moi-même',
                          'Je récupère personnellement',
                        ),
                        Divider(height: 1, color: Colors.grey.shade100),
                        _recepteurBtn(
                          false,
                          Icons.group_rounded,
                          'Une autre personne',
                          'Nom + téléphone requis',
                        ),
                      ],
                    ),
                  ),

                  if (!_cEstMoi) ...[
                    const SizedBox(height: 12),
                    _champForm(
                      ctrl: _nomCtrl,
                      label: 'Nom du récepteur',
                      hint: 'Ex: Adama Sawadogo',
                      icon: Icons.person_outline_rounded,
                      validator: (v) => v!.isEmpty ? 'Requis' : null,
                    ),
                    const SizedBox(height: 10),
                    _champForm(
                      ctrl: _telCtrl,
                      label: 'Téléphone du récepteur',
                      hint: '+226 70 00 00 00',
                      icon: Icons.phone_outlined,
                      type: TextInputType.phone,
                      validator: (v) => v!.isEmpty ? 'Requis' : null,
                    ),
                  ],

                  const SizedBox(height: 20),

                  // Récap livreur
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          _blue.withValues(alpha: 0.05),
                          _teal.withValues(alpha: 0.05),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: _blue.withValues(alpha: 0.15)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [_blue, _teal],
                            ),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.delivery_dining_rounded,
                            color: _white,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.livreur.nom,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13,
                                  color: _dark,
                                ),
                              ),
                              Text(
                                '${widget.livreur.vehicule} · '
                                '${widget.livreur.note}⭐ · '
                                '~${widget.livreur.tempsMin} min',
                                style: TextStyle(fontSize: 11, color: _grey),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          widget.fmt(widget.livreur.prixLivraison),
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 14,
                            color: _blue,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),

          // Bouton confirmer
          Container(
            color: _white,
            padding: EdgeInsets.fromLTRB(
              16,
              12,
              16,
              MediaQuery.of(context).padding.bottom + 14,
            ),
            child: GestureDetector(
              onTap: () {
                if (!_key.currentState!.validate()) return;
                String adresse;
                switch (_mode) {
                  case 'gps':
                    adresse =
                        'Position GPS — Secteur 15, Ouagadougou '
                        '(12.3714, -1.5197)';
                    break;
                  case 'carte':
                    adresse = _adrCtrl.text.isNotEmpty
                        ? _adrCtrl.text
                        : '${_point.latitude.toStringAsFixed(4)}, '
                              '${_point.longitude.toStringAsFixed(4)}';
                    break;
                  default:
                    adresse = _adrCtrl.text.isNotEmpty
                        ? _adrCtrl.text
                        : _latCtrl.text.isNotEmpty
                        ? '${_latCtrl.text}, ${_lngCtrl.text}'
                        : 'Adresse non précisée';
                }
                widget.onConfirmer({
                  'adresse': adresse,
                  'estMoi': _cEstMoi.toString(),
                  'acheteurNom': _acheteurNomCtrl.text,
                  'acheteurTel': _acheteurTelCtrl.text,
                  'recepteur': _cEstMoi ? _acheteurNomCtrl.text : _nomCtrl.text,
                  'tel': _cEstMoi ? _acheteurTelCtrl.text : _telCtrl.text,
                });
              },
              child: Container(
                height: 52,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [_blue, _teal]),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: _blue.withValues(alpha: 0.35),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.check_circle_outline_rounded,
                        color: _white,
                        size: 18,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Confirmer et passer au paiement',
                        style: TextStyle(
                          color: _white,
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionHeader(String emoji, String titre, String sous) => Row(
    children: [
      Text(emoji, style: const TextStyle(fontSize: 16)),
      const SizedBox(width: 6),
      Text(
        titre,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w800,
          color: _dark,
        ),
      ),
      const Spacer(),
      if (sous.isNotEmpty)
        Text(sous, style: TextStyle(fontSize: 11, color: _grey)),
    ],
  );

  Widget _modeSelector() => Container(
    decoration: BoxDecoration(
      color: _white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: Colors.grey.shade200),
    ),
    child: Column(
      children: [
        _modeBtn(
          'gps',
          Icons.my_location_rounded,
          'Ma position GPS',
          'Localisation automatique',
          _green,
        ),
        Divider(height: 1, color: Colors.grey.shade100),
        _modeBtn(
          'carte',
          Icons.map_outlined,
          'Choisir sur la carte',
          'Pointer l\'emplacement exact',
          _blue,
        ),
        Divider(height: 1, color: Colors.grey.shade100),
        _modeBtn(
          'coordonnees',
          Icons.edit_location_alt_outlined,
          'Coordonnées GPS',
          'Latitude / Longitude',
          const Color(0xFF7C3AED),
        ),
      ],
    ),
  );

  Widget _modeBtn(
    String mode,
    IconData icon,
    String titre,
    String sous,
    Color c,
  ) {
    final s = _mode == mode;
    return GestureDetector(
      onTap: () => setState(() {
        _mode = mode;
        _adrCtrl.clear();
      }),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: s ? c.withValues(alpha: 0.05) : _white,
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: s ? c.withValues(alpha: 0.12) : Colors.grey.shade100,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: s ? c : Colors.grey, size: 19),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titre,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: s ? c : _dark,
                    ),
                  ),
                  Text(
                    sous,
                    style: TextStyle(
                      fontSize: 11,
                      color: _grey.withValues(alpha: 0.8),
                    ),
                  ),
                ],
              ),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: s ? c : _white,
                shape: BoxShape.circle,
                border: Border.all(
                  color: s ? c : Colors.grey.shade300,
                  width: 2,
                ),
              ),
              child: s
                  ? const Icon(Icons.check_rounded, color: _white, size: 12)
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  Widget _recepteurBtn(bool estMoi, IconData icon, String titre, String sous) {
    final s = _cEstMoi == estMoi;
    return GestureDetector(
      onTap: () => setState(() => _cEstMoi = estMoi),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: s ? _blue.withValues(alpha: 0.05) : _white,
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: s ? _blue.withValues(alpha: 0.12) : Colors.grey.shade100,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: s ? _blue : Colors.grey, size: 19),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titre,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: s ? _blue : _dark,
                    ),
                  ),
                  Text(
                    sous,
                    style: TextStyle(
                      fontSize: 11,
                      color: _grey.withValues(alpha: 0.8),
                    ),
                  ),
                ],
              ),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: s ? _blue : _white,
                shape: BoxShape.circle,
                border: Border.all(
                  color: s ? _blue : Colors.grey.shade300,
                  width: 2,
                ),
              ),
              child: s
                  ? const Icon(Icons.check_rounded, color: _white, size: 12)
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  Widget _gpsCard() => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: const Color(0xFFDCFCE7),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: _green.withValues(alpha: 0.3)),
    ),
    child: Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: _green.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.my_location_rounded, color: _green, size: 18),
        ),
        const SizedBox(width: 10),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Position GPS détectée',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: _green,
                  fontSize: 13,
                ),
              ),
              Text(
                'Secteur 15, Ouagadougou\nLat: 12.3714  Lng: -1.5197',
                style: TextStyle(fontSize: 11, color: _grey),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _carteWidget() => ClipRRect(
    borderRadius: BorderRadius.circular(16),
    child: SizedBox(
      height: 260,
      child: FlutterMap(
        mapController: _mapCtrl,
        options: MapOptions(
          initialCenter: _point,
          initialZoom: 14,
          onTap: (_, p) => setState(() {
            _point = p;
            _adrCtrl.text =
                '${p.latitude.toStringAsFixed(5)}, '
                '${p.longitude.toStringAsFixed(5)}';
          }),
        ),
        children: [
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'com.example.godeliver_2026',
          ),
          MarkerLayer(
            markers: [
              Marker(
                point: _point,
                width: 40,
                height: 52,
                child: Column(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [_blue, _teal]),
                        shape: BoxShape.circle,
                        border: Border.all(color: _white, width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: _blue.withValues(alpha: 0.3),
                            blurRadius: 8,
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.home_rounded,
                        color: _white,
                        size: 18,
                      ),
                    ),
                    Container(
                      width: 3,
                      height: 14,
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [_blue, _teal],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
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
  );

  Widget _infoBox(String text) => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: _blue.withValues(alpha: 0.05),
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: _blue.withValues(alpha: 0.15)),
    ),
    child: Row(
      children: [
        const Icon(Icons.touch_app_outlined, color: _blue, size: 15),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text, style: const TextStyle(fontSize: 12, color: _blue)),
        ),
      ],
    ),
  );

  Widget _coordCard(String text) => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: _white,
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: Colors.grey.shade200),
    ),
    child: Row(
      children: [
        const Icon(Icons.location_on_rounded, color: _blue, size: 14),
        const SizedBox(width: 6),
        Expanded(
          child: Text(text, style: const TextStyle(fontSize: 12, color: _dark)),
        ),
      ],
    ),
  );

  Widget _champForm({
    required TextEditingController ctrl,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType type = TextInputType.text,
    int lines = 1,
    String? Function(String?)? validator,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: _dark,
        ),
      ),
      const SizedBox(height: 5),
      TextFormField(
        controller: ctrl,
        keyboardType: type,
        maxLines: lines,
        validator: validator,
        style: const TextStyle(fontSize: 13, color: _dark),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(
            color: _grey.withValues(alpha: 0.4),
            fontSize: 12,
          ),
          prefixIcon: Icon(icon, size: 17, color: _grey.withValues(alpha: 0.6)),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 13,
          ),
          filled: true,
          fillColor: _white,
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.shade200),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: _blue, width: 1.5),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFEF4444)),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFEF4444), width: 1.5),
          ),
        ),
      ),
    ],
  );

  Widget _miniField(
    TextEditingController ctrl,
    String hint,
    void Function(String) onChange,
  ) => TextFormField(
    controller: ctrl,
    keyboardType: TextInputType.number,
    onChanged: onChange,
    style: const TextStyle(fontSize: 12, color: _dark),
    decoration: InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: _grey.withValues(alpha: 0.4), fontSize: 11),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      filled: true,
      fillColor: _white,
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: Colors.grey.shade200),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: _blue, width: 1.5),
      ),
    ),
  );
}