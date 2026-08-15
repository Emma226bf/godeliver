import 'package:flutter/material.dart';
import 'dart:async';

import 'dart:math';
import 'detail_livraison_screen.dart';
import '../../Backend/notification_triggers.dart';
import '../../services/supabase_service.dart';


class Livraison {
  final String id;
  final String nomClient;
  final String adresseDepart;
  final String adresseArrivee;
  final String natureColis;
  final String urgence;
  String statut;
  final double montant;
  final String date;
  final String heure;
  final String telephone;
  final double distanceKm;
  final int tempsEstimeMin;
  String? codeConfirmation;
  final String clientId;

  Livraison({
  required this.id,
  required this.clientId,
  required this.nomClient,
  required this.adresseDepart,
  required this.adresseArrivee,
  required this.natureColis,
  required this.urgence,
  required this.statut,
  required this.montant,
  required this.date,
  required this.heure,
  required this.telephone,
  required this.distanceKm,
  required this.tempsEstimeMin,
  this.codeConfirmation,
});

  /// Génère un code de confirmation aléatoire à 6 chiffres
  static String genererCode() {
    final random = Random();
    return (100000 + random.nextInt(900000)).toString();
  }
}

class LivraisonScreen extends StatefulWidget {
  const LivraisonScreen({super.key});

  @override
  State<LivraisonScreen> createState() => _LivraisonScreenState();
}

class _LivraisonScreenState extends State<LivraisonScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _filtreUrgence = 'Disponible';
  String _filtreDistance = 'Disponible';
  

  Future<void> _refuserLivraison(String orderId) async {
    setState(() {});
    try {
      await NotificationTriggers.livreurRefuse(orderId);
      await SupabaseService.client.from('livraisons').update({'statut': 'annule'}).eq('id', orderId);
      // Update status locally
      setState(() {
        final idx = _livraisons.indexWhere((l) => l.id == orderId);
        if (idx != -1) {
          _livraisons[idx] = Livraison(
            id: _livraisons[idx].id,
            nomClient: _livraisons[idx].nomClient,
            adresseDepart: _livraisons[idx].adresseDepart,
            adresseArrivee: _livraisons[idx].adresseArrivee,
            natureColis: _livraisons[idx].natureColis,
            urgence: _livraisons[idx].urgence,
            statut: 'annule',
            montant: _livraisons[idx].montant,
            date: _livraisons[idx].date,
            heure: _livraisons[idx].heure,
            telephone: _livraisons[idx].telephone,
            distanceKm: _livraisons[idx].distanceKm,
            tempsEstimeMin: _livraisons[idx].tempsEstimeMin,
            codeConfirmation: _livraisons[idx].codeConfirmation,
          );
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Livraison refusée')));
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur lors du refus: $e')));
    }
    setState(() {});
  }

<<<<<<< HEAD
  final List<Livraison> _livraisons = [];

  StreamSubscription<List<Map<String, dynamic>>>? _orderSubscription;

  void _subscribeToOrders() {
    _orderSubscription = SupabaseService.client
        .from('livraisons')
        .stream(primaryKey: ['id'])
        .order('created_at', ascending: true)
        .listen((List<Map<String, dynamic>> data) {
      final List<Livraison> loaded = data.map((row) {
        String natureColis = 'Colis';
        final articles = row['articles'] as List<dynamic>?;
        if (articles != null && articles.isNotEmpty) {
          final names = articles.map((a) {
            if (a is Map) {
              final qty = a['quantity'] ?? a['quantite'] ?? 1;
              final name = a['name'] ?? a['nom'] ?? 'Article';
              return '${qty}x $name';
            }
            return a.toString();
          }).toList();
          natureColis = names.join(', ');
        } else if (row['nature_colis'] != null) {
           natureColis = row['nature_colis'].toString();
        }

        String heureStr = '';
        String dateStr = '';
        final createdAt = row['created_at']?.toString();
        if (createdAt != null) {
          final date = DateTime.tryParse(createdAt);
          if (date != null) {
            heureStr = '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
            dateStr = '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
          }
        }
        
        final montant = (row['montant_total'] ?? row['montant'] ?? 0).toDouble();

        return Livraison(
          id: row['id']?.toString() ?? '',
          nomClient: row['acheteur_nom']?.toString() ?? 'Client',
          adresseDepart: row['adresse_depart']?.toString() ?? 'Adresse du vendeur',
          adresseArrivee: row['adresse_arrivee'] ?? row['adresse_livraison'] ?? row['adresse'] ?? 'Non spécifiée',
          natureColis: natureColis,
          urgence: row['urgence']?.toString() ?? 'normal',
          statut: row['statut']?.toString() ?? row['status']?.toString() ?? 'en_attente',
          montant: montant,
          date: dateStr,
          heure: heureStr,
          telephone: row['telephone']?.toString() ?? '',
          distanceKm: (row['distance'] ?? 0).toDouble(),
          tempsEstimeMin: (row['temps_estime'] ?? 0).toInt(),
          codeConfirmation: row['code_confirmation']?.toString() ?? Livraison.genererCode(),
        );
      }).toList();

      if (mounted) {
        setState(() {
          _livraisons.clear();
          _livraisons.addAll(loaded);
        });
      }
    });
  }
=======
  final List<Livraison> _livraisons = [
    Livraison(
      id: 'LIV001',
      clientId: 'CLIENT001',
      nomClient: 'Aminata Ouédraogo',
      adresseDepart: 'Secteur 15, Ouagadougou',
      adresseArrivee: 'SIAO, Ouagadougou',
      natureColis: 'Documents administratifs',
      urgence: 'urgent',
      statut: 'en_attente',
      montant: 2500,
      date: 'Aujourd\'hui',
      heure: '10:30',
      telephone: '+226 70 12 34 56',
      distanceKm: 3.5,
      tempsEstimeMin: 12,
    ),
    Livraison(
      id: 'LIV002',
      clientId: 'CLIENT002',
      nomClient: 'Boureima Sawadogo',
      adresseDepart: 'Patte d\'Oie, Ouagadougou',
      adresseArrivee: 'Pissy, Ouagadougou',
      natureColis: 'Médicaments fragiles',
      urgence: 'urgent',
      statut: 'en_cours',
      montant: 3000,
      date: 'Aujourd\'hui',
      heure: '09:15',
      telephone: '+226 76 98 76 54',
      distanceKm: 8.2,
      tempsEstimeMin: 25,
      codeConfirmation: '543210',
    ),
    Livraison(
      id: 'LIV003',
      clientId: 'CLIENT003',
      nomClient: 'Fatimata Kaboré',
      adresseDepart: 'Gounghin, Ouagadougou',
      adresseArrivee: 'Ouaga 2000, Ouagadougou',
      natureColis: 'Vêtements et chaussures',
      urgence: 'normal',
      statut: 'en_attente',
      montant: 1500,
      date: 'Aujourd\'hui',
      heure: '11:00',
      telephone: '+226 65 43 21 09',
      distanceKm: 15.0,
      tempsEstimeMin: 40,
    ),
    Livraison(
      id: 'LIV004',
      clientId: 'CLIENT004',
      nomClient: 'Issouf Traoré',
      adresseDepart: 'Zone du Bois, Ouagadougou',
      adresseArrivee: 'Wemtenga, Ouagadougou',
      natureColis: 'Matériel informatique',
      urgence: 'pas_presse',
      statut: 'termine',
      montant: 4000,
      date: 'Hier',
      heure: '14:30',
      telephone: '+226 71 11 22 33',
      distanceKm: 6.8,
      tempsEstimeMin: 20,
    ),
    Livraison(
      id: 'LIV005',
      clientId: 'CLIENT005',
      nomClient: 'Mariam Compaoré',
      adresseDepart: 'Dassasgho, Ouagadougou',
      adresseArrivee: 'Tampouy, Ouagadougou',
      natureColis: 'Produits alimentaires',
      urgence: 'normal',
      statut: 'annule',
      montant: 2000,
      date: 'Hier',
      heure: '16:45',
      telephone: '+226 79 55 66 77',
      distanceKm: 12.3,
      tempsEstimeMin: 35,
    ),
  ];
>>>>>>> de13d12f3bb3481cf2f2980e73c17f8f5d0d53b9

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _tabController.addListener(() => setState(() {}));
    _subscribeToOrders();
  }

  @override
  void dispose() {
    _orderSubscription?.cancel();
    _tabController.dispose();
    super.dispose();
  }

  List<Livraison> get _livraisonsFiltrees {
    List<Livraison> result = _livraisons;

    switch (_tabController.index) {
      case 0:
        result = result.where((l) => l.statut == 'acceptee').toList();
        break;
      case 1:
        result = result
            .where((l) => l.statut == 'en_cours' || l.statut == 'en_attente_livreur')
            .toList();
        break;
      case 2:
        result = result.where((l) => l.statut == 'termine' || l.statut == 'livre').toList();
        break;
      case 3:
        result = result.where((l) => l.statut == 'annule' || l.statut == 'refusee').toList();
        break;
    }

    if (_filtreUrgence != 'Disponible') {
      result = result.where((l) {
        if (_filtreUrgence == 'Urgent') return l.urgence == 'urgent';
        if (_filtreUrgence == 'Normal') return l.urgence == 'normal';
        if (_filtreUrgence == 'Pas pressé') return l.urgence == 'pas_presse';
        return true;
      }).toList();
    }

    if (_filtreDistance != 'Disponible') {
      result = result.where((l) {
        if (_filtreDistance == '< 5 km') return l.distanceKm < 5;
        if (_filtreDistance == '5-10 km')
          return l.distanceKm >= 5 && l.distanceKm <= 10;
        if (_filtreDistance == '> 10 km') return l.distanceKm > 10;
        return true;
      }).toList();
    }

    // Trier par distance croissante (les plus proches en premier)
    result.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));

    return result;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2979FF),
        elevation: 0,
        title: const Text(
          'Mes Livraisons / My Deliveries',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 17,
          ),
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          labelStyle: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
          onTap: (_) => setState(() {}),
          tabs: const [
            Tab(text: 'Disponible'),
            Tab(text: 'En cours'),
            Tab(text: 'Terminé'),
            Tab(text: 'Annulé'),
          ],
        ),
      ),
      body: Column(
        children: [
          _buildStatsRapides(),
          _buildFiltres(),
          Expanded(
            child: _livraisonsFiltrees.isEmpty
                ? _buildEmpty()
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _livraisonsFiltrees.length,
                    itemBuilder: (context, index) {
                      return _buildCarteLivraison(_livraisonsFiltrees[index]);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsRapides() {
    final terminees = _livraisons.where((l) => l.statut == 'termine').length;
    final enCours = _livraisons.where((l) => l.statut == 'en_cours').length;
    final gainJour = _livraisons
        .where((l) => l.statut == 'termine' && l.date == 'Aujourd\'hui')
        .fold(0.0, (sum, l) => sum + l.montant);

    return Container(
      color: const Color(0xFF2979FF),
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Row(
        children: [
          _buildStat('$terminees', 'Terminées', Icons.check_circle_outline),
          _buildStat('$enCours', 'En cours', Icons.delivery_dining),
          _buildStat(
            '${gainJour.toInt()} F',
            'Gains/jour',
            Icons.account_balance_wallet_outlined,
          ),
        ],
      ),
    );
  }

  Widget _buildStat(String value, String label, IconData icon) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.15),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(icon, color: Colors.white, size: 20),
            const SizedBox(height: 4),
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
            Text(
              label,
              style: const TextStyle(color: Colors.white70, fontSize: 10),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFiltres() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Filtre urgence
          Row(
            children: [
              const Text(
                'Urgence:',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                  color: Color(0xFF1A1A2E),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: ['Disponible', 'Urgent', 'Normal', 'Pas pressé']
                        .map(
                          (f) => GestureDetector(
                            onTap: () => setState(() => _filtreUrgence = f),
                            child: Container(
                              margin: const EdgeInsets.only(right: 8),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: _filtreUrgence == f
                                    ? const Color(0xFF2979FF)
                                    : const Color(0xFFF0F0F0),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                f,
                                style: TextStyle(
                                  color: _filtreUrgence == f
                                      ? Colors.white
                                      : Colors.grey,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          // Filtre distance
          Row(
            children: [
              const Icon(Icons.route, size: 15, color: Color(0xFF43A047)),
              const SizedBox(width: 6),
              const Text(
                'Distance:',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                  color: Color(0xFF1A1A2E),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: ['Disponible', '< 5 km', '5-10 km', '> 10 km']
                        .map(
                          (f) => GestureDetector(
                            onTap: () => setState(() => _filtreDistance = f),
                            child: Container(
                              margin: const EdgeInsets.only(right: 8),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: _filtreDistance == f
                                    ? const Color(0xFF43A047)
                                    : const Color(0xFFF0F0F0),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                f,
                                style: TextStyle(
                                  color: _filtreDistance == f
                                      ? Colors.white
                                      : Colors.grey,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCarteLivraison(Livraison livraison) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: _couleurStatut(livraison.statut).withOpacity(0.08),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(16),
              ),
            ),
            child: Row(
              children: [
                Text(
                  livraison.id,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: Color(0xFF1A1A2E),
                  ),
                ),
                const SizedBox(width: 8),
                _buildBadgeUrgence(livraison.urgence),
                const Spacer(),
                _buildBadgeStatut(livraison.statut),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.person_outline,
                      size: 16,
                      color: Color(0xFF2979FF),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      livraison.nomClient,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        color: Color(0xFF1A1A2E),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${livraison.date} ${livraison.heure}',
                      style: const TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                Row(
                  children: [
                    Column(
                      children: [
                        const Icon(
                          Icons.circle,
                          size: 10,
                          color: Color(0xFF43A047),
                        ),
                        Container(
                          width: 1,
                          height: 20,
                          color: Colors.grey.shade300,
                        ),
                        const Icon(
                          Icons.location_on,
                          size: 14,
                          color: Color(0xFFE53935),
                        ),
                      ],
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            livraison.adresseDepart,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.grey,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            livraison.adresseArrivee,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF1A1A2E),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Distance + Temps estimé
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF2979FF).withOpacity(0.08),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.route,
                            size: 13,
                            color: Color(0xFF2979FF),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${livraison.distanceKm} km',
                            style: const TextStyle(
                              fontSize: 11,
                              color: Color(0xFF2979FF),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.orange.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.access_time,
                            size: 13,
                            color: Colors.orange,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '~${livraison.tempsEstimeMin} min',
                            style: const TextStyle(
                              fontSize: 11,
                              color: Colors.orange,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5F7FA),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.inventory_2_outlined,
                        size: 14,
                        color: Color(0xFF2979FF),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Colis: ${livraison.natureColis}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF1A1A2E),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                Row(
                  children: [
                    Text(
                      '${livraison.montant.toInt()} FCFA',
                      style: const TextStyle(
                        color: Color(0xFF2979FF),
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const Spacer(),
                    if (livraison.statut == 'acceptee') ...[
                      OutlinedButton(
                        onPressed: () => _refuserLivraison(livraison.id),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Colors.red),
                          foregroundColor: Colors.red,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text(
                          'Refuser',
                          style: TextStyle(fontSize: 12),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                DetailLivraisonScreen(livraison: livraison),
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF43A047),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text(
                          'Accepter',
                          style: TextStyle(fontSize: 12),
                        ),
                      ),
                    ] else
                      OutlinedButton(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                DetailLivraisonScreen(livraison: livraison),
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Color(0xFF2979FF)),
                          foregroundColor: const Color(0xFF2979FF),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text(
                          'Voir détails',
                          style: TextStyle(fontSize: 12),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBadgeUrgence(String urgence) {
    Color color;
    String label;
    switch (urgence) {
      case 'urgent':
        color = Colors.red;
        label = '🔴 Urgent';
        break;
      case 'normal':
        color = Colors.orange;
        label = '🟡 Normal';
        break;
      default:
        color = Colors.green;
        label = '🟢 Pas pressé';
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildBadgeStatut(String statut) {
    Color color = _couleurStatut(statut);
    String label;
    switch (statut) {
      case 'acceptee':
        label = '⏳ En attente';
        break;
      case 'en_cours':
        label = '🚴 En cours';
        break;
      case 'termine':
        label = '✅ Terminé';
        break;
      default:
        label = '❌ Annulé';
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Color _couleurStatut(String statut) {
    switch (statut) {
      case 'en_attente':
        return Colors.orange;
      case 'en_cours':
        return const Color(0xFF2979FF);
      case 'termine':
        return const Color(0xFF43A047);
      default:
        return Colors.red;
    }
  }

  Widget _buildEmpty() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.delivery_dining, size: 60, color: Colors.grey),
          SizedBox(height: 12),
          Text(
            'Aucune livraison trouvée',
            style: TextStyle(color: Colors.grey, fontSize: 15),
          ),
        ],
      ),
    );
  }
}
