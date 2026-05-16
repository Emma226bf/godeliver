import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

class CarteTrajetScreen extends StatefulWidget {
  final String trajet;
  final String nomClient;

  const CarteTrajetScreen({
    super.key,
    required this.trajet,
    required this.nomClient,
  });

  @override
  State<CarteTrajetScreen> createState() => _CarteTrajetScreenState();
}

class _CarteTrajetScreenState extends State<CarteTrajetScreen> {
  List<LatLng> _routePoints = [];
  List<LatLng> _etapePoints = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _chargerTrajet();
  }

  Future<LatLng?> _geocoder(String lieu) async {
    final query = Uri.encodeComponent('$lieu, Burkina Faso');
    final url = Uri.parse(
      'https://nominatim.openstreetmap.org/search?q=$query&format=json&limit=1',
    );
    final resp = await http.get(url, headers: {'User-Agent': 'GoDeliver/1.0'});
    if (resp.statusCode == 200) {
      final data = jsonDecode(resp.body);
      if (data.isNotEmpty) {
        return LatLng(
          double.parse(data[0]['lat']),
          double.parse(data[0]['lon']),
        );
      }
    }
    return null;
  }

  Future<void> _chargerTrajet() async {
    final etapes = widget.trajet.split('→');
    final List<LatLng> points = [];

    for (final etape in etapes) {
      final coord = await _geocoder(etape.trim());
      if (coord != null) points.add(coord);
    }

    if (points.length >= 2) {
      final coords = points.map((p) => '${p.longitude},${p.latitude}').join(';');
      final osrmUrl = Uri.parse(
        'https://router.project-osrm.org/route/v1/driving/$coords?overview=full&geometries=geojson',
      );
      final resp = await http.get(osrmUrl);
      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        final coordinates = data['routes'][0]['geometry']['coordinates'] as List;
        setState(() {
          _routePoints = coordinates
              .map((c) => LatLng(c[1].toDouble(), c[0].toDouble()))
              .toList();
          _etapePoints = points;
          _loading = false;
        });
        return;
      }
    }
    setState(() {
      _etapePoints = points;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final etapes = widget.trajet.split('→');
    final center = _etapePoints.isNotEmpty
        ? _etapePoints[0]
        : const LatLng(12.3714, -1.5197);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF2979FF),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Trajet - ${widget.nomClient}',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 17,
          ),
        ),
      ),
      body: _loading
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: Color(0xFF2979FF)),
                  SizedBox(height: 16),
                  Text('Chargement du trajet...'),
                ],
              ),
            )
          : Column(
              children: [
                Expanded(
                  flex: 2,
                  child: FlutterMap(
                    options: MapOptions(
                      initialCenter: center,
                      initialZoom: 13,
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.example.godeliver',
                      ),
                      if (_routePoints.isNotEmpty)
                        PolylineLayer(
                          polylines: [
                            Polyline(
                              points: _routePoints,
                              strokeWidth: 4,
                              color: const Color(0xFF2979FF),
                            ),
                          ],
                        ),
                      MarkerLayer(
                        markers: _etapePoints.asMap().entries.map((e) {
                          final isLast = e.key == _etapePoints.length - 1;
                          return Marker(
                            point: e.value,
                            width: 30,
                            height: 30,
                            child: Icon(
                              isLast ? Icons.location_on : Icons.circle,
                              color: isLast ? Colors.red : const Color(0xFF43A047),
                              size: isLast ? 30 : 16,
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  flex: 1,
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Étapes du trajet',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: Color(0xFF2979FF),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Expanded(
                          child: ListView.builder(
                            itemCount: etapes.length,
                            itemBuilder: (context, index) {
                              final isLast = index == etapes.length - 1;
                              return Padding(
                                padding: const EdgeInsets.symmetric(vertical: 2),
                                child: Row(
                                  children: [
                                    Icon(
                                      isLast ? Icons.location_on : Icons.circle,
                                      size: isLast ? 16 : 10,
                                      color: isLast ? Colors.red : const Color(0xFF43A047),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(etapes[index].trim(),
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}