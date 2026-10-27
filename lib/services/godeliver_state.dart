import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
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
  /// Adresse de départ (boutique / point de collecte)
  final String adresseDepart;
  /// Nom du point d'origine (boutique, restaurant, etc.)
  final String origineName;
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
    this.adresseDepart = '',
    this.origineName = 'Boutique',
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
      adresseDepart: adresseDepart,
      origineName: origineName,
      statut: statut ?? this.statut,
      messageRefus: messageRefus ?? this.messageRefus,
      dateCreation: dateCreation,
    );
  }

  /// Parse une liste d'articles depuis différents formats possibles :
  /// - String (nature_colis) → liste à un élément
  /// - List → convertie en List<String>
  static List<String> _parseArticles(dynamic raw) {
    if (raw == null) return [];
    if (raw is List) return raw.map((e) => e.toString()).toList();
    if (raw is String && raw.isNotEmpty) return [raw];
    return [];
  }

  /// Construit un [DemandeLivraison] depuis les données brutes de la table `livraisons`.
  /// Compatible avec le join `profiles!acheteur_id` et les colonnes directes.
  static DemandeLivraison fromMap(Map<String, dynamic> map) {
    // Nom acheteur : depuis le join profiles!acheteur_id ou colonne directe
    final acheteurData = map['acheteur'] as Map<String, dynamic>?;
    final acheteurNom = acheteurData != null
        ? '${acheteurData['first_name'] ?? ''} ${acheteurData['last_name'] ?? ''}'.trim()
        : (map['acheteur_nom']?.toString() ?? 'Inconnu');

    return DemandeLivraison(
      id: map['id']?.toString() ?? '',
      acheteurNom: acheteurNom.isEmpty ? 'Inconnu' : acheteurNom,
      livreurId: map['livreur_id']?.toString(),
      livreurNom: map['livreur_nom']?.toString(),
      articles: _parseArticles(map['nature_colis'] ?? map['articles']),
      montantTotal: (map['montant'] as num?)?.toInt() ?? 0,
      fraisLivraison: (map['frais_livraison'] as num?)?.toInt() ?? 1500,
      adresseLivraison: map['adresse_arrivee'] ?? map['adresse'] ?? map['adresse_livraison'] ?? '',
      adresseDepart: map['adresse_depart']?.toString() ?? '',
      origineName: map['nom_boutique']?.toString() ?? map['shop_name']?.toString() ?? 'Boutique',
      statut: _parseStatut(map['statut']),
      messageRefus: map['note_refus']?.toString() ?? map['message_refus']?.toString(),
      dateCreation: map['created_at'] != null
          ? DateTime.tryParse(map['created_at'].toString())
          : null,
    );
  }

  static StatutDemande _parseStatut(String? s) {
    switch (s) {
      // Valeurs snake_case (table livraisons)
      case 'en_attente':
      case 'en_attente_recuperation': return StatutDemande.enAttente;
      case 'en_cours':   return StatutDemande.enCours;
      case 'livre':      return StatutDemande.terminee;
      case 'refuse':     return StatutDemande.refusee;
      case 'annule':     return StatutDemande.annulee;
      // Valeurs camelCase (ancienne table orders) — rétrocompatibilité
      case 'acceptee':   return StatutDemande.acceptee;
      case 'refusee':    return StatutDemande.refusee;
      case 'enCours':    return StatutDemande.enCours;
      case 'terminee':   return StatutDemande.terminee;
      case 'annulee':    return StatutDemande.annulee;
      default:           return StatutDemande.enAttente;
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

  void setAvailableLocal(bool value) {
    if (_isAvailable != value) {
      _isAvailable = value;
      notifyListeners();
    }
  }

  Future<void> setAvailable(bool value) async {
    _isAvailable = value;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('livreur_is_available', value);
    } catch (_) {}
    try {
      final userId = SupabaseService.client.auth.currentUser?.id;
      if (userId != null) {
        await SupabaseService.client
            .from('profiles')
            .update({'is_active': value})
            .eq('id', userId);
      }
    } catch (e) {
      debugPrint('Erreur mise à jour disponibilité livreur: $e');
    }
  }

  // ─── Préférences locales (Thème et Langue) ──────────────────────────────
  String _selectedTheme = 'Clair';
  String get selectedTheme => _selectedTheme;
  void setTheme(String theme) async {
    _selectedTheme = theme;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('selected_theme', theme);
  }

  String _selectedLanguage = 'Français';
  String get selectedLanguage => _selectedLanguage;
  void setLanguage(String lang) async {
    _selectedLanguage = lang;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('selected_language', lang);
  }

  String _selectedPaymentMethod = 'Orange Money';
  String get selectedPaymentMethod => _selectedPaymentMethod;
  void setPaymentMethod(String method) async {
    _selectedPaymentMethod = method;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('selected_payment_method', method);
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
    
    _selectedTheme = prefs.getString('selected_theme') ?? 'Clair';
    _selectedLanguage = prefs.getString('selected_language') ?? 'Français';
    _selectedPaymentMethod = prefs.getString('selected_payment_method') ?? 'Orange Money';
    final savedDispo = prefs.getBool('livreur_is_available');
    if (savedDispo != null) {
      _isAvailable = savedDispo;
    }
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
  RealtimeChannel? _ordersChannel;
  Timer? _pollingTimer;
  RealtimeSubscribeStatus? _lastRealtimeStatus;

  /// Initialise l'écoute en temps réel des commandes.
  /// Si [livreurId] est fourni, on filtre uniquement sur
  /// les commandes assignées à ce livreur ou celles ouvertes.
  void initRealtimeOrders({String? livreurId}) {
    // 1. Fermer le channel existant pour éviter les doublons
    if (_ordersChannel != null) {
      SupabaseService.client.removeChannel(_ordersChannel!);
      _ordersChannel = null;
    }

    // 2. Annuler le timer existant
    _pollingTimer?.cancel();
    _lastRealtimeStatus = null;

    try {
      // 3. Chargement initial manuel
      _fetchAndFilterOrders(livreurId);

      // 4. Lancer le mode de secours par rafraîchissement périodique (toutes les 4 secondes)
      _pollingTimer = Timer.periodic(const Duration(seconds: 4), (timer) {
        _fetchAndFilterOrders(livreurId);
      });

      // 5. Abonnement manuel aux événements de la table 'livraisons'
      _ordersChannel = SupabaseService.client
          .channel('public:livraisons')
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'livraisons',
            callback: (payload) {
              debugPrint("🟢 [REALTIME CHANNEL] Changement détecté : ${payload.eventType}");
              _fetchAndFilterOrders(livreurId);
            },
          )
          .subscribe((status, [error]) {
            // Évite le flood de logs si le canal est en erreur en vérifiant si le statut a changé
            if (_lastRealtimeStatus != status) {
              _lastRealtimeStatus = status;
              if (status == RealtimeSubscribeStatus.channelError) {
                debugPrint("🟢 [REALTIME STATUS] Mode de secours actif (Erreur de connexion websocket, rafraîchissement automatique actif)");
              } else {
                debugPrint("🟢 [REALTIME STATUS] Statut : $status");
              }
            }
          });
    } catch (e) {
      debugPrint("🔴 [REALTIME ERROR] Erreur initialisation: $e");
    }
  }

  /// Récupère la liste des livraisons, applique le filtre et notifie l'UI
  Future<void> _fetchAndFilterOrders(String? livreurId) async {
    try {
      final response = await SupabaseService.client
          .from('livraisons')
          .select()
          .order('created_at', ascending: false);

      final rows = List<Map<String, dynamic>>.from(response);
      final filteredRows = rows.where((r) {
        final rid = r['livreur_id']?.toString();
        final statut = r['statut']?.toString() ?? '';
        final isOpen = (statut == 'en_attente' || statut == 'acceptee' || statut == 'en_attente_recuperation');
        // Montrer : commandes assignées à CE livreur OU commandes ouvertes en attente/prêtes
        return rid == livreurId || (rid == null && isOpen);
      }).toList();

      final oldIds = _demandes.map((e) => '${e.id}_${e.statut}').join(',');
      _demandes = filteredRows.map((e) => DemandeLivraison.fromMap(e)).toList();
      final newIds = _demandes.map((e) => '${e.id}_${e.statut}').join(',');
      
      // On ne loggue et notifie que si les données ont changé pour économiser les ressources
      if (oldIds != newIds) {
        debugPrint("🟢 [FETCH] Commandes en attente après filtrage : ${demandesEnAttente.length}");
        notifyListeners();
      }
    } catch (e) {
      debugPrint("🔴 [FETCH ERROR] Erreur lors du rafraîchissement des commandes: $e");
    }
  }

  /// Appelé depuis HomeLivreurScreen.initState() après authentification.
  /// Réinitialise l'écoute en filtrant sur l'ID du livreur connecté.
  void reinitForLivreur() {
    final userId = SupabaseService.client.auth.currentUser?.id;
    if (userId != null) {
      initRealtimeOrders(livreurId: userId);
    }
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    if (_ordersChannel != null) {
      SupabaseService.client.removeChannel(_ordersChannel!);
    }
    super.dispose();
  }

  List<DemandeLivraison> get demandes => List.unmodifiable(_demandes);

  /// Retourne uniquement les demandes en attente assignées au livreur connecté.
  /// Si le livreur est marqué indisponible, aucune nouvelle demande n'est retournée.
  List<DemandeLivraison> get demandesEnAttente {
    if (!_isAvailable) return [];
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
    String adresseDepart = '',
    String nomBoutique = '',
  }) async {
    try {
      final order = await SupabaseService.createOrder({
        'livreur_id': livreurId.trim().isEmpty ? null : livreurId.trim(),
        'livreur_nom': livreurNom.trim().isEmpty ? null : livreurNom.trim(),
        'nature_colis': articles.join(', '),
        'montant': montantTotal,
        'frais_livraison': fraisLivraison,
        'adresse_arrivee': adresseLivraison,
        'adresse_depart': adresseDepart,
        'nom_boutique': nomBoutique,
        'statut': 'en_attente',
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
      // La table livraisons utilise 'en_cours' quand le livreur accepte
      await SupabaseService.updateOrderStatus(id, 'en_cours');
    } catch (e) {
      print('Erreur accepterDemande: $e');
    }
  }

  // ─── Livreur : Refuser une demande ───────────────────────────────────────
  Future<void> refuserDemande(String id, {String? message}) async {
    try {
      await SupabaseService.updateOrderStatus(id, 'refuse', messageRefus: message);
    } catch (e) {
      print('Erreur refuserDemande: $e');
    }
  }

  // ─── Livreur : Démarrer la livraison ──────────────────────────────────────
  Future<void> demarrerLivraison(String id) async {
    try {
      await SupabaseService.updateOrderStatus(id, 'en_cours');
    } catch (e) {
      print('Erreur demarrerLivraison: $e');
    }
  }

  // ─── Livreur : Terminer la livraison ──────────────────────────────────────
  Future<void> terminerLivraison(String id) async {
    try {
      await SupabaseService.updateOrderStatus(id, 'livre');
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
