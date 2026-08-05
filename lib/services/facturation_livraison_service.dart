import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

/// Modèle représentant le détail d'une facturation de livraison.
class FactureLivraison {
  final double distanceKm;
  final int dureeEstimeeMinutes;
  final double tarifBase;
  final double tarifDistance;
  final double supplementType;
  final double totalClient;
  final double gainLivreur;
  final double commissionPlateforme;
  final String typeLivraison;

  const FactureLivraison({
    required this.distanceKm,
    required this.dureeEstimeeMinutes,
    required this.tarifBase,
    required this.tarifDistance,
    required this.supplementType,
    required this.totalClient,
    required this.gainLivreur,
    required this.commissionPlateforme,
    this.typeLivraison = 'standard',
  });

  String get totalClientFormatted => '${totalClient.toStringAsFixed(0)} FCFA';
  String get gainLivreurFormatted => '${gainLivreur.toStringAsFixed(0)} FCFA';
  String get commissionFormatted => '${commissionPlateforme.toStringAsFixed(0)} FCFA';
  String get distanceFormatted => '${distanceKm.toStringAsFixed(2)} km';
}

/// Service de calcul d'itinéraire, de distance et de facturation dynamique de livraison.
class FacturationLivraisonService {
  // Paramètres tarifaires par défaut
  static const double tarifBaseDepart = 500.0; // Prise en charge de base (FCFA)
  static const double prixParKm = 200.0;       // Tarif kilométrique (FCFA/km)
  static const double tarifMinimum = 1000.0;     // Tarif minimal par course (FCFA)
  static const double partLivreurTaux = 0.85;   // 85% pour le livreur

  /// Calcule la distance de Haversine (en km) entre 2 coordonnées GPS avec ajustement routier (x1.25).
  static double calculerDistanceHaversine(LatLng depart, LatLng arrivee) {
    const double r = 6371.0; // Rayon de la Terre en km
    final dLat = _toRadians(arrivee.latitude - depart.latitude);
    final dLon = _toRadians(arrivee.longitude - depart.longitude);

    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_toRadians(depart.latitude)) *
            cos(_toRadians(arrivee.latitude)) *
            sin(dLon / 2) *
            sin(dLon / 2);

    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    final distanceVolOiseau = r * c;

    // Facteur d'ajustement routier (1.25x pour simuler le parcours urbain réel)
    final distanceRoutiere = distanceVolOiseau * 1.25;
    return double.parse(distanceRoutiere.toStringAsFixed(2));
  }

  static double _toRadians(double degree) => degree * pi / 180.0;

  /// Calcule la distance exacte via le serveur d'itinéraire OSRM (avec fallback Haversine en cas d'erreur).
  static Future<double> calculerDistanceOSRM(LatLng depart, LatLng arrivee) async {
    try {
      final url = Uri.parse(
        'https://router.project-osrm.org/route/v1/driving/${depart.longitude},${depart.latitude};${arrivee.longitude},${arrivee.latitude}?overview=false',
      );
      final resp = await http.get(url).timeout(const Duration(seconds: 4));
      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        if (data['routes'] != null && (data['routes'] as List).isNotEmpty) {
          final double distanceMetres = (data['routes'][0]['distance'] as num).toDouble();
          return double.parse((distanceMetres / 1000.0).toStringAsFixed(2));
        }
      }
    } catch (e) {
      debugPrint('OSRM distance calculation error, fallback to Haversine: $e');
    }
    return calculerDistanceHaversine(depart, arrivee);
  }

  /// Algorithme principal de calcul de facturation de livraison.
  static FactureLivraison calculerFacture({
    required double distanceKm,
    String typeLivraison = 'standard',
    double poidsKg = 1.0,
    bool estExpress = false,
    bool estHeurePointe = false,
  }) {
    // 1. Calcul du tarif kilométrique
    final double tarifDistance = distanceKm * prixParKm;

    // 2. Suppléments selon le type de livraison ou le poids
    double supplementType = 0.0;
    final typeLower = typeLivraison.toLowerCase();
    if (typeLower == 'express' || estExpress) {
      supplementType += 500.0;
    } else if (typeLower == 'volumineux') {
      supplementType += 1000.0;
    }

    if (poidsKg > 15) {
      supplementType += 800.0;
    } else if (poidsKg > 5) {
      supplementType += 400.0;
    }

    // 3. Sous-total initial
    double sousTotal = tarifBaseDepart + tarifDistance + supplementType;

    // 4. Majoration heure de pointe ou nuit (+20%)
    if (estHeurePointe) {
      sousTotal *= 1.20;
    }

    // 5. Application du tarif minimum
    double totalClient = max(tarifMinimum, sousTotal);

    // Arrondir le total au multiple de 50 FCFA le plus proche
    totalClient = (totalClient / 50.0).round() * 50.0;

    // 6. Calcul des parts livreur (85%) et plateforme (15%)
    double gainLivreur = (totalClient * partLivreurTaux / 50.0).round() * 50.0;
    double commissionPlateforme = totalClient - gainLivreur;

    // 7. Durée estimée de la course en minutes (approx 3.5 min/km + 10 min de manutention)
    final int dureeMinutes = max(10, (distanceKm * 3.5 + 10).round());

    return FactureLivraison(
      distanceKm: distanceKm,
      dureeEstimeeMinutes: dureeMinutes,
      tarifBase: tarifBaseDepart,
      tarifDistance: tarifDistance,
      supplementType: supplementType,
      totalClient: totalClient,
      gainLivreur: gainLivreur,
      commissionPlateforme: commissionPlateforme,
      typeLivraison: typeLivraison,
    );
  }

  /// Helper tout-en-un calculant à la fois la distance (OSRM/Haversine) et la facturation.
  static Future<FactureLivraison> genererFactureComplete({
    required LatLng depart,
    required LatLng arrivee,
    String typeLivraison = 'standard',
    double poidsKg = 1.0,
  }) async {
    final double distKm = await calculerDistanceOSRM(depart, arrivee);
    return calculerFacture(
      distanceKm: distKm,
      typeLivraison: typeLivraison,
      poidsKg: poidsKg,
    );
  }
}
