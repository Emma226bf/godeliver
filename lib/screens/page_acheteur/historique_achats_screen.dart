import 'package:flutter/material.dart';

// ─── Modèle ─────────────────────────────────────────────────────────────────
enum StatutCommande { livre }

class CommandeLivree {
  final String id;
  final String date;
  final StatutCommande statut;
  final String boutiqueName;
  final double totalAmount;
  final List<String> productNames;
  final String imageUrl;
  final int itemCount;

  const CommandeLivree({
    required this.id,
    required this.date,
    this.statut = StatutCommande.livre,
    required this.boutiqueName,
    required this.totalAmount,
    required this.productNames,
    required this.imageUrl,
    this.itemCount = 1,
  });
}

// ─── Données démo ───────────────────────────────────────────────────────────
List<CommandeLivree> _demoHistorique() => const [
  CommandeLivree(
    id: 'CMD-8472',
    date: '12 Mai 2026',
    boutiqueName: 'Sika Mode',
    totalAmount: 45000,
    productNames: ['Bazin richesse doré'],
    imageUrl: 'https://picsum.photos/seed/bazin2/200/200',
    itemCount: 1,
  ),
  CommandeLivree(
    id: 'CMD-8410',
    date: '10 Mai 2026',
    boutiqueName: 'Électro Plus',
    totalAmount: 28500,
    productNames: ['Micro-ondes solo 20 L', 'Grille-pain'],
    imageUrl: 'https://picsum.photos/seed/microonde2/200/200',
    itemCount: 2,
  ),
  CommandeLivree(
    id: 'CMD-8355',
    date: '05 Mai 2026',
    boutiqueName: 'Marché Frais',
    totalAmount: 18750,
    productNames: ['Huile rouge 5 L', 'Tomates pelées (x5)'],
    imageUrl: 'https://picsum.photos/seed/huile2/200/200',
    itemCount: 2,
  ),
  CommandeLivree(
    id: 'CMD-8201',
    date: '28 Avr 2026',
    boutiqueName: 'Tech Store',
    totalAmount: 150000,
    productNames: ['Smartphone 128Go'],
    imageUrl: 'https://picsum.photos/seed/phone2/200/200',
    itemCount: 1,
  ),
];

// ─── ÉCRAN HISTORIQUE ───────────────────────────────────────────────────────
class HistoriqueAchatsScreen extends StatelessWidget {
  const HistoriqueAchatsScreen({super.key});

  static const _blue = Color(0xFF1A56DB);
  static const _teal = Color(0xFF00BFA5);
  static const _dark = Color(0xFF0F172A);
  static const _grey = Color(0xFF64748B);
  static const _bg = Color(0xFFF8FAFF);
  static const _white = Colors.white;
  static const _green = Color(0xFF16A34A);

  @override
  Widget build(BuildContext context) {
    final historique = _demoHistorique();

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _white,
        elevation: 0,
        surfaceTintColor: _white,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_rounded,
            color: _dark,
            size: 20,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Historique des Achats',
          style: TextStyle(
            color: _dark,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: historique.isEmpty
          ? _buildEmptyState('Aucun historique d\'achats')
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              physics: const BouncingScrollPhysics(),
              itemCount: historique.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, i) =>
                  _buildCommandeCard(context, historique[i]),
            ),
    );
  }

  Widget _buildCommandeCard(BuildContext context, CommandeLivree cmd) {
    return Container(
      decoration: BoxDecoration(
        color: _white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header: ID + Date
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      cmd.id,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: _dark,
                      ),
                    ),
                    Text(
                      cmd.date,
                      style: const TextStyle(fontSize: 11, color: _grey),
                    ),
                  ],
                ),
                const Divider(
                  height: 20,
                  thickness: 1,
                  color: Color(0xFFF3F4F6),
                ),

                // Product row
                Row(
                  children: [
                    // Image
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        color: const Color(0xFFF0F6FF),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.network(
                          cmd.imageUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const Icon(
                            Icons.image_outlined,
                            color: _blue,
                            size: 24,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            cmd.boutiqueName,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: _blue,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            cmd.productNames.join(', '),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: _dark,
                              height: 1.3,
                            ),
                          ),
                          if (cmd.itemCount > 1)
                            Text(
                              '${cmd.itemCount} articles',
                              style: const TextStyle(
                                fontSize: 10,
                                color: _grey,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Footer: total + statut
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Total payé',
                          style: TextStyle(fontSize: 10, color: _grey),
                        ),
                        Text(
                          '${cmd.totalAmount.toInt()} FCFA',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: _green,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: _green.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: _green.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.check_circle_rounded,
                            color: _green,
                            size: 13,
                          ),
                          const SizedBox(width: 4),
                          const Text(
                            'Livré',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: _green,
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

          // Action buttons for historique
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: const BoxDecoration(
              color: Color(0xFFF9FAFB),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(16)),
            ),
            child: Row(
              children: [
                _buildActionBtn(
                  context,
                  Icons.info_outline_rounded,
                  'Détails',
                  _blue,
                ),
                const SizedBox(width: 8),
                _buildActionBtn(
                  context,
                  Icons.replay_rounded,
                  'Recommander',
                  _teal,
                ),
                const SizedBox(width: 8),
                _buildActionBtn(
                  context,
                  Icons.receipt_long_outlined,
                  'Facture',
                  _grey,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionBtn(
    BuildContext context,
    IconData icon,
    String label,
    Color color, {
    VoidCallback? onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap:
            onTap ??
            () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    '$label: Cette fonctionnalité sera bientôt disponible',
                  ),
                  duration: const Duration(seconds: 2),
                ),
              );
            },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 7),
          decoration: BoxDecoration(
            color: _white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 13, color: color),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(String msg) => Center(
    child: Padding(
      padding: const EdgeInsets.all(40),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.history_rounded,
            size: 60,
            color: _grey.withValues(alpha: 0.3),
          ),
          const SizedBox(height: 12),
          Text(
            msg,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: _grey,
            ),
          ),
        ],
      ),
    ),
  );
}
