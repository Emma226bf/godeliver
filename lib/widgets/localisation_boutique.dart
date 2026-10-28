import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/carte_config.dart';
import '../services/supabase_service.dart';

/// Carte « Localisation » d'une boutique, côté acheteur :
/// mini-carte + adresse réelle (reverse geocoding GPS) + distance + bouton « Y aller ».
///
/// Utilisation : `LocalisationBoutique(boutiqueId: id)`
class LocalisationBoutique extends StatefulWidget {
  final String boutiqueId;
  final String? nomBoutique;
  const LocalisationBoutique({super.key, required this.boutiqueId, this.nomBoutique});

  @override
  State<LocalisationBoutique> createState() => _LocalisationBoutiqueState();
}

class _LocalisationBoutiqueState extends State<LocalisationBoutique> {
  static const _bleu = Color(0xFF2196F3);
  static const _dark = Color(0xFF1A1A2E);
  static const _gris = Color(0xFF6B7280);

  bool _chargement = true;
  LatLng? _position;
  String? _adresse;   // adresse affichée (quartier GPS > adresse BDD > ville)
  String? _nom;
  double? _distanceKm;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  /// Vérifie si une chaîne est une valeur purement numérique
  /// (ex: "15.597" stocké par erreur dans le champ address).
  bool _estNumerique(String s) =>
      double.tryParse(s.trim().replaceAll(',', '.')) != null;

  Future<void> _charger() async {
    try {
      final row = await SupabaseService.client
          .from('shops')
          .select('name, address, city, latitude, longitude')
          .eq('id', widget.boutiqueId)
          .maybeSingle();
      if (!mounted) return;

      final lat = (row?['latitude'] as num?)?.toDouble();
      final lng = (row?['longitude'] as num?)?.toDouble();
      final rawAddress = row?['address']?.toString().trim() ?? '';
      final rawCity    = row?['city']?.toString().trim() ?? '';

      // Construction adresse initiale (filtre les valeurs numériques)
      final parts = [
        if (rawAddress.isNotEmpty && !_estNumerique(rawAddress)) rawAddress,
        if (rawCity.isNotEmpty) rawCity,
      ];
      final adresseInitiale = parts.isNotEmpty ? parts.join(', ') : null;

      setState(() {
        _position = (lat != null && lng != null) ? LatLng(lat, lng) : null;
        _adresse  = adresseInitiale;
        _nom      = row?['name']?.toString() ?? widget.nomBoutique;
        _chargement = false;
      });

      // ── Reverse geocoding : vrai nom du quartier depuis les coords GPS ──
      if (lat != null && lng != null) {
        try {
          final resp = await http.get(
            Uri.parse(
              'https://nominatim.openstreetmap.org/reverse?format=json'
              '&lat=$lat&lon=$lng&accept-language=fr&zoom=16',
            ),
            headers: {'User-Agent': 'GoDeliver/1.0'},
          );
          if (resp.statusCode == 200 && mounted) {
            final data = json.decode(resp.body);
            final addr = data['address'] as Map<String, dynamic>?;
            // Priorité : suburb > neighbourhood > quarter > village > city_district
            final quartier = addr?['suburb']
                ?? addr?['neighbourhood']
                ?? addr?['quarter']
                ?? addr?['village']
                ?? addr?['city_district']
                ?? addr?['county'];
            final ville = addr?['city'] ?? addr?['town'] ?? addr?['state'] ?? rawCity;
            if (quartier != null && mounted) {
              setState(() {
                _adresse = ville.toString().isNotEmpty
                    ? '$quartier, $ville'
                    : quartier.toString();
              });
            } else if (ville.toString().isNotEmpty && mounted) {
              setState(() => _adresse = ville.toString());
            }
          }
        } catch (_) { /* reverse geocoding non bloquant */ }
      }

      // ── Distance depuis la position actuelle ──
      if (_position != null) {
        final moi = await Localisation.positionActuelle();
        if (moi != null && mounted) {
          setState(() => _distanceKm = Localisation.distanceKm(moi, _position!));
        }
      }
    } catch (e) {
      debugPrint('Localisation boutique : $e');
      if (mounted) setState(() => _chargement = false);
    }
  }

  Future<void> _yAller() async {
    final p = _position;
    if (p == null) return;
    final dest = '${p.latitude},${p.longitude}';
    final uri = Uri.parse('https://www.google.com/maps/dir/?api=1&destination=$dest&travelmode=driving');
    try {
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
    } catch (_) {}
    // Repli : application de cartes par défaut du téléphone
    try {
      if (await launchUrl(Uri.parse('geo:$dest?q=$dest(${Uri.encodeComponent(_nom ?? 'Boutique')})'))) return;
    } catch (_) {}
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Impossible d\'ouvrir une application de cartes.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_chargement) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))),
      );
    }
    final p = _position;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (p != null)
          SizedBox(
            height: 160,
            child: GestureDetector(
              onTap: _yAller,
              child: AbsorbPointer(
                // Mini-carte figée : un appui ouvre l'itinéraire
                child: FlutterMap(
                  options: MapOptions(
                    initialCenter: p,
                    initialZoom: 16,
                    interactionOptions: const InteractionOptions(flags: InteractiveFlag.none),
                  ),
                  children: [
                    TileLayer(urlTemplate: CarteConfig.urlTuiles, userAgentPackageName: CarteConfig.userAgent),
                    MarkerLayer(markers: [
                      Marker(
                        point: p,
                        width: 44,
                        height: 44,
                        alignment: Alignment.topCenter,
                        child: const Icon(Icons.location_on_rounded, color: Color(0xFFEF4444), size: 44),
                      ),
                    ]),
                  ],
                ),
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            const Icon(Icons.storefront_rounded, color: _bleu),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(_adresse ?? 'Adresse non renseignée',
                    style: const TextStyle(fontWeight: FontWeight.w600, color: _dark, fontSize: 13)),
                const SizedBox(height: 2),
                Text(
                  p == null
                      ? 'Cette boutique n\'a pas encore indiqué sa position sur la carte.'
                      : _distanceKm != null
                          ? 'À ${_distanceKm!.toStringAsFixed(1)} km de vous'
                          : 'Touchez « Y aller » pour l\'itinéraire',
                  style: const TextStyle(fontSize: 11.5, color: _gris),
                ),
              ]),
            ),
            if (p != null) ...[
              const SizedBox(width: 8),
              ElevatedButton.icon(
                onPressed: _yAller,
                icon: const Icon(Icons.directions_rounded, color: Colors.white, size: 18),
                label: const Text('Y aller', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _bleu,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  elevation: 0,
                ),
              ),
            ],
          ]),
        ),
      ]),
    );
  }
}
