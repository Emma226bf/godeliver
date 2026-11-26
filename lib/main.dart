import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'firebase_options.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'screens/splash_screen.dart';
import 'services/godeliver_state.dart';
import 'services/supabase_service.dart';
import 'services/notification_service.dart';
import 'theme/app_theme.dart';
import 'screens/page_connexion/update_password_screen.dart' as update_password;
import 'screens/page_connexion/mot_de_passe_oublie_screen.dart';

/// RouteObserver global — utilisé par HomeAcheteurScreen pour détecter le retour
final RouteObserver<ModalRoute<void>> routeObserver =
    RouteObserver<ModalRoute<void>>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1. Initialiser Firebase (obligatoire avant FCM)
  // Corrigé : options manquantes causaient "FirebaseOptions cannot be null"
  // au démarrage sur le web (page blanche).
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
  } catch (e) {
    debugPrint("Firebase initialization warning: $e");
  }

  // 2. Enregistrer le handler background FCM (mobile uniquement : sur le web,
  //    c'est web/firebase-messaging-sw.js qui reçoit les messages en arrière-plan)
  if (!kIsWeb) {
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  }

  // 3. Initialiser Supabase
  await Supabase.initialize(
    url: 'https://heggnetpnzlwsujxijnj.supabase.co',
    anonKey: 'sb_publishable_94sc-gcVJYctrhp_JRqL1A_RFmoQSv2',
    authOptions: FlutterAuthClientOptions(
      pkceAsyncStorage: SharedPreferencesGotrueAsyncStorage(),
    ),
  );

  // 4. Charger le profil local
  await goDeliverState.loadProfileFromPrefs();
  // 5. Initialiser l'écouteur d'authentification
  SupabaseService.initAuthListener();
  // 6. Lancer l'application
  runApp(const MyApp());
  // 7. Notifications push APRÈS l'affichage, sans attendre : elles ne doivent
  //    jamais empêcher l'app de démarrer (page blanche sur Safari iPhone,
  //    où les notifications web n'existent pas).
  NotificationService.initialize();
}

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  @override
  void initState() {
    super.initState();
    // Écoute des événements d'authentification pour intercepter le Deep Link
    Supabase.instance.client.auth.onAuthStateChange.listen((data) {
      if (data.event == AuthChangeEvent.passwordRecovery) {
        // N'ouvre UpdatePasswordScreen que si on vient d'un deep link (e-mail
        // avec lien), et non du flow par code géré par MotDePasseOublieScreen.
        if (!MotDePasseOublieScreen.codeFlowEnCours) {
          navigatorKey.currentState?.push(
            MaterialPageRoute(
              builder: (_) => const update_password.UpdatePasswordScreen(),
            ),
          );
        }
      }
      // Note : les événements signedIn OAuth sont gérés dans login_screen.dart
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey, // Assigne la clé globale pour la navigation
      debugShowCheckedModeBanner: false,
      title: 'GoDeliver',
      theme: AppTheme.lightTheme,
      navigatorObservers: [routeObserver],
      home: const SplashScreen(),
    );
  }
}