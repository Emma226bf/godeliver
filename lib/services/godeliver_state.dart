import 'package:flutter/material.dart';

enum StatutDemande {
  enAttente,
  acceptee,
  refusee,
  terminee,
  annulee,
}

class DemandeLivraison {
  final String id;
  final String acheteurNom;
  final List<String> articles;
  final int montantTotal;
  final int fraisLivraison;
  final String adresseLivraison;
  final StatutDemande statut;
  final String? livreurId;
  final String? livreurNom;
  final String? messageRefus;

  DemandeLivraison({
    required this.id,
    required this.acheteurNom,
    required this.articles,
    required this.montantTotal,
    required this.fraisLivraison,
    required this.adresseLivraison,
    this.statut = StatutDemande.enAttente,
    this.livreurId,
    this.livreurNom,
    this.messageRefus,
  });

  DemandeLivraison copyWith({
    StatutDemande? statut,
    String? livreurId,
    String? livreurNom,
    String? messageRefus,
  }) {
    return DemandeLivraison(
      id: id,
      acheteurNom: acheteurNom,
      articles: articles,
      montantTotal: montantTotal,
      fraisLivraison: fraisLivraison,
      adresseLivraison: adresseLivraison,
      statut: statut ?? this.statut,
      livreurId: livreurId ?? this.livreurId,
      livreurNom: livreurNom ?? this.livreurNom,
      messageRefus: messageRefus ?? this.messageRefus,
    );
  }
}

class GoDeliverState extends ChangeNotifier {
  final List<DemandeLivraison> _demandes = [
    DemandeLivraison(
      id: 'ORD-8821',
      acheteurNom: 'Lina Armand',
      articles: ['Pizza Royale x1', 'Coca 33cl x2'],
      montantTotal: 8500,
      fraisLivraison: 1000,
      adresseLivraison: 'Zogona, Rue 14.22',
      statut: StatutDemande.enAttente,
    ),
    DemandeLivraison(
      id: 'ORD-7742',
      acheteurNom: 'Arnaud B.',
      articles: ['Burger Special x2', 'Frites Familiales x1'],
      montantTotal: 12500,
      fraisLivraison: 1500,
      adresseLivraison: 'Ouaga 2000, Villa 45',
      statut: StatutDemande.acceptee,
      livreurNom: 'Madi Konaté',
    ),
  ];

  List<DemandeLivraison> get demandes => _demandes;

  List<DemandeLivraison> get demandesEnAttente =>
      _demandes.where((d) => d.statut == StatutDemande.enAttente).toList();

  void envoyerDemande({
    required String livreurId,
    required String livreurNom,
    required List<String> articles,
    required int montantTotal,
    required int fraisLivraison,
    required String adresseLivraison,
    required String acheteurNom,
  }) {
    final nouvelle = DemandeLivraison(
      id: 'ORD-${(1000 + _demandes.length).toString()}',
      acheteurNom: acheteurNom,
      articles: articles,
      montantTotal: montantTotal,
      fraisLivraison: fraisLivraison,
      adresseLivraison: adresseLivraison,
      statut: StatutDemande.enAttente,
      livreurId: livreurId,
      livreurNom: livreurNom,
    );
    _demandes.insert(0, nouvelle);
    notifyListeners();
  }

  void accepterDemande(String id) {
    final index = _demandes.indexWhere((d) => d.id == id);
    if (index != -1) {
      _demandes[index] = _demandes[index].copyWith(statut: StatutDemande.acceptee);
      notifyListeners();
    }
  }

  void refuserDemande(String id, {String? message}) {
    final index = _demandes.indexWhere((d) => d.id == id);
    if (index != -1) {
      _demandes[index] = _demandes[index].copyWith(
        statut: StatutDemande.refusee,
        messageRefus: message,
      );
      notifyListeners();
    }
  }

  Color statutCouleur(StatutDemande statut) {
    switch (statut) {
      case StatutDemande.enAttente:
        return const Color(0xFFF59E0B);
      case StatutDemande.acceptee:
        return const Color(0xFF16A34A);
      case StatutDemande.refusee:
        return const Color(0xFFDC2626);
      case StatutDemande.terminee:
        return const Color(0xFF2196F3);
      case StatutDemande.annulee:
        return Colors.grey;
    }
  }

  String statutLabel(StatutDemande statut) {
    switch (statut) {
      case StatutDemande.enAttente:
        return 'En attente';
      case StatutDemande.acceptee:
        return 'Acceptée';
      case StatutDemande.refusee:
        return 'Refusée';
      case StatutDemande.terminee:
        return 'Terminée';
      case StatutDemande.annulee:
        return 'Annulée';
    }
  }
}

final goDeliverState = GoDeliverState();
