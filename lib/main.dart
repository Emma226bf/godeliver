import 'package:flutter/material.dart';
import 'screens/welcome_screen.dart'; // ← ton fichier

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
      home: WelcomeScreen(), // ← ta page s'affiche en premier
    );
  }
}