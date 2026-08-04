import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../services/supabase_service.dart';
import '../../Backend/notification_triggers.dart';
import 'chat_screen.dart';
import 'profil_public_livreur_screen.dart';

class Livreur {
  final String id;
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
  final double latitude;
  final double longitude;

  Livreur({
    required this.id,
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
    required this.latitude,
    required this.longitude,
  });
}

class ListeLivreursScreen extends StatefulWidget {
  const ListeLivreursScreen({super.key});

  @override
  State<ListeLivreursScreen> createState() => _ListeLivreursScreenState();
}

class _ListeLivreursScreenState extends State<ListeLivreursScreen> {
  String _recherche = '';
  String _quartierSelectionne = 'Tous';
  bool _seulementDisponibles = false;
  final TextEditingController _rechercheController = TextEditingController();
  bool _isMapView = false;

  final List<String> _quartiers = [
    'Tous',
    'Secteur 15 - SIAO',
    'Patte d\'Oie - Pissy',
    'Gounghin - Ouaga 2000',
    'Zone du Bois - Wemtenga',
  ];

  final List<Livreur> _livreurs = [
    Livreur(
      id: 'L001',
      nom: 'Madi Konaté',
      email: 'madi.konate@gmail.com',
      telephone: '+226 70 12 34 56',
      biographie:
          'Livreur expérimenté avec 2 ans d\'expérience à Ouagadougou. Rapide et fiable.',
      noteClients: 4.8,
      noteApp: 4.5,
      tauxSatisfaction: 92.5,
      totalLivraisons: 47,
      distanceTotale: 320,
      disponible: true,
      zone: 'Secteur 15 - SIAO',
      latitude: 12.3385,
      longitude: -1.5032,
    ),
    Livreur(
      id: 'L002',
      nom: 'Adama Sawadogo',
      email: 'adama.saw@gmail.com',
      telephone: '+226 76 98 76 54',
      biographie:
          'Spécialiste des livraisons urgentes. Connaissance parfaite de Ouagadougou.',
      noteClients: 4.6,
      noteApp: 4.7,
      tauxSatisfaction: 88.0,
      totalLivraisons: 63,
      distanceTotale: 510,
      disponible: true,
      zone: 'Patte d\'Oie - Pissy',
      latitude: 12.3361,
      longitude: -1.5178,
    ),
    Livreur(
      id: 'L003',
      nom: 'Fatou Traoré',
      email: 'fatou.traore@gmail.com',
      telephone: '+226 65 43 21 09',
      biographie:
          'Livreuse sérieuse et ponctuelle. Spécialisée dans les colis fragiles.',
      noteClients: 4.9,
      noteApp: 4.8,
      tauxSatisfaction: 95.0,
      totalLivraisons: 89,
      distanceTotale: 720,
      disponible: false,
      zone: 'Gounghin - Ouaga 2000',
      latitude: 12.3654,
      longitude: -1.5543,
    ),
    Livreur(
      id: 'L004',
      nom: 'Issouf Compaoré',
      email: 'issouf.comp@gmail.com',
      telephone: '+226 71 11 22 33',
      biographie:
          'Nouveau livreur motivé. Disponible 7j/7 pour toutes vos livraisons.',
      noteClients: 4.3,
      noteApp: 4.2,
      tauxSatisfaction: 82.0,
      totalLivraisons: 21,
      distanceTotale: 180,
      disponible: true,
      zone: 'Zone du Bois - Wemtenga',
      latitude: 12.3852,
      longitude: -1.4981,
    ),
  ];

  List<Livreur> get _livreursFiltres {
    return _livreurs.where((l) {
      final rechercheLower = _recherche.toLowerCase();
      final matchRecherche =
          l.nom.toLowerCase().contains(rechercheLower) ||
          l.zone.toLowerCase().contains(rechercheLower);
      final matchQuartier =
          _quartierSelectionne == 'Tous' || l.zone == _quartierSelectionne;
      final matchDispo = !_seulementDisponibles || l.disponible;
      return matchRecherche && matchQuartier && matchDispo;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final disponibles = _livreurs.where((l) => l.disponible).length;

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
          'Livreurs disponibles',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
      ),
      body: Column(
        children: [
          // ── Header bleu ──
          Container(
            color: const Color(0xFF2979FF),
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              children: [
                Row(
                  children: [
                    _buildStatHeader(
                      '$disponibles',
                      'Disponibles',
                      Icons.check_circle_outline,
                    ),
                    _buildStatHeader(
                      '${_livreurs.length}',
                      'Total livreurs',
                      Icons.people_outline,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: TextField(
                    controller: _rechercheController,
                    onChanged: (v) => setState(() => _recherche = v),
                    style: const TextStyle(fontSize: 14),
                    decoration: const InputDecoration(
                      hintText: 'Rechercher...',
                      hintStyle: TextStyle(color: Colors.grey),
                      prefixIcon: Icon(Icons.search, color: Colors.grey),
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ── Barre de filtres ──
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.tune, size: 16, color: Color(0xFF2979FF)),
                    const SizedBox(width: 6),
                    const Text(
                      'Filtres',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: Color(0xFF1A1A2E),
                      ),
                    ),
                    const Spacer(),
                    const Text(
                      'Disponibles seulement',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                    const SizedBox(width: 4),
                    Transform.scale(
                      scale: 0.8,
                      child: Switch(
                        value: _seulementDisponibles,
                        onChanged: (v) =>
                            setState(() => _seulementDisponibles = v),
                        activeColor: const Color(0xFF43A047),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 34,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: _quartiers.length,
                    itemBuilder: (context, index) {
                      final q = _quartiers[index];
                      final selected = q == _quartierSelectionne;
                      return GestureDetector(
                        onTap: () => setState(() => _quartierSelectionne = q),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          margin: const EdgeInsets.only(right: 8),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? const Color(0xFF2979FF)
                                : const Color(0xFFF0F4FF),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: selected
                                  ? const Color(0xFF2979FF)
                                  : Colors.transparent,
                            ),
                          ),
                          child: Text(
                            q,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: selected
                                  ? Colors.white
                                  : const Color(0xFF2979FF),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),

          // ── Compteur résultats & Bascule Vue ──
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                Text(
                  '${_livreursFiltres.length} livreur(s) trouvé(s)',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.grey,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const Spacer(),
                Container(
                  height: 32,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () => setState(() => _isMapView = false),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: !_isMapView
                                ? Colors.white
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(8),
                            boxShadow: !_isMapView
                                ? const [
                                    BoxShadow(
                                      color: Colors.black12,
                                      blurRadius: 4,
                                    ),
                                  ]
                                : null,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            'Liste',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: !_isMapView
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              color: !_isMapView
                                  ? const Color(0xFF2979FF)
                                  : Colors.grey.shade700,
                            ),
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: () => setState(() => _isMapView = true),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: _isMapView
                                ? Colors.white
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(8),
                            boxShadow: _isMapView
                                ? const [
                                    BoxShadow(
                                      color: Colors.black12,
                                      blurRadius: 4,
                                    ),
                                  ]
                                : null,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            'Carte',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: _isMapView
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              color: _isMapView
                                  ? const Color(0xFF2979FF)
                                  : Colors.grey.shade700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: _isMapView
                ? _buildMapView()
                : (_livreursFiltres.isEmpty
                      ? _buildEmpty()
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                          itemCount: _livreursFiltres.length,
                          itemBuilder: (context, index) {
                            return _buildCarteLivreur(_livreursFiltres[index]);
                          },
                        )),
          ),
        ],
      ),
    );
  }

  Widget _buildMapView() {
    if (_livreursFiltres.isEmpty) return _buildEmpty();

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      child: FlutterMap(
        options: const MapOptions(
          initialCenter: LatLng(12.355, -1.527), // Centre de Ouagadougou
          initialZoom: 12.0,
        ),
        children: [
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'com.example.godeliver',
          ),
          MarkerLayer(
            markers: _livreursFiltres.map((l) {
              return Marker(
                point: LatLng(l.latitude, l.longitude),
                width: 60,
                height: 60,
                child: GestureDetector(
                  onTap: () => _voirProfil(l),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: l.disponible
                              ? const Color(0xFF43A047)
                              : Colors.red,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                          boxShadow: const [
                            BoxShadow(
                              color: Colors.black26,
                              blurRadius: 4,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.delivery_dining,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildStatHeader(String value, String label, IconData icon) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            Icon(icon, color: Colors.white, size: 18),
            const SizedBox(height: 3),
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
            Text(
              label,
              style: const TextStyle(color: Colors.white70, fontSize: 9),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCarteLivreur(Livreur livreur) {
    return GestureDetector(
      onTap: () => _voirProfil(livreur),
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: livreur.disponible
                    ? const Color(0xFF43A047).withValues(alpha: 0.08)
                    : Colors.red.withValues(alpha: 0.08),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(16),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: livreur.disponible
                          ? const Color(0xFF43A047)
                          : Colors.red,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    livreur.disponible ? 'Disponible' : 'Occupé',
                    style: TextStyle(
                      color: livreur.disponible
                          ? const Color(0xFF43A047)
                          : Colors.red,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    livreur.zone,
                    style: const TextStyle(fontSize: 11, color: Colors.grey),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFF2979FF).withValues(alpha: 0.1),
                          border: Border.all(
                            color: const Color(
                              0xFF2979FF,
                            ).withValues(alpha: 0.3),
                            width: 2,
                          ),
                        ),
                        child: const Icon(
                          Icons.person,
                          color: Color(0xFF2979FF),
                          size: 30,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              livreur.nom,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                                color: Color(0xFF1A1A2E),
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              livreur.email,
                              style: const TextStyle(
                                fontSize: 11,
                                color: Colors.grey,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              livreur.telephone,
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
                  const SizedBox(height: 12),
                  Text(
                    livreur.biographie,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.grey,
                      height: 1.4,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _buildMiniStat('${livreur.noteClients}⭐', 'Note clients'),
                      _buildMiniStat(
                        '${livreur.tauxSatisfaction}%',
                        'Satisfaction',
                      ),
                      _buildMiniStat(
                        '${livreur.totalLivraisons}',
                        'Livraisons',
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _ouvrirChat(livreur),
                          icon: const Icon(Icons.chat_bubble_outline, size: 16),
                          label: const Text(
                            'Discuter',
                            style: TextStyle(fontSize: 12),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: livreur.disponible
                              ? () => _choisirLivreur(livreur)
                              : null,
                          icon: const Icon(Icons.check, size: 16),
                          label: const Text(
                            'Choisir',
                            style: TextStyle(fontSize: 12),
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
      ),
    );
  }

  Widget _buildMiniStat(String value, String label) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 3),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFFF5F7FA),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
                color: Color(0xFF1A1A2E),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(fontSize: 9, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }

  void _voirProfil(Livreur livreur) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ProfilPublicLivreurScreen(
          nom: livreur.nom,
          email: livreur.email,
          telephone: livreur.telephone,
          biographie: livreur.biographie,
          noteClients: livreur.noteClients,
          noteApp: livreur.noteApp,
          tauxSatisfaction: livreur.tauxSatisfaction,
          totalLivraisons: livreur.totalLivraisons,
          distanceTotale: livreur.distanceTotale,
          disponible: livreur.disponible,
          zone: livreur.zone,
        ),
      ),
    );
  }

  void _ouvrirChat(Livreur livreur) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatScreen(
          nomInterlocuteur: livreur.nom,
          interlocuteurDisponible: livreur.disponible,
        ),
      ),
    );
  }

  void _choisirLivreur(Livreur livreur) async {
    try {
      final result = await SupabaseService.createOrder({
        'livreur_id': livreur.id,
        'livreur_nom': livreur.nom,
        'nature_colis': 'Demande de livraison directe',
        'montant': 1500,
        'frais_livraison': 1500,
        'adresse_arrivee': 'Ouagadougou',
        'statut': 'en_attente',
      });

      final orderId = result['id'] as String? ?? '';
      if (orderId.isNotEmpty) {
        await NotificationTriggers.demandeDirecte(
          orderId: orderId,
          livreurId: livreur.id,
          adresse: 'Ouagadougou',
          montant: '1500',
        );
      }
    } catch (e) {
      debugPrint('Erreur choix livreur dans chekete/liste_livreurs_screen: $e');
    }

    if (!mounted) return;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Demande envoyée au livreur ! 🛵',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        content: Text(
          '${livreur.nom} a bien reçu votre demande de livraison.',
          style: const TextStyle(fontSize: 13),
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmpty() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.people_outline, size: 60, color: Colors.grey),
          SizedBox(height: 12),
          Text(
            'Aucun livreur trouvé',
            style: TextStyle(color: Colors.grey, fontSize: 15),
          ),
        ],
      ),
    );
  }
}
