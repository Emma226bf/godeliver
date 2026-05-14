import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'checkout_screen.dart';
import 'chekete/chat_screen.dart';
import '../services/godeliver_state.dart';

// ─── Modèle CartItem ──────────────────────────────────────────────────────────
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
    String? name,
    String? brand,
    String? detail,
    int? price,
    int? quantity,
    IconData? icon,
    String? imageUrl,
  }) {
    return CartItem(
      name: name ?? this.name,
      brand: brand ?? this.brand,
      detail: detail ?? this.detail,
      price: price ?? this.price,
      quantity: quantity ?? this.quantity,
      icon: icon ?? this.icon,
      imageUrl: imageUrl ?? this.imageUrl,
    );
  }
}

// ─── Variables globales ───────────────────────────────────────────────────────
List<CartItem> globalCartItems = [];

// ─── Modèle livreur ──────────────────────────────────────────────────────────
class LivreurProche {
  final String id;
  final String nom;
  final double note;
  final int livraisons;
  final double distanceKm;
  final int tempsMin;
  final bool disponible;
  final String vehicule;
  final String zone;
  final int prixLivraison;
  final LatLng position;

  const LivreurProche({
    required this.id,
    required this.nom,
    required this.note,
    required this.livraisons,
    required this.distanceKm,
    required this.tempsMin,
    required this.disponible,
    required this.vehicule,
    required this.zone,
    required this.prixLivraison,
    required this.position,
  });
}

// ─── Position boutique (Ouagadougou centre) ───────────────────────────────────
const LatLng _positionBoutique = LatLng(12.3714, -1.5197);

// ─── Livreurs simulés autour de la boutique ───────────────────────────────────
final List<LivreurProche> _livreursProches = [
  const LivreurProche(
    id: 'L001', nom: 'Madi Konaté', note: 4.8, livraisons: 47,
    distanceKm: 1.2, tempsMin: 8, disponible: true,
    vehicule: 'Moto', zone: 'Secteur 15', prixLivraison: 500,
    position: LatLng(12.3780, -1.5120),
  ),
  const LivreurProche(
    id: 'L002', nom: 'Adama Sawadogo', note: 4.6, livraisons: 63,
    distanceKm: 2.1, tempsMin: 14, disponible: true,
    vehicule: 'Moto', zone: 'Patte d\'Oie', prixLivraison: 750,
    position: LatLng(12.3650, -1.5350),
  ),
  const LivreurProche(
    id: 'L003', nom: 'Issouf Compaoré', note: 4.3, livraisons: 21,
    distanceKm: 3.5, tempsMin: 22, disponible: true,
    vehicule: 'Vélo', zone: 'Wemtenga', prixLivraison: 400,
    position: LatLng(12.3820, -1.5050),
  ),
  const LivreurProche(
    id: 'L004', nom: 'Fatou Traoré', note: 4.9, livraisons: 89,
    distanceKm: 0.8, tempsMin: 5, disponible: false,
    vehicule: 'Moto', zone: 'Gounghin', prixLivraison: 600,
    position: LatLng(12.3680, -1.5280),
  ),
];

// ─── Écran panier ─────────────────────────────────────────────────────────────
class PanierScreen extends StatefulWidget {
  const PanierScreen({super.key});

  @override
  State<PanierScreen> createState() => _PanierScreenState();
}

class _PanierScreenState extends State<PanierScreen> {
  static const _blue     = Color(0xFF2196F3);
  static const _teal     = Color(0xFF00BFA5);
  static const _textDark = Color(0xFF1A1A1E);
  static const _textGrey = Color(0xFF6B7280);
  static const _bgLight  = Color(0xFFF4F7FB);

  LivreurProche? _livreurChoisi;

  String _formatPrice(num amount) {
    final str = amount.toInt().toString();
    final buffer = StringBuffer();
    final mod = str.length % 3;
    for (int i = 0; i < str.length; i++) {
      if (i != 0 && (i - mod) % 3 == 0) buffer.write('\u202F');
      buffer.write(str[i]);
    }
    return '${buffer.toString()} FCFA';
  }

  List<CartItem> get _cartItems => globalCartItems;
  int get _subTotal => _cartItems.fold(0, (s, i) => s + (i.price * i.quantity));
  int get _discount  => _subTotal > 0 ? 500 : 0;
  int get _fraisLivraison => _livreurChoisi?.prixLivraison ?? 0;
  int get _total => _subTotal - _discount + _fraisLivraison;

  void _incrementQuantity(int index) => setState(() {
    globalCartItems[index] = globalCartItems[index]
        .copyWith(quantity: globalCartItems[index].quantity + 1);
  });

  void _decrementQuantity(int index) {
    if (globalCartItems[index].quantity > 1) {
      setState(() {
        globalCartItems[index] = globalCartItems[index]
            .copyWith(quantity: globalCartItems[index].quantity - 1);
      });
    } else {
      _confirmRemove(index);
    }
  }

  void _removeItem(int index) =>
      setState(() => globalCartItems.removeAt(index));

  Future<void> _confirmRemove(int index) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Retirer l\'article ?'),
        content: Text('Supprimer "${_cartItems[index].name}" du panier ?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Annuler')),
          TextButton(onPressed: () => Navigator.pop(ctx, true),
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('Supprimer')),
        ],
      ),
    );
    if (confirmed == true) _removeItem(index);
  }

  void _ouvrirSelectionLivreur() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _LivreurSheet(
        livreurChoisi: _livreurChoisi,
        formatPrice: _formatPrice,
        onLivreurChoisi: (l) => setState(() => _livreurChoisi = l),
        onConfirmer: (l) {
          setState(() => _livreurChoisi = l);
          Navigator.pop(context);
          // Attendre la fermeture du bottom sheet avant d'afficher le dialog
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _passerCommande();
          });
        },
      ),
    );
  }

  void _passerCommande() {
    // ── Envoyer la demande au livreur via état global ──
    if (_livreurChoisi != null) {
      goDeliverState.envoyerDemande(
        livreurId: _livreurChoisi!.id,
        livreurNom: _livreurChoisi!.nom,
        articles: _cartItems.map((i) => '${i.name} x${i.quantity}').toList(),
        montantTotal: _total,
        fraisLivraison: _livreurChoisi!.prixLivraison,
        adresseLivraison: 'Ouagadougou, BF',
        acheteurNom: 'Vous',
      );

      // ── Notification visuelle à l'acheteur ──
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => AlertDialog(
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64, height: 64,
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF3DE),
                  borderRadius: BorderRadius.circular(32),
                ),
                child: const Icon(Icons.check_circle_outline,
                    color: Color(0xFF16A34A), size: 36),
              ),
              const SizedBox(height: 16),
              const Text('Demande envoyée !',
                  style: TextStyle(
                      fontSize: 17, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text(
                'Votre demande a été envoyée à ${_livreurChoisi!.nom}. '
                'En attente de sa confirmation.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 13, color: Color(0xFF6B7280)),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFF59E0B).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.delivery_dining_rounded,
                        color: Color(0xFFF59E0B), size: 16),
                    const SizedBox(width: 6),
                    Text('~${_livreurChoisi!.tempsMin} min estimé',
                        style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFFF59E0B),
                            fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => CheckoutScreen(
                          items: _cartItems.map((i) => CheckoutItem(
                            name: i.name,
                            detail: '${i.brand} • ${i.detail}',
                            price: i.price,
                            quantity: i.quantity,
                            icon: i.icon,
                          )).toList(),
                          subTotal: _subTotal,
                          discount: _discount,
                          total: _total,
                        ),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2196F3),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  child: const Text('Continuer',
                      style: TextStyle(color: Colors.white)),
                ),
              ),
            ],
          ),
        ),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CheckoutScreen(
          items: _cartItems.map((i) => CheckoutItem(
            name: i.name,
            detail: '${i.brand} • ${i.detail}',
            price: i.price,
            quantity: i.quantity,
            icon: i.icon,
          )).toList(),
          subTotal: _subTotal,
          discount: _discount,
          total: _total,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: _textDark),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Mon Panier',
            style: TextStyle(color: _textDark,
                fontWeight: FontWeight.bold, fontSize: 20)),
        centerTitle: true,
      ),
      body: _cartItems.isEmpty ? _buildEmptyState() : _buildCartBody(),
    );
  }

  Widget _buildCartBody() {
    return Column(
      children: [
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            itemCount: _cartItems.length,
            physics: const BouncingScrollPhysics(),
            itemBuilder: (_, i) => _buildCartItem(i, _cartItems[i]),
          ),
        ),
        _buildSummaryArea(),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.shopping_cart_outlined,
                size: 80, color: _textGrey.withOpacity(0.4)),
            const SizedBox(height: 24),
            const Text('Votre panier est vide',
                style: TextStyle(fontSize: 20,
                    fontWeight: FontWeight.bold, color: _textDark)),
            const SizedBox(height: 8),
            Text('Ajoutez des articles pour commencer.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: _textGrey)),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: _blue,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                    horizontal: 32, vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
              ),
              child: const Text('Continuer mes achats',
                  style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCartItem(int index, CartItem item) {
    return Dismissible(
      key: ValueKey('${item.name}_$index'),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) async {
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16)),
            title: const Text('Retirer l\'article ?'),
            content: Text('Supprimer "${item.name}" du panier ?'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Annuler')),
              TextButton(onPressed: () => Navigator.pop(ctx, true),
                  style: TextButton.styleFrom(foregroundColor: Colors.red),
                  child: const Text('Supprimer')),
            ],
          ),
        );
        return confirmed ?? false;
      },
      onDismissed: (_) => _removeItem(index),
      background: Container(
        margin: const EdgeInsets.only(bottom: 16),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
            color: Colors.red.shade50,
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
          Container(
            width: 70, height: 70,
            decoration: BoxDecoration(
                color: _bgLight,
                borderRadius: BorderRadius.circular(14)),
            child: item.imageUrl != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.network(item.imageUrl!, fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Icon(item.icon,
                            color: _blue.withOpacity(0.5), size: 30)))
                : Icon(item.icon,
                    color: _blue.withOpacity(0.5), size: 30),
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(item.name, style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15, color: _textDark)),
              Text('${item.brand} • ${item.detail}',
                  style: const TextStyle(fontSize: 12, color: _textGrey)),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(_formatPrice(item.price),
                      style: const TextStyle(fontWeight: FontWeight.bold,
                          fontSize: 16, color: _blue)),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(color: _bgLight,
                        borderRadius: BorderRadius.circular(10)),
                    child: Row(children: [
                      _qtyBtn(Icons.remove, () => _decrementQuantity(index)),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Text('${item.quantity}',
                            style: const TextStyle(
                                fontWeight: FontWeight.bold)),
                      ),
                      _qtyBtn(Icons.add, () => _incrementQuantity(index)),
                    ]),
                  ),
                ],
              ),
            ],
          )),
        ]),
      ),
    );
  }

  Widget _qtyBtn(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 22, height: 22,
        decoration: BoxDecoration(color: Colors.white,
            borderRadius: BorderRadius.circular(6)),
        child: Icon(icon, size: 14, color: _textDark),
      ),
    );
  }

  Widget _buildSummaryArea() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05),
            blurRadius: 20, offset: const Offset(0, -10))],
      ),
      child: Column(children: [
        // Livreur choisi
        if (_livreurChoisi != null)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _blue.withOpacity(0.06),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _blue.withOpacity(0.2)),
            ),
            child: Row(children: [
              const Icon(Icons.delivery_dining_rounded,
                  color: _blue, size: 20),
              const SizedBox(width: 8),
              Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_livreurChoisi!.nom, style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13, color: _textDark)),
                  Text('~${_livreurChoisi!.tempsMin} min · '
                      '${_livreurChoisi!.distanceKm} km · '
                      '${_formatPrice(_livreurChoisi!.prixLivraison)}',
                      style: const TextStyle(
                          fontSize: 11, color: _textGrey)),
                ],
              )),
              GestureDetector(
                onTap: _ouvrirSelectionLivreur,
                child: const Text('Changer', style: TextStyle(
                    fontSize: 12, color: _blue,
                    fontWeight: FontWeight.w600)),
              ),
            ]),
          ),

        // Coupon
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(color: _bgLight,
              borderRadius: BorderRadius.circular(12)),
          child: Row(children: [
            const Icon(Icons.confirmation_num_outlined,
                color: _blue, size: 18),
            const SizedBox(width: 10),
            const Text('Choisir un coupon', style: TextStyle(
                color: _textDark, fontWeight: FontWeight.w500,
                fontSize: 13)),
            const Spacer(),
            Text('1 appliqué', style: TextStyle(
                color: _blue.withOpacity(0.7), fontSize: 12)),
            const Icon(Icons.chevron_right_rounded,
                color: _textGrey, size: 18),
          ]),
        ),
        const SizedBox(height: 14),

        _summaryRow('Sous-total', _formatPrice(_subTotal)),
        const SizedBox(height: 6),
        _summaryRow('Remise', '- ${_formatPrice(_discount)}',
            isDiscount: true),
        if (_livreurChoisi != null) ...[
          const SizedBox(height: 6),
          _summaryRow('Livraison',
              _formatPrice(_livreurChoisi!.prixLivraison)),
        ],
        const Padding(padding: EdgeInsets.symmetric(vertical: 10),
            child: Divider()),
        _summaryRow('Total', _formatPrice(_total), isTotal: true),
        const SizedBox(height: 14),

        // Bouton principal
        GestureDetector(
          onTap: _livreurChoisi == null
              ? _ouvrirSelectionLivreur
              : _passerCommande,
          child: Container(
            height: 56, width: double.infinity,
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [_blue, _teal]),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [BoxShadow(color: _blue.withOpacity(0.3),
                  blurRadius: 12, offset: const Offset(0, 6))],
            ),
            child: Center(
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(
                  _livreurChoisi == null
                      ? Icons.delivery_dining_rounded
                      : Icons.payment_rounded,
                  color: Colors.white, size: 20),
                const SizedBox(width: 8),
                Text(
                  _livreurChoisi == null
                      ? 'Choisir un livreur'
                      : 'Passer à la caisse',
                  style: const TextStyle(color: Colors.white,
                      fontWeight: FontWeight.bold, fontSize: 16)),
              ]),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _summaryRow(String label, String value,
      {bool isDiscount = false, bool isTotal = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(
            color: isTotal ? _textDark : _textGrey,
            fontSize: isTotal ? 16 : 13,
            fontWeight: isTotal ? FontWeight.bold : FontWeight.normal)),
        Text(value, style: TextStyle(
            color: isDiscount ? const Color(0xFF16A34A)
                : (isTotal ? _blue : _textDark),
            fontWeight: isTotal ? FontWeight.bold : FontWeight.w600,
            fontSize: isTotal ? 18 : 14)),
      ],
    );
  }
}

// ─── Bottom sheet avec carte OpenStreetMap ────────────────────────────────────
class _LivreurSheet extends StatefulWidget {
  final LivreurProche? livreurChoisi;
  final String Function(num) formatPrice;
  final void Function(LivreurProche) onLivreurChoisi;
  final void Function(LivreurProche) onConfirmer;

  const _LivreurSheet({
    required this.livreurChoisi,
    required this.formatPrice,
    required this.onLivreurChoisi,
    required this.onConfirmer,
  });

  @override
  State<_LivreurSheet> createState() => _LivreurSheetState();
}

class _LivreurSheetState extends State<_LivreurSheet> {
  static const _blue     = Color(0xFF2196F3);
  static const _teal     = Color(0xFF00BFA5);
  static const _textDark = Color(0xFF1A1A2E);
  static const _textGrey = Color(0xFF6B7280);

  LivreurProche? _selectionne;
  final MapController _mapCtrl = MapController();

  @override
  void initState() {
    super.initState();
    _selectionne = widget.livreurChoisi;
  }

  @override
  Widget build(BuildContext context) {
    final disponibles =
        _livreursProches.where((l) => l.disponible).length;

    return Container(
      height: MediaQuery.of(context).size.height * 0.90,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(children: [
        // Handle
        Container(
          margin: const EdgeInsets.only(top: 10, bottom: 6),
          width: 40, height: 4,
          decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2)),
        ),

        // Header
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Row(children: [
            const Text('Livreurs à proximité',
                style: TextStyle(fontSize: 16,
                    fontWeight: FontWeight.bold, color: _textDark)),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                  color: const Color(0xFFEAF3DE),
                  borderRadius: BorderRadius.circular(10)),
              child: Row(children: [
                Container(width: 7, height: 7,
                    decoration: const BoxDecoration(
                        color: Color(0xFF16A34A),
                        shape: BoxShape.circle)),
                const SizedBox(width: 4),
                Text('$disponibles actifs',
                    style: const TextStyle(fontSize: 11,
                        color: Color(0xFF16A34A),
                        fontWeight: FontWeight.w600)),
              ]),
            ),
          ]),
        ),

        // ── GRANDE CARTE OPENSTREETMAP ────────────────────────────────────
        Expanded(
          flex: 5,
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade200)),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: FlutterMap(
                mapController: _mapCtrl,
                options: const MapOptions(
                  initialCenter: _positionBoutique,
                  initialZoom: 13.5,
                  interactionOptions: InteractionOptions(
                    flags: InteractiveFlag.all,
                  ),
                ),
                children: [
                  // Tuiles OpenStreetMap (gratuit, pas de clé API)
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.example.godeliver_2026',
                  ),

                  // Cercle 2km autour de la boutique
                  CircleLayer(circles: [
                    CircleMarker(
                      point: _positionBoutique,
                      radius: 2000,
                      color: _blue.withOpacity(0.08),
                      borderColor: _blue.withOpacity(0.35),
                      borderStrokeWidth: 1.5,
                      useRadiusInMeter: true,
                    ),
                  ]),

                  // Marqueurs
                  MarkerLayer(markers: [
                    // 📍 Boutique (rouge)
                    Marker(
                      point: _positionBoutique,
                      width: 50, height: 56,
                      child: Column(children: [
                        Container(
                          width: 36, height: 36,
                          decoration: BoxDecoration(
                              color: const Color(0xFFDC2626),
                              shape: BoxShape.circle,
                              border: Border.all(
                                  color: Colors.white, width: 2.5),
                              boxShadow: [BoxShadow(
                                  color: Colors.black.withOpacity(0.25),
                                  blurRadius: 8)]),
                          child: const Icon(Icons.storefront_rounded,
                              color: Colors.white, size: 18),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 5, vertical: 2),
                          decoration: BoxDecoration(
                              color: const Color(0xFFDC2626),
                              borderRadius: BorderRadius.circular(4)),
                          child: const Text('Boutique',
                              style: TextStyle(color: Colors.white,
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold)),
                        ),
                      ]),
                    ),

                    // 🛵 Livreurs
                    ..._livreursProches.map((l) {
                      final isSelected = _selectionne?.id == l.id;
                      return Marker(
                        point: l.position,
                        width: 54, height: 58,
                        child: GestureDetector(
                          onTap: l.disponible ? () {
                            setState(() => _selectionne = l);
                            widget.onLivreurChoisi(l);
                            _mapCtrl.move(l.position, 14.5);
                          } : null,
                          child: Column(children: [
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              width: 38, height: 38,
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? _blue
                                    : (l.disponible
                                        ? Colors.white
                                        : Colors.grey.shade300),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: isSelected ? _blue
                                      : (l.disponible
                                          ? _blue : Colors.grey),
                                  width: isSelected ? 2.5 : 1.5,
                                ),
                                boxShadow: [BoxShadow(
                                    color: isSelected
                                        ? _blue.withOpacity(0.45)
                                        : Colors.black.withOpacity(0.15),
                                    blurRadius: isSelected ? 12 : 5)],
                              ),
                              child: Icon(
                                  Icons.delivery_dining_rounded,
                                  size: 20,
                                  color: isSelected ? Colors.white
                                      : (l.disponible ? _blue : Colors.grey)),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 5, vertical: 2),
                              decoration: BoxDecoration(
                                  color: isSelected ? _blue : Colors.white,
                                  borderRadius: BorderRadius.circular(4),
                                  border: Border.all(
                                      color: isSelected
                                          ? _blue
                                          : Colors.grey.shade300),
                                  boxShadow: [BoxShadow(
                                      color: Colors.black.withOpacity(0.1),
                                      blurRadius: 3)]),
                              child: Text(
                                l.nom.split(' ').first,
                                style: TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.bold,
                                    color: isSelected
                                        ? Colors.white : _textDark),
                              ),
                            ),
                          ]),
                        ),
                      );
                    }),
                  ]),
                ],
              ),
            ),
          ),
        ),

        // Légende
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Row(children: [
            _legendeItem(const Color(0xFFDC2626),
                Icons.storefront_rounded, 'Boutique (collecte)'),
            const SizedBox(width: 14),
            _legendeItem(_blue,
                Icons.delivery_dining_rounded, 'Livreur dispo'),
            const SizedBox(width: 14),
            _legendeItem(Colors.grey,
                Icons.delivery_dining_rounded, 'Occupé'),
          ]),
        ),

        // ── Liste livreurs ────────────────────────────────────────────────
        Expanded(
          flex: 4,
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
            itemCount: _livreursProches.length,
            itemBuilder: (_, i) {
              final l = _livreursProches[i];
              final isSelected = _selectionne?.id == l.id;
              return GestureDetector(
                onTap: l.disponible ? () {
                  setState(() => _selectionne = l);
                  widget.onLivreurChoisi(l);
                  _mapCtrl.move(l.position, 14.5);
                } : null,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? _blue.withOpacity(0.06)
                        : Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: isSelected ? _blue : Colors.grey.shade200,
                        width: isSelected ? 1.5 : 1),
                  ),
                  child: Row(children: [
                    // Avatar
                    Container(
                      width: 42, height: 42,
                      decoration: BoxDecoration(
                          color: l.disponible
                              ? _blue.withOpacity(0.1)
                              : Colors.grey.shade100,
                          shape: BoxShape.circle),
                      child: Icon(Icons.person_rounded,
                          color: l.disponible ? _blue : Colors.grey,
                          size: 22),
                    ),
                    const SizedBox(width: 10),

                    // Infos
                    Expanded(child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          Expanded(
                            child: Text(l.nom, style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: l.disponible
                                    ? _textDark : Colors.grey),
                                overflow: TextOverflow.ellipsis),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 5, vertical: 1),
                            decoration: BoxDecoration(
                                color: l.disponible
                                    ? const Color(0xFFEAF3DE)
                                    : Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(6)),
                            child: Text(
                                l.disponible ? 'Disponible' : 'Occupé',
                                style: TextStyle(
                                    fontSize: 9,
                                    color: l.disponible
                                        ? const Color(0xFF16A34A)
                                        : Colors.grey,
                                    fontWeight: FontWeight.w600)),
                          ),
                        ]),
                        const SizedBox(height: 3),
                        Row(children: [
                          const Icon(Icons.star_rounded,
                              size: 12, color: Color(0xFFF59E0B)),
                          Text(' ${l.note}  ·  ${l.vehicule}'
                              '  ·  ${l.livraisons} livraisons',
                              style: const TextStyle(
                                  fontSize: 11, color: _textGrey)),
                        ]),
                      ],
                    )),

                    const SizedBox(width: 8),

                    // Droite : distance + temps + prix + chat
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text('${l.distanceKm} km',
                            style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: _textDark)),
                        Text('~${l.tempsMin} min',
                            style: const TextStyle(
                                fontSize: 11, color: _textGrey)),
                        Text(widget.formatPrice(l.prixLivraison),
                            style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: _blue)),
                        if (l.disponible)
                          GestureDetector(
                            onTap: () => Navigator.push(context,
                                MaterialPageRoute(builder: (_) =>
                                    ChatScreen(
                                      nomInterlocuteur: l.nom,
                                      interlocuteurDisponible: l.disponible,
                                    ))),
                            child: Container(
                              margin: const EdgeInsets.only(top: 3),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                  border: Border.all(color: _blue),
                                  borderRadius: BorderRadius.circular(6)),
                              child: const Text('Chat',
                                  style: TextStyle(
                                      fontSize: 10, color: _blue,
                                      fontWeight: FontWeight.w600)),
                            ),
                          ),
                      ],
                    ),

                    if (isSelected)
                      Padding(
                        padding: const EdgeInsets.only(left: 6),
                        child: Icon(Icons.check_circle_rounded,
                            color: _blue, size: 20),
                      ),
                  ]),
                ),
              );
            },
          ),
        ),

        // ── Bouton confirmer ──────────────────────────────────────────────
        Padding(
          padding: EdgeInsets.fromLTRB(
              16, 8, 16, MediaQuery.of(context).padding.bottom + 12),
          child: GestureDetector(
            onTap: _selectionne == null
                ? null
                : () => widget.onConfirmer(_selectionne!),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              height: 52,
              decoration: BoxDecoration(
                gradient: _selectionne != null
                    ? const LinearGradient(colors: [_blue, _teal])
                    : null,
                color: _selectionne == null
                    ? Colors.grey.shade200 : null,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Center(
                child: Text(
                  _selectionne == null
                      ? 'Sélectionnez un livreur sur la carte'
                      : 'Confirmer avec ${_selectionne!.nom}',
                  style: TextStyle(
                      color: _selectionne == null
                          ? Colors.grey : Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 14),
                ),
              ),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _legendeItem(Color couleur, IconData icon, String label) {
    return Row(children: [
      Container(
        width: 14, height: 14,
        decoration: BoxDecoration(color: couleur, shape: BoxShape.circle),
        child: Icon(icon, size: 8, color: Colors.white)),
      const SizedBox(width: 4),
      Text(label, style: const TextStyle(fontSize: 10, color: _textGrey)),
    ]);
  }
}
