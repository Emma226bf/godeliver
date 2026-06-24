import 'package:flutter/material.dart';
import 'detail_suivi_livraison_screen.dart';

enum StatutColis { enAttente, enRoute }

class Colis {
  final String id;
  final String description;
  final String depart;
  final String arrivee;
  final StatutColis statut;
  final String? livreur;
  final String? heureEstimee;

  const Colis({
    required this.id,
    required this.description,
    required this.depart,
    required this.arrivee,
    required this.statut,
    this.livreur,
    this.heureEstimee,
  });
}

class SuiviLivraisonScreen extends StatefulWidget {
  const SuiviLivraisonScreen({super.key});

  @override
  State<SuiviLivraisonScreen> createState() => _SuiviLivraisonScreenState();
}

class _SuiviLivraisonScreenState extends State<SuiviLivraisonScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;

  final List<Colis> _colis = [
    const Colis(
      id: 'LIV-001',
      description: 'Documents administratifs',
      depart: 'Secteur 15, Ouagadougou',
      arrivee: 'SIAO, Ouagadougou',
      statut: StatutColis.enRoute,
      livreur: 'Madi Konaté',
      heureEstimee: '14:30',
    ),
    const Colis(
      id: 'LIV-002',
      description: 'Colis fragile (Électronique)',
      depart: 'ZAD, Ouagadougou',
      arrivee: 'Ouaga 2000',
      statut: StatutColis.enRoute,
      livreur: 'Awa Ouédraogo',
      heureEstimee: '15:15',
    ),
    const Colis(
      id: 'LIV-003',
      description: 'Cartons de vêtements',
      depart: 'Marché Central',
      arrivee: 'Goughin',
      statut: StatutColis.enAttente,
    ),
    const Colis(
      id: 'LIV-004',
      description: 'Repas chaud',
      depart: 'Restaurant La Perle',
      arrivee: 'Koulouba',
      statut: StatutColis.enAttente,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  List<Colis> get _enRoute =>
      _colis.where((c) => c.statut == StatutColis.enRoute).toList();
  List<Colis> get _enAttente =>
      _colis.where((c) => c.statut == StatutColis.enAttente).toList();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.white,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_rounded,
            color: Color(0xFF1A1A2E),
            size: 20,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Suivi des livraisons',
          style: TextStyle(
            color: Color(0xFF1A1A2E),
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Container(
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            height: 46,
            decoration: BoxDecoration(
              color: const Color(0xFFF5F7FA),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: TabBar(
              controller: _tabCtrl,
              indicator: BoxDecoration(
                color: const Color(0xFF2979FF),
                borderRadius: BorderRadius.circular(10),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF2979FF).withValues(alpha: 0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              indicatorSize: TabBarIndicatorSize.tab,
              dividerColor: Colors.transparent,
              labelColor: Colors.white,
              unselectedLabelColor: Colors.grey.shade600,
              labelStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
              unselectedLabelStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
              tabs: [
                Tab(text: 'En route (${_enRoute.length})'),
                Tab(text: 'En attente (${_enAttente.length})'),
              ],
            ),
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabCtrl,
        children: [
          _buildListe(
            _enRoute,
            Icons.delivery_dining_rounded,
            const Color(0xFF2979FF),
          ),
          _buildListe(_enAttente, Icons.schedule_rounded, Colors.orange),
        ],
      ),
    );
  }

  Widget _buildListe(List<Colis> liste, IconData emptyIcon, Color color) {
    if (liste.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(emptyIcon, size: 60, color: Colors.grey.shade300),
            const SizedBox(height: 16),
            Text(
              'Aucun colis',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.grey.shade500,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: liste.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final colis = liste[index];
        return _buildColisCard(colis, color);
      },
    );
  }

  Widget _buildColisCard(Colis colis, Color color) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                const DetailSuiviLivraisonScreen(codeConfirmation: '0000'),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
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
              // Header: ID + Status
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    colis.id,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: Color(0xFF1A1A2E),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      colis.statut == StatutColis.enRoute
                          ? 'En route'
                          : 'En attente',
                      style: TextStyle(
                        color: color,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Description
              Row(
                children: [
                  Icon(
                    Icons.inventory_2_outlined,
                    size: 16,
                    color: Colors.grey.shade600,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      colis.description,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1A1A2E),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Trajet
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Column(
                    children: [
                      Icon(
                        Icons.circle,
                        size: 10,
                        color: Colors.green.shade600,
                      ),
                      Container(
                        width: 2,
                        height: 20,
                        color: Colors.grey.shade300,
                      ),
                      Icon(
                        Icons.location_on,
                        size: 14,
                        color: Colors.red.shade500,
                      ),
                    ],
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          colis.depart,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade700,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          colis.arrivee,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              if (colis.statut == StatutColis.enRoute) ...[
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Divider(height: 1),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 12,
                          backgroundColor: color.withValues(alpha: 0.1),
                          child: Icon(Icons.person, size: 14, color: color),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          colis.livreur ?? 'Livreur inconnu',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    if (colis.heureEstimee != null)
                      Row(
                        children: [
                          Icon(
                            Icons.access_time_rounded,
                            size: 14,
                            color: color,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '~ ${colis.heureEstimee}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: color,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
