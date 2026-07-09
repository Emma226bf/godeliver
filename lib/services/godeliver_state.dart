import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'supabase_service.dart';
import '../Backend/notification_triggers.dart';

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

  static DemandeLivraison fromMap(Map<String, dynamic> map) {
    return DemandeLivraison(
      id: map['id'],
      acheteurNom: map['acheteur_nom'] ?? 'Inconnu',
      livreurId: map['livreur_id'],
      livreurNom: map['livreur_nom'],
      articles: List<String>.from(map['articles'] ?? []),
      montantTotal: map['montant_total'] ?? 0,
      fraisLivraison: map['frais_livraison'] ?? 0,
      adresseLivraison: map['adresse_livraison'] ?? '',
      statut: _parseStatut(map['statut']),
      messageRefus: map['message_refus'],
      dateCreation: map['created_at'] != null ? DateTime.parse(map['created_at']) : null,
    );
  }

  static StatutDemande _parseStatut(String? s) {
    switch (s) {
      case 'acceptee': return StatutDemande.acceptee;
      case 'refusee': return StatutDemande.refusee;
      case 'enCours': return StatutDemande.enCours;
      case 'terminee': return StatutDemande.terminee;
      case 'annulee': return StatutDemande.annulee;
      default: return StatutDemande.enAttente;
    }
  }
}

// ─── État global singleton ────────────────────────────────────────────────────
class GoDeliverState extends ChangeNotifier {
  static final GoDeliverState _instance = GoDeliverState._internal();
  factory GoDeliverState() => _instance;
  GoDeliverState._internal() {
    initRealtimeOrders();
  }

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

  // ─── Liste des demandes en mémoire (synchro avec Supabase) ───────────────
  List<DemandeLivraison> _demandes = [];
  StreamSubscription? _ordersSubscription;

  /// Initialise le stream en temps réel des commandes.
  /// Si [livreurId] est fourni, le stream est filtré uniquement sur
  /// les commandes assignées à ce livreur, garantissant la réception
  /// immédiate dès qu'une nouvelle commande est insérée dans Supabase.
  void initRealtimeOrders({String? livreurId}) {
    // Annuler l'abonnement précédent pour éviter les doublons
    _ordersSubscription?.cancel();
    _ordersSubscription = null;
    try {
      _ordersSubscription = SupabaseService.getOrdersStream(
        livreurId: livreurId,
      ).listen((data) {
        _demandes = data.map((e) => DemandeLivraison.fromMap(e)).toList();
        notifyListeners();
      }, onError: (e) {
        print("Erreur stream realtime orders: $e");
      });
    } catch (e) {
      print("Erreur initialisation realtime orders: $e");
    }
  }

  /// Appelé depuis HomeLivreurScreen.initState() après authentification.
  /// Réinitialise le stream en filtrant sur l'ID du livreur connecté.
  void reinitForLivreur() {
    final userId = SupabaseService.client.auth.currentUser?.id;
    if (userId != null) {
      initRealtimeOrders(livreurId: userId);
    }
  }

  @override
  void dispose() {
    _ordersSubscription?.cancel();
    super.dispose();
  }

  List<DemandeLivraison> get demandes => List.unmodifiable(_demandes);

  /// Retourne uniquement les demandes en attente assignées au livreur connecté.
  /// Filtre sur livreur_id pour éviter qu'un livreur voie les demandes des autres.
  List<DemandeLivraison> get demandesEnAttente {
    final currentUserId = SupabaseService.client.auth.currentUser?.id;
    return _demandes.where((d) {
      if (d.statut != StatutDemande.enAttente) return false;
      // Si on a un userId connecté, ne montrer que ses demandes
      if (currentUserId != null && d.livreurId != null) {
        return d.livreurId == currentUserId;
      }
      return true;
    }).toList();
  }

  List<DemandeLivraison> get demandesAcheteur => List.unmodifiable(_demandes);

  // ─── Acheteur : Envoyer une demande au livreur ────────────────────────────
  Future<void> envoyerDemande({
    required String livreurId,
    required String livreurNom,
    required List<String> articles,
    required int montantTotal,
    required int fraisLivraison,
    required String adresseLivraison,
    required String acheteurNom,
  }) async {
    try {
      final order = await SupabaseService.createOrder({
        'acheteur_nom': acheteurNom,
        'livreur_id': livreurId,
        'livreur_nom': livreurNom,
        'articles': articles,
        'montant_total': montantTotal,
        'frais_livraison': fraisLivraison,
        'adresse_livraison': adresseLivraison,
        'statut': 'enAttente'
      });
      // ── Notifier tous les livreurs disponibles ──
      final orderId = order['id'] as String? ?? '';
      if (orderId.isNotEmpty) {
        await NotificationTriggers.nouvelleDemande(
          orderId: orderId,
          adresse: adresseLivraison,
          montant: montantTotal.toString(),
        );
      }
    } catch (e) {
      print('Erreur envoyerDemande: $e');
    }
  }

  // ─── Livreur : Accepter une demande ──────────────────────────────────────
  Future<void> accepterDemande(String id) async {
    try {
      await SupabaseService.updateOrderStatus(id, 'acceptee');
    } catch (e) {
      print('Erreur accepterDemande: $e');
    }
  }

  // ─── Livreur : Refuser une demande ───────────────────────────────────────
  Future<void> refuserDemande(String id, {String? message}) async {
    try {
      await SupabaseService.updateOrderStatus(id, 'refusee', messageRefus: message);
    } catch (e) {
      print('Erreur refuserDemande: $e');
    }
  }

  // ─── Livreur : Démarrer la livraison ──────────────────────────────────────
  Future<void> demarrerLivraison(String id) async {
    try {
      await SupabaseService.updateOrderStatus(id, 'enCours');
    } catch (e) {
      print('Erreur demarrerLivraison: $e');
    }
  }

  // ─── Livreur : Terminer la livraison ──────────────────────────────────────
  Future<void> terminerLivraison(String id) async {
    try {
      await SupabaseService.updateOrderStatus(id, 'terminee');
    } catch (e) {
      print('Erreur terminerLivraison: $e');
    }
  }

  // ─── Helpers UI ─────────────────────────────────────────────────────────────
  String statutLabel(StatutDemande statut) {
    switch (statut) {
      case StatutDemande.enAttente: return 'En attente';
      case StatutDemande.acceptee:  return 'Acceptée';
      case StatutDemande.refusee:   return 'Refusée';
      case StatutDemande.enCours:   return 'En cours';
      case StatutDemande.terminee:  return 'Terminée';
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
