part of '../admin_dashboard_screen.dart';

extension _AdminTransactionsTab on _AdminDashboardScreenState {
  Widget _buildTransactionsView() {
    _transactionsFuture ??= _fetchTransactionsSafely();
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _transactionsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(40),
              child: CircularProgressIndicator(),
            ),
          );
        }
        final _transactionsList = snapshot.data ?? [];

        final filtered = _transactionsList.where((t) {
          final query = _transactionsSearchQuery.toLowerCase();
          return t['Nom'].toString().toLowerCase().contains(query) ||
              t['id'].toString().toLowerCase().contains(query) ||
              t['type'].toString().toLowerCase().contains(query);
        }).toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── En-tête ──
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [_bleu, _vert]),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.payment_outlined,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Transactions',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: _darkText,
                      ),
                    ),
                    Text(
                      'Gérez les retraits et dépôts',
                      style: TextStyle(fontSize: 12, color: _greyText),
                    ),
                  ],
                ),
              ],
            ),

            const SizedBox(height: 20),

            // ── Barre de recherche ──
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  const Icon(Icons.search_rounded, color: _greyText, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      onChanged: (v) =>
                          _mutate(() => _transactionsSearchQuery = v),
                      decoration: const InputDecoration(
                        hintText:
                            'Rechercher une transaction, un utilisateur...',
                        border: InputBorder.none,
                        isDense: true,
                        hintStyle: TextStyle(fontSize: 13, color: _greyText),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // ── Tableau des transactions ──
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  headingRowColor: WidgetStateProperty.all(Colors.white),
                  dividerThickness: 0.5,
                  columnSpacing: 32,
                  horizontalMargin: 24,
                  columns: const [
                    DataColumn(
                      label: Text(
                        'Utilisateur',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: _greyText,
                        ),
                      ),
                    ),
                    DataColumn(
                      label: Text(
                        'Rôle / Info',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: _greyText,
                        ),
                      ),
                    ),
                    DataColumn(
                      label: Text(
                        'Type',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: _greyText,
                        ),
                      ),
                    ),
                    DataColumn(
                      label: Text(
                        'Demande',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: _greyText,
                        ),
                      ),
                    ),
                    DataColumn(
                      label: Text(
                        'Exécution',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: _greyText,
                        ),
                      ),
                    ),
                    DataColumn(
                      label: Text(
                        'Montant',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: _greyText,
                        ),
                      ),
                    ),
                    DataColumn(
                      label: Text(
                        'Méthode',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: _greyText,
                        ),
                      ),
                    ),
                    DataColumn(
                      label: Text(
                        'Action',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: _greyText,
                        ),
                      ),
                    ),
                  ],
                  rows: filtered.map((t) {
                    final isPending = t['status'] == 'Pending';
                    final isApproved = t['status'] == 'Approved';
                    final isRejected = t['status'] == 'Rejected';

                    return DataRow(
                      color: WidgetStateProperty.all(
                        isPending ? const Color(0xFFFDFCF2) : Colors.white,
                      ), // Slightly yellow background for pending like in image
                      cells: [
                        // Utilisateur
                        DataCell(
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 16,
                                backgroundImage: NetworkImage(
                                  'https://i.pravatar.cc/150?u=${t['id']}',
                                ),
                              ),
                              const SizedBox(width: 12),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    t['Nom'],
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: _darkText,
                                      fontSize: 13,
                                    ),
                                  ),
                                  Text(
                                    t['id'],
                                    style: const TextStyle(
                                      color: _greyText,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        // Rôle / Info
                        DataCell(
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                t['role'],
                                style: const TextStyle(
                                  fontWeight: FontWeight.w500,
                                  color: _darkText,
                                  fontSize: 13,
                                ),
                              ),
                              Text(
                                t['boutique'],
                                style: const TextStyle(
                                  color: _greyText,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Type
                        DataCell(
                          Text(
                            t['type'],
                            style: const TextStyle(
                              color: _darkText,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        // Demande
                        DataCell(
                          Text(
                            t['dateDemande'],
                            style: const TextStyle(
                              color: _darkText,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        // Exécution
                        DataCell(
                          Text(
                            t['dateExecution'],
                            style: const TextStyle(
                              color: _darkText,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        // Montant
                        DataCell(
                          Text(
                            t['montant'],
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              color: _darkText,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        // Méthode
                        DataCell(
                          Text(
                            t['methode'],
                            style: const TextStyle(
                              color: _darkText,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        // Action
                        DataCell(
                          isPending
                              ? Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFECFCCB),
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                      child: Row(
                                        children: [
                                          const Icon(
                                            Icons.check_circle_outline,
                                            color: Color(0xFF4D7C0F),
                                            size: 14,
                                          ),
                                          const SizedBox(width: 4),
                                          const Text(
                                            'Approve',
                                            style: TextStyle(
                                              color: Color(0xFF4D7C0F),
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.all(6),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFECFCCB),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.close,
                                        color: Color(0xFF4D7C0F),
                                        size: 14,
                                      ),
                                    ),
                                  ],
                                )
                              : Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isApproved
                                        ? const Color(0xFF2DD4BF)
                                        : const Color(0xFFEF4444),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Text(
                                    isApproved ? 'Approved' : 'Rejected',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                        ),
                      ],
                    );
                  }).toList(),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
