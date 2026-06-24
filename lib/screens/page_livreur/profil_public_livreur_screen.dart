import 'package:flutter/material.dart';
import '../chat_screen.dart';

class ProfilPublicLivreurScreen extends StatelessWidget {
  final String nom;
  final String email;
  final String telephone;
  final String biographie;
  final double noteClients;
  final double noteApp;
  final double tauxSatisfaction;
  final int totalLivraisons;
  final double distanceTotale;
  final bool disponible;
  final String zone;

  const ProfilPublicLivreurScreen({
    super.key,
    required this.nom,
    required this.email,
    required this.telephone,
    required this.biographie,
    required this.noteClients,
    required this.noteApp,
    required this.tauxSatisfaction,
    required this.totalLivraisons,
    required this.distanceTotale,
    required this.disponible,
    required this.zone,
  });

  // Données statiques pour le graphique
  final List<Map<String, dynamic>> _donneesLivraisons = const [
    {'label': 'Lun', 'valeur': 8},
    {'label': 'Mar', 'valeur': 12},
    {'label': 'Mer', 'valeur': 6},
    {'label': 'Jeu', 'valeur': 15},
    {'label': 'Ven', 'valeur': 10},
    {'label': 'Sam', 'valeur': 18},
    {'label': 'Dim', 'valeur': 5},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      body: CustomScrollView(
        slivers: [
          // ── AppBar avec couverture ──
          SliverAppBar(
            expandedHeight: 200,
            pinned: true,
            backgroundColor: const Color(0xFF2979FF),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  // Couverture bleue dégradée
                  Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF2979FF), Color(0xFF1565C0)],
                      ),
                    ),
                  ),
                  // Cercles décoratifs
                  Positioned(
                    top: -20,
                    right: -20,
                    child: Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.1),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 20,
                    left: 20,
                    child: Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.08),
                      ),
                    ),
                  ),
                  // Photo de profil centrée
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: Container(
                        width: 90,
                        height: 90,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 3),
                          color: Colors.white.withValues(alpha: 0.2),
                        ),
                        child: const Icon(
                          Icons.person,
                          color: Colors.white,
                          size: 50,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Contenu ──
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const SizedBox(height: 8),

                  // ── Nom + statut ──
                  Text(
                    nom,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1A1A2E),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: disponible
                          ? const Color(0xFF43A047).withValues(alpha: 0.1)
                          : Colors.red.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      disponible
                          ? '🟢 Disponible / Available'
                          : '🔴 Occupé / Busy',
                      style: TextStyle(
                        color: disponible
                            ? const Color(0xFF43A047)
                            : Colors.red,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ── Infos contact ──
                  _buildSection(
                    titre: 'Informations / Information',
                    icon: Icons.info_outline,
                    child: Column(
                      children: [
                        _buildInfoRow(Icons.email_outlined, 'Email', email),
                        const Divider(height: 16),
                        _buildInfoRow(
                          Icons.phone,
                          'Téléphone / Phone',
                          telephone,
                        ),
                        const Divider(height: 16),
                        _buildInfoRow(Icons.location_on_outlined, 'Zone', zone),
                        const Divider(height: 16),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.person_outline,
                              size: 18,
                              color: Color(0xFF555555),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Biographie / Biography',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Colors.grey,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    biographie,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: Color(0xFF1A1A2E),
                                      height: 1.5,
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

                  const SizedBox(height: 14),

                  // ── Notes ──
                  Row(
                    children: [
                      Expanded(
                        child: _buildCarteNote(
                          titre: 'Note clients\nCustomer rating',
                          note: noteClients,
                          couleur: const Color(0xFF2979FF),
                          icon: Icons.star_rounded,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildCarteNote(
                          titre: 'Note application\nApp rating',
                          note: noteApp,
                          couleur: const Color(0xFF7C4DFF),
                          icon: Icons.phone_android,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 14),

                  // ── Satisfaction ──
                  _buildSection(
                    titre: 'Satisfaction clients / Customer satisfaction',
                    icon: Icons.sentiment_satisfied_alt,
                    child: Row(
                      children: [
                        Text(
                          '$tauxSatisfaction%',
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
                                  value: tauxSatisfaction / 100,
                                  backgroundColor: Colors.grey.shade200,
                                  color: const Color(0xFF43A047),
                                  minHeight: 12,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '$totalLivraisons livraisons • $distanceTotale km',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Colors.grey,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 14),

                  // ── Graphique livraisons ──
                  _buildSection(
                    titre: 'Taux de livraisons / Delivery rate',
                    icon: Icons.bar_chart,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Cette semaine / This week',
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          height: 150,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: _donneesLivraisons.map((d) {
                              const int maxVal = 18;
                              final double barMaxHeight = 90;
                              final double hauteur =
                                  (d['valeur'] as int) / maxVal * barMaxHeight;
                              return Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      Text(
                                        '${d['valeur']}',
                                        style: const TextStyle(
                                          fontSize: 10,
                                          color: Color(0xFF2979FF),
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Container(
                                        height: hauteur,
                                        decoration: BoxDecoration(
                                          gradient: const LinearGradient(
                                            begin: Alignment.topCenter,
                                            end: Alignment.bottomCenter,
                                            colors: [
                                              Color(0xFF2979FF),
                                              Color(0xFF90CAF9),
                                            ],
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        d['label'],
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          fontSize: 10,
                                          color: Colors.grey,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // ── Boutons action ──
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ChatScreen(
                                nomInterlocuteur: nom,
                                interlocuteurDisponible: disponible,
                              ),
                            ),
                          ),
                          icon: const Icon(Icons.chat_bubble_outline, size: 18),
                          label: const Text('Chat'),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Color(0xFF2979FF)),
                            foregroundColor: const Color(0xFF2979FF),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: disponible
                              ? () {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('✅ $nom sélectionné !'),
                                      backgroundColor: const Color(0xFF43A047),
                                    ),
                                  );
                                }
                              : null,
                          icon: const Icon(Icons.check, size: 18),
                          label: const Text('Choisir / Select'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF2979FF),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 30),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSection({
    required String titre,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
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
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: const Color(0xFF2979FF), size: 18),
              const SizedBox(width: 8),
              Text(
                titre,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: Color(0xFF1A1A2E),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 18, color: const Color(0xFF555555)),
        const SizedBox(width: 10),
        Text(label, style: const TextStyle(fontSize: 13, color: Colors.grey)),
        const Spacer(),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1A1A2E),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCarteNote({
    required String titre,
    required double note,
    required Color couleur,
    required IconData icon,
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
          Icon(icon, color: couleur, size: 22),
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
            '$note / 5',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: couleur,
            ),
          ),
          const SizedBox(height: 6),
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
        ],
      ),
    );
  }
}
