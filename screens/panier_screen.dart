import 'package:flutter/material.dart';
import 'checkout_screen.dart';
import '../services/supabase_service.dart';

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

  List<Map<String, dynamic>> _cartItems = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPanier();
  }

  Future<void> _loadPanier() async {
    setState(() => _isLoading = true);
    try {
      final items = await SupabaseService.fetchPanier();
      setState(() => _cartItems = items);
    } catch (e) {
      _showError('Erreur lors du chargement du panier');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _supprimerArticle(String id) async {
    try {
      await SupabaseService.supprimerDuPanier(id);
      await _loadPanier();
    } catch (e) {
      _showError('Erreur lors de la suppression');
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.red),
    );
  }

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

  int get _subTotal => _cartItems.fold(0, (sum, item) {
        final prix = (item['product']?['price'] ?? 0) as num;
        final qte = (item['quantite'] ?? 1) as num;
        return sum + (prix * qte).toInt();
      });

  int get _discount => _subTotal > 0 ? 500 : 0;
  int get _total => _subTotal - _discount;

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
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _cartItems.isEmpty
              ? _buildEmptyState()
              : _buildCartBody(),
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
            itemBuilder: (context, index) {
              return _buildCartItem(index, _cartItems[index]);
            },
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
                style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: _textDark)),
            const SizedBox(height: 8),
            Text('Ajoutez des articles pour commencer vos achats.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: _textGrey)),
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

  Widget _buildCartItem(int index, Map<String, dynamic> item) {
    final product = item['product'] ?? {};
    final name = product['name'] ?? 'Produit';
    final price = (product['price'] ?? 0) as num;
    final imageUrl = product['imageUrl'] as String?;
    final quantite = item['quantite'] ?? 1;
    final id = item['id'] as String;

    return Dismissible(
      key: ValueKey(id),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) async {
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: const Text('Retirer l\'article ?'),
            content: Text('Voulez-vous supprimer "$name" du panier ?'),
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
      onDismissed: (_) => _supprimerArticle(id),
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
            Container(
              width: 70,
              height: 70,
              decoration: BoxDecoration(
                color: _bgLight,
                borderRadius: BorderRadius.circular(14),
              ),
              child: imageUrl != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.network(imageUrl, fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const Icon(
                              Icons.image_not_supported_outlined,
                              color: Colors.grey)),
                    )
                  : Icon(Icons.shopping_bag_outlined,
                      color: _blue.withOpacity(0.5), size: 30),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: _textDark)),
                  const SizedBox(height: 4),
                  Text(_formatPrice(price),
                      style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: _blue)),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Qté: $quantite',
                          style:
                              TextStyle(fontSize: 13, color: _textGrey)),
                      IconButton(
                        icon: const Icon(Icons.delete_outline,
                            color: Colors.red, size: 20),
                        onPressed: () => _supprimerArticle(id),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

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
          GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => CheckoutScreen(
                    cartItems: _cartItems,
                    subTotal: _subTotal,
                    discount: _discount,
                    total: _total,
                  ),
                ),
              );
            },
            child: Container(
              height: 60,
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [_blue, _teal]),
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
        Text(label,
            style: TextStyle(
              color: isTotal ? _textDark : _textGrey,
              fontSize: isTotal ? 18 : 14,
              fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
            )),
        Text(value,
            style: TextStyle(
              color: isDiscount
                  ? Colors.green
                  : (isTotal ? _blue : _textDark),
              fontWeight: isTotal ? FontWeight.bold : FontWeight.w600,
              fontSize: isTotal ? 20 : 15,
            )),
      ],
    );
  }
}