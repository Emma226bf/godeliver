import 'package:flutter/material.dart';

/// Modèle de bannière promotionnelle partagé entre les écrans Home.
class BannerData {
  final String title;
  final String subtitle;
  final String buttonLabel;
  final List<Color> gradient;

  const BannerData({
    required this.title,
    required this.subtitle,
    required this.buttonLabel,
    required this.gradient,
  });
}
