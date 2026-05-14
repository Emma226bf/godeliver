// ─── État global partagé GoDeliver ───────────────────────────────────────────
// Ce fichier gère la communication entre l'interface Acheteur et Livreur
// sans backend — utilise un état en mémoire (sera remplacé par API plus tard)

import 'package:flutter/material.dart';

// ─── Statuts d'une demande de livraison ──────────────────────────────────────
enum StatutDemande {
  enAttente,   // Acheteur a choisi un livreur, attend confirmation
  acceptee,    // Livreur a accepté
  refusee,     // Livreur a refusé
  enCours,     // Livraison en cours
  terminee,    // Livraison terminée
}

// ─── Modèle d'une demande de livraison ───────────────────────────────────────
class DemandeLivraison {
  final String id;
  final String acheteurNom;
  final String livreurId;
  final String livreurNom;
  final List<String> articles;
  final int montantTotal;
  final int fraisLivraison;
  final String adresseLivraison;
  StatutDemande statut;
  final DateTime dateCreation;
  String? messageRefus;

  DemandeLivraison({
    required this.id,
    required this.acheteurNom,
    required this.livreurId,
    required this.livreurNom,
    required this.articles,
    required this.montantTotal,
    required this.fraisLivraison,
    required this.adresseLivraison,
    this.statut = StatutDemande.enAttente,
    DateTime? dateCreation,
    this.messageRefus,
  }) : dateCreation = dateCreation ?? DateTime.now();
}

// ─── État global singleton ────────────────────────────────────────────────────
class GoDeliverState extends ChangeNotifier {
  // Instance unique (singleton)
  static final GoDeliverState _instance = GoDeliverState._internal();
  factory GoDeliverState() => _instance;
  GoDeliverState._internal();

  // ─── Liste des demandes en cours ─────────────────────────────────────────
  final List<DemandeLivraison> _demandes = [];

  List<DemandeLivraison> get demandes => List.unmodifiable(_demandes);

  // Demandes en attente pour le livreur (badge rouge)
  List<DemandeLivraison> get demandesEnAttente =>
      _demandes.where((d) => d.statut == StatutDemande.enAttente).toList();

  // Demandes pour l'acheteur
  List<DemandeLivraison> get demandesAcheteur => List.unmodifiable(_demandes);

  // ─── Acheteur : Envoyer une demande au livreur ────────────────────────────
  DemandeLivraison envoyerDemande({
    required String livreurId,
    required String livreurNom,
    required List<String> articles,
    required int montantTotal,
    required int fraisLivraison,
    String adresseLivraison = 'Ouagadougou, BF',
    String acheteurNom = 'Vous',
  }) {
    final demande = DemandeLivraison(
      id: 'CMD${DateTime.now().millisecondsSinceEpoch}',
      acheteurNom: acheteurNom,
      livreurId: livreurId,
      livreurNom: livreurNom,
      articles: articles,
      montantTotal: montantTotal,
      fraisLivraison: fraisLivraison,
      adresseLivraison: adresseLivraison,
    );
    _demandes.add(demande);
    notifyListeners();
    return demande;
  }

  // ─── Livreur : Accepter une demande ──────────────────────────────────────
  void accepterDemande(String demandeId) {
    final demande = _demandes.firstWhere((d) => d.id == demandeId);
    demande.statut = StatutDemande.acceptee;
    notifyListeners();
  }

  // ─── Livreur : Refuser une demande ───────────────────────────────────────
  void refuserDemande(String demandeId, {String? message}) {
    final demande = _demandes.firstWhere((d) => d.id == demandeId);
    demande.statut = StatutDemande.refusee;
    demande.messageRefus = message;
    notifyListeners();
  }

  // ─── Livreur : Marquer en cours ───────────────────────────────────────────
  void demarrerLivraison(String demandeId) {
    final demande = _demandes.firstWhere((d) => d.id == demandeId);
    demande.statut = StatutDemande.enCours;
    notifyListeners();
  }

  // ─── Livreur : Terminer la livraison ─────────────────────────────────────
  void terminerLivraison(String demandeId) {
    final demande = _demandes.firstWhere((d) => d.id == demandeId);
    demande.statut = StatutDemande.terminee;
    notifyListeners();
  }

  // ─── Helpers ─────────────────────────────────────────────────────────────
  String statutLabel(StatutDemande statut) {
    switch (statut) {
      case StatutDemande.enAttente: return 'En attente';
      case StatutDemande.acceptee:  return 'Acceptée ✓';
      case StatutDemande.refusee:   return 'Refusée ✗';
      case StatutDemande.enCours:   return 'En cours 🛵';
      case StatutDemande.terminee:  return 'Terminée ✓';
    }
  }

  Color statutCouleur(StatutDemande statut) {
    switch (statut) {
      case StatutDemande.enAttente: return const Color(0xFFF59E0B);
      case StatutDemande.acceptee:  return const Color(0xFF16A34A);
      case StatutDemande.refusee:   return const Color(0xFFDC2626);
      case StatutDemande.enCours:   return const Color(0xFF2196F3);
      case StatutDemande.terminee:  return const Color(0xFF00BFA5);
    }
  }
}

// ─── Instance globale accessible partout ─────────────────────────────────────
final goDeliverState = GoDeliverState();
