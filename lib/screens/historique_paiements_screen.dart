import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'transfert_argent_screen.dart';
import '../services/supabase_service.dart';

class HistoriquePaiementsScreen extends StatefulWidget {
  const HistoriquePaiementsScreen({super.key});

  @override
  State<HistoriquePaiementsScreen> createState() =>
      _HistoriquePaiementsScreenState();
}

class _HistoriquePaiementsScreenState extends State<HistoriquePaiementsScreen> {
  int _selectedTab = 0; // 0 for Transactions, 1 for Transfer

  List<Map<String, dynamic>> _transactions = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadTransactions();
  }

  Future<void> _loadTransactions() async {
    setState(() {
      _isLoading = true;
    });
    try {
      final transactions = await SupabaseService.fetchTransactionsForUser();
      setState(() {
        _transactions = transactions;
      });
    } catch (e) {
      print('Erreur de chargement des transactions: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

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
              child: _isLoading 
                ? const Center(child: CircularProgressIndicator())
                : _transactions.isEmpty
                  ? const Center(child: Text('Aucune transaction récente.', style: TextStyle(color: Colors.grey)))
                  : ListView.separated(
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
                  final amount = (tx['amount'] as num?)?.toDouble() ?? 0.0;
                  final isNegative = amount < 0;
                  final name = tx['description']?.toString() ?? 'Transaction';
                  final category = amount < 0 ? 'Retrait' : 'Dépôt';
                  final currency = 'FCFA';
                  
                  String dateStr = '';
                  if (tx['created_at'] != null) {
                    try {
                      final dt = DateTime.parse(tx['created_at']);
                      dateStr = DateFormat('dd/MM/yyyy h:mm a').format(dt);
                    } catch (_) {}
                  }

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
                                name,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: _darkBlue,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                category,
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
                              dateStr,
                              style: TextStyle(
                                fontSize: 10,
                                color: Colors.grey.shade400,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${isNegative ? "-" : "+"}${amount.abs().toStringAsFixed(0)} $currency',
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
