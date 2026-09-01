/// Modèle de données pour une demande de service GoDeliver.
/// Correspond à la table demandes_services dans Supabase.

enum TypeService {
  livraisonColis,  // me faire livrer un colis (après achat boutique)
  envoiColis,      // envoyer un colis
  chauffeur,       // rechercher un chauffeur
  coursierPied,    // coursier à pied
}

enum StatutDemande {
  enAttente,
  acteurChoisi,
  confirme,
  enCours,
  termine,
  annule,
  refuse,
}

enum NatureService {
  transportPersonnel,
  transportTiers,
  livraisonVolumineux,
  courseMarche,
  achatArticle,
  livraisonCourte,
  autre,
}

class DemandeService {
  final String? id;
  final String acheteurId;
  final String? acteurId;
  final String? commandeId;
  final TypeService typeService;
  StatutDemande statut;

  // Localisation
  final String? lieuDepartAdresse;
  final double? lieuDepartLat;
  final double? lieuDepartLng;
  final String? lieuDestinationAdresse;
  final double? lieuDestinationLat;
  final double? lieuDestinationLng;
  final double? distanceKm;

  // Colis
  final String? descriptionColis;
  final int? valeurDeclaree;
  final bool assuranceAcceptee;
  final int montantAssurance;
  final double? tauxAssurance;

  // Chauffeur/Coursier
  final String? natureService;
  final NatureService? natureServiceCode;

  // Mode
  final bool estReservation;
  final DateTime? dateReservation;

  // Tarification
  final int? prixBase;
  final int? prixTotal;

  // Divers
  final String? instructions;
  final bool retraitEnPersonne;
  final DateTime? createdAt;

  DemandeService({
    this.id,
    required this.acheteurId,
    this.acteurId,
    this.commandeId,
    required this.typeService,
    this.statut = StatutDemande.enAttente,
    this.lieuDepartAdresse,
    this.lieuDepartLat,
    this.lieuDepartLng,
    this.lieuDestinationAdresse,
    this.lieuDestinationLat,
    this.lieuDestinationLng,
    this.distanceKm,
    this.descriptionColis,
    this.valeurDeclaree,
    this.assuranceAcceptee = false,
    this.montantAssurance = 0,
    this.tauxAssurance,
    this.natureService,
    this.natureServiceCode,
    this.estReservation = false,
    this.dateReservation,
    this.prixBase,
    this.prixTotal,
    this.instructions,
    this.retraitEnPersonne = false,
    this.createdAt,
  });

  // ── Calcul assurance ──────────────────────────────────────────
  static double calculerTauxAssurance(int valeurDeclaree) {
    if (valeurDeclaree <= 5000)  return 0.03;
    if (valeurDeclaree <= 25000) return 0.025;
    if (valeurDeclaree <= 100000) return 0.02;
    return 0.015;
  }

  static int calculerMontantAssurance(int valeurDeclaree) {
    final taux   = calculerTauxAssurance(valeurDeclaree);
    final montant = (valeurDeclaree * taux).round();
    return montant < 150 ? 150 : montant;
  }

  // ── Sérialisation ─────────────────────────────────────────────
  Map<String, dynamic> toJson() => {
    if (id != null) 'id': id,
    'acheteur_id':              acheteurId,
    if (acteurId != null)       'acteur_id': acteurId,
    if (commandeId != null)     'commande_id': commandeId,
    'type_service':             _typeServiceToString(typeService),
    'statut':                   _statutToString(statut),
    if (lieuDepartAdresse != null) 'lieu_depart_adresse': lieuDepartAdresse,
    if (lieuDepartLat != null)  'lieu_depart_lat': lieuDepartLat,
    if (lieuDepartLng != null)  'lieu_depart_lng': lieuDepartLng,
    if (lieuDestinationAdresse != null) 'lieu_destination_adresse': lieuDestinationAdresse,
    if (lieuDestinationLat != null) 'lieu_destination_lat': lieuDestinationLat,
    if (lieuDestinationLng != null) 'lieu_destination_lng': lieuDestinationLng,
    if (distanceKm != null)     'distance_km': distanceKm,
    if (descriptionColis != null) 'description_colis': descriptionColis,
    if (valeurDeclaree != null) 'valeur_declaree': valeurDeclaree,
    'assurance_acceptee':       assuranceAcceptee,
    'montant_assurance':        montantAssurance,
    if (tauxAssurance != null)  'taux_assurance': tauxAssurance,
    if (natureService != null)  'nature_service': natureService,
    if (natureServiceCode != null) 'nature_service_code': _natureToString(natureServiceCode!),
    'est_reservation':          estReservation,
    if (dateReservation != null) 'date_reservation': dateReservation!.toIso8601String(),
    if (prixBase != null)       'prix_base': prixBase,
    if (prixTotal != null)      'prix_total': prixTotal,
    if (instructions != null)   'instructions': instructions,
    'retrait_en_personne':      retraitEnPersonne,
  };

  factory DemandeService.fromJson(Map<String, dynamic> json) => DemandeService(
    id:                      json['id'] as String?,
    acheteurId:              json['acheteur_id'] as String,
    acteurId:                json['acteur_id'] as String?,
    commandeId:              json['commande_id'] as String?,
    typeService:             _typeServiceFromString(json['type_service'] as String),
    statut:                  _statutFromString(json['statut'] as String? ?? 'en_attente'),
    lieuDepartAdresse:       json['lieu_depart_adresse'] as String?,
    lieuDepartLat:           (json['lieu_depart_lat'] as num?)?.toDouble(),
    lieuDepartLng:           (json['lieu_depart_lng'] as num?)?.toDouble(),
    lieuDestinationAdresse:  json['lieu_destination_adresse'] as String?,
    lieuDestinationLat:      (json['lieu_destination_lat'] as num?)?.toDouble(),
    lieuDestinationLng:      (json['lieu_destination_lng'] as num?)?.toDouble(),
    distanceKm:              (json['distance_km'] as num?)?.toDouble(),
    descriptionColis:        json['description_colis'] as String?,
    valeurDeclaree:          (json['valeur_declaree'] as num?)?.toInt(),
    assuranceAcceptee:       json['assurance_acceptee'] as bool? ?? false,
    montantAssurance:        (json['montant_assurance'] as num?)?.toInt() ?? 0,
    tauxAssurance:           (json['taux_assurance'] as num?)?.toDouble(),
    natureService:           json['nature_service'] as String?,
    natureServiceCode:       json['nature_service_code'] != null
                               ? _natureFromString(json['nature_service_code'] as String) : null,
    estReservation:          json['est_reservation'] as bool? ?? false,
    dateReservation:         json['date_reservation'] != null
                               ? DateTime.parse(json['date_reservation'] as String) : null,
    prixBase:                (json['prix_base'] as num?)?.toInt(),
    prixTotal:               (json['prix_total'] as num?)?.toInt(),
    instructions:            json['instructions'] as String?,
    retraitEnPersonne:       json['retrait_en_personne'] as bool? ?? false,
    createdAt:               json['created_at'] != null
                               ? DateTime.parse(json['created_at'] as String) : null,
  );

  // ── Helpers de conversion ─────────────────────────────────────
  static String _typeServiceToString(TypeService t) {
    switch (t) {
      case TypeService.livraisonColis: return 'livraison_colis';
      case TypeService.envoiColis:     return 'envoi_colis';
      case TypeService.chauffeur:      return 'chauffeur';
      case TypeService.coursierPied:   return 'coursier_pied';
    }
  }

  static TypeService _typeServiceFromString(String s) {
    switch (s) {
      case 'livraison_colis': return TypeService.livraisonColis;
      case 'envoi_colis':     return TypeService.envoiColis;
      case 'chauffeur':       return TypeService.chauffeur;
      case 'coursier_pied':   return TypeService.coursierPied;
      default:                return TypeService.livraisonColis;
    }
  }

  static String _statutToString(StatutDemande s) {
    switch (s) {
      case StatutDemande.enAttente:    return 'en_attente';
      case StatutDemande.acteurChoisi: return 'acteur_choisi';
      case StatutDemande.confirme:     return 'confirme';
      case StatutDemande.enCours:      return 'en_cours';
      case StatutDemande.termine:      return 'termine';
      case StatutDemande.annule:       return 'annule';
      case StatutDemande.refuse:       return 'refuse';
    }
  }

  static StatutDemande _statutFromString(String s) {
    switch (s) {
      case 'acteur_choisi': return StatutDemande.acteurChoisi;
      case 'confirme':      return StatutDemande.confirme;
      case 'en_cours':      return StatutDemande.enCours;
      case 'termine':       return StatutDemande.termine;
      case 'annule':        return StatutDemande.annule;
      case 'refuse':        return StatutDemande.refuse;
      default:              return StatutDemande.enAttente;
    }
  }

  static String _natureToString(NatureService n) {
    switch (n) {
      case NatureService.transportPersonnel:   return 'transport_personnel';
      case NatureService.transportTiers:       return 'transport_tiers';
      case NatureService.livraisonVolumineux:  return 'livraison_volumineux';
      case NatureService.courseMarche:         return 'course_marche';
      case NatureService.achatArticle:         return 'achat_article';
      case NatureService.livraisonCourte:      return 'livraison_courte';
      case NatureService.autre:                return 'autre';
    }
  }

  static NatureService _natureFromString(String s) {
    switch (s) {
      case 'transport_personnel':  return NatureService.transportPersonnel;
      case 'transport_tiers':      return NatureService.transportTiers;
      case 'livraison_volumineux': return NatureService.livraisonVolumineux;
      case 'course_marche':        return NatureService.courseMarche;
      case 'achat_article':        return NatureService.achatArticle;
      case 'livraison_courte':     return NatureService.livraisonCourte;
      default:                     return NatureService.autre;
    }
  }

  // ── Getters utiles ────────────────────────────────────────────
  bool get necessiteAssurance =>
      typeService == TypeService.livraisonColis ||
      typeService == TypeService.envoiColis;

  bool get estPourColis =>
      typeService == TypeService.livraisonColis ||
      typeService == TypeService.envoiColis;

  String get typeServiceLabel {
    switch (typeService) {
      case TypeService.livraisonColis: return 'Me faire livrer un colis';
      case TypeService.envoiColis:     return 'Envoyer un colis';
      case TypeService.chauffeur:      return 'Rechercher un chauffeur';
      case TypeService.coursierPied:   return 'Expédition à la gare';
    }
  }
}

/// Modèle pour les capacités d'un acteur
class CapaciteActeur {
  final String acteurId;
  final bool peutLivrerColis;
  final bool peutConduire;
  final bool peutCoursierPied;
  final String? permisUrl;
  final bool permisValide;
  final DateTime? permisValideAt;

  const CapaciteActeur({
    required this.acteurId,
    this.peutLivrerColis  = false,
    this.peutConduire     = false,
    this.peutCoursierPied = false,
    this.permisUrl,
    this.permisValide     = false,
    this.permisValideAt,
  });

  factory CapaciteActeur.fromJson(Map<String, dynamic> json) => CapaciteActeur(
    acteurId:        json['acteur_id'] as String,
    peutLivrerColis: json['peut_livrer_colis'] as bool? ?? false,
    peutConduire:    json['peut_conduire']     as bool? ?? false,
    peutCoursierPied: json['peut_coursier_pied'] as bool? ?? false,
    permisUrl:       json['permis_url']        as String?,
    permisValide:    json['permis_valide']     as bool? ?? false,
    permisValideAt:  json['permis_valide_at'] != null
                       ? DateTime.parse(json['permis_valide_at'] as String) : null,
  );

  Map<String, dynamic> toJson() => {
    'acteur_id':          acteurId,
    'peut_livrer_colis':  peutLivrerColis,
    'peut_conduire':      peutConduire,
    'peut_coursier_pied': peutCoursierPied,
    if (permisUrl != null) 'permis_url': permisUrl,
  };

  /// Vérifie si l'acteur peut répondre à un type de service donné
  bool peutRepondre(TypeService type) {
    switch (type) {
      case TypeService.livraisonColis:
      case TypeService.envoiColis:
        return peutLivrerColis;
      case TypeService.chauffeur:
        return peutConduire && permisValide;
      case TypeService.coursierPied:
        return peutCoursierPied;
    }
  }
}
