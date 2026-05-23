import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ─── Statuts d'une demande de livraison ──────────────────────────────────────
enum StatutDemande {
  enAttente,   // Acheteur a choisi un livreur, attend confirmation
  acceptee,    // Livreur a accepté
  refusee,     // Livreur a refusé
  enCours,     // Livraison en cours
  terminee,    // Livraison terminée
  annulee,     // Livraison annulée
}

// ─── Modèle d'une demande de livraison ───────────────────────────────────────
class DemandeLivraison {
  final String id;
  final String acheteurNom;
  final String? livreurId;
  final String? livreurNom;
  final List<String> articles;
  final int montantTotal;
  final int fraisLivraison;
  final String adresseLivraison;
  StatutDemande statut;
  String? messageRefus;
  final DateTime dateCreation;

  DemandeLivraison({
    required this.id,
    required this.acheteurNom,
    this.livreurId,
    this.livreurNom,
    required this.articles,
    required this.montantTotal,
    required this.fraisLivraison,
    required this.adresseLivraison,
    this.statut = StatutDemande.enAttente,
    this.messageRefus,
    DateTime? dateCreation,
  }) : dateCreation = dateCreation ?? DateTime.now();

  DemandeLivraison copyWith({
    StatutDemande? statut,
    String? messageRefus,
    String? livreurId,
    String? livreurNom,
  }) {
    return DemandeLivraison(
      id: id,
      acheteurNom: acheteurNom,
      livreurId: livreurId ?? this.livreurId,
      livreurNom: livreurNom ?? this.livreurNom,
      articles: articles,
      montantTotal: montantTotal,
      fraisLivraison: fraisLivraison,
      adresseLivraison: adresseLivraison,
      statut: statut ?? this.statut,
      messageRefus: messageRefus ?? this.messageRefus,
      dateCreation: dateCreation,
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

  // ─── Utilisateur simulé persistant ───────────────────────────────────────────────
  String? currentUserFullName;
  String? currentUserEmail;
  String? currentUserPhone;
  String? currentUserAddress;
  String? currentUserAvatarBase64;

  // Charger les infos depuis les préférences locales
  Future<void> loadProfileFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    currentUserFullName = prefs.getString('user_name');
    currentUserEmail = prefs.getString('user_email');
    currentUserPhone = prefs.getString('user_phone');
    currentUserAddress = prefs.getString('user_address');
    currentUserAvatarBase64 = prefs.getString('user_avatar');
    notifyListeners();
  }

  // Sauvegarder les infos dans les préférences
  Future<void> saveProfileToPrefs({
    String? name,
    String? email,
    String? phone,
    String? address,
    String? avatarBase64,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    
    if (name != null) {
      currentUserFullName = name;
      await prefs.setString('user_name', name);
    }
    if (email != null) {
      currentUserEmail = email;
      await prefs.setString('user_email', email);
    }
    if (phone != null) {
      currentUserPhone = phone;
      await prefs.setString('user_phone', phone);
    }
    if (address != null) {
      currentUserAddress = address;
      await prefs.setString('user_address', address);
    }
    if (avatarBase64 != null) {
      currentUserAvatarBase64 = avatarBase64;
      await prefs.setString('user_avatar', avatarBase64);
    }
    
    notifyListeners();
  }

  // ─── Liste des demandes en mémoire ─────────────────────────────────────────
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

  List<DemandeLivraison> get demandes => List.unmodifiable(_demandes);

  List<DemandeLivraison> get demandesEnAttente =>
      _demandes.where((d) => d.statut == StatutDemande.enAttente).toList();

  List<DemandeLivraison> get demandesAcheteur => List.unmodifiable(_demandes);

  // ─── Acheteur : Envoyer une demande au livreur ────────────────────────────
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
      livreurId: livreurId,
      livreurNom: livreurNom,
      articles: articles,
      montantTotal: montantTotal,
      fraisLivraison: fraisLivraison,
      adresseLivraison: adresseLivraison,
      statut: StatutDemande.enAttente,
    );
    _demandes.insert(0, nouvelle);
    notifyListeners();
  }

  // ─── Livreur : Accepter une demande ──────────────────────────────────────
  void accepterDemande(String id) {
    final index = _demandes.indexWhere((d) => d.id == id);
    if (index != -1) {
      _demandes[index] = _demandes[index].copyWith(statut: StatutDemande.acceptee);
      notifyListeners();
    }
  }

  // ─── Livreur : Refuser une demande ───────────────────────────────────────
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

  // ─── Livreur : Démarrer la livraison ──────────────────────────────────────
  void demarrerLivraison(String id) {
    final index = _demandes.indexWhere((d) => d.id == id);
    if (index != -1) {
      _demandes[index] = _demandes[index].copyWith(statut: StatutDemande.enCours);
      notifyListeners();
    }
  }

  // ─── Livreur : Terminer la livraison ──────────────────────────────────────
  void terminerLivraison(String id) {
    final index = _demandes.indexWhere((d) => d.id == id);
    if (index != -1) {
      _demandes[index] = _demandes[index].copyWith(statut: StatutDemande.terminee);
      notifyListeners();
    }
  }

  // ─── Helpers UI ─────────────────────────────────────────────────────────────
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
