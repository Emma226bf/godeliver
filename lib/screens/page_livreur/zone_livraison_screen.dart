import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../services/supabase_service.dart';

class ZoneLivraisonScreen extends StatefulWidget {
  const ZoneLivraisonScreen({super.key});

  @override
  State<ZoneLivraisonScreen> createState() => _ZoneLivraisonScreenState();
}

class _ZoneLivraisonScreenState extends State<ZoneLivraisonScreen> {
  final MapController _mapController = MapController();
  int _quartierSelectionne = 0;

  final List<Map<String, dynamic>> _quartiers = [
    {'nom': 'Ouaga 2000', 'point': const LatLng(12.3950, -1.5185)},
    {'nom': 'Koulouba', 'point': const LatLng(12.3605, -1.5242)},
    {'nom': 'Dassasgho', 'point': const LatLng(12.3635, -1.5320)},
    {'nom': 'Pissy', 'point': const LatLng(12.3757, -1.5364)},
    {'nom': 'Yaambele', 'point': const LatLng(12.3756, -1.5092)},
    {'nom': 'Baskuy', 'point': const LatLng(12.3638, -1.5328)},
    {'nom': 'Zogona', 'point': const LatLng(12.4072, -1.5409)},
    {'nom': 'Bissighin', 'point': const LatLng(12.4003, -1.5148)},
    {'nom': 'Karpala', 'point': const LatLng(12.3914, -1.5227)},
    {'nom': 'Gounghin', 'point': const LatLng(12.3457, -1.5307)},
    {'nom': 'Ouidi', 'point': const LatLng(12.3906, -1.5437)},
    {'nom': 'Tampouy', 'point': const LatLng(12.3651, -1.5541)},
    {'nom': 'Nongr-Massom', 'point': const LatLng(12.3860, -1.5366)},
    {'nom': 'Saaba', 'point': const LatLng(12.4271, -1.4656)},
    {'nom': 'Nonsin', 'point': const LatLng(12.4175, -1.5225)},
  ];

  void _allerAuQuartier(int index) {
    setState(() {
      _quartierSelectionne = index;
    });
    _mapController.move(_quartiers[index]['point'] as LatLng, 13.0);
  }

  Future<void> _sauvegarderZone() async {
    final quartier = _quartiers[_quartierSelectionne]['nom'];
    try {
      await SupabaseService.updateProfile({'city': quartier});
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Zone de livraison ($quartier) sauvegardée.'),
            backgroundColor: const Color(0xFF43A047),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final quartierActuel = _quartiers[_quartierSelectionne];

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF2979FF),
        title: const Text('Zone de livraison'),
        actions: [
          TextButton(
            onPressed: _sauvegarderZone,
            child: const Text('Enregistrer', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: const BoxDecoration(
              color: Color(0xFFF5F7FA),
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(24),
                bottomRight: Radius.circular(24),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Quartiers couverts à Ouagadougou',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1A1A2E),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Carte des quartiers actuellement desservis dans la ville.',
                  style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Quartier sélectionné : ${quartierActuel['nom']}',
                        style: const TextStyle(
                          color: Color(0xFF2979FF),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => _allerAuQuartier(_quartierSelectionne),
                      icon: const Icon(
                        Icons.location_searching,
                        color: Color(0xFF2979FF),
                      ),
                      tooltip: 'Recentrer',
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    center: _quartiers[0]['point'] as LatLng,
                    zoom: 12.5,
                    interactiveFlags: InteractiveFlag.all,
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.example.godeliver_2026',
                    ),
                    MarkerLayer(
                      markers: _quartiers.map<Marker>((quartier) {
                        final index = _quartiers.indexOf(quartier);
                        return Marker(
                          point: quartier['point'] as LatLng,
                          width: 50,
                          height: 60,
                          child: Column(
                            children: [
                              Icon(
                                index == _quartierSelectionne
                                    ? Icons.place_rounded
                                    : Icons.location_on_outlined,
                                color: index == _quartierSelectionne
                                    ? const Color(0xFF2979FF)
                                    : const Color(0xFF8B8B8B),
                                size: index == _quartierSelectionne ? 30 : 26,
                              ),
                              const SizedBox(height: 2),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: index == _quartierSelectionne
                                      ? const Color(0xFF2979FF)
                                      : Colors.white,
                                  borderRadius: BorderRadius.circular(8),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: 0.12,
                                      ),
                                      blurRadius: 4,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Text(
                                  quartier['nom'] as String,
                                  style: TextStyle(
                                    color: index == _quartierSelectionne
                                        ? Colors.white
                                        : const Color(0xFF1A1A2E),
                                    fontSize: 10,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            color: const Color(0xFFF5F7FA),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Sélectionnez un quartier',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: Color(0xFF1A1A2E),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 46,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: _quartiers.length,
                    itemBuilder: (context, index) {
                      final quartier = _quartiers[index];
                      final estSelectionne = index == _quartierSelectionne;
                      return Padding(
                        padding: EdgeInsets.only(
                          right: index == _quartiers.length - 1 ? 0 : 8,
                        ),
                        child: GestureDetector(
                          onTap: () => _allerAuQuartier(index),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: estSelectionne
                                  ? const Color(0xFF2979FF)
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: estSelectionne
                                    ? const Color(0xFF2979FF)
                                    : Colors.grey.shade300,
                              ),
                            ),
                            child: Text(
                              quartier['nom'] as String,
                              style: TextStyle(
                                color: estSelectionne
                                    ? Colors.white
                                    : const Color(0xFF1A1A2E),
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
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
        ],
      ),
    );
  }
}
