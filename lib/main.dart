import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'firebase_options.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'screens/page_connexion/welcome_screen.dart';
import 'services/godeliver_state.dart';
import 'services/supabase_service.dart';
import 'services/notification_service.dart';
import 'theme/app_theme.dart';
import 'package:godeliver_2026/navigation.dart';

/// RouteObserver global — utilisé par HomeAcheteurScreen pour détecter le retour
final RouteObserver<ModalRoute<void>> routeObserver =
    RouteObserver<ModalRoute<void>>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1. Initialiser Firebase (obligatoire avant FCM)
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // 2. Enregistrer le handler background FCM
  //    (doit être appelé avant tout autre code Firebase)
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

  // 3. Initialiser Supabase
  await Supabase.initialize(
    url: 'https://heggnetpnzlwsujxijnj.supabase.co',
    anonKey: 'sb_publishable_94sc-gcVJYctrhp_JRqL1A_RFmoQSv2',
  );

  // 4. Charger le profil local
  await goDeliverState.loadProfileFromPrefs();
  // 5. Initialiser l'écouteur d'authentification
  SupabaseService.initAuthListener();
  // 6. Initialiser les notifications push (FCM + local)
  await NotificationService.initialize();
  // 7. Lancer l'application
  runApp(const MyApp());
}


class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      title: 'GoDeliver',
      theme: AppTheme.lightTheme,
      navigatorObservers: [routeObserver],
      home: const WelcomeScreen(),
    );
  }
}
