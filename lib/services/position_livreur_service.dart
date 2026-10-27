import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import 'supabase_service.dart';

/// Partage la position GPS du livreur EN LIGNE avec les clients
/// (table `positions_livreurs`, lue en temps réel par la carte « Livreurs »).
///
///  • En ligne  → position envoyée dès qu'il bouge (≈ 30 m), au plus toutes
///    les 10 s, et au moins toutes les 30 s s'il reste sur place.
///  • Hors ligne / déconnexion → il disparaît de la carte des clients.
///
/// Utilisation : `PositionLivreurService.instance.synchroniser(estEnLigne)`.
class PositionLivreurService {
  PositionLivreurService._();
  static final PositionLivreurService instance = PositionLivreurService._();

  static const _table = 'positions_livreurs';
  static const _intervalleMin = Duration(seconds: 10);
  static const _battementCoeur = Duration(seconds: 30);
  static const _distanceMinM = 30;

  StreamSubscription<Position>? _flux;
  Timer? _battement;
  Position? _derniere;
  DateTime? _dernierEnvoi;
  bool _actif = false;
  bool _envoiEnCours = false;

  /// Message à afficher au livreur (permission refusée, GPS coupé…), sinon null.
  final ValueNotifier<String?> erreur = ValueNotifier<String?>(null);

  /// Vrai pendant que la position est partagée.
  final ValueNotifier<bool> partageActif = ValueNotifier<bool>(false);

  bool get actif => _actif;

  /// Démarre ou arrête le partage selon la disponibilité du livreur.
  Future<void> synchroniser(bool enLigne) => enLigne ? demarrer() : arreter();

  Future<void> demarrer() async {
    if (_actif) return;
    _actif = true;
    erreur.value = null;
    debugPrint('📍 Position livreur : démarrage du partage');

    if (!await _autorisation()) {
      debugPrint('📍 Position livreur : autorisation refusée (${erreur.value})');
      _actif = false;
      partageActif.value = false;
      return;
    }

    try {
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      ).timeout(const Duration(seconds: 20));
      if (!_actif) return;
      debugPrint('📍 Position initiale : ${pos.latitude}, ${pos.longitude}');
      await _envoyer(pos, force: true);
    } catch (e) {
      debugPrint('📍 Position initiale : $e');
      erreur.value = 'Position GPS introuvable sur cet appareil. Activez la localisation '
          '(sur PC : Paramètres Windows → Confidentialité → Localisation).';
    }
    if (!_actif) return;

    _flux = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: _distanceMinM,
      ),
    ).listen(
      (pos) => _envoyer(pos),
      onError: (e) {
        debugPrint('Flux GPS : $e');
        erreur.value = 'Position GPS indisponible. Vérifiez que la localisation est activée.';
      },
    );

    // Livreur immobile : on confirme régulièrement qu'il est toujours là,
    // sinon il disparaîtrait de la carte au bout de 2 minutes.
    _battement = Timer.periodic(_battementCoeur, (_) {
      final p = _derniere;
      if (p != null) _envoyer(p, force: true);
    });
    partageActif.value = true;
  }

  Future<void> arreter() async {
    final etaitActif = _actif;
    _actif = false;
    await _flux?.cancel();
    _flux = null;
    _battement?.cancel();
    _battement = null;
    _derniere = null;
    _dernierEnvoi = null;
    partageActif.value = false;
    if (!etaitActif) return;

    final uid = SupabaseService.client.auth.currentUser?.id;
    if (uid == null) return;
    try {
      // Suppression plutôt que « en_ligne = false » : les clients reçoivent
      // l'événement immédiatement et le livreur disparaît de leur carte.
      await SupabaseService.client
          .from(_table)
          .delete()
          .eq('livreur_id', uid)
          .timeout(const Duration(seconds: 8));
    } catch (e) {
      debugPrint('Passage hors ligne (position) : $e');
    }
  }

  /// À appeler si le livreur est en course / libre (affiché « Occupé »).
  Future<void> definirOccupe(bool occupe) async {
    final uid = SupabaseService.client.auth.currentUser?.id;
    if (uid == null || !_actif) return;
    try {
      await SupabaseService.client.from(_table).update({'occupe': occupe}).eq('livreur_id', uid);
    } catch (e) {
      debugPrint('Statut occupé : $e');
    }
  }

  Future<void> _envoyer(Position pos, {bool force = false}) async {
    _derniere = pos;
    if (!_actif || _envoiEnCours) return;
    final maintenant = DateTime.now();
    if (!force &&
        _dernierEnvoi != null &&
        maintenant.difference(_dernierEnvoi!) < _intervalleMin) {
      return;
    }
    final uid = SupabaseService.client.auth.currentUser?.id;
    if (uid == null) return;

    _envoiEnCours = true;
    try {
      await SupabaseService.client.from(_table).upsert({
        'livreur_id': uid,
        'latitude': pos.latitude,
        'longitude': pos.longitude,
        'precision_m': pos.accuracy,
        'cap': pos.heading,
        'vitesse': pos.speed,
        'en_ligne': true,
      }, onConflict: 'livreur_id').timeout(const Duration(seconds: 10));
      _dernierEnvoi = maintenant;
      if (erreur.value != null) erreur.value = null;
      debugPrint('📍 Position envoyée : ${pos.latitude}, ${pos.longitude}');
    } catch (e) {
      debugPrint('📍 Envoi position : $e');
      final m = e.toString().toLowerCase();
      if (m.contains('row-level security') || m.contains('42501')) {
        erreur.value = 'Votre compte doit être validé par l\'administration '
            'pour apparaître sur la carte des clients.';
      }
    } finally {
      _envoiEnCours = false;
    }
  }

  Future<bool> _autorisation() async {
    try {
      // Délais : sur PC/navigateur, ces appels peuvent rester bloqués
      // indéfiniment si la localisation de l'appareil est coupée.
      if (!await Geolocator.isLocationServiceEnabled().timeout(const Duration(seconds: 10))) {
        erreur.value = 'Activez la localisation (GPS) pour apparaître sur la carte des clients.';
        return false;
      }
      var perm = await Geolocator.checkPermission().timeout(const Duration(seconds: 10));
      debugPrint('📍 Permission position actuelle : $perm');
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission().timeout(const Duration(seconds: 60));
        debugPrint('📍 Permission position après demande : $perm');
      }
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
        erreur.value = 'Autorisez l\'accès à la position pour apparaître sur la carte des clients.';
        return false;
      }
      return true;
    } catch (e) {
      debugPrint('📍 Permission position : $e');
      erreur.value = 'Localisation indisponible : autorisez la position dans le navigateur '
          'et activez la localisation de l\'appareil, puis réactivez « Disponible ».';
      return false;
    }
  }
}