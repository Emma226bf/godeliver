import 'package:flutter/material.dart';
import 'mes_commandes_screen.dart';

/// « Mes commandes » ouvert depuis l'accueil acheteur.
///
/// Avant : écran 100 % démo (commandes « Bazin richesse doré », livreur
/// « Madi Konaté »…), sans aucune lecture de Supabase. Il affiche désormais
/// l'écran réel de suivi des commandes, qui lit les commandes de l'acheteur.
class CommandesAcheteurScreen extends StatelessWidget {
  const CommandesAcheteurScreen({super.key});

  @override
  Widget build(BuildContext context) => const MesCommandesScreen();
}

/// Conservé pour compatibilité si un autre fichier y fait référence.
@Deprecated('Données de démo supprimées : utiliser MesCommandesScreen')
class CommandeAcheteur {
  final String id, nomProduit, boutique, livreurNom, adresseLivraison, heure, date;
  final int montantTotal, fraisLivraison;
  String statut;
  CommandeAcheteur({
    required this.id,
    required this.nomProduit,
    required this.boutique,
    required this.montantTotal,
    required this.fraisLivraison,
    required this.livreurNom,
    required this.adresseLivraison,
    required this.heure,
    required this.date,
    required this.statut,
  });
}

/// Conservé vide pour compatibilité (plus aucune commande fictive).
@Deprecated('Données de démo supprimées : utiliser MesCommandesScreen')
// ignore: deprecated_member_use_from_same_package
final List<CommandeAcheteur> commandesAcheteurDemo = [];
