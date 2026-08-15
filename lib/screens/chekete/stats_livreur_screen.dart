import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../services/godeliver_state.dart';
import '../../services/supabase_service.dart';

class StatsLivreurScreen extends StatefulWidget {
  const StatsLivreurScreen({super.key});

  @override
  State<StatsLivreurScreen> createState() => _StatsLivreurScreenState();
}

class _StatsLivreurScreenState extends State<StatsLivreurScreen> {
  String _periodeLivraison = 'Semaine';
  String _periodeKm = 'Semaine';
  bool _isLoading = true;
  int _totalLivraisons = 0;
  double _totalDistance = 0.0;
  
  // Données dynamiques — initialisées vides, remplies depuis Supabase
  Map<String, List<Map<String, dynamic>>> _donneesLivraisons = {
    'Jour': [], 'Semaine': [], 'Mois': [], 'Année': [],
  };

  Map<String, List<Map<String, dynamic>>> _donneesKm = {
    'Jour': [], 'Semaine': [], 'Mois': [],
  };

  // Satisfaction calculée depuis les livraisons réelles
  double _satisfactionTaux = 0.0;
  int _satisfactionTerminees = 0;
  int _satisfactionTotal = 0;

  @override
  void initState() {
    super.initState();
    goDeliverState.addListener(_onStateChanged);
    _loadStats();
  }

  void _onStateChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    goDeliverState.removeListener(_onStateChanged);
    super.dispose();
  }

  Future<void> _loadStats() async {
    try {
      // Toutes les livraisons du livreur (tous statuts)
      final data = await SupabaseService.fetchHistoriqueLivreur();

      int totalLiv = 0;      // toutes livraisons assignées au livreur
      int terminees = 0;     // statut = termine ou livre
      double totalDist = 0.0;

      // Compteurs par jour de semaine (7 derniers jours)
      final Map<String, int> livSemaine = {'Lun': 0, 'Mar': 0, 'Mer': 0, 'Jeu': 0, 'Ven': 0, 'Sam': 0, 'Dim': 0};
      final Map<String, double> kmSemaine = {'Lun': 0, 'Mar': 0, 'Mer': 0, 'Jeu': 0, 'Ven': 0, 'Sam': 0, 'Dim': 0};

      // Compteurs par semaine du mois en cours
      final Map<String, int> livMois = {'S1': 0, 'S2': 0, 'S3': 0, 'S4': 0};
      final Map<String, double> kmMois = {'S1': 0, 'S2': 0, 'S3': 0, 'S4': 0};

      // Compteurs par heure (aujourd'hui)
      final Map<String, int> livJour = {};
      final Map<String, double> kmJour = {};

      // Compteurs par mois (année en cours)
      final List<String> moisLabels = ['Jan', 'Fév', 'Mar', 'Avr', 'Mai', 'Jun', 'Jul', 'Aoû', 'Sep', 'Oct', 'Nov', 'Déc'];
      final Map<String, int> livAnnee = {for (final m in moisLabels) m: 0};

      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);

      totalLiv = data.length;

      for (var json in data) {
        final statut = json['statut']?.toString() ?? '';
        final dist = (json['distance_km'] as num?)?.toDouble() ?? 0.0;
        final createdAt = DateTime.tryParse(json['created_at'] ?? '') ?? now;

        if (statut == 'termine' || statut == 'livre') {
          terminees++;
          totalDist += dist;
        }

        // Semaine (7 derniers jours)
        if (now.difference(createdAt).inDays <= 7) {
          final dayStr = ['Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam', 'Dim'][createdAt.weekday - 1];
          livSemaine[dayStr] = (livSemaine[dayStr] ?? 0) + 1;
          kmSemaine[dayStr] = (kmSemaine[dayStr] ?? 0.0) + dist;
        }

        // Mois en cours
        if (createdAt.year == now.year && createdAt.month == now.month) {
          final week = ((createdAt.day - 1) ~/ 7).clamp(0, 3);
          final sLabel = 'S${week + 1}';
          livMois[sLabel] = (livMois[sLabel] ?? 0) + 1;
          kmMois[sLabel] = (kmMois[sLabel] ?? 0.0) + dist;
        }

        // Aujourd'hui — regroupé par heure
        if (DateFormat('yyyy-MM-dd').format(createdAt) == DateFormat('yyyy-MM-dd').format(today)) {
          final hLabel = '${createdAt.hour}h';
          livJour[hLabel] = (livJour[hLabel] ?? 0) + 1;
          kmJour[hLabel] = (kmJour[hLabel] ?? 0.0) + dist;
        }

        // Année en cours — par mois
        if (createdAt.year == now.year) {
          final mLabel = moisLabels[createdAt.month - 1];
          livAnnee[mLabel] = (livAnnee[mLabel] ?? 0) + 1;
        }
      }

      // Satisfaction = taux de livraisons terminées / total
      final double taux = totalLiv == 0 ? 0.0 : (terminees / totalLiv * 100);

      if (mounted) {
        setState(() {
          _totalLivraisons = terminees;
          _totalDistance = totalDist;
          _satisfactionTerminees = terminees;
          _satisfactionTotal = totalLiv;
          _satisfactionTaux = double.parse(taux.toStringAsFixed(1));

          _donneesLivraisons['Semaine'] = livSemaine.entries.map((e) => {'label': e.key, 'valeur': e.value}).toList();
          _donneesLivraisons['Mois'] = livMois.entries.map((e) => {'label': e.key, 'valeur': e.value}).toList();
          _donneesLivraisons['Jour'] = livJour.isEmpty ? [{'label': 'Auj', 'valeur': 0}] : livJour.entries.map((e) => {'label': e.key, 'valeur': e.value}).toList();
          _donneesLivraisons['Année'] = livAnnee.entries.map((e) => {'label': e.key, 'valeur': e.value}).toList();

          _donneesKm['Semaine'] = kmSemaine.entries.map((e) => {'label': e.key, 'valeur': e.value.round()}).toList();
          _donneesKm['Mois'] = kmMois.entries.map((e) => {'label': e.key, 'valeur': e.value.round()}).toList();
          _donneesKm['Jour'] = kmJour.isEmpty ? [{'label': 'Auj', 'valeur': 0}] : kmJour.entries.map((e) => {'label': e.key, 'valeur': e.value.round()}).toList();

          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Erreur _loadStats: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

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
          'Statistiques',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 17,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: _isLoading 
            ? const [Center(child: CircularProgressIndicator())]
            : [
            const SizedBox(height: 14),

            // ── Satisfaction clients ──
            _buildCarteSatisfaction(),

            const SizedBox(height: 14),

            // ── Courbe livraisons ──
            _buildCarteGraphique(
              titre: 'Taux de livraisons',
              icon: Icons.delivery_dining,
              periode: _periodeLivraison,
              onPeriodeChange: (p) => setState(() => _periodeLivraison = p),
              donnees: _donneesLivraisons[_periodeLivraison] ?? [],
              couleur: const Color(0xFF2979FF),
              unite: 'liv.',
              periodes: ['Jour', 'Semaine', 'Mois', 'Année'],
            ),

            const SizedBox(height: 14),

            // ── Courbe km ──
            _buildCarteGraphique(
              titre: 'Kilomètres parcourus / Distance',
              icon: Icons.route,
              periode: _periodeKm,
              onPeriodeChange: (p) => setState(() => _periodeKm = p),
              donnees: _donneesKm[_periodeKm] ?? [],
              couleur: const Color(0xFF43A047),
              unite: 'km',
              periodes: ['Jour', 'Semaine', 'Mois'],
            ),

            const SizedBox(height: 14),

            // ── Résumé général ──
            _buildResumeGeneral(),

            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildCarteNote({
    required String titre,
    required double note,
    required double total,
    required Color couleur,
    required IconData icon,
    required String description,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: couleur, size: 24),
          const SizedBox(height: 8),
          Text(
            titre,
            style: const TextStyle(
              fontSize: 11,
              color: Colors.grey,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '$note / $total',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: couleur,
            ),
          ),
          const SizedBox(height: 6),
          // Étoiles
          Row(
            children: List.generate(5, (i) {
              return Icon(
                i < note.floor()
                    ? Icons.star_rounded
                    : (i < note
                          ? Icons.star_half_rounded
                          : Icons.star_outline_rounded),
                color: Colors.amber,
                size: 16,
              );
            }),
          ),
          const SizedBox(height: 4),
          Text(
            description,
            style: const TextStyle(fontSize: 10, color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildCarteSatisfaction() {
    final double taux = _satisfactionTaux;
    final int terminees = _satisfactionTerminees;
    final int total = _satisfactionTotal;

    return Container(
      padding: const EdgeInsets.all(16),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(
                Icons.sentiment_satisfied_alt,
                color: Color(0xFF43A047),
                size: 20,
              ),
              SizedBox(width: 8),
              Text(
                'Satisfaction clients',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: Color(0xFF1A1A2E),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          total == 0
              ? const Text(
                  'Aucune livraison encore effectuée.',
                  style: TextStyle(color: Colors.grey, fontSize: 13),
                )
              : Row(
                  children: [
                    Text(
                      '$taux%',
                      style: const TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF43A047),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: LinearProgressIndicator(
                              value: (taux / 100).clamp(0.0, 1.0),
                              backgroundColor: Colors.grey.shade200,
                              color: const Color(0xFF43A047),
                              minHeight: 12,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '$terminees livraisons terminées / $total total',
                            style: const TextStyle(fontSize: 11, color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
        ],
      ),
    );
  }

  Widget _buildCarteGraphique({
    required String titre,
    required IconData icon,
    required String periode,
    required Function(String) onPeriodeChange,
    required List<Map<String, dynamic>> donnees,
    required Color couleur,
    required String unite,
    required List<String> periodes,
  }) {
    if (donnees.isEmpty) return const SizedBox();
    
    final maxVal = donnees
        .map((d) => d['valeur'] as num)
        .fold<num>(0, (a, b) => a > b ? a : b);
    final total = donnees
        .map((d) => d['valeur'] as num)
        .fold<num>(0, (a, b) => a + b);

    return Container(
      padding: const EdgeInsets.all(16),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Titre + total
          Row(
            children: [
              Icon(icon, color: couleur, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  titre,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: Color(0xFF1A1A2E),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: couleur.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Total: $total $unite',
                  style: TextStyle(
                    color: couleur,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Filtre période
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: periodes
                  .map(
                    (p) => GestureDetector(
                      onTap: () => onPeriodeChange(p),
                      child: Container(
                        margin: const EdgeInsets.only(right: 8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: periode == p
                              ? couleur
                              : const Color(0xFFF0F0F0),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          p,
                          style: TextStyle(
                            color: periode == p ? Colors.white : Colors.grey,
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
          const SizedBox(height: 16),

          // Graphique en barres
          SizedBox(
            height: 150,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: donnees.map((d) {
                final double hauteur = maxVal == 0 ? 0 : ((d['valeur'] as num) / maxVal * 100);
                return Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        '${d['valeur']}',
                        style: TextStyle(
                          fontSize: 9,
                          color: couleur,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Container(
                        height: hauteur,
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [couleur, couleur.withValues(alpha: 0.5)],
                          ),
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        d['label'],
                        style: const TextStyle(fontSize: 9, color: Colors.grey),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResumeGeneral() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2979FF), Color(0xFF1565C0)],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Résumé général',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _buildResumeItem('$_totalLivraisons', 'Livraisons\ntotales'),
              _buildResumeItem('${_totalDistance.toStringAsFixed(1)} km', 'Distance\ntotale'),
              _buildResumeItem('100%', 'Satisfaction\nclient'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildResumeItem(String value, String label) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 10,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }
}
