import 'package:flutter/material.dart';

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
}

class HistoriqueLivraisonScreen extends StatefulWidget {
  const HistoriqueLivraisonScreen({super.key});

  @override
  State<HistoriqueLivraisonScreen> createState() =>
      _HistoriqueLivraisonScreenState();
}

class _HistoriqueLivraisonScreenState extends State<HistoriqueLivraisonScreen> {
  String _filtrePeriode = 'Tout';
  String _filtreStatut = 'Tout';

  final List<HistoriqueLivraison> _historique = [
    HistoriqueLivraison(
      id: 'LIV001',
      nomClient: 'Aminata Ouédraogo',
      adresseDepart: 'Secteur 15, Ouagadougou',
      adresseArrivee: 'SIAO, Ouagadougou',
      trajetComplet:
          'Secteur 15 → Rond-point Ouaga 2000 → Boulevard Mouammar Kadhafi → SIAO',
      montant: 2500,
      distanceKm: 8.5,
      statut: 'termine',
      date: 'Aujourd\'hui',
      heure: '10:30',
      duree: '25 min',
    ),
    HistoriqueLivraison(
      id: 'LIV002',
      nomClient: 'Boureima Sawadogo',
      adresseDepart: 'Patte d\'Oie, Ouagadougou',
      adresseArrivee: 'Pissy, Ouagadougou',
      trajetComplet:
          'Patte d\'Oie → Avenue Babangida → Carrefour Pissy → Pissy',
      montant: 3000,
      distanceKm: 12.3,
      statut: 'termine',
      date: 'Aujourd\'hui',
      heure: '09:15',
      duree: '35 min',
    ),
    HistoriqueLivraison(
      id: 'LIV003',
      nomClient: 'Fatimata Kaboré',
      adresseDepart: 'Gounghin, Ouagadougou',
      adresseArrivee: 'Ouaga 2000, Ouagadougou',
      trajetComplet:
          'Gounghin → Avenue de la Nation → Rond-point des Nations Unies → Ouaga 2000',
      montant: 1500,
      distanceKm: 6.8,
      statut: 'annule',
      date: 'Hier',
      heure: '14:00',
      duree: '—',
    ),
    HistoriqueLivraison(
      id: 'LIV004',
      nomClient: 'Issouf Traoré',
      adresseDepart: 'Zone du Bois, Ouagadougou',
      adresseArrivee: 'Wemtenga, Ouagadougou',
      trajetComplet: 'Zone du Bois → Boulevard Charles de Gaulle → Wemtenga',
      montant: 4000,
      distanceKm: 15.2,
      statut: 'termine',
      date: 'Hier',
      heure: '14:30',
      duree: '42 min',
    ),
    HistoriqueLivraison(
      id: 'LIV005',
      nomClient: 'Mariam Compaoré',
      adresseDepart: 'Dassasgho, Ouagadougou',
      adresseArrivee: 'Tampouy, Ouagadougou',
      trajetComplet: 'Dassasgho → Avenue Kwame Nkrumah → Tampouy',
      montant: 2000,
      distanceKm: 9.7,
      statut: 'termine',
      date: 'Cette semaine',
      heure: '16:45',
      duree: '30 min',
    ),
    HistoriqueLivraison(
      id: 'LIV006',
      nomClient: 'Salif Ouédraogo',
      adresseDepart: 'Karpala, Ouagadougou',
      adresseArrivee: 'Secteur 30, Ouagadougou',
      trajetComplet: 'Karpala → Route de Fada → Secteur 30',
      montant: 3500,
      distanceKm: 18.4,
      statut: 'termine',
      date: 'Ce mois',
      heure: '08:00',
      duree: '50 min',
    ),
  ];

  List<HistoriqueLivraison> get _livraisonsFiltrees {
    List<HistoriqueLivraison> result = _historique;
    if (_filtrePeriode != 'Tout') {
      result = result.where((l) => l.date == _filtrePeriode).toList();
    }
    if (_filtreStatut == 'Terminé') {
      result = result.where((l) => l.statut == 'termine').toList();
    } else if (_filtreStatut == 'Annulé') {
      result = result.where((l) => l.statut == 'annule').toList();
    }
    return result;
  }

  double get _totalGains => _livraisonsFiltrees
      .where((l) => l.statut == 'termine')
      .fold(0.0, (sum, l) => sum + l.montant);

  double get _totalKm => _livraisonsFiltrees
      .where((l) => l.statut == 'termine')
      .fold(0.0, (sum, l) => sum + l.distanceKm);

  int get _totalTerminees =>
      _livraisonsFiltrees.where((l) => l.statut == 'termine').length;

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
      ),
      body: Column(
        children: [
          // ── Résumé en haut ──
          _buildResume(),

          // ── Filtre période ──
          _buildFiltrePeriode(),

          _buildFiltreStatut(),
          // ── Liste ──
          Expanded(
            child: _livraisonsFiltrees.isEmpty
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
    );
  }

  Widget _buildResume() {
    return Container(
      color: const Color(0xFF2979FF),
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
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
        margin: const EdgeInsets.symmetric(horizontal: 5),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Icon(icon, color: Colors.white, size: 22),
            const SizedBox(height: 6),
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(color: Colors.white70, fontSize: 11),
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

  Widget _buildFiltreStatut() {
    final statuts = ['Tout', 'Terminé', 'Annulé'];
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: statuts
              .map(
                (s) => GestureDetector(
                  onTap: () => setState(() => _filtreStatut = s),
                  child: Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: _filtreStatut == s
                          ? const Color(0xFF2979FF)
                          : const Color(0xFFF0F0F0),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      s,
                      style: TextStyle(
                        color: _filtreStatut == s ? Colors.white : Colors.grey,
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
    final bool estTerminee = livraison.statut == 'termine';
    final Color couleurStatut = estTerminee
        ? const Color(0xFF43A047)
        : Colors.red;
    final String labelStatut = estTerminee ? 'Terminé' : 'Annulé';

    bool _afficherTrajet = false;

    return StatefulBuilder(
      builder: (context, setLocalState) {
        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 10,
                offset: const Offset(0, 4),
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
                  color: couleurStatut.withValues(alpha: 0.08),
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
                        fontSize: 14,
                        color: Color(0xFF1A1A2E),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${livraison.date} • ${livraison.heure}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.grey,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: couleurStatut.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            estTerminee ? Icons.check_circle : Icons.cancel,
                            size: 12,
                            color: couleurStatut,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            labelStatut,
                            style: TextStyle(
                              color: couleurStatut,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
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
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: const Color(
                              0xFF2979FF,
                            ).withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.person,
                            size: 16,
                            color: Color(0xFF2979FF),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          livraison.nomClient,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: Color(0xFF1A1A2E),
                          ),
                        ),
                        const Spacer(),
                        if (estTerminee)
                          Row(
                            children: [
                              const Icon(
                                Icons.access_time_filled,
                                size: 14,
                                color: Colors.grey,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                livraison.duree,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.grey,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Trajet résumé
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Column(
                          children: [
                            const SizedBox(height: 2),
                            const Icon(
                              Icons.trip_origin,
                              size: 14,
                              color: Color(0xFF43A047),
                            ),
                            Container(
                              width: 2,
                              height: 24,
                              color: Colors.grey.shade300,
                            ),
                            const Icon(
                              Icons.location_on,
                              size: 14,
                              color: Color(0xFFE53935),
                            ),
                          ],
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                livraison.adresseDepart,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Colors.grey,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                livraison.adresseArrivee,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Color(0xFF1A1A2E),
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    // Trajet complet (expandable)
                    if (_afficherTrajet) ...[
                      const SizedBox(height: 16),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8F9FE),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: livraison.trajetComplet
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
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Icon(
                                        isLast
                                            ? Icons.location_on
                                            : Icons.adjust,
                                        size: 14,
                                        color: isLast
                                            ? Colors.red
                                            : const Color(0xFF2979FF),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          etape.trim(),
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: isLast
                                                ? const Color(0xFF1A1A2E)
                                                : Colors.grey.shade700,
                                            fontWeight: isLast
                                                ? FontWeight.bold
                                                : FontWeight.normal,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              })
                              .toList(),
                        ),
                      ),
                    ],

                    const SizedBox(height: 16),
                    const Divider(height: 1, color: Color(0xFFF0F0F0)),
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
                                fontWeight: FontWeight.w900,
                                fontSize: 18,
                              ),
                            ),
                            Text(
                              '${livraison.distanceKm} km parcourus',
                              style: const TextStyle(
                                fontSize: 11,
                                color: Colors.grey,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                        const Spacer(),
                        // Boutons
                        TextButton(
                          onPressed: () => setLocalState(
                            () => _afficherTrajet = !_afficherTrajet,
                          ),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: Text(
                            _afficherTrajet ? 'Masquer' : 'Détails',
                            style: const TextStyle(
                              color: Colors.grey,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        TextButton.icon(
                          onPressed:
                              () {}, // Temporaire, le Navigator posait problème s'il n'est pas importé
                          style: TextButton.styleFrom(
                            backgroundColor: const Color(
                              0xFF43A047,
                            ).withValues(alpha: 0.1),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          icon: const Icon(
                            Icons.map,
                            size: 16,
                            color: Color(0xFF43A047),
                          ),
                          label: const Text(
                            'Carte',
                            style: TextStyle(
                              color: Color(0xFF43A047),
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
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
