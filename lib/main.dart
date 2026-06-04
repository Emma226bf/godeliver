import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
<<<<<<< HEAD
import 'screens/pages-login/welcome_screen.dart';
=======
import 'screens/welcome_screen.dart';
import 'services/godeliver_state.dart';
>>>>>>> ea7eec6a0cb9751f8d3d7d3e30dbe3ff9c14dd6f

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
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'GoDeliver',
      home: WelcomeScreen(),
    );
  }
}
