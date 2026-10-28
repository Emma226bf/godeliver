import 'package:flutter/material.dart';
import 'commandes_acheteur_screen.dart';

// ─── ÉCRAN HISTORIQUE DES ACHATS ─────────────────────────────────────────────
// Utilise l'écran complet et réel des commandes acheteur ("Mes Achats"),
// avec les filtres ("Tous", "En cours", "Payés", "Livrés"), le suivi en temps
// réel Supabase, les codes de sécurité et l'accès aux reçus/factures.
class HistoriqueAchatsScreen extends StatelessWidget {
  const HistoriqueAchatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const CommandesAcheteurScreen(
      titre: 'Historique des Achats',
      initialFiltre: 'tous',
    );
  }
}
