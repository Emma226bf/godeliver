import 'package:flutter/material.dart';
import '../page_connexion/register_screen.dart';

class AbonnementInviteScreen extends StatelessWidget {
  const AbonnementInviteScreen({super.key});

  static const Color _primaryColor = Color(0xFF2196F3);
  static const Color _backgroundColor = Color(0xFFF4F7FB);
  static const Color _textDark = Color(0xFF1A1A2E);
  static const Color _textGrey = Color(0xFF6B7280);

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    // Fonction pour garder la proportion avec une limite minimale/maximale (taille par défaut)
    // 812 est la hauteur standard de référence (ex: iPhone X / 13 mini)
    double scaleSize(double defaultSize) {
      return ((defaultSize / 812.0) * size.height).clamp(defaultSize * 0.8, defaultSize * 1.2);
    }

    return Scaffold(
      backgroundColor: _backgroundColor,
      appBar: AppBar(
        backgroundColor: _backgroundColor,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: _textDark, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Abonnements',
          style: TextStyle(
            color: _textDark,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        centerTitle: true,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: _primaryColor.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.card_membership_rounded,
                  size: scaleSize(64),
                  color: _primaryColor,
                ),
              ),
              SizedBox(height: scaleSize(32)),
              Text(
                'Veuillez vous inscrire',
                style: TextStyle(
                  fontSize: scaleSize(24),
                  fontWeight: FontWeight.bold,
                  color: _textDark,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: scaleSize(16)),
              Text(
                'Pour profiter des abonnements et de tous leurs avantages, la création d\'un compte est requise.',
                style: TextStyle(
                  fontSize: scaleSize(15),
                  color: _textGrey,
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: scaleSize(40)),
              SizedBox(
                width: double.infinity,
                height: scaleSize(55),
                child: ElevatedButton(
                  onPressed: () {
                    // Remplace la page actuelle par la page d'inscription
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const RegisterScreen(),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _primaryColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 0,
                  ),
                  child: const Text(
                    "S'inscrire",
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
