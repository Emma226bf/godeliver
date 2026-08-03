import 'package:flutter/material.dart';

/// Modèle de bannière promotionnelle partagé entre les écrans Home.
class BannerData {
  final String title;
  final String subtitle;
  final String buttonLabel;
  final List<Color> gradient;
  /// Action déclenchée quand l'utilisateur appuie sur le bouton de la bannière.
  /// Si null, le bouton reste inerte (comportement par défaut actuel).
  final VoidCallback? onButtonTap;

  const BannerData({
    required this.title,
    required this.subtitle,
    required this.buttonLabel,
    required this.gradient,
    this.onButtonTap,
  });
}
