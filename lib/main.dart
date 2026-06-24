import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'screens/page_connexion/welcome_screen.dart';
import 'services/godeliver_state.dart';
import 'theme/app_theme.dart';

/// RouteObserver global — utilisé par HomeAcheteurScreen pour détecter le retour
final RouteObserver<ModalRoute<void>> routeObserver =
    RouteObserver<ModalRoute<void>>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://heggnetpnzlwsujxijnj.supabase.co',
    anonKey: 'sb_publishable_94sc-gcVJYctrhp_JRqL1A_RFmoQSv2',
  );
  await goDeliverState.loadProfileFromPrefs();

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
