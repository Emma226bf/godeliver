import 'package:flutter/material.dart';
import 'screens/welcome_screen.dart';
import 'screens/admin_dashboard_screen.dart';
void main() {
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

import 'screens/admin_dashboard_screen.dart';

// Navigation vers l'admin
Navigator.push(context, MaterialPageRoute(
  builder: (_) => const AdminDashboardScreen(),
));