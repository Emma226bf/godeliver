import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_ringtone_player/flutter_ringtone_player.dart';
import 'package:audioplayers/audioplayers.dart';

class AlertMediaService {
  static Timer? _vibrationTimer;
  static bool _isPlaying = false;
  static final AudioPlayer _webAudioPlayer = AudioPlayer();

  /// Démarre la sonnerie et la vibration en boucle
  static void startAlert() async {
    if (_isPlaying) return;
    _isPlaying = true;

    // 1. Démarrer la sonnerie selon la plateforme
    if (kIsWeb) {
      try {
        await _webAudioPlayer.setVolume(1.0); // Volume maximum forcé
        _webAudioPlayer.setReleaseMode(ReleaseMode.loop);
        // Son d'alarme mécanique classique et très fort de Google
        await _webAudioPlayer.play(UrlSource('https://actions.google.com/sounds/v1/alarms/mechanical_clock_ring.ogg'));
      } catch (e) {
        debugPrint("Erreur démarrage sonnerie Web : $e");
      }
    } else {
      try {
        FlutterRingtonePlayer().playAlarm(
          looping: true,
          asAlarm: true, // Utilise le canal Alarme (très fort, contourne souvent le mode silencieux)
          volume: 1.0, // Volume maximum
        );
      } catch (e) {
        // Fallback au cas où le plugin rencontre une erreur
        debugPrint("Erreur démarrage sonnerie mobile : $e");
      }
    }

    // 2. Démarrer la vibration périodique (toutes les 400ms pour plus d'urgence)
    // Car HapticFeedback.vibrate() ne vibre qu'une seule fois brièvement
    _vibrationTimer = Timer.periodic(const Duration(milliseconds: 400), (timer) {
      try {
        HapticFeedback.vibrate();
      } catch (e) {
        debugPrint("Erreur vibration : $e");
      }
    });
  }

  /// Arrête la sonnerie et la vibration
  static void stopAlert() async {
    if (!_isPlaying) return;
    _isPlaying = false;

    // 1. Arrêter le timer de vibration
    _vibrationTimer?.cancel();
    _vibrationTimer = null;

    // 2. Arrêter la sonnerie
    if (kIsWeb) {
      try {
        await _webAudioPlayer.stop();
      } catch (e) {
        debugPrint("Erreur arrêt sonnerie Web : $e");
      }
    } else {
      try {
        FlutterRingtonePlayer().stop();
      } catch (e) {
        debugPrint("Erreur arrêt sonnerie mobile : $e");
      }
    }
  }
}
