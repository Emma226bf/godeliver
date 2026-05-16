import 'package:flutter/material.dart';

class StatsLivreurScreen extends StatefulWidget {
  const StatsLivreurScreen({super.key});

  @override
  State<StatsLivreurScreen> createState() => _StatsLivreurScreenState();
}

class _StatsLivreurScreenState extends State<StatsLivreurScreen> {
  String _periodeLivraison = 'Semaine';
  String _periodeKm = 'Semaine';

  // Données statiques livraisons
  final Map<String, List<Map<String, dynamic>>> _donneesLivraisons = {
    'Jour': [
      {'label': '8h', 'valeur': 2},
      {'label': '10h', 'valeur': 5},
      {'label': '12h', 'valeur': 3},
      {'label': '14h', 'valeur': 7},
      {'label': '16h', 'valeur': 4},
      {'label': '18h', 'valeur': 6},
    ],
    'Semaine': [
      {'label': 'Lun', 'valeur': 8},
      {'label': 'Mar', 'valeur': 12},
      {'label': 'Mer', 'valeur': 6},
      {'label': 'Jeu', 'valeur': 15},
      {'label': 'Ven', 'valeur': 10},
      {'label': 'Sam', 'valeur': 18},
      {'label': 'Dim', 'valeur': 5},
    ],
    'Mois': [
      {'label': 'S1', 'valeur': 42},
      {'label': 'S2', 'valeur': 38},
      {'label': 'S3', 'valeur': 55},
      {'label': 'S4', 'valeur': 47},
    ],
    'Année': [
      {'label': 'Jan', 'valeur': 120},
      {'label': 'Fév', 'valeur': 98},
      {'label': 'Mar', 'valeur': 145},
      {'label': 'Avr', 'valeur': 132},
      {'label': 'Mai', 'valeur': 167},
      {'label': 'Jun', 'valeur': 143},
      {'label': 'Jul', 'valeur': 189},
      {'label': 'Aoû', 'valeur': 156},
      {'label': 'Sep', 'valeur': 178},
      {'label': 'Oct', 'valeur': 134},
      {'label': 'Nov', 'valeur': 165},
      {'label': 'Déc', 'valeur': 210},
    ],
  };

  // Données statiques km
  final Map<String, List<Map<String, dynamic>>> _donneesKm = {
    'Jour': [
      {'label': '8h', 'valeur': 5},
      {'label': '10h', 'valeur': 12},
      {'label': '12h', 'valeur': 8},
      {'label': '14h', 'valeur': 15},
      {'label': '16h', 'valeur': 10},
      {'label': '18h', 'valeur': 7},
    ],
    'Semaine': [
      {'label': 'Lun', 'valeur': 25},
      {'label': 'Mar', 'valeur': 40},
      {'label': 'Mer', 'valeur': 18},
      {'label': 'Jeu', 'valeur': 52},
      {'label': 'Ven', 'valeur': 35},
      {'label': 'Sam', 'valeur': 60},
      {'label': 'Dim', 'valeur': 20},
    ],
    'Mois': [
      {'label': 'S1', 'valeur': 180},
      {'label': 'S2', 'valeur': 210},
      {'label': 'S3', 'valeur': 165},
      {'label': 'S4', 'valeur': 230},
    ],
  };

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
          'Statistiques / Statistics',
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
          children: [

            // ── Notes ──
            Row(
              children: [
                Expanded(
                  child: _buildCarteNote(
                    titre: 'Note clients\nCustomer rating',
                    note: 4.8,
                    total: 5,
                    couleur: const Color(0xFF2979FF),
                    icon: Icons.star_rounded,
                    description: '127 avis / reviews',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildCarteNote(
                    titre: 'Note application\nApp rating',
                    note: 4.5,
                    total: 5,
                    couleur: const Color(0xFF7C4DFF),
                    icon: Icons.phone_android,
                    description: 'Basé sur rapidité',
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            // ── Satisfaction clients ──
            _buildCarteSatisfaction(),

            const SizedBox(height: 14),

            // ── Courbe livraisons ──
            _buildCarteGraphique(
              titre: 'Taux de livraisons / Delivery rate',
              icon: Icons.delivery_dining,
              periode: _periodeLivraison,
              onPeriodeChange: (p) =>
                  setState(() => _periodeLivraison = p),
              donnees: _donneesLivraisons[_periodeLivraison]!,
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
              onPeriodeChange: (p) =>
                  setState(() => _periodeKm = p),
              donnees: _donneesKm[_periodeKm]!,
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
            color: Colors.black.withOpacity(0.04),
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
                fontSize: 11, color: Colors.grey, height: 1.4),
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
          Text(description,
              style:
                  const TextStyle(fontSize: 10, color: Colors.grey)),
        ],
      ),
    );
  }

  Widget _buildCarteSatisfaction() {
    const double taux = 92.5;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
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
              Icon(Icons.sentiment_satisfied_alt,
                  color: Color(0xFF43A047), size: 20),
              SizedBox(width: 8),
              Text(
                'Satisfaction clients / Customer satisfaction',
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: Color(0xFF1A1A2E)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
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
                        value: taux / 100,
                        backgroundColor: Colors.grey.shade200,
                        color: const Color(0xFF43A047),
                        minHeight: 12,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text('127 clients satisfaits / 137 total',
                        style:
                            TextStyle(fontSize: 11, color: Colors.grey)),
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
    final maxVal =
        donnees.map((d) => d['valeur'] as int).reduce((a, b) => a > b ? a : b);
    final total =
        donnees.map((d) => d['valeur'] as int).reduce((a, b) => a + b);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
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
                child: Text(titre,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: Color(0xFF1A1A2E))),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: couleur.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Total: $total $unite',
                  style: TextStyle(
                      color: couleur,
                      fontSize: 11,
                      fontWeight: FontWeight.w600),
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
                  .map((p) => GestureDetector(
                        onTap: () => onPeriodeChange(p),
                        child: Container(
                          margin: const EdgeInsets.only(right: 8),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 6),
                          decoration: BoxDecoration(
                            color: periode == p
                                ? couleur
                                : const Color(0xFFF0F0F0),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            p,
                            style: TextStyle(
                              color: periode == p
                                  ? Colors.white
                                  : Colors.grey,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ))
                  .toList(),
            ),
          ),
          const SizedBox(height: 16),

          // Graphique en barres
          SizedBox(
            height: 140,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: donnees.map((d) {
                final hauteur =
                    (d['valeur'] as int) / maxVal * 120;
                return Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        '${d['valeur']}',
                        style: TextStyle(
                            fontSize: 9,
                            color: couleur,
                            fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 2),
                      Container(
                        height: hauteur,
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              couleur,
                              couleur.withOpacity(0.5),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        d['label'],
                        style: const TextStyle(
                            fontSize: 9, color: Colors.grey),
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
            'Résumé général / Overall summary',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _buildResumeItem('47', 'Livraisons\ntotales'),
              _buildResumeItem('320 km', 'Distance\ntotale'),
              _buildResumeItem('92.5%', 'Satisfaction\nclient'),
              _buildResumeItem('4.8⭐', 'Note\nmoyenne'),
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
          Text(value,
              style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16)),
          const SizedBox(height: 4),
          Text(label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: Colors.white70, fontSize: 10, height: 1.3)),
        ],
      ),
    );
  }
}
