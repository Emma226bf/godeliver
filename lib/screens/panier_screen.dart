import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'checkout_screen.dart';
import 'chat_screen.dart';
import '../services/godeliver_state.dart';

// ─── Modèles ──────────────────────────────────────────────────────────────────
class CartItem {
  final String name;
  final String brand;
  final String detail;
  final int price;
  final int quantity;
  final IconData icon;
  final String? imageUrl;

  const CartItem({
    required this.name,
    required this.brand,
    required this.detail,
    required this.price,
    required this.quantity,
    required this.icon,
    this.imageUrl,
  });

  CartItem copyWith({
    String? name, String? brand, String? detail,
    int? price, int? quantity, IconData? icon, String? imageUrl,
  }) => CartItem(
    name: name ?? this.name, brand: brand ?? this.brand,
    detail: detail ?? this.detail, price: price ?? this.price,
    quantity: quantity ?? this.quantity, icon: icon ?? this.icon,
    imageUrl: imageUrl ?? this.imageUrl,
  );
}

List<CartItem> globalCartItems = [];

class LivreurProche {
  final String id, nom, vehicule, zone;
  final double note, distanceKm;
  final int livraisons, tempsMin, prixLivraison;
  final bool disponible;
  final LatLng position;

  const LivreurProche({
    required this.id, required this.nom, required this.vehicule,
    required this.zone, required this.note, required this.distanceKm,
    required this.livraisons, required this.tempsMin,
    required this.prixLivraison, required this.disponible,
    required this.position,
  });
}

const LatLng _positionBoutique = LatLng(12.3714, -1.5197);

final List<LivreurProche> _livreursProches = [
  const LivreurProche(id: 'L001', nom: 'Madi Konaté', note: 4.8,
      livraisons: 47, distanceKm: 1.2, tempsMin: 8, disponible: true,
      vehicule: 'Moto', zone: 'Secteur 15', prixLivraison: 500,
      position: LatLng(12.3780, -1.5120)),
  const LivreurProche(id: 'L002', nom: 'Adama Sawadogo', note: 4.6,
      livraisons: 63, distanceKm: 2.1, tempsMin: 14, disponible: true,
      vehicule: 'Moto', zone: 'Patte d\'Oie', prixLivraison: 750,
      position: LatLng(12.3650, -1.5350)),
  const LivreurProche(id: 'L003', nom: 'Issouf Compaoré', note: 4.3,
      livraisons: 21, distanceKm: 3.5, tempsMin: 22, disponible: true,
      vehicule: 'Vélo', zone: 'Wemtenga', prixLivraison: 400,
      position: LatLng(12.3820, -1.5050)),
  const LivreurProche(id: 'L004', nom: 'Fatou Traoré', note: 4.9,
      livraisons: 89, distanceKm: 0.8, tempsMin: 5, disponible: false,
      vehicule: 'Moto', zone: 'Gounghin', prixLivraison: 600,
      position: LatLng(12.3680, -1.5280)),
];

// ─── PANIER SCREEN ────────────────────────────────────────────────────────────
class PanierScreen extends StatefulWidget {
  const PanierScreen({super.key});
  @override State<PanierScreen> createState() => _PanierScreenState();
}

class _PanierScreenState extends State<PanierScreen> {
  static const _blue    = Color(0xFF2196F3);
  static const _teal    = Color(0xFF00BFA5);
  static const _dark    = Color(0xFF1A1A1E);
  static const _grey    = Color(0xFF6B7280);
  static const _bgLight = Color(0xFFF4F7FB);

  LivreurProche? _livreur;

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
  int get _sub   => _items.fold(0, (s, i) => s + i.price * i.quantity);
  int get _disc  => _sub > 0 ? 500 : 0;
  int get _frais => _livreur?.prixLivraison ?? 0;
  int get _total => _sub - _disc + _frais;

  void _inc(int i) => setState(() =>
      globalCartItems[i] = globalCartItems[i].copyWith(
          quantity: globalCartItems[i].quantity + 1));

  void _dec(int i) {
    if (globalCartItems[i].quantity > 1) {
      setState(() => globalCartItems[i] = globalCartItems[i].copyWith(
          quantity: globalCartItems[i].quantity - 1));
    } else _askRemove(i);
  }

  void _del(int i) => setState(() => globalCartItems.removeAt(i));

  Future<void> _askRemove(int i) async {
    final ok = await showDialog<bool>(context: context,
        builder: (c) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Retirer l\'article ?'),
          content: Text('Supprimer "${_items[i].name}" ?'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false),
                child: const Text('Annuler')),
            TextButton(onPressed: () => Navigator.pop(c, true),
                style: TextButton.styleFrom(foregroundColor: Colors.red),
                child: const Text('Supprimer')),
          ],
        ));
    if (ok == true) _del(i);
  }

  // ── Étape 1 : carte livreurs autour de la boutique ──────────────────────
  void _choisirLivreur() {
    showModalBottomSheet(
      context: context, isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _LivreurSheet(
        livreurActuel: _livreur,
        fmt: _fmt,
        onChoix: (l) => setState(() => _livreur = l),
        onContinuer: (l) {
          setState(() => _livreur = l);
          Navigator.pop(context);
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _renseignerLivraison(l);
          });
        },
      ),
    );
  }

  // ── Étape 2 : infos livraison ────────────────────────────────────────────
  void _renseignerLivraison(LivreurProche l) {
    showModalBottomSheet(
      context: context, isScrollControlled: true,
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

  // ── Étape 3 : confirmer + notification ───────────────────────────────────
  void _confirmer(Map<String, String> infos) {
    goDeliverState.envoyerDemande(
      livreurId: _livreur!.id,
      livreurNom: _livreur!.nom,
      articles: _items.map((i) => '${i.name} x${i.quantity}').toList(),
      montantTotal: _total,
      fraisLivraison: _livreur!.prixLivraison,
      adresseLivraison: infos['adresse'] ?? 'Ouagadougou',
      acheteurNom: infos['recepteur'] ?? 'Vous',
    );

    showDialog(
      context: context, barrierDismissible: false,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 64, height: 64,
            decoration: BoxDecoration(color: const Color(0xFFEAF3DE),
                borderRadius: BorderRadius.circular(32)),
            child: const Icon(Icons.check_circle_outline,
                color: Color(0xFF16A34A), size: 36)),
          const SizedBox(height: 14),
          const Text('Demande envoyée !',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text('Livreur : ${_livreur!.nom}',
              style: const TextStyle(fontSize: 13, color: _grey)),
          const SizedBox(height: 8),
          _infoRow(Icons.store_outlined, 'Collecte', 'Boutique Sahel — Secteur 15'),
          const SizedBox(height: 6),
          _infoRow(Icons.location_on_rounded, 'Livraison', infos['adresse'] ?? ''),
          const SizedBox(height: 6),
          _infoRow(Icons.person_outline_rounded, 'Récepteur',
              infos['estMoi'] == 'true' ? 'Moi-même' : (infos['recepteur'] ?? '')),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
                color: const Color(0xFFF59E0B).withOpacity(0.1),
                borderRadius: BorderRadius.circular(8)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.delivery_dining_rounded,
                  color: Color(0xFFF59E0B), size: 16),
              const SizedBox(width: 6),
              Text('~${_livreur!.tempsMin} min estimé',
                  style: const TextStyle(fontSize: 12,
                      color: Color(0xFFF59E0B), fontWeight: FontWeight.w600)),
            ]),
          ),
          const SizedBox(height: 14),
          SizedBox(width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(
                    builder: (_) => CheckoutScreen(
                      items: _items.map((i) => CheckoutItem(
                          name: i.name, detail: '${i.brand} • ${i.detail}',
                          price: i.price, quantity: i.quantity,
                          icon: i.icon)).toList(),
                      subTotal: _sub, discount: _disc, total: _total,
                    )));
              },
              style: ElevatedButton.styleFrom(backgroundColor: _blue,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10))),
              child: const Text('Passer au paiement',
                  style: TextStyle(color: Colors.white,
                      fontWeight: FontWeight.bold)),
            )),
        ]),
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String val) => Row(children: [
    Icon(icon, size: 14, color: _grey),
    const SizedBox(width: 6),
    Text('$label : ', style: const TextStyle(fontSize: 11, color: _grey)),
    Expanded(child: Text(val, style: const TextStyle(
        fontSize: 11, fontWeight: FontWeight.w600,
        color: Color(0xFF1A1A2E)),
        overflow: TextOverflow.ellipsis)),
  ]);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white, elevation: 0,
        leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded, color: _dark),
            onPressed: () => Navigator.pop(context)),
        title: const Text('Mon Panier', style: TextStyle(
            color: _dark, fontWeight: FontWeight.bold, fontSize: 20)),
        centerTitle: true,
      ),
      body: _items.isEmpty ? _empty() : _body(),
    );
  }

  Widget _body() => Column(children: [
    Expanded(child: ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      itemCount: _items.length,
      physics: const BouncingScrollPhysics(),
      itemBuilder: (_, i) => _card(i, _items[i]),
    )),
    _summary(),
  ]);

  Widget _empty() => Center(child: Padding(
    padding: const EdgeInsets.symmetric(horizontal: 40),
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      Icon(Icons.shopping_cart_outlined, size: 80,
          color: _grey.withOpacity(0.4)),
      const SizedBox(height: 24),
      const Text('Votre panier est vide',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold,
              color: _dark)),
      const SizedBox(height: 8),
      Text('Ajoutez des articles pour commencer.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14, color: _grey)),
      const SizedBox(height: 32),
      ElevatedButton(
        onPressed: () => Navigator.pop(context),
        style: ElevatedButton.styleFrom(backgroundColor: _blue,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16))),
        child: const Text('Continuer mes achats',
            style: TextStyle(fontWeight: FontWeight.bold)),
      ),
    ]),
  ));

  Widget _card(int idx, CartItem item) {
    return Dismissible(
      key: ValueKey('${item.name}_$idx'),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) async {
        return await showDialog<bool>(context: context,
            builder: (c) => AlertDialog(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
              title: const Text('Retirer l\'article ?'),
              content: Text('Supprimer "${item.name}" ?'),
              actions: [
                TextButton(onPressed: () => Navigator.pop(c, false),
                    child: const Text('Annuler')),
                TextButton(onPressed: () => Navigator.pop(c, true),
                    style: TextButton.styleFrom(foregroundColor: Colors.red),
                    child: const Text('Supprimer')),
              ],
            )) ?? false;
      },
      onDismissed: (_) => _del(idx),
      background: Container(
        margin: const EdgeInsets.only(bottom: 16),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(color: Colors.red.shade50,
            borderRadius: BorderRadius.circular(18)),
        child: const Icon(Icons.delete_outline_rounded,
            color: Colors.red, size: 26),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04),
              blurRadius: 10, offset: const Offset(0, 4))],
        ),
        child: Row(children: [
          Container(width: 70, height: 70,
            decoration: BoxDecoration(color: _bgLight,
                borderRadius: BorderRadius.circular(14)),
            child: item.imageUrl != null
                ? ClipRRect(borderRadius: BorderRadius.circular(14),
                child: Image.network(item.imageUrl!, fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Icon(item.icon,
                        color: _blue.withOpacity(0.5), size: 30)))
                : Icon(item.icon, color: _blue.withOpacity(0.5), size: 30),
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
              children: [
            Text(item.name, style: const TextStyle(fontWeight: FontWeight.bold,
                fontSize: 15, color: _dark)),
            Text('${item.brand} • ${item.detail}',
                style: const TextStyle(fontSize: 12, color: _grey)),
            const SizedBox(height: 8),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text(_fmt(item.price), style: const TextStyle(
                  fontWeight: FontWeight.bold, fontSize: 16, color: _blue)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: _bgLight,
                    borderRadius: BorderRadius.circular(10)),
                child: Row(children: [
                  _qb(Icons.remove, () => _dec(idx)),
                  Padding(padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Text('${item.quantity}',
                          style: const TextStyle(fontWeight: FontWeight.bold))),
                  _qb(Icons.add, () => _inc(idx)),
                ]),
              ),
            ]),
          ])),
        ]),
      ),
    );
  }

  Widget _qb(IconData icon, VoidCallback fn) => GestureDetector(
    onTap: fn,
    child: Container(width: 22, height: 22,
        decoration: BoxDecoration(color: Colors.white,
            borderRadius: BorderRadius.circular(6)),
        child: Icon(icon, size: 14, color: _dark)),
  );

  Widget _summary() => Container(
    padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05),
          blurRadius: 20, offset: const Offset(0, -10))],
    ),
    child: Column(children: [
      if (_livreur != null)
        Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: _blue.withOpacity(0.06),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _blue.withOpacity(0.2)),
          ),
          child: Row(children: [
            const Icon(Icons.delivery_dining_rounded, color: _blue, size: 20),
            const SizedBox(width: 8),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                children: [
              Text(_livreur!.nom, style: const TextStyle(
                  fontWeight: FontWeight.bold, fontSize: 13, color: _dark)),
              Text('~${_livreur!.tempsMin} min · ${_livreur!.distanceKm} km · '
                  '${_fmt(_livreur!.prixLivraison)}',
                  style: const TextStyle(fontSize: 11, color: _grey)),
            ])),
            GestureDetector(
              onTap: _choisirLivreur,
              child: const Text('Changer', style: TextStyle(
                  fontSize: 12, color: _blue, fontWeight: FontWeight.w600)),
            ),
          ]),
        ),

      _srow('Sous-total', _fmt(_sub)),
      const SizedBox(height: 6),
      _srow('Remise', '- ${_fmt(_disc)}', disc: true),
      if (_livreur != null) ...[
        const SizedBox(height: 6),
        _srow('Livraison', _fmt(_livreur!.prixLivraison)),
      ],
      const Padding(padding: EdgeInsets.symmetric(vertical: 10),
          child: Divider()),
      _srow('Total', _fmt(_total), tot: true),
      const SizedBox(height: 14),

      // Bouton unique
      GestureDetector(
        onTap: _livreur == null
            ? _choisirLivreur
            : () => _renseignerLivraison(_livreur!),
        child: Container(
          height: 56, width: double.infinity,
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [_blue, _teal]),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(color: _blue.withOpacity(0.3),
                blurRadius: 12, offset: const Offset(0, 6))],
          ),
          child: Center(child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(_livreur == null
                ? Icons.delivery_dining_rounded
                : Icons.payment_rounded,
                color: Colors.white, size: 20),
            const SizedBox(width: 8),
            Text(
              _livreur == null
                  ? 'Choisir un livreur'
                  : 'Renseigner la livraison →',
              style: const TextStyle(color: Colors.white,
                  fontWeight: FontWeight.bold, fontSize: 15),
            ),
          ])),
        ),
      ),
    ]),
  );

  Widget _srow(String l, String v, {bool disc = false, bool tot = false}) =>
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text(l, style: TextStyle(
            color: tot ? _dark : _grey,
            fontSize: tot ? 16 : 13,
            fontWeight: tot ? FontWeight.bold : FontWeight.normal)),
        Text(v, style: TextStyle(
            color: disc ? const Color(0xFF16A34A) : (tot ? _blue : _dark),
            fontWeight: tot ? FontWeight.bold : FontWeight.w600,
            fontSize: tot ? 18 : 14)),
      ]);
}

// ═══════════════════════════════════════════════════════════════════════════════
// BOTTOM SHEET A — Carte livreurs autour de la boutique
// ═══════════════════════════════════════════════════════════════════════════════
class _LivreurSheet extends StatefulWidget {
  final LivreurProche? livreurActuel;
  final String Function(num) fmt;
  final void Function(LivreurProche) onChoix;
  final void Function(LivreurProche) onContinuer;

  const _LivreurSheet({
    required this.livreurActuel, required this.fmt,
    required this.onChoix, required this.onContinuer,
  });

  @override State<_LivreurSheet> createState() => _LivreurSheetState();
}

class _LivreurSheetState extends State<_LivreurSheet> {
  static const _blue = Color(0xFF2196F3);
  static const _teal = Color(0xFF00BFA5);
  static const _dark = Color(0xFF1A1A2E);
  static const _grey = Color(0xFF6B7280);

  LivreurProche? _sel;
  final _map = MapController();

  @override
  void initState() {
    super.initState();
    _sel = widget.livreurActuel;
  }

  @override
  Widget build(BuildContext context) {
    final dispo = _livreursProches.where((l) => l.disponible).length;
    return Container(
      height: MediaQuery.of(context).size.height * 0.91,
      decoration: const BoxDecoration(color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      child: Column(children: [
        _handle(),
        // Header
        Padding(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Row(children: [
            const Text('Livreurs près de la boutique',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold,
                    color: _dark)),
            const Spacer(),
            _badge('$dispo actifs', const Color(0xFF16A34A),
                const Color(0xFFEAF3DE)),
          ]),
        ),

        // Carte OSM
        Expanded(flex: 5, child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey.shade200)),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: FlutterMap(
              mapController: _map,
              options: const MapOptions(
                initialCenter: _positionBoutique, initialZoom: 13.5,
                interactionOptions:
                    InteractionOptions(flags: InteractiveFlag.all),
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.example.godeliver_2026',
                ),
                CircleLayer(circles: [CircleMarker(
                  point: _positionBoutique, radius: 2000,
                  color: _blue.withOpacity(0.07),
                  borderColor: _blue.withOpacity(0.3),
                  borderStrokeWidth: 1.5, useRadiusInMeter: true,
                )]),
                MarkerLayer(markers: [
                  // Boutique
                  Marker(point: _positionBoutique, width: 52, height: 58,
                    child: Column(children: [
                      Container(width: 36, height: 36,
                        decoration: BoxDecoration(color: const Color(0xFFDC2626),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2.5),
                            boxShadow: [BoxShadow(
                                color: Colors.black.withOpacity(0.2),
                                blurRadius: 6)]),
                        child: const Icon(Icons.storefront_rounded,
                            color: Colors.white, size: 18)),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 5, vertical: 2),
                        decoration: BoxDecoration(
                            color: const Color(0xFFDC2626),
                            borderRadius: BorderRadius.circular(4)),
                        child: const Text('Boutique',
                            style: TextStyle(color: Colors.white, fontSize: 9,
                                fontWeight: FontWeight.bold)),
                      ),
                    ]),
                  ),
                  // Livreurs
                  ..._livreursProches.map((l) {
                    final s = _sel?.id == l.id;
                    return Marker(
                      point: l.position, width: 54, height: 58,
                      child: GestureDetector(
                        onTap: l.disponible ? () {
                          setState(() => _sel = l);
                          widget.onChoix(l);
                          _map.move(l.position, 14.5);
                        } : null,
                        child: Column(children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            width: 38, height: 38,
                            decoration: BoxDecoration(
                              color: s ? _blue
                                  : (l.disponible ? Colors.white
                                      : Colors.grey.shade200),
                              shape: BoxShape.circle,
                              border: Border.all(
                                  color: s ? _blue
                                      : (l.disponible ? _blue : Colors.grey),
                                  width: s ? 2.5 : 1.5),
                            ),
                            child: Icon(Icons.delivery_dining_rounded, size: 20,
                                color: s ? Colors.white
                                    : (l.disponible ? _blue : Colors.grey)),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 5, vertical: 2),
                            decoration: BoxDecoration(
                              color: s ? _blue : Colors.white,
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                  color: s ? _blue : Colors.grey.shade300),
                            ),
                            child: Text(l.nom.split(' ').first,
                                style: TextStyle(fontSize: 9,
                                    fontWeight: FontWeight.bold,
                                    color: s ? Colors.white : _dark)),
                          ),
                        ]),
                      ),
                    );
                  }),
                ]),
              ],
            ),
          ),
        )),

        // Légende
        Padding(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Row(children: [
            _leg(const Color(0xFFDC2626), Icons.storefront_rounded, 'Boutique'),
            const SizedBox(width: 14),
            _leg(_blue, Icons.delivery_dining_rounded, 'Livreur dispo'),
            const SizedBox(width: 14),
            _leg(Colors.grey, Icons.delivery_dining_rounded, 'Occupé'),
          ]),
        ),

        // Liste
        Expanded(flex: 4, child: ListView.builder(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
          itemCount: _livreursProches.length,
          itemBuilder: (_, i) {
            final l = _livreursProches[i];
            final s = _sel?.id == l.id;
            return GestureDetector(
              onTap: l.disponible ? () {
                setState(() => _sel = l);
                widget.onChoix(l);
                _map.move(l.position, 14.5);
              } : null,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: s ? _blue.withOpacity(0.06) : Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: s ? _blue : Colors.grey.shade200,
                      width: s ? 1.5 : 1),
                ),
                child: Row(children: [
                  Container(width: 42, height: 42,
                    decoration: BoxDecoration(
                        color: l.disponible
                            ? _blue.withOpacity(0.1) : Colors.grey.shade100,
                        shape: BoxShape.circle),
                    child: Icon(Icons.person_rounded,
                        color: l.disponible ? _blue : Colors.grey, size: 22)),
                  const SizedBox(width: 10),
                  Expanded(child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Expanded(child: Text(l.nom, style: TextStyle(
                          fontSize: 13, fontWeight: FontWeight.bold,
                          color: l.disponible ? _dark : Colors.grey),
                          overflow: TextOverflow.ellipsis)),
                      _badge(l.disponible ? 'Disponible' : 'Occupé',
                          l.disponible
                              ? const Color(0xFF16A34A) : Colors.grey,
                          l.disponible
                              ? const Color(0xFFEAF3DE) : Colors.grey.shade100),
                    ]),
                    const SizedBox(height: 3),
                    Row(children: [
                      const Icon(Icons.star_rounded, size: 12,
                          color: Color(0xFFF59E0B)),
                      Text(' ${l.note}  ·  ${l.vehicule}'
                          '  ·  ${l.livraisons} livraisons',
                          style: const TextStyle(fontSize: 11, color: _grey)),
                    ]),
                  ])),
                  const SizedBox(width: 8),
                  Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Text('${l.distanceKm} km',
                        style: const TextStyle(fontSize: 12,
                            fontWeight: FontWeight.w600, color: _dark)),
                    Text('~${l.tempsMin} min',
                        style: const TextStyle(fontSize: 11, color: _grey)),
                    Text(widget.fmt(l.prixLivraison),
                        style: const TextStyle(fontSize: 11,
                            fontWeight: FontWeight.bold, color: _blue)),
                    if (l.disponible)
                      GestureDetector(
                        onTap: () => Navigator.push(context, MaterialPageRoute(
                            builder: (_) => ChatScreen(
                                nomInterlocuteur: l.nom,
                                interlocuteurDisponible: true))),
                        child: Container(
                          margin: const EdgeInsets.only(top: 3),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                              border: Border.all(color: _blue),
                              borderRadius: BorderRadius.circular(6)),
                          child: const Text('Chat',
                              style: TextStyle(fontSize: 10, color: _blue,
                                  fontWeight: FontWeight.w600)),
                        ),
                      ),
                  ]),
                  if (s) Padding(padding: const EdgeInsets.only(left: 6),
                      child: Icon(Icons.check_circle_rounded,
                          color: _blue, size: 20)),
                ]),
              ),
            );
          },
        )),

        // Bouton
        Padding(
          padding: EdgeInsets.fromLTRB(16, 8, 16,
              MediaQuery.of(context).padding.bottom + 12),
          child: GestureDetector(
            onTap: _sel == null ? null : () => widget.onContinuer(_sel!),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              height: 52,
              decoration: BoxDecoration(
                gradient: _sel != null
                    ? const LinearGradient(colors: [_blue, _teal]) : null,
                color: _sel == null ? Colors.grey.shade200 : null,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Center(child: Text(
                _sel == null
                    ? 'Sélectionnez un livreur sur la carte'
                    : 'Continuer avec ${_sel!.nom} →',
                style: TextStyle(
                    color: _sel == null ? Colors.grey : Colors.white,
                    fontWeight: FontWeight.bold, fontSize: 14),
              )),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _handle() => Container(
    margin: const EdgeInsets.only(top: 10, bottom: 6),
    width: 40, height: 4,
    decoration: BoxDecoration(color: Colors.grey.shade300,
        borderRadius: BorderRadius.circular(2)));

  Widget _badge(String text, Color color, Color bg) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
    child: Text(text, style: TextStyle(fontSize: 10, color: color,
        fontWeight: FontWeight.w600)));

  Widget _leg(Color c, IconData icon, String label) => Row(children: [
    Container(width: 14, height: 14,
        decoration: BoxDecoration(color: c, shape: BoxShape.circle),
        child: Icon(icon, size: 8, color: Colors.white)),
    const SizedBox(width: 4),
    Text(label, style: const TextStyle(fontSize: 10, color: _grey)),
  ]);
}

// ═══════════════════════════════════════════════════════════════════════════════
// BOTTOM SHEET B — Infos livraison (point remise + récepteur)
// ═══════════════════════════════════════════════════════════════════════════════
class _InfosLivraisonSheet extends StatefulWidget {
  final LivreurProche livreur;
  final String boutique;
  final String Function(num) fmt;
  final void Function(Map<String, String>) onConfirmer;

  const _InfosLivraisonSheet({
    required this.livreur, required this.boutique,
    required this.fmt, required this.onConfirmer,
  });

  @override
  State<_InfosLivraisonSheet> createState() => _InfosLivraisonSheetState();
}

class _InfosLivraisonSheetState extends State<_InfosLivraisonSheet> {
  static const _blue = Color(0xFF2196F3);
  static const _teal = Color(0xFF00BFA5);
  static const _dark = Color(0xFF1A1A2E);
  static const _grey = Color(0xFF6B7280);

  final _key       = GlobalKey<FormState>();
  final _nomCtrl   = TextEditingController();
  final _telCtrl   = TextEditingController();
  final _adrCtrl   = TextEditingController();
  final _latCtrl   = TextEditingController();
  final _lngCtrl   = TextEditingController();

  // Qui reçoit ?
  bool _cEstMoi = true;
  // Mode localisation
  String _mode = 'gps'; // gps | carte | coordonnees
  LatLng _point = const LatLng(12.3714, -1.5197);
  final _mapCtrl = MapController();

  @override
  void dispose() {
    _nomCtrl.dispose(); _telCtrl.dispose();
    _adrCtrl.dispose(); _latCtrl.dispose(); _lngCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.93,
      decoration: const BoxDecoration(
          color: Color(0xFFF4F7FB),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      child: Column(children: [
        // Handle
        Container(margin: const EdgeInsets.only(top: 10, bottom: 0),
            width: 40, height: 4,
            decoration: BoxDecoration(color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2))),

        // Header
        Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Row(children: [
            GestureDetector(onTap: () => Navigator.pop(context),
                child: const Icon(Icons.arrow_back_ios_rounded,
                    size: 18, color: _dark)),
            const SizedBox(width: 10),
            Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Infos de livraison',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold,
                      color: _dark)),
              Text('Livreur : ${widget.livreur.nom}',
                  style: const TextStyle(fontSize: 12, color: _grey)),
            ])),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(color: _blue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10)),
              child: Text(widget.fmt(widget.livreur.prixLivraison),
                  style: const TextStyle(fontSize: 12,
                      fontWeight: FontWeight.bold, color: _blue)),
            ),
          ]),
        ),

        Expanded(child: Form(
          key: _key,
          child: ListView(
            padding: const EdgeInsets.all(16),
            physics: const BouncingScrollPhysics(),
            children: [

              // ── Point de collecte (auto) ───────────────────────
              _titre('🏪 Point de collecte'),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Row(children: [
                  Container(width: 36, height: 36,
                    decoration: BoxDecoration(
                        color: const Color(0xFFDC2626).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8)),
                    child: const Icon(Icons.storefront_rounded,
                        color: Color(0xFFDC2626), size: 20)),
                  const SizedBox(width: 10),
                  Expanded(child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(widget.boutique,
                        style: const TextStyle(fontSize: 13,
                            fontWeight: FontWeight.bold, color: _dark)),
                    const Text('Point de départ du colis',
                        style: TextStyle(fontSize: 11, color: _grey)),
                  ])),
                  const Icon(Icons.lock_outline_rounded,
                      size: 14, color: _grey),
                ]),
              ),

              const SizedBox(height: 20),

              // ── Point de remise ────────────────────────────────
              _titre('📍 Où livrer le colis ?'),
              const SizedBox(height: 8),

              // Choix mode
              Container(
                decoration: BoxDecoration(color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade200)),
                child: Column(children: [
                  _modeBtn('gps', Icons.my_location_rounded,
                      'Ma position GPS actuelle',
                      'Localisation automatique',
                      const Color(0xFF16A34A)),
                  Divider(height: 1, color: Colors.grey.shade100),
                  _modeBtn('carte', Icons.map_outlined,
                      'Choisir sur la carte',
                      'Appuyer pour pointer l\'emplacement exact',
                      _blue),
                  Divider(height: 1, color: Colors.grey.shade100),
                  _modeBtn('coordonnees', Icons.edit_location_alt_outlined,
                      'Entrer les coordonnées',
                      'Latitude / Longitude ou adresse exacte',
                      const Color(0xFF7C3AED)),
                ]),
              ),
              const SizedBox(height: 12),

              // GPS
              if (_mode == 'gps')
                _gpsCard(),

              // Carte interactive
              if (_mode == 'carte') ...[
                _infoBox(Icons.touch_app_outlined,
                    'Appuyez sur la carte pour placer votre point de livraison',
                    _blue),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: SizedBox(height: 270,
                    child: FlutterMap(
                      mapController: _mapCtrl,
                      options: MapOptions(
                        initialCenter: _point, initialZoom: 14,
                        onTap: (_, p) => setState(() {
                          _point = p;
                          _adrCtrl.text =
                              '${p.latitude.toStringAsFixed(5)}, '
                              '${p.longitude.toStringAsFixed(5)}';
                        }),
                      ),
                      children: [
                        TileLayer(
                          urlTemplate:
                              'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                          userAgentPackageName: 'com.example.godeliver_2026',
                        ),
                        MarkerLayer(markers: [
                          Marker(point: _point, width: 40, height: 52,
                            child: Column(children: [
                              Container(width: 36, height: 36,
                                decoration: BoxDecoration(color: _blue,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                        color: Colors.white, width: 2)),
                                child: const Icon(Icons.home_rounded,
                                    color: Colors.white, size: 18)),
                              Container(width: 3, height: 14, color: _blue),
                            ])),
                        ]),
                      ],
                    ),
                  ),
                ),
                if (_adrCtrl.text.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Container(padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey.shade200)),
                    child: Row(children: [
                      const Icon(Icons.location_on_rounded,
                          color: _blue, size: 14),
                      const SizedBox(width: 6),
                      Expanded(child: Text(_adrCtrl.text,
                          style: const TextStyle(
                              fontSize: 12, color: _dark))),
                    ]),
                  ),
                ],
              ],

              // Coordonnées manuelles
              if (_mode == 'coordonnees') ...[
                _champForm(ctrl: _adrCtrl, label: 'Adresse / lieu',
                    hint: 'Ex: Secteur 22, Ouagadougou',
                    icon: Icons.location_on_outlined, lines: 2),
                const SizedBox(height: 8),
                Row(children: [
                  const Icon(Icons.gps_fixed, size: 13, color: _grey),
                  const SizedBox(width: 6),
                  const Text('Ou coordonnées GPS :',
                      style: TextStyle(fontSize: 11, color: _grey)),
                ]),
                const SizedBox(height: 8),
                Row(children: [
                  Expanded(child: TextFormField(
                    controller: _latCtrl,
                    keyboardType: TextInputType.number,
                    decoration: _deco('Latitude'),
                    style: const TextStyle(fontSize: 13),
                    onChanged: (v) {
                      final lat = double.tryParse(v);
                      if (lat != null) setState(() =>
                          _point = LatLng(lat, _point.longitude));
                    },
                  )),
                  const SizedBox(width: 8),
                  Expanded(child: TextFormField(
                    controller: _lngCtrl,
                    keyboardType: TextInputType.number,
                    decoration: _deco('Longitude'),
                    style: const TextStyle(fontSize: 13),
                    onChanged: (v) {
                      final lng = double.tryParse(v);
                      if (lng != null) setState(() =>
                          _point = LatLng(_point.latitude, lng));
                    },
                  )),
                ]),
              ],

              const SizedBox(height: 20),

              // ── Qui reçoit ? ───────────────────────────────────
              _titre('👤 Qui reçoit le colis ?'),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade200)),
                child: Column(children: [
                  _recepteurBtn(true, Icons.person_rounded,
                      'Moi-même', 'Je récupère personnellement'),
                  Divider(height: 1, color: Colors.grey.shade100),
                  _recepteurBtn(false, Icons.group_rounded,
                      'Une autre personne',
                      'Renseigner son nom et téléphone'),
                ]),
              ),

              if (!_cEstMoi) ...[
                const SizedBox(height: 12),
                _champForm(ctrl: _nomCtrl, label: 'Nom du récepteur',
                    hint: 'Ex: Ibrahim Konaté',
                    icon: Icons.person_outline_rounded,
                    validator: (v) => v!.isEmpty ? 'Requis' : null),
                const SizedBox(height: 10),
                _champForm(ctrl: _telCtrl, label: 'Téléphone du récepteur',
                    hint: '+226 70 00 00 00',
                    icon: Icons.phone_outlined,
                    type: TextInputType.phone,
                    validator: (v) => v!.isEmpty ? 'Requis' : null),
              ],

              const SizedBox(height: 20),

              // ── Récap livreur ──────────────────────────────────
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade200)),
                child: Row(children: [
                  Container(width: 44, height: 44,
                    decoration: BoxDecoration(
                        color: _blue.withOpacity(0.1),
                        shape: BoxShape.circle),
                    child: const Icon(Icons.delivery_dining_rounded,
                        color: _blue, size: 22)),
                  const SizedBox(width: 12),
                  Expanded(child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(widget.livreur.nom, style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 13,
                        color: _dark)),
                    Text('${widget.livreur.vehicule} · '
                        '${widget.livreur.note}⭐ · '
                        '~${widget.livreur.tempsMin} min',
                        style: const TextStyle(fontSize: 11, color: _grey)),
                  ])),
                  Text(widget.fmt(widget.livreur.prixLivraison),
                      style: const TextStyle(fontWeight: FontWeight.bold,
                          fontSize: 14, color: _blue)),
                ]),
              ),
              const SizedBox(height: 20),
            ],
          ),
        )),

        // Bouton confirmer
        Container(
          color: Colors.white,
          padding: EdgeInsets.fromLTRB(16, 12, 16,
              MediaQuery.of(context).padding.bottom + 12),
          child: GestureDetector(
            onTap: () {
              if (!_key.currentState!.validate()) return;
              String adresse;
              switch (_mode) {
                case 'gps':
                  adresse = 'Position GPS — Secteur 15, Ouagadougou '
                      '(12.3714, -1.5197)';
                  break;
                case 'carte':
                  adresse = _adrCtrl.text.isNotEmpty ? _adrCtrl.text
                      : '${_point.latitude.toStringAsFixed(4)}, '
                          '${_point.longitude.toStringAsFixed(4)}';
                  break;
                default:
                  adresse = _adrCtrl.text.isNotEmpty ? _adrCtrl.text
                      : _latCtrl.text.isNotEmpty
                          ? '${_latCtrl.text}, ${_lngCtrl.text}'
                          : 'Adresse non précisée';
              }
              widget.onConfirmer({
                'adresse':   adresse,
                'estMoi':    _cEstMoi.toString(),
                'recepteur': _cEstMoi ? 'Moi-même' : _nomCtrl.text,
                'tel':       _telCtrl.text,
              });
            },
            child: Container(
              height: 54,
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [_blue, _teal]),
                borderRadius: BorderRadius.circular(14),
                boxShadow: [BoxShadow(color: _blue.withOpacity(0.3),
                    blurRadius: 10, offset: const Offset(0, 4))],
              ),
              child: const Center(child: Row(
                  mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.check_circle_outline,
                    color: Colors.white, size: 20),
                SizedBox(width: 8),
                Text('Confirmer et passer au paiement',
                    style: TextStyle(color: Colors.white,
                        fontWeight: FontWeight.bold, fontSize: 15)),
              ])),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _titre(String t) => Text(t, style: const TextStyle(
      fontSize: 14, fontWeight: FontWeight.bold, color: _dark));

  Widget _modeBtn(String mode, IconData icon, String titre, String sous,
      Color c) {
    final s = _mode == mode;
    return GestureDetector(
      onTap: () => setState(() { _mode = mode; _adrCtrl.clear(); }),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
            color: s ? c.withOpacity(0.06) : Colors.white),
        child: Row(children: [
          Container(width: 38, height: 38,
            decoration: BoxDecoration(
                color: s ? c.withOpacity(0.15) : Colors.grey.shade100,
                borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: s ? c : Colors.grey, size: 20)),
          const SizedBox(width: 12),
          Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(titre, style: TextStyle(fontSize: 13,
                fontWeight: FontWeight.bold, color: s ? c : _dark)),
            Text(sous, style: const TextStyle(fontSize: 11, color: _grey)),
          ])),
          if (s) Icon(Icons.check_circle_rounded, color: c, size: 20)
          else const Icon(Icons.radio_button_unchecked,
              color: Colors.grey, size: 20),
        ]),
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
            color: s ? _blue.withOpacity(0.06) : Colors.white),
        child: Row(children: [
          Container(width: 38, height: 38,
            decoration: BoxDecoration(
                color: s ? _blue.withOpacity(0.15) : Colors.grey.shade100,
                borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: s ? _blue : Colors.grey, size: 20)),
          const SizedBox(width: 12),
          Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(titre, style: TextStyle(fontSize: 13,
                fontWeight: FontWeight.bold, color: s ? _blue : _dark)),
            Text(sous, style: const TextStyle(fontSize: 11, color: _grey)),
          ])),
          if (s) const Icon(Icons.check_circle_rounded, color: _blue, size: 20)
          else const Icon(Icons.radio_button_unchecked,
              color: Colors.grey, size: 20),
        ]),
      ),
    );
  }

  Widget _gpsCard() => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: const Color(0xFFEAF3DE),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: const Color(0xFF16A34A).withOpacity(0.3)),
    ),
    child: const Row(children: [
      Icon(Icons.check_circle_outline, color: Color(0xFF16A34A), size: 20),
      SizedBox(width: 10),
      Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Position GPS détectée',
            style: TextStyle(fontWeight: FontWeight.bold,
                color: Color(0xFF16A34A), fontSize: 13)),
        Text('Secteur 15, Ouagadougou\nLat: 12.3714  Lng: -1.5197',
            style: TextStyle(fontSize: 11, color: _grey)),
      ])),
    ]),
  );

  Widget _infoBox(IconData icon, String text, Color c) => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
        color: c.withOpacity(0.06), borderRadius: BorderRadius.circular(10),
        border: Border.all(color: c.withOpacity(0.2))),
    child: Row(children: [
      Icon(icon, color: c, size: 16),
      const SizedBox(width: 8),
      Expanded(child: Text(text,
          style: TextStyle(fontSize: 12, color: c))),
    ]),
  );

  Widget _champForm({
    required TextEditingController ctrl,
    required String label, required String hint, required IconData icon,
    TextInputType type = TextInputType.text,
    int lines = 1, String? Function(String?)? validator,
  }) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(label, style: const TextStyle(fontSize: 12,
        fontWeight: FontWeight.w500, color: _dark)),
    const SizedBox(height: 5),
    TextFormField(
      controller: ctrl, keyboardType: type,
      maxLines: lines, validator: validator,
      style: const TextStyle(fontSize: 13, color: _dark),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Color(0xFFD1D5DB), fontSize: 12),
        prefixIcon: Icon(icon, size: 18, color: Colors.grey),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        filled: true, fillColor: Colors.white,
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Color(0xFFE5E7EB))),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: _blue, width: 1.5)),
        errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Color(0xFFEF4444))),
        focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(
                color: Color(0xFFEF4444), width: 1.5)),
      ),
    ),
  ]);

  InputDecoration _deco(String hint) => InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: Color(0xFFD1D5DB), fontSize: 12),
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    filled: true, fillColor: Colors.white,
    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFFE5E7EB))),
    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: _blue, width: 1.5)),
  );
}
