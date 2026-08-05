import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../services/supabase_service.dart';
import '../../Backend/notification_triggers.dart';

class Livreur {
  final String id;
  final String nom;
  final String biographie;
  final double noteClients;
  final int totalLivraisons;
  final bool disponible;
  final String quartier;
  final LatLng position;

  Livreur({
    required this.id,
    required this.nom,
    required this.biographie,
    required this.noteClients,
    required this.totalLivraisons,
    required this.disponible,
    required this.quartier,
    required this.position,
  });
}

final List<Livreur> _mockLivreurs = [
  Livreur(
    id: 'L001',
    nom: 'Madi Konaté',
    biographie:
        'Livreur expérimenté avec 2 ans d\'expérience à Ouagadougou. Rapide et fiable.',
    noteClients: 4.8,
    totalLivraisons: 47,
    disponible: true,
    quartier: 'Secteur 15 - SIAO',
    position: const LatLng(12.3681, -1.5275), // Centre approximatif
  ),
  Livreur(
    id: 'L002',
    nom: 'Adama Sawadogo',
    biographie: 'Spécialiste des livraisons urgentes.',
    noteClients: 4.6,
    totalLivraisons: 63,
    disponible: true,
    quartier: 'Patte d\'Oie - Pissy',
    position: const LatLng(12.3750, -1.5300),
  ),
  Livreur(
    id: 'L003',
    nom: 'Fatou Traoré',
    biographie: 'Livreuse sérieuse et ponctuelle.',
    noteClients: 4.9,
    totalLivraisons: 89,
    disponible: false,
    quartier: 'Gounghin - Ouaga 2000',
    position: const LatLng(12.3600, -1.5200),
  ),
  Livreur(
    id: 'L004',
    nom: 'Issouf Compaoré',
    biographie: 'Disponible 7j/7 pour toutes vos livraisons.',
    noteClients: 4.3,
    totalLivraisons: 21,
    disponible: true,
    quartier: 'Zone du Bois - Wemtenga',
    position: const LatLng(12.3700, -1.5150),
  ),
];

class ListeLivreursScreen extends StatefulWidget {
  const ListeLivreursScreen({super.key});

  @override
  State<ListeLivreursScreen> createState() => _ListeLivreursScreenState();
}

class _ListeLivreursScreenState extends State<ListeLivreursScreen> {
  final MapController _mapController = MapController();
  Livreur? _livreurSelectionne;
  final TextEditingController _preoccupationsController =
      TextEditingController();
  final TextEditingController _rechercheController = TextEditingController();

  String _recherche = '';
  List<Livreur> _livreurs = [];
  bool _isSearchExpanded = false;

  @override
  void initState() {
    super.initState();
    _livreurs = [];
    _chargerLivreursReal();
  }

  @override
  void dispose() {
    _rechercheController.dispose();
    _preoccupationsController.dispose();
    super.dispose();
  }

  Future<void> _chargerLivreursReal() async {
    try {
      final list = await SupabaseService.fetchLivreurs();
      final List<Livreur> loaded = [];
      if (list.isNotEmpty) {
        for (int i = 0; i < list.length; i++) {
          final profile = list[i];
          final profileId = profile['id'] as String? ?? 'L_real_$i';
          final first = profile['first_name'] as String? ?? '';
          final last = profile['last_name'] as String? ?? '';
          final fullName = '$first $last'.trim();
          final nom = fullName.isNotEmpty ? fullName : 'Livreur ${i + 1}';

          final biographie =
              profile['profession'] as String? ??
              'Livreur professionnel GoDeliver.';
          final disponible = profile['is_active'] as bool? ?? true;
          final quartier = profile['city'] as String? ?? 'Ouagadougou';

          final latOffset = ((i + 1) * 0.007) * (i % 2 == 0 ? 1 : -1);
          final lngOffset = ((i + 1) * 0.009) * (i % 2 == 0 ? -1 : 1);
          final position = LatLng(12.3681 + latOffset, -1.5275 + lngOffset);

          loaded.add(
            Livreur(
              id: profileId,
              nom: nom,
              biographie: biographie,
              noteClients: 4.5 + (i % 5) * 0.1,
              totalLivraisons: 10 + i * 5,
              disponible: disponible,
              quartier: quartier,
              position: position,
            ),
          );
        }
      }
      if (mounted) {
        setState(() {
          _livreurs = loaded;
        });
      }
    } catch (e) {
      print('Erreur chargement livreurs reels: $e');
    }
  }

  List<Livreur> get _livreursFiltres {
    if (_recherche.trim().isEmpty) return _livreurs;
    final r = _recherche.toLowerCase();
    return _livreurs
        .where(
          (l) =>
              l.nom.toLowerCase().contains(r) ||
              l.quartier.toLowerCase().contains(r),
        )
        .toList();
  }

  void _selectionnerLivreur(Livreur livreur) {
    setState(() {
      _livreurSelectionne = livreur;
    });
    _mapController.move(livreur.position, 14.5);
    _afficherBottomSheetLivreur(livreur);
  }

  void _afficherBottomSheetLivreur(Livreur livreur) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _buildBottomSheetContent(livreur),
    ).whenComplete(() {
      setState(() {
        _livreurSelectionne = null;
      });
      _preoccupationsController.clear();
    });
  }

  Widget _buildBottomSheetContent(Livreur livreur) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFF2979FF).withValues(alpha: 0.1),
                  ),
                  child: const Icon(
                    Icons.motorcycle,
                    color: Color(0xFF2979FF),
                    size: 30,
                  ),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        livreur.nom,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          const Icon(Icons.star, color: Colors.amber, size: 16),
                          const SizedBox(width: 4),
                          Text(
                            '${livreur.noteClients} (${livreur.totalLivraisons} courses)',
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          Icon(
                            Icons.location_on,
                            color: Colors.grey.shade500,
                            size: 14,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            livreur.quartier,
                            style: TextStyle(
                              color: Colors.grey.shade600,
                              fontSize: 13,
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: livreur.disponible
                                  ? Colors.green.shade50
                                  : Colors.red.shade50,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              livreur.disponible ? 'Disponible' : 'Occupé',
                              style: TextStyle(
                                color: livreur.disponible
                                    ? Colors.green
                                    : Colors.red,
                                fontSize: 12,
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
            const SizedBox(height: 15),
            Text(
              livreur.biographie,
              style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
            ),
            const SizedBox(height: 20),
            if (livreur.disponible) ...[
              const Text(
                'Vos préoccupations / instructions :',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _preoccupationsController,
                maxLines: 3,
                decoration: InputDecoration(
                  hintText:
                      'Ex: Je suis au portail rouge, veuillez m\'appeler à votre arrivée...',
                  hintStyle: TextStyle(
                    color: Colors.grey.shade400,
                    fontSize: 13,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFF2979FF)),
                  ),
                  filled: true,
                  fillColor: Colors.grey.shade50,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2979FF),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () {
                    Navigator.pop(context); // close bottom sheet
                    _confirmerLivraison(livreur);
                  },
                  child: const Text(
                    'Confirmer le livreur',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ] else ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'Ce livreur est actuellement occupé et ne peut pas prendre votre course.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.red),
                ),
              ),
            ],
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }

  void _confirmerLivraison(Livreur livreur) async {
    // Afficher un état de chargement pour l'envoi
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(color: Color(0xFF2979FF)),
            const SizedBox(height: 16),
            Text(
              'Transmission de la demande à ${livreur.nom}...',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );

    try {
      final result = await SupabaseService.createOrder({
        'livreur_id': livreur.id,
        'livreur_nom': livreur.nom,
        'nature_colis': _preoccupationsController.text.isNotEmpty
            ? _preoccupationsController.text
            : 'Demande de livraison directe',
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
      debugPrint('Erreur création commande dans ListeLivreursScreen: $e');
    }

    if (!mounted) return;
    Navigator.pop(context); // Ferme le dialog d'envoi

    // Afficher que la demande est en attente du livreur
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Demande envoyée ! ⏳',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Color(0xFF2979FF),
          ),
        ),
        content: Text(
          'Votre demande a bien été notifiée à ${livreur.nom}. Vous recevrez une alerte dès qu\'il acceptera la course.',
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2979FF),
            ),
            onPressed: () {
              Navigator.pop(context); // Ferme le dialog
              Navigator.pop(context); // Retour à l'accueil
            },
            child: const Text(
              'Retour à l\'accueil',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.black),
              onPressed: () => Navigator.pop(context),
            ),
          ),
        ),
        title: _isSearchExpanded
            ? Container(
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: TextField(
                  controller: _rechercheController,
                  autofocus: true,
                  onChanged: (val) => setState(() => _recherche = val),
                  style: const TextStyle(color: Colors.black, fontSize: 13),
                  decoration: InputDecoration(
                    hintText: 'Rechercher un quartier, un livreur...',
                    hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 12),
                    prefixIcon: const Icon(Icons.search, color: Colors.grey, size: 16),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                ),
              )
            : Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: const Text(
                  'Livreurs à proximité',
                  style: TextStyle(
                    color: Colors.black,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
        centerTitle: true,
        actions: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: IconButton(
                icon: Icon(
                  _isSearchExpanded ? Icons.close : Icons.search,
                  color: Colors.black,
                  size: 20,
                ),
                onPressed: () {
                  setState(() {
                    if (_isSearchExpanded) {
                      _isSearchExpanded = false;
                      _recherche = '';
                      _rechercheController.clear();
                    } else {
                      _isSearchExpanded = true;
                    }
                  });
                },
              ),
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: const MapOptions(
              initialCenter: LatLng(12.3681, -1.5275), // Ouagadougou
              initialZoom: 13.5,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.godeliver.app',
              ),
              MarkerLayer(
                markers: _livreursFiltres.map((livreur) {
                  final isSelected = _livreurSelectionne?.id == livreur.id;
                  return Marker(
                    point: livreur.position,
                    width: isSelected ? 60 : 40,
                    height: isSelected ? 60 : 40,
                    child: GestureDetector(
                      onTap: () => _selectionnerLivreur(livreur),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.elasticOut,
                        decoration: BoxDecoration(
                          color: livreur.disponible
                              ? const Color(0xFF2979FF)
                              : Colors.grey,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.2),
                              blurRadius: 6,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Icon(
                          Icons.motorcycle,
                          color: Colors.white,
                          size: isSelected ? 30 : 20,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.white,
        child: const Icon(Icons.my_location, color: Colors.black),
        onPressed: () {
          _mapController.move(const LatLng(12.3681, -1.5275), 13.5);
        },
      ),
    );
  }
}
