import 'package:flutter/material.dart';

// ─── Statuts ─────────────────────────────────────────────────────────────────
enum StatutDemande {
  enAttente,
  acceptee,
  refusee,
  enCours,
  terminee,
  annulee,
}

// ─── Modèle ───────────────────────────────────────────────────────────────────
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

  DemandeLivraison copyWith({
    StatutDemande? statut,
    String? messageRefus,
  }) {
    return DemandeLivraison(
      id: id,
      acheteurNom: acheteurNom,
      livreurId: livreurId,
      livreurNom: livreurNom,
      articles: articles,
      montantTotal: montantTotal,
      fraisLivraison: fraisLivraison,
      adresseLivraison: adresseLivraison,
      statut: statut ?? this.statut,
      dateCreation: dateCreation,
      messageRefus: messageRefus ?? this.messageRefus,
    );
  }
}

// ─── État global singleton ────────────────────────────────────────────────────
class GoDeliverState extends ChangeNotifier {
  static final GoDeliverState _instance = GoDeliverState._internal();
  factory GoDeliverState() => _instance;
  GoDeliverState._internal();

  // ─── Disponibilité livreur (partagée entre Home et Profil) ────────────────
  bool _isAvailable = true;
  bool get isAvailable => _isAvailable;
  void setAvailable(bool value) {
    _isAvailable = value;
    notifyListeners();
  }

  final List<DemandeLivraison> _demandes = [];

  List<DemandeLivraison> get demandes => List.unmodifiable(_demandes);

  List<DemandeLivraison> get demandesEnAttente =>
      _demandes.where((d) => d.statut == StatutDemande.enAttente).toList();

  List<DemandeLivraison> get demandesAcheteur => List.unmodifiable(_demandes);

  // ─── Acheteur envoie une demande ─────────────────────────────────────────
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
    _demandes.insert(0, demande);
    notifyListeners();
    return demande;
  }

  // ─── Livreur accepte ─────────────────────────────────────────────────────
  void accepterDemande(String demandeId) {
    final index = _demandes.indexWhere((d) => d.id == demandeId);
    if (index != -1) {
      _demandes[index] = _demandes[index].copyWith(
          statut: StatutDemande.acceptee);
      notifyListeners();
    }
  }

  // ─── Livreur refuse ──────────────────────────────────────────────────────
  void refuserDemande(String demandeId, {String? message}) {
    final index = _demandes.indexWhere((d) => d.id == demandeId);
    if (index != -1) {
      _demandes[index] = _demandes[index].copyWith(
          statut: StatutDemande.refusee,
          messageRefus: message);
      notifyListeners();
    }
  }

  // ─── Livreur démarre ─────────────────────────────────────────────────────
  void demarrerLivraison(String demandeId) {
    final index = _demandes.indexWhere((d) => d.id == demandeId);
    if (index != -1) {
      _demandes[index] = _demandes[index].copyWith(
          statut: StatutDemande.enCours);
      notifyListeners();
    }
  }

  // ─── Livreur termine ─────────────────────────────────────────────────────
  void terminerLivraison(String demandeId) {
    final index = _demandes.indexWhere((d) => d.id == demandeId);
    if (index != -1) {
      _demandes[index] = _demandes[index].copyWith(
          statut: StatutDemande.terminee);
      notifyListeners();
    }
  }

  // ─── Helpers ─────────────────────────────────────────────────────────────
  String statutLabel(StatutDemande statut) {
    switch (statut) {
      case StatutDemande.enAttente: return 'En attente';
      case StatutDemande.acceptee:  return 'Acceptée ✓';
      case StatutDemande.refusee:   return 'Refusée ✗';
      case StatutDemande.enCours:   return 'En cours 🛵';
      case StatutDemande.terminee:  return 'Terminée ✓';
      case StatutDemande.annulee:   return 'Annulée';
    }
  }

  Color statutCouleur(StatutDemande statut) {
    switch (statut) {
      case StatutDemande.enAttente: return const Color(0xFFF59E0B);
      case StatutDemande.acceptee:  return const Color(0xFF16A34A);
      case StatutDemande.refusee:   return const Color(0xFFDC2626);
      case StatutDemande.enCours:   return const Color(0xFF2196F3);
      case StatutDemande.terminee:  return const Color(0xFF00BFA5);
      case StatutDemande.annulee:   return Colors.grey;
    }
  }
}

// ─── Instance globale ─────────────────────────────────────────────────────────
final goDeliverState = GoDeliverState();
