import 'dart:convert';
import 'package:godeliver_2026/navigation.dart';
import 'package:godeliver_2026/screens/page_livreur/incoming_delivery_screen.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../Backend/notification_model.dart';
import '../Backend/notification_repository.dart';
import 'supabase_service.dart';
import 'alert_media_service.dart';

/// Service unifié de notifications GoDeliver.
///
/// Deux couches complémentaires :
///   1. Notifications in-app (Supabase) — visibles dans l'onglet cloche
///      de l'application, persistées en base, avec état lu/non-lu.
///   2. Push notifications (FCM) — reçues sur le téléphone même quand
///      l'application est fermée ou en arrière-plan.
///
/// Architecture push :
///   Supabase trigger → Edge Function → FCM → [NotificationService] → écran
class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  static final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  // Canal Android haute importance (obligatoire Android 8+)
  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    'godeliver_high_importance',
    'GoDeliver Notifications',
    description:
        'Notifications de livraison, commandes et messages GoDeliver',
    importance: Importance.max,
    playSound: true,
    enableVibration: true,
  );

  /// Clé VAPID (console Firebase → Paramètres du projet → Cloud Messaging →
  /// Certificats Web Push). Vide = pas de jeton push sur le web.
  static const String _vapidKey = '';

  // ─── Utilitaire : ID utilisateur courant ─────────────────────
  static String? get _userId =>
      Supabase.instance.client.auth.currentUser?.id;

  // ════════════════════════════════════════════════════════════════
  // INITIALISATION
  // ════════════════════════════════════════════════════════════════

  /// Initialisation legacy (compatibilité ancien code)
  Future<void> initialiser() async {
    await _initFCM();
    debugPrint('NotificationService initialisé (FCM + in-app)');
  }

  /// Initialisation complète appelée depuis main()
  static Future<void> initialize() async {
    await _initFCM();
  }

  /// Ne doit JAMAIS bloquer le démarrage : sur Safari iPhone (hors écran
  /// d'accueil) l'API des notifications web n'existe pas et chaque appel FCM
  /// lève une erreur. Avant ce correctif, l'app restait sur une page blanche.
  static Future<void> _initFCM() async {
    try {
      if (kIsWeb) {
        await _initFCMWeb().timeout(const Duration(seconds: 8));
      } else {
        await _initFCMMobile();
      }
    } catch (e) {
      debugPrint('Notifications push indisponibles : $e');
    }
  }

  /// Web : seulement FCM (flutter_local_notifications n'existe pas sur le web).
  static Future<void> _initFCMWeb() async {
    final messaging = FirebaseMessaging.instance;
    if (!await messaging.isSupported()) {
      debugPrint('Push web non pris en charge par ce navigateur (ex. Safari iPhone).');
      return;
    }
    FirebaseMessaging.onMessage.listen(_onForegroundMessage);
    FirebaseMessaging.onMessageOpenedApp.listen(_onMessageOpenedApp);
    if (_vapidKey.isEmpty) return; // pas de jeton sans clé VAPID
    final permission = await messaging.requestPermission(alert: true, badge: true, sound: true);
    if (permission.authorizationStatus == AuthorizationStatus.denied) return;
    await _registerToken();
    messaging.onTokenRefresh.listen(_saveToken);
  }

  static Future<void> _initFCMMobile() async {
    final messaging = FirebaseMessaging.instance;

    // 1. Demander la permission
    await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    // 2. Créer le canal Android
    await _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(_channel);

    // 3. Initialiser flutter_local_notifications
    const initSettings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      ),
    );
    await _localNotifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );

    // 4. Foreground iOS
    await messaging.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );

    // 5. Foreground messages
    FirebaseMessaging.onMessage.listen(_onForegroundMessage);

    // 6. Background tap
    FirebaseMessaging.onMessageOpenedApp.listen(_onMessageOpenedApp);

    // 7. Terminated tap
    final initial = await messaging.getInitialMessage();
    if (initial != null) _handleMessage(initial);

    // 8. Enregistrer le token FCM
    await _registerToken();
    messaging.onTokenRefresh.listen(_saveToken);
  }

  // ════════════════════════════════════════════════════════════════
  // HANDLERS FCM INTERNES
  // ════════════════════════════════════════════════════════════════

  static Future<void> _onForegroundMessage(RemoteMessage message) async {
    debugPrint('FCM foreground: ${message.notification?.title}');
    final type = message.data['type'] ?? '';
    if (type == 'nouvelleDemande') {
      _handleMessage(message);
    } else {
      await _showLocalNotification(message);
    }
  }

  static void _onMessageOpenedApp(RemoteMessage message) {
    debugPrint('FCM opened from background: ${message.data}');
    _handleMessage(message);
  }

  static void _onNotificationTapped(NotificationResponse response) {
    debugPrint('Notification tappée: ${response.payload}');
    // Navigation vers l'écran concerné selon le payload
  }

  static Future<void> _showLocalNotification(RemoteMessage message) async {
    final notification = message.notification;
    if (notification == null || kIsWeb) return;

    await _localNotifications.show(
      notification.hashCode,
      notification.title,
      notification.body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          _channel.id,
          _channel.name,
          channelDescription: _channel.description,
          importance: Importance.max,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
          playSound: true,
          enableVibration: true,
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      payload: jsonEncode(message.data),
    );
  }

  static void _handleMessage(RemoteMessage message) {
    final type = message.data['type'] ?? '';
    debugPrint('FCM handle type: $type');
    if (type == 'nouvelleDemande') {
      final orderId = message.data['orderId'] ?? '';
      final address = message.data['adresse'] ?? '';
      final amount = message.data['montant'] ?? '';
      if (orderId.isNotEmpty) {
        navigatorKey.currentState?.push(
          MaterialPageRoute(
            builder: (_) => IncomingDeliveryScreen(
              orderId: orderId,
              address: address,
              amount: amount,
            ),
          ),
        );
      }
    } else {
      // existing handling for other types (placeholder)
    }
  }

  // ════════════════════════════════════════════════════════════════
  // GESTION DU TOKEN FCM
  // ════════════════════════════════════════════════════════════════

  static Future<void> _registerToken() async {
    try {
      final token = await FirebaseMessaging.instance.getToken(
        vapidKey: kIsWeb && _vapidKey.isNotEmpty ? _vapidKey : null,
      );
      if (token != null) await _saveToken(token);
    } catch (e) {
      debugPrint('Erreur token FCM: $e');
    }
  }

  static Future<void> _saveToken(String token) async {
    try {
      final userId = _userId;
      if (userId == null) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('pending_fcm_token', token);
        return;
      }
      await SupabaseService.client.from('device_tokens').upsert({
        'user_id': userId,
        'token': token,
        'platform': kIsWeb
            ? 'web'
            : (defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android'),
        'updated_at': DateTime.now().toIso8601String(),
      }, onConflict: 'user_id,token');
      debugPrint('Token FCM sauvegardé');
    } catch (e) {
      debugPrint('Erreur sauvegarde token: $e');
    }
  }

  /// À appeler après connexion réussie pour enregistrer le token en attente
  static Future<void> registerPendingToken() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final pending = prefs.getString('pending_fcm_token');
      if (pending != null) {
        await _saveToken(pending);
        await prefs.remove('pending_fcm_token');
      }
    } catch (e) {
      debugPrint('Erreur token en attente: $e');
    }
  }

  // ════════════════════════════════════════════════════════════════
  // ACHETEUR — notifications in-app + push
  // ════════════════════════════════════════════════════════════════

  static Future<void> commandeAcceptee({
    required String acheteurId,
    required String orderId,
    required String nomLivreur,
  }) async {
    await NotificationRepository.envoyer(
      userId: acheteurId,
      titre: 'Commande acceptée ✅',
      corps: '$nomLivreur a accepté votre commande et est en route.',
      type: NotifType.commandeAcceptee,
      referenceId: orderId,
    );
  }

  static Future<void> commandeRefusee({
    required String acheteurId,
    required String orderId,
    String? raison,
  }) async {
    await NotificationRepository.envoyer(
      userId: acheteurId,
      titre: 'Commande refusée ❌',
      corps: raison ?? 'Votre commande a été refusée par le livreur.',
      type: NotifType.commandeRefusee,
      referenceId: orderId,
    );
  }

  static Future<void> livraisonEnRoute({
    required String acheteurId,
    required String orderId,
  }) async {
    await NotificationRepository.envoyer(
      userId: acheteurId,
      titre: 'Livreur en route 🚀',
      corps: 'Votre livreur est en chemin vers vous.',
      type: NotifType.livraisonEnRoute,
      referenceId: orderId,
    );
  }

  static Future<void> livraisonLivree({
    required String acheteurId,
    required String orderId,
  }) async {
    await NotificationRepository.envoyer(
      userId: acheteurId,
      titre: 'Livraison reçue 📦',
      corps: 'Votre commande a été livrée avec succès !',
      type: NotifType.livraisonLivree,
      referenceId: orderId,
    );
  }

  // ════════════════════════════════════════════════════════════════
  // VENDEUR
  // ════════════════════════════════════════════════════════════════

  static Future<void> nouvelleCommande({
    required String vendeurId,
    required String orderId,
    required String nomAcheteur,
    required String montant,
  }) async {
    await NotificationRepository.envoyer(
      userId: vendeurId,
      titre: 'Nouvelle commande 🛒',
      corps: '$nomAcheteur vient de passer une commande de $montant FCFA.',
      type: NotifType.nouvelleCommande,
      referenceId: orderId,
    );
  }

  static Future<void> commandePayee({
    required String vendeurId,
    required String orderId,
    required String montant,
  }) async {
    await NotificationRepository.envoyer(
      userId: vendeurId,
      titre: 'Paiement reçu 💰',
      corps: 'Vous avez reçu un paiement de $montant FCFA.',
      type: NotifType.commandePayee,
      referenceId: orderId,
    );
  }

  // ════════════════════════════════════════════════════════════════
  // LIVREUR
  // ════════════════════════════════════════════════════════════════

  static Future<void> nouvelleDemandeLivraison({
    required String orderId,
    required String adresse,
    required String montant,
  }) async {
    await NotificationRepository.envoyerTousLivreurs(
      titre: 'Nouvelle demande 🛵',
      corps: 'Livraison disponible : $adresse — $montant FCFA',
      type: NotifType.nouvelleDemande,
      referenceId: orderId,
    );
  }

  /// Envoie une notification de livraison à UN SEUL livreur ciblé.
  /// Utilisé quand l'acheteur choisit directement son livreur.
  static Future<void> nouvelleDemandeLivreur({
    required String livreurId,
    required String orderId,
    required String adresse,
    required String montant,
  }) async {
    await NotificationRepository.envoyer(
      userId: livreurId,
      titre: 'Nouvelle demande pour vous 🛵',
      corps: 'Un acheteur vous a choisi ! Livraison : $adresse — $montant FCFA',
      type: NotifType.nouvelleDemande,
      referenceId: orderId,
    );
  }

  static Future<void> demandeAnnulee({
    required String livreurId,
    required String orderId,
  }) async {
    await NotificationRepository.envoyer(
      userId: livreurId,
      titre: 'Demande annulée ❌',
      corps: 'La demande de livraison a été annulée par l\'acheteur.',
      type: NotifType.demandeAnnulee,
      referenceId: orderId,
    );
  }

  // ════════════════════════════════════════════════════════════════
  // ADMIN
  // ════════════════════════════════════════════════════════════════

  static Future<void> messageAdmin({
    required String destinataireId,
    required String titre,
    required String corps,
  }) async {
    await NotificationRepository.envoyer(
      userId: destinataireId,
      titre: '📢 $titre',
      corps: corps,
      type: NotifType.messageAdmin,
    );
  }

  static Future<void> messageAdminParRole({
    required String role,
    required String titre,
    required String corps,
  }) async {
    final users = await Supabase.instance.client
        .from('profiles')
        .select('id')
        .eq('role', role);
    for (final u in users) {
      await messageAdmin(
        destinataireId: u['id'] as String,
        titre: titre,
        corps: corps,
      );
    }
  }

  // ════════════════════════════════════════════════════════════════
  // LECTURE / ÉTAT (in-app)
  // ════════════════════════════════════════════════════════════════

  Stream<List<NotificationModel>> ecouterMesNotifications() {
    final uid = _userId;
    if (uid == null) return const Stream.empty();
    return NotificationRepository.ecouterNotifications(uid);
  }

  Future<void> marquerLue(String notifId) =>
      NotificationRepository.marquerLue(notifId);

  Future<void> toutMarquerLu() async {
    final uid = _userId;
    if (uid != null) await NotificationRepository.toutMarquerLu(uid);
  }

  Future<void> supprimer(String notifId) =>
      NotificationRepository.supprimer(notifId);

  // Compatibilité ancien code
  Future<void> envoyerNotificationTest({
    required String titre,
    required String corps,
  }) async {
    final uid = _userId;
    if (uid == null) return;
    await NotificationRepository.envoyer(
      userId: uid,
      titre: titre,
      corps: corps,
      type: NotifType.nouveauMessage,
    );
  }
}

/// Handler background FCM — doit être une fonction top-level
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  debugPrint('FCM background: ${message.notification?.title}');
  final type = message.data['type'] ?? '';
  if (type == 'nouvelleDemande') {
    try {
      AlertMediaService.startAlert();
    } catch (e) {
      debugPrint('Erreur startAlert background: $e');
    }
  }
}