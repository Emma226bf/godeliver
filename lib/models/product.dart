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
  final String? description;
  final String? productId;  // ID Supabase du produit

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
    this.description,
    this.productId,
  });
}
