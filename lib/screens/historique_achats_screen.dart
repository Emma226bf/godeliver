import 'package:flutter/material.dart';

class CommandeAchat {
  final String id;
  final String date;
  final String status;
  final String boutiqueName;
  final double totalAmount;
  final List<String> productNames;
  final String firstProductImage;

  const CommandeAchat({
    required this.id,
    required this.date,
    required this.status,
    required this.boutiqueName,
    required this.totalAmount,
    required this.productNames,
    required this.firstProductImage,
  });
}

class HistoriqueAchatsScreen extends StatelessWidget {
  const HistoriqueAchatsScreen({super.key});

  static const _blue = Color(0xFF2196F3);
  static const _bgLight = Color(0xFFF4F7FB);
  static const _textDark = Color(0xFF1A1A2E);
  static const _textGrey = Color(0xFF6B7280);

  // Fake data for purchased products
  List<CommandeAchat> get _achats => const [
        CommandeAchat(
          id: 'CMD-8472',
          date: '12 Mai 2026',
          status: 'Livré',
          boutiqueName: 'Sika Mode',
          totalAmount: 45000,
          productNames: ['Bazin richesse doré'],
          firstProductImage: 'https://picsum.photos/seed/bazin/200/200',
        ),
        CommandeAchat(
          id: 'CMD-8410',
          date: '10 Mai 2026',
          status: 'Livré',
          boutiqueName: 'Électro Plus',
          totalAmount: 28500,
          productNames: ['Micro-ondes solo 20 L', 'Grille-pain deux fentes'],
          firstProductImage: 'https://picsum.photos/seed/microonde/200/200',
        ),
        CommandeAchat(
          id: 'CMD-8355',
          date: '05 Mai 2026',
          status: 'Livré',
          boutiqueName: 'Marché Frais',
          totalAmount: 18750,
          productNames: ['Huile rouge 5 L', 'Tomates pelées boîte (x5)'],
          firstProductImage: 'https://picsum.photos/seed/huile/200/200',
        ),
        CommandeAchat(
          id: 'CMD-8201',
          date: '28 Avr 2026',
          status: 'Livré',
          boutiqueName: 'Tech Store',
          totalAmount: 150000,
          productNames: ['Smartphone 128Go'],
          firstProductImage: 'https://picsum.photos/seed/phone/200/200',
        ),
      ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgLight,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: _textDark),
        title: const Text(
          'Mes Achats',
          style: TextStyle(
            color: _textDark,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: _achats.isEmpty
          ? const Center(
              child: Text(
                'Vous n\'avez pas encore effectué d\'achats.',
                style: TextStyle(color: _textGrey, fontSize: 16),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              physics: const BouncingScrollPhysics(),
              itemCount: _achats.length,
              separatorBuilder: (_, __) => const SizedBox(height: 16),
              itemBuilder: (context, index) {
                return _buildAchatCard(_achats[index]);
              },
            ),
    );
  }

  Widget _buildAchatCard(CommandeAchat achat) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header: ID and Date
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  achat.id,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: _textDark,
                  ),
                ),
                Text(
                  achat.date,
                  style: const TextStyle(
                    fontSize: 12,
                    color: _textGrey,
                  ),
                ),
              ],
            ),
            const Divider(height: 24, thickness: 1, color: Color(0xFFF3F4F6)),
            
            // Product info
            Row(
              children: [
                // Image
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    image: DecorationImage(
                      image: NetworkImage(achat.firstProductImage),
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                
                // Details
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        achat.boutiqueName,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: _blue,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        achat.productNames.join(', '),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: _textDark,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: 16),
            
            // Footer: Total and Status
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Total payé',
                      style: TextStyle(
                        fontSize: 11,
                        color: _textGrey,
                      ),
                    ),
                    Text(
                      '${achat.totalAmount.toInt()} FCFA',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF16A34A), // Green color for amount
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDCFCE7), // Light green background
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.check_circle_rounded, color: Color(0xFF16A34A), size: 14),
                      const SizedBox(width: 4),
                      Text(
                        achat.status,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF16A34A),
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
  }
}
