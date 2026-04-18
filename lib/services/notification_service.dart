import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/material.dart';

// ─── Handler background (doit être top-level) ──────────────────
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  debugPrint('Notification en arrière-plan : ${message.notification?.title}');
}

class NotificationService {
  // ─── Singleton ───────────────────────────────────────────────
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  // Canal Android
  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    'godeliver_channel',
    'GoDeliver Notifications',
    description: 'Notifications de livraisons et commandes GoDeliver',
    importance: Importance.high,
  );

  // ─── Initialisation ──────────────────────────────────────────
  Future<void> initialiser() async {
    // 1. Demander la permission
    NotificationSettings settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
    );

    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      debugPrint('Permission notifications accordée');
    } else {
      debugPrint('Permission notifications refusée');
      return;
    }

    // 2. Créer le canal Android
    await _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(_channel);

    // 3. Initialiser les notifications locales
    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const InitializationSettings initSettings =
        InitializationSettings(android: androidSettings);
    await _localNotifications.initialize(initSettings);

    // 4. Handler notifications en arrière-plan
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    // 5. Notifications quand l'app est ouverte (foreground)
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      debugPrint('Notification reçue : ${message.notification?.title}');
      _afficherNotificationLocale(message);
    });

    // 6. Notification cliquée depuis l'arrière-plan
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      debugPrint('Notification cliquée : ${message.notification?.title}');
    });

    // 7. Obtenir et afficher le token FCM
    String? token = await _messaging.getToken();
    debugPrint('Token FCM : $token');
  }

  // ─── Afficher notification locale (foreground) ────────────────
  Future<void> _afficherNotificationLocale(RemoteMessage message) async {
    RemoteNotification? notification = message.notification;
    if (notification == null) return;

    await _localNotifications.show(
      notification.hashCode,
      notification.title,
      notification.body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          _channel.id,
          _channel.name,
          channelDescription: _channel.description,
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
      ),
    );
  }

  // ─── Envoyer notification locale (test sans backend) ──────────
  Future<void> envoyerNotificationTest({
    required String titre,
    required String corps,
  }) async {
    await _localNotifications.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      titre,
      corps,
      NotificationDetails(
        android: AndroidNotificationDetails(
          _channel.id,
          _channel.name,
          channelDescription: _channel.description,
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
      ),
    );
  }

  // ─── Obtenir le token FCM ─────────────────────────────────────
  Future<String?> obtenirToken() async {
    return await _messaging.getToken();
  }
}
