import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_ringtone_player/flutter_ringtone_player.dart';

class AlertMediaService {
  static Timer? _vibrationTimer;
  static bool _isPlaying = false;

  /// Démarre la sonnerie et la vibration en boucle
  static void startAlert() {
    if (_isPlaying) return;
    _isPlaying = true;

    // 1. Démarrer la sonnerie système (Ringtone par défaut) en boucle
    try {
      FlutterRingtonePlayer().playRingtone(
        looping: true,
        asAlarm: true, // Utilise le canal de l'alarme pour s'assurer que ça sonne même en mode vibreur si nécessaire
        volume: 1.0,
      );
    } catch (e) {
      // Fallback au cas où le plugin rencontre une erreur
      debugPrint("Erreur démarrage sonnerie : $e");
    }

    // 2. Démarrer la vibration périodique (toutes les 500ms)
    // Car HapticFeedback.vibrate() ne vibre qu'une seule fois brièvement
    _vibrationTimer = Timer.periodic(const Duration(milliseconds: 500), (timer) {
      try {
        HapticFeedback.vibrate();
      } catch (e) {
        debugPrint("Erreur vibration : $e");
      }
    });
  }

  /// Arrête la sonnerie et la vibration
  static void stopAlert() {
    if (!_isPlaying) return;
    _isPlaying = false;

    // 1. Arrêter le timer de vibration
    _vibrationTimer?.cancel();
    _vibrationTimer = null;

    // 2. Arrêter la sonnerie
    try {
      FlutterRingtonePlayer().stop();
    } catch (e) {
      debugPrint("Erreur arrêt sonnerie : $e");
    }
  }
}
