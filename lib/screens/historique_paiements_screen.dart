import 'package:flutter/material.dart';
import 'transfert_argent_screen.dart';

class HistoriquePaiementsScreen extends StatefulWidget {
  const HistoriquePaiementsScreen({super.key});

  @override
  State<HistoriquePaiementsScreen> createState() =>
      _HistoriquePaiementsScreenState();
}

class _HistoriquePaiementsScreenState extends State<HistoriquePaiementsScreen> {
  int _selectedTab = 0; // 0 for Transactions, 1 for Transfer

  final List<Map<String, dynamic>> _transactions = [
    {
      'name': 'Retrait Orange Money',
      'category': 'Retrait',
      'date': '07/08/2022 9:40 PM',
      'amount': -3000,
      'currency': 'FCFA',
    },
    {
      'name': 'Retrait Moov Money',
      'category': 'Retrait',
      'date': '07/08/2022 8:34 PM',
      'amount': -3000,
      'currency': 'FCFA',
    },
    {
      'name': 'Paiement Client',
      'category': 'Paiement',
      'date': '07/08/2022 3:18 AM',
      'amount': 5000,
      'currency': 'FCFA',
    },
    {
      'name': 'Retrait Télécel',
      'category': 'Retrait',
      'date': '07/08/2022 2:45 AM',
      'amount': -3000,
      'currency': 'FCFA',
    },
    {
      'name': 'Paiement Client',
      'category': 'Paiement',
      'date': '06/08/2022 11:20 PM',
      'amount': 4500,
      'currency': 'FCFA',
    },
  ];

  static const Color _blue = Color(0xFF2979FF);
  static const Color _lightBlue = Color(0xFFE3F2FD);
  static const Color _darkBlue = Color(0xFF1A1A2E);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FE),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new,
            color: _darkBlue,
            size: 20,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Historique des paiements',
          style: TextStyle(
            color: _darkBlue,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          const SizedBox(height: 10),
          // ── Tabs Card ──
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Container(
              height: 90,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 15,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _buildTabItem(
                      index: 0,
                      label: 'Transactions',
                      icon: Icons.receipt_long_rounded,
                      isSelected: _selectedTab == 0,
                    ),
                  ),
                  Container(width: 1, height: 50, color: Colors.grey.shade200),
                  Expanded(
                    child: _buildTabItem(
                      index: 1,
                      label: 'Transfert',
                      icon: Icons.swap_horiz_rounded,
                      isSelected: _selectedTab == 1,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 30),
          // ── Transaction List ──
          Expanded(
            child: Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
              ),
              child: ListView.separated(
                padding: const EdgeInsets.only(top: 25, bottom: 20),
                itemCount: _transactions.length,
                separatorBuilder: (context, index) => const Divider(
                  height: 1,
                  indent: 85,
                  endIndent: 20,
                  color: Color(0xFFF0F0F0),
                ),
                itemBuilder: (context, index) {
                  final tx = _transactions[index];
                  final isNegative = tx['amount'] < 0;

                  return Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        // Avatar
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: _blue.withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.person_outline_rounded,
                            color: _blue,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 12),
                        // Details
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                tx['name'],
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: _darkBlue,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                tx['category'],
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Amount & Date
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              tx['date'],
                              style: TextStyle(
                                fontSize: 10,
                                color: Colors.grey.shade400,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${isNegative ? "-" : "+"}${tx['amount'].abs().toStringAsFixed(0)} ${tx['currency']}',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: isNegative
                                    ? Colors.redAccent
                                    : Colors.greenAccent.shade700,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabItem({
    required int index,
    required String label,
    required IconData icon,
    required bool isSelected,
  }) {
    return GestureDetector(
      onTap: () {
        if (index == 1) {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const TransfertArgentScreen()),
          );
        } else {
          setState(() => _selectedTab = index);
        }
      },

      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: isSelected
                  ? _blue.withValues(alpha: 0.1)
                  : Colors.grey.shade50,
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: isSelected ? _blue : Colors.grey,
              size: 22,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              color: isSelected ? _blue : Colors.grey.shade600,
            ),
          ),
        ],
      ),
    );
  }
}
