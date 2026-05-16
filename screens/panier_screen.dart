import 'package:flutter/material.dart';
import 'checkout_screen.dart';

// ─── Modèle typé ────────────────────────────────────────────────────────────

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

// ─── Écran principal ─────────────────────────────────────────────────────────

class PanierScreen extends StatefulWidget {
  const PanierScreen({super.key});

  @override
  State<PanierScreen> createState() => _PanierScreenState();
}

class _PanierScreenState extends State<PanierScreen> {
  static const _blue = Color(0xFF2196F3);
  static const _teal = Color(0xFF00BFA5);
  static const _textDark = Color(0xFF1A1A1E);
  static const _textGrey = Color(0xFF6B7280);
  static const _bgLight = Color(0xFFF4F7FB);

  // Formatage des montants FCFA — sans dépendance externe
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

  List<CartItem> _cartItems = [
    const CartItem(
      name: 'Faso Danfani',
      brand: 'Burkina Textile',
      detail: '2 m',
      price: 4500,
      quantity: 2,
      icon: Icons.style_rounded,
    ),
    const CartItem(
      name: 'Robe en laine',
      brand: 'Mode Sahel',
      detail: 'L / Bleu',
      price: 3000,
      quantity: 1,
      icon: Icons.checkroom_rounded,
    ),
    const CartItem(
      name: 'Fauteuil 3 places',
      brand: 'Mobilier Faso',
      detail: 'Gris Anthracite',
      price: 90000,
      quantity: 1,
      icon: Icons.weekend_rounded,
    ),
  ];

  // ── Calculs mis en cache via getters simples ──────────────────────────────

  int get _subTotal => _cartItems
      .fold(0, (sum, i) => sum + (i.price * i.quantity));

  int get _discount => _subTotal > 0 ? 500 : 0;
  int get _total => _subTotal - _discount;

  // ── Actions ───────────────────────────────────────────────────────────────

  void _incrementQuantity(int index) {
    setState(() {
      _cartItems[index] =
          _cartItems[index].copyWith(quantity: _cartItems[index].quantity + 1);
    });
  }

  /// Décrémente la quantité. Si elle atteint 0, propose la suppression.
  void _decrementQuantity(int index) {
    if (_cartItems[index].quantity > 1) {
      setState(() {
        _cartItems[index] =
            _cartItems[index].copyWith(quantity: _cartItems[index].quantity - 1);
      });
    } else {
      _confirmRemove(index);
    }
  }

  void _removeItem(int index) {
    setState(() => _cartItems.removeAt(index));
  }

  Future<void> _confirmRemove(int index) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Retirer l\'article ?'),
        content: Text('Voulez-vous supprimer "${_cartItems[index].name}" du panier ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirmed == true) _removeItem(index);
  }

  // ── Build ─────────────────────────────────────────────────────────────────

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
        title: const Text(
          'Mon Panier',
          style: TextStyle(
              color: _textDark, fontWeight: FontWeight.bold, fontSize: 20),
        ),
        centerTitle: true,
        actions: const [],
      ),
      body: _cartItems.isEmpty ? _buildEmptyState() : _buildCartBody(),
    );
  }

  // ── Corps du panier ───────────────────────────────────────────────────────

  Widget _buildCartBody() {
    return Column(
      children: [
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            itemCount: _cartItems.length,
            physics: const BouncingScrollPhysics(),
            itemBuilder: (context, index) {
              return _buildCartItem(index, _cartItems[index]);
            },
          ),
        ),
        _buildSummaryArea(),
      ],
    );
  }

  // ── État vide ─────────────────────────────────────────────────────────────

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
            const Text(
              'Votre panier est vide',
              style: TextStyle(
                  fontSize: 20, fontWeight: FontWeight.bold, color: _textDark),
            ),
            const SizedBox(height: 8),
            Text(
              'Ajoutez des articles pour commencer vos achats.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: _textGrey),
            ),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: _blue,
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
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

  // ── Article du panier ─────────────────────────────────────────────────────

  Widget _buildCartItem(int index, CartItem item) {
    return Semantics(
      label: '${item.name}, ${_formatPrice(item.price)}, quantité ${item.quantity}',
      child: Dismissible(
        key: ValueKey('${item.name}_$index'),
        direction: DismissDirection.endToStart,
        confirmDismiss: (_) async {
          // Demande confirmation avant de supprimer par swipe
          final confirmed = await showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20)),
              title: const Text('Retirer l\'article ?'),
              content: Text('Voulez-vous supprimer "${item.name}" du panier ?'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: const Text('Annuler')),
                TextButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  style: TextButton.styleFrom(foregroundColor: Colors.red),
                  child: const Text('Supprimer'),
                ),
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
            borderRadius: BorderRadius.circular(18),
          ),
          child: const Icon(Icons.delete_outline_rounded,
              color: Colors.red, size: 26),
        ),
        child: Container(
          margin: const EdgeInsets.only(bottom: 16),
          child: Row(
            children: [
              // Carte produit
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.04),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      // Image / placeholder
                      Container(
                        width: 70,
                        height: 70,
                        decoration: BoxDecoration(
                          color: _bgLight,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: item.imageUrl != null
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(14),
                                child: Image.network(
                                  item.imageUrl!,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => Icon(item.icon,
                                      color: _blue.withOpacity(0.5), size: 30),
                                ),
                              )
                            : Icon(item.icon,
                                color: _blue.withOpacity(0.5), size: 30),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.name,
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                  color: _textDark),
                            ),
                            Text(
                              '${item.brand} • ${item.detail}',
                              style: const TextStyle(
                                  fontSize: 12, color: _textGrey),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment:
                                  MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  _formatPrice(item.price),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                      color: _blue),
                                ),
                                // Sélecteur de quantité
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: _bgLight,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Row(
                                    children: [
                                      _quantityBtn(
                                        Icons.remove,
                                        semanticLabel:
                                            'Diminuer la quantité de ${item.name}',
                                        onTap: () =>
                                            _decrementQuantity(index),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10),
                                        child: Text('${item.quantity}',
                                            style: const TextStyle(
                                                fontWeight: FontWeight.bold)),
                                      ),
                                      _quantityBtn(
                                        Icons.add,
                                        semanticLabel:
                                            'Augmenter la quantité de ${item.name}',
                                        onTap: () =>
                                            _incrementQuantity(index),
                                      ),
                                    ],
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
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _quantityBtn(
    IconData icon, {
    required VoidCallback onTap,
    required String semanticLabel,
  }) {
    return Semantics(
      label: semanticLabel,
      button: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(
              color: Colors.white, borderRadius: BorderRadius.circular(6)),
          child: Icon(icon, size: 14, color: _textDark),
        ),
      ),
    );
  }

  // ── Zone récapitulatif ────────────────────────────────────────────────────

  Widget _buildSummaryArea() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 20,
            offset: const Offset(0, -10),
          ),
        ],
      ),
      child: Column(
        children: [
          // Coupon
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: _bgLight,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                const Icon(Icons.confirmation_num_outlined,
                    color: _blue, size: 20),
                const SizedBox(width: 12),
                const Text('Choisir un coupon',
                    style: TextStyle(
                        color: _textDark, fontWeight: FontWeight.w500)),
                const Spacer(),
                Text('1 appliqué',
                    style: TextStyle(
                        color: _blue.withOpacity(0.7), fontSize: 12)),
                const Icon(Icons.chevron_right_rounded, color: _textGrey),
              ],
            ),
          ),
          const SizedBox(height: 24),
          _summaryRow('Sous-total', _formatPrice(_subTotal)),
          const SizedBox(height: 8),
          _summaryRow('Remise', '- ${_formatPrice(_discount)}',
              isDiscount: true),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(),
          ),
          _summaryRow('Total', _formatPrice(_total), isTotal: true),
          const SizedBox(height: 24),
          // Bouton caisse
          Semantics(
            label: 'Passer à la caisse, total ${_formatPrice(_total)}',
            button: true,
            child: GestureDetector(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => CheckoutScreen(
                      items: _cartItems
                          .map((i) => CheckoutItem(
                                name: i.name,
                                detail: '${i.brand} • ${i.detail}',
                                price: i.price,
                                quantity: i.quantity,
                                icon: i.icon,
                              ))
                          .toList(),
                      subTotal: _subTotal,
                      discount: _discount,
                      total: _total,
                    ),
                  ),
                );
              },
              child: AnimatedOpacity(
                opacity: 1.0,
                duration: const Duration(milliseconds: 200),
                child: Container(
                  height: 60,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                        colors: [_blue, _teal]),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: _blue.withOpacity(0.3),
                        blurRadius: 12,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: const Center(
                    child: Text(
                      'Passer à la caisse',
                      style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 18),
                    ),
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(height: 10),
        ],
      ),
    );
  }

  Widget _summaryRow(String label, String value,
      {bool isDiscount = false, bool isTotal = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            color: isTotal ? _textDark : _textGrey,
            fontSize: isTotal ? 18 : 14,
            fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: isDiscount
                ? Colors.green
                : (isTotal ? _blue : _textDark),
            fontWeight:
                isTotal ? FontWeight.bold : FontWeight.w600,
            fontSize: isTotal ? 20 : 15,
          ),
        ),
      ],
    );
  }
}
