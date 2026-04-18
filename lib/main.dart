import 'package:flutter/material.dart';
import 'screens/welcome_screen.dart';
import 'screens/admin_dashboard_screen.dart';
import 'services/notification_service.dart';
import 'package:firebase_core/firebase_core.dart';
void main() async {
  // Obligatoire avant Firebase
  WidgetsFlutterBinding.ensureInitialized();

  // Initialiser Firebase
  await Firebase.initializeApp();

  // Initialiser les notifications
  await NotificationService().initialiser();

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