// File generated manually (without flutterfire CLI) from the Firebase
// Console configuration for the GoDeliver project.
//
// Only the Web platform is configured for now, since that's what's needed
// to run `flutter run -d chrome`. If Android/iOS builds are needed later,
// add their FirebaseOptions blocks here too (get the values from Firebase
// Console > Project settings > General > Your apps > [Android/iOS app] or
// by downloading google-services.json / GoogleService-Info.plist).

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        throw UnsupportedError(
          'DefaultFirebaseOptions n\'est pas encore configuré pour Android. '
          'Ajoute les valeurs depuis Firebase Console (app Android GoDeliver, '
          'com.example.godeliver_2026) dans ce fichier, ou récupère-les via '
          'google-services.json.',
        );
      case TargetPlatform.iOS:
        throw UnsupportedError(
          'DefaultFirebaseOptions n\'est pas encore configuré pour iOS. '
          'Ajoute les valeurs depuis Firebase Console (app iOS GoDeliver, '
          'com.example.godeliver2026) dans ce fichier, ou récupère-les via '
          'GoogleService-Info.plist.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions ne supporte pas cette plateforme : '
          '$defaultTargetPlatform',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyAADU7jVUKMkFTBsfLuEayRf_XUPmFF-38',
    appId: '1:574546340522:web:9dee9518c7fa17a1d67ed3',
    messagingSenderId: '574546340522',
    projectId: 'godeliver-62d6e',
    authDomain: 'godeliver-62d6e.firebaseapp.com',
    storageBucket: 'godeliver-62d6e.firebasestorage.app',
import 'package:firebase_core/firebase_core.dart';

class DefaultFirebaseOptions {
  static const FirebaseOptions currentPlatform = FirebaseOptions(
    apiKey: 'YOUR_API_KEY',
    appId: 'YOUR_APP_ID',
    messagingSenderId: 'YOUR_MESSAGING_SENDER_ID',
    projectId: 'YOUR_PROJECT_ID',
  );
}
