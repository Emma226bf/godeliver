import 'package:flutter/material.dart';
import 'screens/welcome_screen.dart';
<<<<<<< HEAD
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

=======

void main() {
>>>>>>> 82a511f5417aba4eac64ba34e5761506f78ea331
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