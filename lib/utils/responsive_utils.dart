/// Utilitaire de responsivité centralisé pour GoDeliver.
///
/// Usage :
///   import 'package:godeliver/utils/responsive_utils.dart';
///
///   R.h(context)           → hauteur utile de l'écran
///   R.w(context)           → largeur de l'écran
///   R.isSmall(context)     → true si largeur < 360 (petits téléphones)
///   R.px(context, base)    → padding/margin adaptatif
///   R.buttonH(context)     → hauteur de bouton recommandée
///   R.imgH(context, ratio) → hauteur d'image = ratio * hauteur écran
///   R.avatarR(context, r)  → rayon d'avatar adaptatif
///   R.gridCols(context, defaultCols) → colonnes de grille adaptées
///   R.sheetH(context, ratio) → hauteur bottom sheet
library responsive_utils;

import 'package:flutter/material.dart';

class R {
  R._();

  // ── Dimensions de base ────────────────────────────────────────────────────

  /// Largeur de l'écran
  static double w(BuildContext context) =>
      MediaQuery.of(context).size.width;

  /// Hauteur de l'écran
  static double h(BuildContext context) =>
      MediaQuery.of(context).size.height;

  // ── Breakpoints ──────────────────────────────────────────────────────────

  /// Petit téléphone : largeur < 360 dp  (ex: iPhone SE 1st gen, Moto E)
  static bool isSmall(BuildContext context) => w(context) < 360;

  /// Téléphone standard : 360 ≤ largeur < 400 dp
  static bool isMedium(BuildContext context) =>
      w(context) >= 360 && w(context) < 400;

  /// Grand téléphone : largeur ≥ 400 dp  (ex: iPhone Pro Max, Pixel 7 Pro)
  static bool isLarge(BuildContext context) => w(context) >= 400;

  // ── Padding / Margin adaptatif ────────────────────────────────────────────

  /// Retourne un padding horizontal adaptatif.
  /// [base] est la valeur cible pour un écran ~390 dp.
  /// Clampé entre [min] et [max].
  static double px(BuildContext context, double base,
      {double min = 8, double max = 40}) {
    final ratio = w(context) / 390.0;
    return (base * ratio).clamp(min, max);
  }

  /// Retourne un padding vertical adaptatif.
  static double py(BuildContext context, double base,
      {double min = 4, double max = 48}) {
    final ratio = h(context) / 844.0; // iPhone 14 Pro = référence
    return (base * ratio).clamp(min, max);
  }

  // ── Hauteurs standardisées ────────────────────────────────────────────────

  /// Hauteur de bouton principale (48 dp sur écran référence)
  static double buttonH(BuildContext context) =>
      isSmall(context) ? 44.0 : 48.0;

  /// Hauteur d'image = [ratio] * hauteur écran, clampée entre [min] et [max]
  static double imgH(BuildContext context, double ratio,
      {double min = 80, double max = 400}) =>
      (h(context) * ratio).clamp(min, max);

  /// Hauteur d'un bottom sheet = [ratio] * hauteur écran
  static double sheetH(BuildContext context, double ratio,
      {double min = 300, double max = 700}) =>
      (h(context) * ratio).clamp(min, max);

  /// Rayon d'avatar adaptatif. [r] est le rayon sur écran référence.
  static double avatarR(BuildContext context, double r) {
    final scale = w(context) / 390.0;
    return (r * scale).clamp(r * 0.7, r * 1.2);
  }

  // ── Grille ────────────────────────────────────────────────────────────────

  /// Nombre de colonnes adaptatif pour une GridView.
  /// [defaultCols] = nombre par défaut (généralement 2).
  /// Résultat : 1 colonne sur très petits écrans < 300 dp, sinon [defaultCols].
  static int gridCols(BuildContext context, {int defaultCols = 2}) {
    final width = w(context);
    if (width < 300) return 1;
    if (width >= 700) return defaultCols + 1;
    return defaultCols;
  }

  /// Hauteur d'un item de grille (childAspectRatio inversé).
  /// Calcule la largeur d'une cellule et multiplie par [heightRatio].
  static double gridItemH(BuildContext context,
      {int cols = 2,
      double hPadding = 32,
      double spacing = 12,
      double heightRatio = 1.0}) {
    final cellW =
        (w(context) - hPadding - spacing * (cols - 1)) / cols;
    return cellW * heightRatio;
  }

  // ── Helpers divers ────────────────────────────────────────────────────────

  /// Retourne [small] si petit téléphone, sinon [normal].
  static T adaptive<T>(BuildContext context,
      {required T small, required T normal}) =>
      isSmall(context) ? small : normal;
}
