import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/supabase_service.dart';
import 'package:godeliver_2026/screens/alerte_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  // ─── Couleurs principales ───
  static const Color sidebarBg = Color(0xFF254761);
  static const Color sidebarActiveBg = Color(0xFFDAE9F1);
  static const Color sidebarActiveText = Color(0xFF254761);
  static const Color sidebarInactiveText = Color(0xFF94A9BA);
  static const Color bodyBg = Color(0xFFEAF1F6);
  static const Color primaryText = Color(0xFF254761);
  static const Color cardBg = Colors.white;

  int _selectedIndex = 0;

  final List<Map<String, dynamic>> _menuItems = [
    {'title': 'Tableau de bord', 'icon': Icons.dashboard_customize_outlined},
    {'title': 'Inventaire', 'icon': Icons.inventory_2_outlined},
    {'title': 'Commandes', 'icon': Icons.layers_outlined},
    {'title': 'Utilisateurs', 'icon': Icons.person_outline},
    {'title': 'Messages', 'icon': Icons.message_outlined},
    {'title': 'Transactions', 'icon': Icons.payment_outlined},
    {'title': 'Support', 'icon': Icons.build_outlined},
    {'title': 'Paramètres', 'icon': Icons.settings_outlined},
 
  ];

  @override
  Widget build(BuildContext context) {
    final bool isDesktop = MediaQuery.of(context).size.width >= 1000;

    return Scaffold(
      backgroundColor: sidebarBg,
      drawer: isDesktop ? null : Drawer(child: _buildSidebar()),
      body: SafeArea(
        child: Row(
          children: [
            if (isDesktop) SizedBox(width: 250, child: _buildSidebar()),
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: bodyBg,
                  borderRadius: isDesktop
                      ? const BorderRadius.only(
                          topLeft: Radius.circular(30),
                          bottomLeft: Radius.circular(30),
                        )
                      : BorderRadius.zero,
                ),
                child: ClipRRect(
                  borderRadius: isDesktop
                      ? const BorderRadius.only(
                          topLeft: Radius.circular(30),
                          bottomLeft: Radius.circular(30),
                        )
                      : BorderRadius.zero,
                  child: _buildMainContent(isDesktop),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── SIDEBAR ───
  Widget _buildSidebar() {
    return Container(
      color: sidebarBg,
      child: Column(
        children: [
          const SizedBox(height: 40),
          // Profil
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white24, width: 2),
            ),
            child: const CircleAvatar(
              radius: 35,
              backgroundImage: NetworkImage('https://i.pravatar.cc/150?img=11'), // Avatar placeholder
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Manuel IDOGO',
            style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            'manuel@gmail.com',
            style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 11),
          ),
          const SizedBox(height: 30),
          // Menu
          Expanded(
            child: ListView.builder(
              itemCount: _menuItems.length,
              itemBuilder: (context, index) {
                final item = _menuItems[index];
                final bool isActive = _selectedIndex == index;
                return GestureDetector(
                  onTap: () => setState(() => _selectedIndex = index),
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: isActive ? sidebarActiveBg : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          item['icon'],
                          color: isActive ? sidebarActiveText : sidebarInactiveText,
                          size: 20,
                        ),
                        const SizedBox(width: 16),
                        Text(
                          item['title'],
                          style: TextStyle(
                            color: isActive ? sidebarActiveText : sidebarInactiveText,
                            fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          // Logout
          Padding(
            padding: const EdgeInsets.all(24.0),
            child: Row(
              children: [
                const Icon(Icons.power_settings_new, color: sidebarInactiveText, size: 20),
                const SizedBox(width: 16),
                const Text('Deconnexion', style: TextStyle(color: sidebarInactiveText, fontSize: 14, fontWeight: FontWeight.w500)),
              ]
            ),
          ),
        ],
      ),
    );
  }

  // ─── MAIN CONTENT ───
  Widget _buildMainContent(bool isDesktop) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTopBar(isDesktop),
          const SizedBox(height: 30),
          if (_selectedIndex == 3)
            _buildUtilisateursView()
          else
            _buildDashboardView(isDesktop),
        ],
      ),
    );
  }

  Widget _buildDashboardView(bool isDesktop) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Over View', style: TextStyle(color: primaryText, fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        _buildOverviewCards(),
        const SizedBox(height: 24),
        // Ligne du milieu
        if (isDesktop)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 2, child: _buildNoOfUsers()),
              const SizedBox(width: 24),
              Expanded(flex: 3, child: _buildInventoryValues()),
              const SizedBox(width: 24),
              Expanded(flex: 3, child: _buildTop10Stores()),
            ],
          )
        else
          Column(
            children: [
              _buildNoOfUsers(),
              const SizedBox(height: 24),
              _buildInventoryValues(),
              const SizedBox(height: 24),
              _buildTop10Stores(),
            ],
          ),
        const SizedBox(height: 24),
        // Graphique du bas
        _buildExpenseVsProfit(),
      ],
    );
  }

  Widget _buildUtilisateursView() {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: SupabaseService.fetchData('profiles'),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Text('Erreur: ${snapshot.error}'));
        }
        final users = snapshot.data ?? [];
        if (users.isEmpty) {
          return const Center(child: Text('Aucun utilisateur trouvé.'));
        }

        return Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              )
            ],
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              columns: const [
                DataColumn(label: Text('Nom', style: TextStyle(fontWeight: FontWeight.bold))),
                DataColumn(label: Text('Profession', style: TextStyle(fontWeight: FontWeight.bold))),
                DataColumn(label: Text('Pays', style: TextStyle(fontWeight: FontWeight.bold))),
                DataColumn(label: Text('Documents', style: TextStyle(fontWeight: FontWeight.bold))),
              ],
              rows: users.map((u) {
                final documentUrl = u['document_url'] as String?;
                final permisUrl = u['permis_url'] as String?;
                return DataRow(
                  cells: [
                    DataCell(Text(u['first_name'] ?? 'Inconnu')),
                    DataCell(Text(u['profession'] ?? '-')),
                    DataCell(Text(u['country'] ?? '-')),
                    DataCell(
                      Row(
                        children: [
                          if (documentUrl != null)
                            IconButton(
                              icon: const Icon(Icons.badge, color: Colors.blue),
                              onPressed: () => _openUrl(documentUrl),
                              tooltip: 'Voir CNIB/Passeport',
                            ),
                          if (permisUrl != null)
                            IconButton(
                              icon: const Icon(Icons.drive_eta, color: Colors.green),
                              onPressed: () => _openUrl(permisUrl),
                              tooltip: 'Voir Permis',
                            ),
                          if (documentUrl == null && permisUrl == null)
                            const Text('-', style: TextStyle(color: Colors.grey)),
                        ],
                      ),
                    ),
                  ],
                );
              }).toList(),
            ),
          ),
        );
      },
    );
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Impossible d\'ouvrir le lien')),
      );
    }
  }

  // ─── TOP BAR ───
  Widget _buildTopBar(bool isDesktop) {
    return Row(
      children: [
        if (!isDesktop) ...[
          IconButton(
            icon: const Icon(Icons.menu, color: primaryText),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
          const SizedBox(width: 8),
        ],
        const Text(
          'Welcome Nirmal !',
          style: TextStyle(color: primaryText, fontSize: 24, fontWeight: FontWeight.bold),
        ),
        const Spacer(),
        // Search bar
        Container(
          width: 250,
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: const Row(
            children: [
              Expanded(
                child: TextField(
                  decoration: InputDecoration(
                    hintText: 'Search',
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
              Icon(Icons.search, color: Colors.grey, size: 20),
            ],
          ),
        ),
        const SizedBox(width: 16),
        // Thème toggle
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          decoration: BoxDecoration(
            color: const Color(0xFFDFE9F1),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(color: primaryText, shape: BoxShape.circle),
                child: const Icon(Icons.wb_sunny, color: Colors.white, size: 14),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.nightlight_round, color: primaryText, size: 14),
              const SizedBox(width: 8),
            ],
          ),
        ),
        const SizedBox(width: 16),
        // Notifications
        Stack(
          children: [
            const Icon(Icons.notifications_none, color: primaryText, size: 28),
            Positioned(
              right: 2,
              top: 2,
              child: Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ─── OVERVIEW CARDS ───
  Widget _buildOverviewCards() {
    return GridView.count(
      crossAxisCount: MediaQuery.of(context).size.width > 1200 ? 4 : (MediaQuery.of(context).size.width > 800 ? 2 : 1),
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 24,
      mainAxisSpacing: 24,
      childAspectRatio: 2.5,
      children: [
        _buildStatCard('Total Products', '5483', Icons.inventory_2, const Color(0xFFE8F5EE), const Color(0xFF277A5B)),
        _buildStatCard('Orders', '2859', Icons.layers, const Color(0xFFE8F5EE), const Color(0xFF277A5B)),
        _buildStatCard('Total Stock', '5483', Icons.trending_up, const Color(0xFFE8F5EE), const Color(0xFF277A5B)),
        _buildStatCard('Out of Stock', '38', Icons.remove_shopping_cart, const Color(0xFFFBECEB), const Color(0xFFC04F43), isAlert: true),
      ],
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color iconBg, Color iconColor, {bool isAlert = false}) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: isAlert ? Border.all(color: const Color(0xFFE4BCB5), width: 1.5) : Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: iconColor),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: primaryText)),
                const SizedBox(height: 4),
                Text(title, style: TextStyle(fontSize: 13, color: Colors.grey.shade600, fontWeight: FontWeight.w500)),
              ],
            ),
          ),
          if (isAlert)
            const Align(
              alignment: Alignment.bottomRight,
              child: Icon(Icons.info_outline, color: Color(0xFFC04F43), size: 18),
            )
        ],
      ),
    );
  }

  // ─── NO OF USERS ───
  Widget _buildNoOfUsers() {
    return Container(
      height: 250,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('No of users', style: TextStyle(color: primaryText, fontWeight: FontWeight.bold, fontSize: 16)),
              Icon(Icons.more_vert, color: Colors.grey),
            ],
          ),
          const Spacer(),
          Center(
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE5EFF4),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(Icons.people_alt, color: primaryText, size: 40),
                ),
                const SizedBox(height: 24),
                const Text('583 K', style: TextStyle(color: primaryText, fontSize: 32, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text('Total Customers', style: TextStyle(color: Colors.grey.shade600, fontSize: 14)),
              ],
            ),
          ),
          const Spacer(),
        ],
      ),
    );
  }

  // ─── INVENTORY VALUES ───
  Widget _buildInventoryValues() {
    return Container(
      height: 250,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Inventory Values', style: TextStyle(color: primaryText, fontWeight: FontWeight.bold, fontSize: 16)),
          Expanded(
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      PieChart(
                        PieChartData(
                          sectionsSpace: 0,
                          centerSpaceRadius: 40,
                          startDegreeOffset: -90,
                          sections: [
                            PieChartSectionData(
                              color: const Color(0xFFA7C5D7),
                              value: 32,
                              title: '',
                              radius: 35,
                            ),
                            PieChartSectionData(
                              color: const Color(0xFF4C758F),
                              value: 68,
                              title: '',
                              radius: 35,
                            ),
                          ],
                        ),
                      ),
                      const Text(
                        '68%',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      const Positioned(
                        top: 40,
                        right: 40,
                        child: Text('32%', style: TextStyle(color: primaryText, fontWeight: FontWeight.bold, fontSize: 12)),
                      )
                    ],
                  ),
                ),
                Expanded(
                  flex: 1,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(width: 14, height: 14, decoration: BoxDecoration(color: const Color(0xFFA7C5D7), borderRadius: BorderRadius.circular(4))),
                          const SizedBox(width: 8),
                          const Text('Sold units', style: TextStyle(color: primaryText, fontSize: 13, fontWeight: FontWeight.w500)),
                        ],
                      ),
                      const SizedBox(height: 24),
                      Row(
                        children: [
                          Container(width: 14, height: 14, decoration: BoxDecoration(color: const Color(0xFF4C758F), borderRadius: BorderRadius.circular(4))),
                          const SizedBox(width: 8),
                          const Text('Total units', style: TextStyle(color: primaryText, fontSize: 13, fontWeight: FontWeight.w500)),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── TOP 10 STORES ───
  Widget _buildTop10Stores() {
    final List<Map<String, dynamic>> stores = [
      {'name': 'Gateway str', 'val': 874, 'max': 900},
      {'name': 'The Rustic Fox', 'val': 721, 'max': 900},
      {'name': 'Velvet Vine', 'val': 598, 'max': 900},
      {'name': 'Blue Harbor', 'val': 586, 'max': 900},
      {'name': 'Nebula Novelties', 'val': 395, 'max': 900},
      {'name': 'Crimson Crafters', 'val': 344, 'max': 900},
      {'name': 'Tidal Treasures', 'val': 274, 'max': 900},
      {'name': 'Whimsy Wid', 'val': 213, 'max': 900},
      {'name': 'Mercantile', 'val': 183, 'max': 900},
      {'name': 'Emporium', 'val': 176, 'max': 900},
    ];

    return Container(
      height: 250,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Top 10 Stores by sales', style: TextStyle(color: primaryText, fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 16),
          Expanded(
            child: ListView.builder(
              itemCount: stores.length,
              itemBuilder: (context, index) {
                final s = stores[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8.0),
                  child: Row(
                    children: [
                      SizedBox(width: 100, child: Text(s['name'], style: TextStyle(fontSize: 11, color: Colors.grey.shade700))),
                      Expanded(
                        child: Stack(
                          children: [
                            Container(
                              height: 8,
                              decoration: BoxDecoration(
                                color: const Color(0xFFF0F4F8),
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            FractionallySizedBox(
                              widthFactor: s['val'] / s['max'],
                              child: Container(
                                height: 8,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF4C758F),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(width: 30, child: Text('${s['val']}k', style: TextStyle(fontSize: 11, color: Colors.grey.shade700, fontWeight: FontWeight.bold), textAlign: TextAlign.right)),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ─── EXPENSE VS PROFIT ───
  Widget _buildExpenseVsProfit() {
    return Container(
      height: 350,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Expense vs Profit', style: TextStyle(color: primaryText, fontWeight: FontWeight.bold, fontSize: 16)),
              Text('Last 6 months', style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
            ],
          ),
          const SizedBox(height: 24),
          Expanded(
            child: LineChart(
              LineChartData(
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: 10,
                  getDrawingHorizontalLine: (value) {
                    return FlLine(color: Colors.grey.shade200, strokeWidth: 1, dashArray: [5, 5]);
                  },
                ),
                titlesData: FlTitlesData(
                  show: true,
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 30,
                      interval: 1,
                      getTitlesWidget: (value, meta) {
                        const style = TextStyle(color: Color(0xFF254761), fontSize: 12);
                        Widget text;
                        switch (value.toInt()) {
                          case 0: text = const Text('Dec', style: style); break;
                          case 1: text = const Text('Jan', style: style); break;
                          case 2: text = const Text('Feb', style: style); break;
                          case 3: text = const Text('Mar', style: style); break;
                          case 4: text = const Text('April', style: style); break;
                          case 5: text = const Text('May', style: style); break;
                          case 6: text = const Text('Jun', style: style); break;
                          default: text = const Text('', style: style); break;
                        }
                        return SideTitleWidget(meta: meta, child: text);
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: 10,
                      reservedSize: 42,
                      getTitlesWidget: (value, meta) {
                        if (value == 0) return const SizedBox.shrink();
                        return Text('${value.toInt()}k', style: TextStyle(color: Colors.grey.shade600, fontSize: 12));
                      },
                    ),
                  ),
                ),
                borderData: FlBorderData(show: false),
                minX: 0,
                maxX: 6,
                minY: 0,
                maxY: 45,
                lineBarsData: [
                  // Profit Line (Greenish)
                  LineChartBarData(
                    spots: const [
                      FlSpot(0, 25),
                      FlSpot(1, 15),
                      FlSpot(2, 22),
                      FlSpot(3, 20),
                      FlSpot(4, 30),
                      FlSpot(5, 36),
                      FlSpot(6, 35),
                    ],
                    isCurved: true,
                    color: const Color(0xFF67B594),
                    barWidth: 3,
                    isStrokeCapRound: true,
                    dotData: FlDotData(
                      show: true,
                      checkToShowDot: (spot, barData) => spot.x == 6, // Show Highest Profit dot
                      getDotPainter: (spot, percent, barData, index) => FlDotCirclePainter(
                        radius: 4,
                        color: const Color(0xFF67B594),
                        strokeWidth: 2,
                        strokeColor: Colors.white,
                      ),
                    ),
                    belowBarData: BarAreaData(
                      show: true,
                      color: const Color(0xFF67B594).withOpacity(0.1),
                    ),
                  ),
                  // Expense Line (Reddish)
                  LineChartBarData(
                    spots: const [
                      FlSpot(0, 15),
                      FlSpot(1, 24),
                      FlSpot(2, 20),
                      FlSpot(3, 25),
                      FlSpot(4, 30),
                      FlSpot(5, 18),
                      FlSpot(6, 15),
                    ],
                    isCurved: true,
                    color: const Color(0xFFE58774),
                    barWidth: 3,
                    isStrokeCapRound: true,
                    dotData: FlDotData(
                      show: true,
                      checkToShowDot: (spot, barData) => spot.x == 4, // Show Highest Expense dot
                      getDotPainter: (spot, percent, barData, index) => FlDotCirclePainter(
                        radius: 4,
                        color: const Color(0xFFE58774),
                        strokeWidth: 2,
                        strokeColor: Colors.white,
                      ),
                    ),
                    belowBarData: BarAreaData(
                      show: true,
                      color: const Color(0xFFE58774).withOpacity(0.1),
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
}
