import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import 'screens/page_connexion/welcome_screen.dart';
import 'services/godeliver_state.dart';
import 'services/supabase_service.dart'; // <-- ajout
import 'theme/app_theme.dart';

/// RouteObserver global — utilisé par HomeAcheteurScreen pour détecter le retour
final RouteObserver<ModalRoute<void>> routeObserver =
    RouteObserver<ModalRoute<void>>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Désactive le chargement des polices à partir d'internet pour éviter les erreurs CORS/Réseau
  GoogleFonts.config.allowRuntimeFetching = false;

  try {
    await Supabase.initialize(
      url: 'https://heggnetpnzlwsujxijnj.supabase.co',
      anonKey: 'sb_publishable_94sc-gcVJYctrhp_JRqL1A_RFmoQSv2',
    );
  } catch (e) {
    debugPrint('Erreur lors de l\'initialisation de Supabase: $e');
  }

  try {
    await goDeliverState.loadProfileFromPrefs();
  } catch (e) {
    debugPrint('Erreur lors du chargement du profil depuis SharedPreferences: $e');
  }

  try {
    // Initialise l'écouteur d'authentification pour recharger le profil à chaque reconnexion
    SupabaseService.initAuthListener();
  } catch (e) {
    debugPrint('Erreur lors de l\'initialisation de l\'écouteur d\'authentification: $e');
  }

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'GoDeliver',
      theme: AppTheme.lightTheme,
      navigatorObservers: [routeObserver],
      home: const WelcomeScreen(),
    );
  }
}
