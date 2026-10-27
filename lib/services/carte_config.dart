import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

/// Réglages de la carte et de la localisation, réunis ici pour pouvoir
/// changer de fournisseur (Google Maps, Mapbox…) sans toucher aux écrans.
///
/// Aujourd'hui : fond de carte OpenStreetMap (gratuit, mais réservé à un
/// usage modéré). Quand une API sera achetée, il suffira de modifier
/// [urlTuiles] (et éventuellement [attribution]).
class CarteConfig {
  CarteConfig._();

  /// Modèle d'URL des tuiles. Exemples futurs :
  ///  Mapbox : 'https://api.mapbox.com/styles/v1/mapbox/streets-v12/tiles/{z}/{x}/{y}?access_token=CLE'
  static const String urlTuiles = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

  static const String attribution = '© OpenStreetMap';

  /// Identifiant de l'application envoyé au serveur de tuiles.
  static const String userAgent = 'com.example.godeliver_2026';

  /// Centre par défaut : Ouagadougou.
  static const LatLng centreParDefaut = LatLng(12.3714, -1.5197);

  /// Une position de livreur plus ancienne est considérée hors ligne.
  static const Duration fraicheurPosition = Duration(minutes: 2);
}

/// Position de l'utilisateur, avec repli sur le centre par défaut.
class Localisation {
  Localisation._();

  /// Retourne la position actuelle, ou null si refusée / indisponible.
  static Future<LatLng?> positionActuelle() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return null;
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
        return null;
      }
      final p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      ).timeout(const Duration(seconds: 15));
      return LatLng(p.latitude, p.longitude);
    } catch (e) {
      debugPrint('Localisation : $e');
      return null;
    }
  }

  /// Distance en km entre deux points.
  static double distanceKm(LatLng a, LatLng b) =>
      const Distance().as(LengthUnit.Meter, a, b) / 1000;
}
