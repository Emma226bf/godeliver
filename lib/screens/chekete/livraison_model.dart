// Modèle partagé pour le dossier chekete/
// Ce fichier centralise la définition de la classe Livraison
// utilisée par livraison_screen, detail_livraison_screen, accepter_livraison_screen
// et refuser_livraison_screen.

class Livraison {
  final String id;
  final String nomClient;
  final String adresseDepart;
  final String adresseArrivee;
  final String natureColis;
  final String urgence;
  String statut;
  final double montant;
  final String date;
  final String heure;
  final String telephone;
  final double distanceKm;
  final int tempsEstimeMin;
  bool arriveeConfirmee;
  String? codeConfirmation;

  Livraison({
    required this.id,
    required this.nomClient,
    required this.adresseDepart,
    required this.adresseArrivee,
    required this.natureColis,
    required this.urgence,
    required this.statut,
    required this.montant,
    required this.date,
    required this.heure,
    required this.telephone,
    required this.distanceKm,
    required this.tempsEstimeMin,
    this.arriveeConfirmee = false,
    this.codeConfirmation,
  });

  static String genererCode() {
    return (10000 + (DateTime.now().millisecond * 90)).toString().substring(0, 5);
  }
}
