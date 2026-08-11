import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../services/supabase_service.dart';
import 'package:godeliver_2026/screens/chekete/carte_trajet_screen.dart';
import '../../services/supabase_service.dart';

class HistoriqueLivraison {
  final String id;
  final String nomClient;
  final String adresseDepart;
  final String adresseArrivee;
  final String trajetComplet;
  final double montant;
  final double distanceKm;
  final String statut;
  final String date;
  final String heure;
  final String duree;

  HistoriqueLivraison({
    required this.id,
    required this.nomClient,
    required this.adresseDepart,
    required this.adresseArrivee,
    required this.trajetComplet,
    required this.montant,
    required this.distanceKm,
    required this.statut,
    required this.date,
    required this.heure,
    required this.duree,
  });

  /// Construit un HistoriqueLivraison à partir d'une ligne Supabase brute.
  /// ⚠️ Certains noms de colonnes (adresse_depart, adresse_arrivee,
  /// distance_km, duree_min) sont des estimations basées sur le reste du
  /// code du projet — à ajuster si le schéma réel de la table `livraisons`
  /// diffère. Si un champ n'existe pas, une valeur par défaut est utilisée
  /// pour éviter un crash.
  factory HistoriqueLivraison.fromSupabase(Map<String, dynamic> row) {
    final acheteur = row['acheteur'] as Map<String, dynamic>?;
    final nomClient = acheteur != null
        ? '${acheteur['first_name'] ?? ''} ${acheteur['last_name'] ?? ''}'
            .trim()
        : 'Client';

    final String adresseDepart =
        (row['adresse_depart'] as String?)?.trim().isNotEmpty == true
        ? row['adresse_depart'] as String
        : 'Départ non renseigné';
    final String adresseArrivee =
        (row['adresse_livraison'] as String?)?.trim().isNotEmpty == true
        ? row['adresse_livraison'] as String
        : ((row['adresse_arrivee'] as String?)?.trim().isNotEmpty == true
              ? row['adresse_arrivee'] as String
              : 'Arrivée non renseignée');

    final statutBrut = row['statut']?.toString() ?? '';
    final String statutNormalise =
        (statutBrut == 'termine' || statutBrut == 'livre')
        ? 'termine'
        : 'annule';

    final rawDate = row['date_livraison'] ?? row['created_at'];
    DateTime? dt;
    try {
      if (rawDate != null) dt = DateTime.parse(rawDate.toString()).toLocal();
    } catch (_) {
      dt = null;
    }

    final num? montantNum = row['montant'] is num
        ? row['montant'] as num
        : num.tryParse(row['montant']?.toString() ?? '');
    final num? distanceNum = row['distance_km'] is num
        ? row['distance_km'] as num
        : num.tryParse(row['distance_km']?.toString() ?? '');

    return HistoriqueLivraison(
      id: (row['id'] ?? '').toString(),
      nomClient: nomClient.isEmpty ? 'Client' : nomClient,
      adresseDepart: adresseDepart,
      adresseArrivee: adresseArrivee,
      trajetComplet: '$adresseDepart → $adresseArrivee',
      montant: (montantNum ?? 0).toDouble(),
      distanceKm: (distanceNum ?? 0).toDouble(),
      statut: statutNormalise,
      date: _categoriePeriode(dt),
      heure: dt != null
          ? '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}'
          : '--:--',
      // La durée réelle du trajet n'est pas stockée en base pour le
      // moment — affichée à '—' plutôt qu'une valeur inventée.
      duree: '—',
    );
  }

  /// Classe une date réelle dans une des catégories utilisées par le
  /// filtre de l'écran ('Aujourd'hui', 'Hier', 'Cette semaine', 'Ce mois').
  static String _categoriePeriode(DateTime? dt) {
    if (dt == null) return 'Ce mois';
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final thatDay = DateTime(dt.year, dt.month, dt.day);
    final diff = today.difference(thatDay).inDays;

    if (diff == 0) return 'Aujourd\'hui';
    if (diff == 1) return 'Hier';
    if (diff <= 7) return 'Cette semaine';
    return 'Ce mois';
  }
}

class HistoriqueLivraisonScreen extends StatefulWidget {
  const HistoriqueLivraisonScreen({super.key});

  @override
  State<HistoriqueLivraisonScreen> createState() =>
      _HistoriqueLivraisonScreenState();
}

class _HistoriqueLivraisonScreenState extends State<HistoriqueLivraisonScreen> {
  String _filtrePeriode = 'Tout';

  // ── Données réelles chargées depuis Supabase ──
  // Remplace la liste factice codée en dur précédemment ici.
  List<HistoriqueLivraison> _historique = [];
  bool _isLoading = true;
  String? _errorMessage;
  List<HistoriqueLivraison> _historique = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchHistorique();
  }

  Future<void> _fetchHistorique() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final rows = await SupabaseService.fetchHistoriqueComplet();
      if (!mounted) return;
      setState(() {
        _historique = rows
            .map((row) => HistoriqueLivraison.fromSupabase(row))
            .toList();
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    try {
      final data = await SupabaseService.fetchHistoriqueLivreur();
      final List<HistoriqueLivraison> loaded = data.map((json) {
        final acheteur = json['acheteur'] ?? {};
        final nomClient = '${acheteur['first_name'] ?? ''} ${acheteur['last_name'] ?? ''}'.trim();
        final addrDepart = json['adresse_depart'] ?? 'Inconnu';
        final addrArrivee = json['adresse_arrivee'] ?? 'Inconnu';
        final createdAt = DateTime.tryParse(json['created_at'] ?? '') ?? DateTime.now();

        return HistoriqueLivraison(
          id: (json['id'] ?? '').toString().length >= 6 ? (json['id'] ?? '').toString().substring(0, 6).toUpperCase() : 'LIV',
          nomClient: nomClient.isEmpty ? 'Client inconnu' : nomClient,
          adresseDepart: addrDepart,
          adresseArrivee: addrArrivee,
          trajetComplet: '$addrDepart → $addrArrivee',
          montant: (json['frais_livraison'] as num?)?.toDouble() ?? (json['montant'] as num?)?.toDouble() ?? 0.0,
          distanceKm: (json['distance_km'] as num?)?.toDouble() ?? 0.0,
          statut: json['statut'] ?? 'inconnu',
          date: DateFormat('dd/MM/yyyy').format(createdAt),
          heure: DateFormat('HH:mm').format(createdAt),
          duree: '—',
        );
      }).toList();

      if (mounted) {
        setState(() {
          _historique = loaded;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: $e')),
        );
      }
    }
  }

  List<HistoriqueLivraison> get _livraisonsFiltrees {
    if (_filtrePeriode == 'Tout') return _historique;
    return _historique.where((l) => l.date == _filtrePeriode).toList();
  }

  double get _totalGains => _livraisonsFiltrees
      .where((l) => l.statut == 'termine' || l.statut == 'livre')
      .fold(0.0, (sum, l) => sum + l.montant);

  double get _totalKm => _livraisonsFiltrees
      .where((l) => l.statut == 'termine' || l.statut == 'livre')
      .fold(0.0, (sum, l) => sum + l.distanceKm);

  int get _totalTerminees =>
      _livraisonsFiltrees.where((l) => l.statut == 'termine' || l.statut == 'livre').length;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2979FF),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Historique',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 17,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _fetchHistorique,
      ),
      body: Column(
        children: [
          // ── Résumé en haut ──
          _buildResume(),

          // ── Filtre période ──
          _buildFiltrePeriode(),

          // ── Liste ──
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _livraisonsFiltrees.isEmpty
                    ? _buildEmpty()
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _livraisonsFiltrees.length,
                        itemBuilder: (context, index) {
                          return _buildCarteHistorique(_livraisonsFiltrees[index]);
                        },
                      ),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
          ? _buildErreur()
          : Column(
              children: [
                // ── Résumé en haut ──
                _buildResume(),

                // ── Filtre période ──
                _buildFiltrePeriode(),

                // ── Liste ──
                Expanded(
                  child: _livraisonsFiltrees.isEmpty
                      ? _buildEmpty()
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _livraisonsFiltrees.length,
                          itemBuilder: (context, index) {
                            return _buildCarteHistorique(
                              _livraisonsFiltrees[index],
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }

  Widget _buildErreur() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline_rounded, size: 48, color: Colors.red),
            const SizedBox(height: 12),
            const Text(
              'Impossible de charger l\'historique',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
            const SizedBox(height: 8),
            Text(
              _errorMessage!,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _fetchHistorique,
              child: const Text('Réessayer'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResume() {
    return Container(
      color: const Color(0xFF2979FF),
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Row(
        children: [
          _buildStatResume(
            '$_totalTerminees',
            'Terminées',
            Icons.check_circle_outline,
          ),
          _buildStatResume(
            '${_totalKm.toStringAsFixed(1)} km',
            'Distance',
            Icons.route,
          ),
          _buildStatResume(
            '${_totalGains.toInt()} F',
            'Gains',
            Icons.account_balance_wallet_outlined,
          ),
        ],
      ),
    );
  }

  Widget _buildStatResume(String value, String label, IconData icon) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.15),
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

  Widget _buildFiltrePeriode() {
    final periodes = [
      'Tout',
      'Aujourd\'hui',
      'Hier',
      'Cette semaine',
      'Ce mois',
    ];
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: periodes
              .map(
                (p) => GestureDetector(
                  onTap: () => setState(() => _filtrePeriode = p),
                  child: Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: _filtrePeriode == p
                          ? const Color(0xFF2979FF)
                          : const Color(0xFFF0F0F0),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      p,
                      style: TextStyle(
                        color: _filtrePeriode == p ? Colors.white : Colors.grey,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              )
              .toList(),
        ),
      ),
    );
  }

  Widget _buildCarteHistorique(HistoriqueLivraison livraison) {
    final bool estTerminee = livraison.statut == 'termine' || livraison.statut == 'livre';
    final Color couleurStatut = estTerminee
        ? const Color(0xFF43A047)
        : Colors.red;
    final String labelStatut = estTerminee ? '✅ Terminé' : '❌ Annulé';

    bool _afficherTrajet = false;

    return StatefulBuilder(
      builder: (context, setLocalState) {
        return Container(
          margin: const EdgeInsets.only(bottom: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            children: [
              // En-tête
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: couleurStatut.withValues(alpha: 0.07),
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
                    const Spacer(),
                    Text(
                      '${livraison.date} • ${livraison.heure}',
                      style: const TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: couleurStatut.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        labelStatut,
                        style: TextStyle(
                          color: couleurStatut,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Corps
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    // Client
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
                        if (estTerminee)
                          Row(
                            children: [
                              const Icon(
                                Icons.access_time,
                                size: 13,
                                color: Colors.grey,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                livraison.duree,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Colors.grey,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // Trajet résumé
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
                              height: 18,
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
                              const SizedBox(height: 6),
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

                    // Trajet complet (expandable)
                    if (_afficherTrajet) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF5F7FA),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Trajet parcouru',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                                color: Color(0xFF2979FF),
                              ),
                            ),
                            const SizedBox(height: 8),
                            ...livraison.trajetComplet
                                .split('→')
                                .asMap()
                                .entries
                                .map((entry) {
                                  final index = entry.key;
                                  final etape = entry.value;
                                  final etapes = livraison.trajetComplet.split(
                                    '→',
                                  );
                                  final isLast = index == etapes.length - 1;
                                  return Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Icon(
                                            isLast
                                                ? Icons.location_on
                                                : Icons.circle,
                                            size: isLast ? 16 : 10,
                                            color: isLast
                                                ? Colors.red
                                                : const Color(0xFF43A047),
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              etape.trim(),
                                              style: const TextStyle(
                                                fontSize: 11,
                                                color: Color(0xFF555555),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      if (!isLast)
                                        const Padding(
                                          padding: EdgeInsets.only(left: 7),
                                          child: Icon(
                                            Icons.arrow_downward,
                                            size: 14,
                                            color: Colors.grey,
                                          ),
                                        ),
                                    ],
                                  );
                                })
                                .toList(),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 12),

                    // Bas : montant + km + bouton trajet
                    Row(
                      children: [
                        // Montant
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${livraison.montant.toInt()} FCFA',
                              style: const TextStyle(
                                color: Color(0xFF2979FF),
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            Text(
                              '${livraison.distanceKm} km',
                              style: const TextStyle(
                                fontSize: 11,
                                color: Colors.grey,
                              ),
                            ),
                          ],
                        ),
                        const Spacer(),
                        // Bouton voir trajet
                        TextButton.icon(
                          onPressed: () => setLocalState(
                            () => _afficherTrajet = !_afficherTrajet,
                          ),
                          icon: Icon(
                            _afficherTrajet
                                ? Icons.keyboard_arrow_up
                                : Icons.keyboard_arrow_down,
                            size: 16,
                            color: const Color(0xFF2979FF),
                          ),
                          label: Text(
                            _afficherTrajet ? 'Masquer trajet' : 'Voir trajet',
                            style: const TextStyle(
                              color: Color(0xFF2979FF),
                              fontSize: 12,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        TextButton.icon(
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => CarteTrajetScreen(
                                trajet: livraison.trajetComplet,
                                nomClient: livraison.nomClient,
                              ),
                            ),
                          ),
                          icon: const Icon(
                            Icons.map,
                            size: 16,
                            color: Color(0xFF43A047),
                          ),
                          label: const Text(
                            'Voir carte',
                            style: TextStyle(
                              color: Color(0xFF43A047),
                              fontSize: 12,
                            ),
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
      },
    );
  }

  Widget _buildEmpty() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.history, size: 60, color: Colors.grey),
          SizedBox(height: 12),
          Text(
            'Aucun historique trouvé',
            style: TextStyle(color: Colors.grey, fontSize: 15),
          ),
        ],
      ),
    );
  }
}
