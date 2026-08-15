import 'package:flutter/material.dart';

/// Modèle de produit partagé entre tous les écrans (acheteur, vendeur, admin).
class Product {
  final String name;
  final String category;
  final String price;
  final IconData icon;
  final String imageUrl;
  final bool isNew;
  final int? discountPercent;
  final double? rating;
  final String boutique;
  final String? imagesSupplementaires;
  final String? shopId;
  final int stock;
  final int?
  initialStock; // Stock de référence (max) pour calculer le pourcentage
  final String? description;
  final String? productId; // ID Supabase du produit

  const Product({
    required this.name,
    required this.category,
    required this.price,
    required this.icon,
    this.imageUrl = '',
    this.isNew = false,
    this.discountPercent,
    this.rating,
    this.boutique = 'Boutique GoDeliver',
    this.imagesSupplementaires,
    this.shopId,
    this.stock = 0,
    this.initialStock,
    this.description,
    this.productId,
  });

  /// Calcule le pourcentage de stock restant (0.0 à 1.0)
  double get stockPercent {
    final max = (initialStock != null && initialStock! > 0)
        ? initialStock!
        : 100;
    if (stock <= 0) return 0.0;
    return (stock / max).clamp(0.0, 1.0);
  }

  /// Couleur de la barre de stock selon le niveau
  Color get stockColor {
    if (stockPercent > 0.5) return const Color(0xFF16A34A); // Vert
    if (stockPercent > 0.2) return const Color(0xFFF59E0B); // Orange
    if (stockPercent > 0.0) return const Color(0xFFDC2626); // Rouge
    return const Color(0xFF9CA3AF); // Gris (rupture)
  }

  /// Label du stock
  String get stockLabel {
    if (stock <= 0) return 'Rupture de stock';
    final pct = (stockPercent * 100).round();
    if (stockPercent > 0.5) return 'En stock ($pct%)';
    if (stockPercent > 0.2) return 'Stock limité ($pct%)';
    return 'Stock faible ($pct%)';
  }

  /// Indique si le produit a une promo active
  bool get hasPromo => discountPercent != null && discountPercent! > 0;

  /// Extrait la valeur numérique du prix (ex: "5 000 FCFA" → 5000)
  int get priceInt =>
      int.tryParse(price.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

  /// Prix après réduction (arrondi)
  int get discountedPriceInt {
    if (!hasPromo) return priceInt;
    return (priceInt * (1 - discountPercent! / 100)).round();
  }

  /// Prix réduit formaté en string (ex: "4 250 FCFA")
  String get discountedPrice {
    if (!hasPromo) return price;
    final reduced = discountedPriceInt;
    // Format with spaces as thousand separators
    final formatted = reduced.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]} ',
    );
    return '$formatted FCFA';
  }
}
