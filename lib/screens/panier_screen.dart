import 'package:flutter/material.dart';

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

  final List<Map<String, dynamic>> _cartItems = [
    {
      'name': 'Faso Danfani',
      'brand': 'Burkina Textile',
      'detail': '2 m',
      'price': 4500,
      'quantity': 2,
      'icon': Icons.style_rounded,
      'isSelected': true,
    },
    {
      'name': 'Robe en laine',
      'brand': 'Mode Sahel',
      'detail': 'L / Bleu',
      'price': 3000,
      'quantity': 1,
      'icon': Icons.checkroom_rounded,
      'isSelected': false,
    },
    {
      'name': 'Fauteuil 3 places',
      'brand': 'Mobilier Faso',
      'detail': 'Gris Anthracite',
      'price': 90000,
      'quantity': 1,
      'icon': Icons.weekend_rounded,
      'isSelected': false,
    },
  ];

  double get _subTotal {
    return _cartItems.where((i) => i['isSelected']).fold(0, (sum, i) => sum + (i['price'] * i['quantity']));
  }

  double get _discount => _subTotal > 0 ? 500 : 0;
  double get _total => _subTotal - _discount;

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
          style: TextStyle(color: _textDark, fontWeight: FontWeight.bold, fontSize: 20),
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              itemCount: _cartItems.length,
              physics: const BouncingScrollPhysics(),
              itemBuilder: (context, index) {
                final item = _cartItems[index];
                return _buildCartItem(index, item);
              },
            ),
          ),
          _buildSummaryArea(),
        ],
      ),
    );
  }

  Widget _buildCartItem(int index, Map<String, dynamic> item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          // Checkbox
          GestureDetector(
            onTap: () => setState(() => item['isSelected'] = !item['isSelected']),
            child: Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: item['isSelected'] ? _blue : Colors.white,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: item['isSelected'] ? _blue : const Color(0xFFD1D5DB)),
              ),
              child: item['isSelected'] ? const Icon(Icons.check, size: 16, color: Colors.white) : null,
            ),
          ),
          const SizedBox(width: 12),
          // Product Info Card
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
                  Container(
                    width: 70,
                    height: 70,
                    decoration: BoxDecoration(
                      color: _bgLight,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(item['icon'], color: _blue.withOpacity(0.5), size: 30),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item['name'],
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: _textDark),
                        ),
                        Text(
                          '${item['brand']} • ${item['detail']}',
                          style: const TextStyle(fontSize: 12, color: _textGrey),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${item['price']} FCFA',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: _blue),
                            ),
                            // Quantity Selector
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: _bgLight,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                children: [
                                  _quantityBtn(Icons.remove, onTap: () {
                                    if (item['quantity'] > 1) setState(() => item['quantity']--);
                                  }),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 10),
                                    child: Text('${item['quantity']}', style: const TextStyle(fontWeight: FontWeight.bold)),
                                  ),
                                  _quantityBtn(Icons.add, onTap: () => setState(() => item['quantity']++)),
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
    );
  }

  Widget _quantityBtn(IconData icon, {required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 22,
        height: 22,
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(6)),
        child: Icon(icon, size: 14, color: _textDark),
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
          // Voucher
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: _bgLight,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                const Icon(Icons.confirmation_num_outlined, color: _blue, size: 20),
                const SizedBox(width: 12),
                const Text('Choisir un coupon', style: TextStyle(color: _textDark, fontWeight: FontWeight.w500)),
                const Spacer(),
                Text('1 appliqué', style: TextStyle(color: _blue.withOpacity(0.7), fontSize: 12)),
                const Icon(Icons.chevron_right_rounded, color: _textGrey),
              ],
            ),
          ),
          const SizedBox(height: 24),
          _summaryRow('Sous-total', '$_subTotal FCFA'),
          const SizedBox(height: 8),
          _summaryRow('Remise', '- $_discount FCFA', isDiscount: true),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(),
          ),
          _summaryRow('Total', '$_total FCFA', isTotal: true),
          const SizedBox(height: 24),
          // Checkout Button
          GestureDetector(
            onTap: () {},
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
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
      ),
    );
  }

  Widget _summaryRow(String label, String value, {bool isDiscount = false, bool isTotal = false}) {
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
            color: isDiscount ? Colors.green : (isTotal ? _blue : _textDark),
            fontWeight: isTotal ? FontWeight.bold : FontWeight.w600,
            fontSize: isTotal ? 20 : 15,
          ),
        ),
      ],
    );
  }
}
