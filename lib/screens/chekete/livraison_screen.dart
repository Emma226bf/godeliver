import 'dart:async';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:math';
import '../../Backend/notification_triggers.dart';
import 'detail_livraison_screen.dart';
import 'accepter_livraison_screen.dart';
import 'refuser_livraison_screen.dart';
import '../chat_screen.dart';
import '../../services/godeliver_state.dart';
import '../../services/supabase_service.dart';
import '../page_livreur/suivi_livraison_screen.dart';

class Livraison {
  final String id;
  final String numeroCommande;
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
  String? codeReception;
  final String? acheteurId;

  Livraison({
    required this.id,
    this.numeroCommande = '',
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
    this.codeReception,
    this.acheteurId,
  });

  /// Génère un code de confirmation aléatoire à 6 chiffres.
  /// Corrigé : générait auparavant un code à 5 caractères via un algorithme
  /// non aléatoire basé sur les millisecondes de l'horloge
  /// (`DateTime.now().millisecond` ne varie qu'entre 0 et 999, ce qui rend
  /// le code prévisible et limité). Utilise maintenant Random() pour un
  /// vrai tirage à 6 chiffres, cohérent avec le reste de l'application.
  static String genererCode() {
    final random = Random();
    return (100000 + random.nextInt(900000)).toString();
  }
}

class LivraisonScreen extends StatefulWidget {
  final int ongletInitial;
  final bool hideHeaders;
  const LivraisonScreen({super.key, this.ongletInitial = 0, this.hideHeaders = false});

  @override
  State<LivraisonScreen> createState() => _LivraisonScreenState();
}

class _LivraisonScreenState extends State<LivraisonScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _filtreUrgence = 'Tous';
  String _filtreDistance = 'Tous';

  bool _isLoading = true;
  List<Livraison> _livraisons = [];

  /// Demandes de service (paiement_statut renseigné), par id. Elles se
  /// valident uniquement par codes, côté serveur, dans SuiviLivraisonScreen.
  final Map<String, Map<String, dynamic>> _demandesService = {};

  /// Code de collecte à présenter au vendeur (commandes marketplace uniquement).
  final Map<String, String> _codeCollecteAffiche = {};

  /// Nom de la personne qui réceptionne le colis, quand ce n'est pas le client.
  final Map<String, String> _destinataires = {};

  bool _estDemandeService(Livraison l) => _demandesService.containsKey(l.id);

  static String? _nonVide(dynamic v) {
    final t = v?.toString().trim();
    return (t == null || t.isEmpty) ? null : t;
  }

  /// Temps réel : la liste se recharge dès qu'une livraison change en base
  /// (paiement du client, collecte validée par la boutique, annulation…).
  /// Avant : chargée une seule fois → « Attente paiement client » restait
  /// affiché alors que le client avait déjà payé.
  StreamSubscription<List<Map<String, dynamic>>>? _tempsReel;
  Timer? _rechargeDiffere;

  void _ecouterTempsReel() {
    _tempsReel?.cancel();
    _tempsReel = SupabaseService.client
        .from('livraisons')
        .stream(primaryKey: ['id'])
        .listen(
          (_) {
            // Regroupe les rafales d'événements en un seul rechargement
            _rechargeDiffere?.cancel();
            _rechargeDiffere = Timer(const Duration(milliseconds: 400), () {
              if (mounted) _chargerLivraisonsReal();
            });
          },
          onError: (e) => debugPrint('Temps réel livraisons: $e'),
        );
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 4,
      vsync: this,
      initialIndex: widget.ongletInitial,
    );
    _tabController.addListener(() {
      setState(() {});
    });
    _chargerLivraisonsReal();
    _ecouterTempsReel();
    goDeliverState.addListener(_onStateChanged);
  }

  void _onStateChanged() {
    if (mounted) _chargerLivraisonsReal();
  }

  Future<void> _chargerLivraisonsReal() async {
    try {
      final rows = await SupabaseService.fetchDemandesLivreur();
      final List<Livraison> loaded = [];
      _demandesService.clear();
      _codeCollecteAffiche.clear();
      _destinataires.clear();
      for (final row in rows) {
        final buyer = row['acheteur'] as Map<String, dynamic>?;
        final first = buyer?['first_name'] as String? ?? '';
        final last = buyer?['last_name'] as String? ?? '';
        final fullName = '$first $last'.trim();
        final nomClient = fullName.isNotEmpty
            ? fullName
            : (row['acheteur_nom'] as String? ?? row['client'] as String? ?? 'Client');

        final createdAtStr = row['created_at']?.toString();
        DateTime? dt = createdAtStr != null ? DateTime.tryParse(createdAtStr) : null;
        String dateStr = 'Aujourd\'hui';
        String heureStr = '10:00';
        if (dt != null) {
          final local = dt.toLocal();
          dateStr = '${local.day.toString().padLeft(2, '0')}/${local.month.toString().padLeft(2, '0')}/${local.year}';
          heureStr = '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
        }

        final rawId = row['id']?.toString() ?? '';
        final dest = _nonVide(row['nom_destinataire']);
        if (dest != null && dest.toLowerCase() != nomClient.toLowerCase()) {
          _destinataires[rawId] = dest;
        }
        final numeroCmd = row['numero_commande']?.toString() ??
            (rawId.length > 8 ? 'GD-${rawId.substring(0, 8).toUpperCase()}' : rawId);
        // paiement_statut renseigné = parcours par codes (demande de service
        // OU achat boutique payé après acceptation).
        final estService = row['paiement_statut'] != null;
        if (estService) {
          final boutique = row['nom_boutique'] != null;
          _demandesService[rawId] = {
            'paiement_statut': row['paiement_statut'],
            'code_collecte_verifie': row['code_collecte_verifie'] == true,
            'boutique': boutique,
          };
          // Achat boutique payé : code à présenter à la boutique
          final collecte = row['code_collecte']?.toString() ?? '';
          if (boutique && collecte.isNotEmpty && row['code_collecte_verifie'] != true) {
            _codeCollecteAffiche[rawId] = collecte;
          }
        } else {
          // Marketplace : le livreur présente ce code au vendeur pour récupérer
          final collecte = row['code_collecte']?.toString() ?? row['code_pin']?.toString() ?? '';
          if (collecte.isNotEmpty) _codeCollecteAffiche[rawId] = collecte;
        }
        // Code attendu à la LIVRAISON = celui du client (code_confirmation).
        // Avant : c'était le code de collecte, affiché sur la carte → le livreur
        // pouvait valider la livraison en recopiant ce qu'il voyait.
        const codeLivraison = ''; // jamais chargé côté livreur
        const reception = '';

        loaded.add(
          Livraison(
            id: rawId,
            numeroCommande: numeroCmd,
            nomClient: nomClient,
            adresseDepart: row['adresse_depart']?.toString() ?? 'Point de départ',
            adresseArrivee: row['adresse_arrivee']?.toString() ?? row['adresse']?.toString() ?? 'Ouagadougou',
            natureColis: row['nature_colis']?.toString() ?? row['articles']?.toString() ?? 'Colis',
            urgence: row['urgence']?.toString() ?? 'normal',
            statut: row['statut']?.toString() ?? 'en_attente',
            montant: (row['montant'] as num?)?.toDouble() ?? (row['frais_livraison'] as num?)?.toDouble() ?? 1500.0,
            date: dateStr,
            heure: heureStr,
            // On appelle la personne qui RÉCEPTIONNE le colis en priorité
            telephone: _nonVide(row['tel_destinataire']) ??
                _nonVide(row['telephone']) ??
                _nonVide(row['acheteur_tel']) ??
                '',
            // 0 = distance inconnue (anciennes commandes) → affiché « — »
            distanceKm: (row['distance_km'] as num?)?.toDouble() ?? 0,
            tempsEstimeMin: (row['temps_estime_min'] as num?)?.toInt() ?? 15,
            arriveeConfirmee: row['arrivee_confirmee'] as bool? ?? false,
            codeConfirmation: codeLivraison,
            codeReception: reception,
          ),
        );
      }
      if (mounted) {
        setState(() {
          _livraisons = loaded;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Erreur chargement livraisons Supabase: $e');
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  void dispose() {
    goDeliverState.removeListener(_onStateChanged);
    _tempsReel?.cancel();
    _rechargeDiffere?.cancel();
    _tabController.dispose();
    super.dispose();
  }

  List<Livraison> get _livraisonsFiltrees {
    List<Livraison> result = List.from(_livraisons);

    switch (_tabController.index) {
      case 1: // À exécuter
        result = result.where((l) => l.statut == 'en_attente' || l.statut == 'acceptee' || l.statut == 'en_attente_recuperation').toList();
        break;
      case 2: // En cours
        result = result.where((l) => l.statut == 'en_cours').toList();
        break;
      case 3: // Historique
        result = result
            .where((l) => const ['termine', 'livre', 'annule', 'refuse'].contains(l.statut))
            .toList();
        break;
    }

    if (_filtreUrgence != 'Tous') {
      result = result.where((l) {
        if (_filtreUrgence == 'Urgent') return l.urgence == 'urgent';
        if (_filtreUrgence == 'Normal') return l.urgence == 'normal';
        if (_filtreUrgence == 'Pas pressé') return l.urgence == 'pas_presse';
        return true;
      }).toList();
    }

    if (_filtreDistance != 'Tous') {
      result = result.where((l) {
        if (_filtreDistance == '< 5 km') return l.distanceKm < 5;
        if (_filtreDistance == '5-10 km')
          return l.distanceKm >= 5 && l.distanceKm <= 10;
        if (_filtreDistance == '> 10 km') return l.distanceKm > 10;
        return true;
      }).toList();
    }

    result.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
    return result;
  }

  // ─── Accepter ─────────────────────────────────────────────────────────────
  void _accepterLivraison(Livraison livraison) async {
    final bool? result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AccepterLivraisonScreen(livraison: livraison),
      ),
    );
    if (result == true) {
      try {
        await SupabaseService.accepterCommande(livraison.id);
      } catch (e) {
        // Ex. compte livreur pas encore validé : on l'explique au lieu
        // d'afficher la course comme acceptée.
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(e.toString().replaceFirst('Exception: ', '')),
            backgroundColor: Colors.red,
          ));
        }
        _chargerLivraisonsReal();
        return;
      }
      if (mounted) {
        setState(() => livraison.statut = 'en_cours');
        _tabController.animateTo(2);
      }
      try {
        await NotificationTriggers.livreurAccepte(livraison.id);
      } catch (_) {}
      _chargerLivraisonsReal();
    }
  }

  // ─── Refuser ──────────────────────────────────────────────────────────────
  void _refuserLivraison(Livraison livraison) async {
    final bool? result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RefuserLivraisonScreen(livraison: livraison),
      ),
    );
    if (result == true) {
      setState(() => livraison.statut = 'annule');
      try {
        await SupabaseService.refuserCommande(livraison.id, message: 'Refusé par le livreur');
        await NotificationTriggers.livreurRefuse(
          livraison.id,
          raison: 'Refusé par le livreur',
        );
      } catch (_) {}
      _chargerLivraisonsReal();
    }
  }

  // ─── Ouvrir la mission (demandes de service : saisie des codes) ──────────
  Future<void> _ouvrirMission(Livraison livraison) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SuiviLivraisonScreen(livraisonId: livraison.id),
      ),
    );
    if (mounted) _chargerLivraisonsReal();
  }

  // ─── Marquer livré ────────────────────────────────────────────────────────
  // Toute livraison (demande de service OU commande marketplace) se valide
  // par le code du client, vérifié par le SERVEUR dans SuiviLivraisonScreen.
  // Avant : comparaison locale avec un code lisible par le livreur.
  void _marquerLivre(Livraison livraison) => _ouvrirMission(livraison);

  // ─── Confirmer arrivée ────────────────────────────────────────────────────
  void _confirmerArrivee(Livraison livraison) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: const [
            Icon(Icons.location_on_rounded, color: Color(0xFF2979FF), size: 22),
            SizedBox(width: 8),
            Text(
              'Confirmer arrivée ?',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Vous êtes arrivé chez :',
              style: TextStyle(fontSize: 13, color: Color(0xFF6B7280)),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF5F7FA),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.person_outline,
                        size: 14,
                        color: Color(0xFF2979FF),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        livraison.nomClient,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: Color(0xFF1A1A2E),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on,
                          size: 14,
                          color: Color(0xFF2979FF),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            livraison.adresseDepart,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF6B7280),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on,
                          size: 14,
                          color: Color(0xFF2979FF),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            livraison.adresseArrivee,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF6B7280),
                            ),
                          ),
                        ),
                      ],
                    ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(
                        Icons.phone_rounded,
                        size: 14,
                        color: Color(0xFF43A047),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        livraison.telephone,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF6B7280),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFF2979FF).withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: const Color(0xFF2979FF).withValues(alpha: 0.2),
                ),
              ),
              child: Row(
                children: const [
                  Icon(
                    Icons.notifications_active_rounded,
                    size: 14,
                    color: Color(0xFF2979FF),
                  ),
                  SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Notification + SMS envoyé automatiquement au client.',
                      style: TextStyle(fontSize: 11, color: Color(0xFF2979FF)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.pop(context);
              setState(() => livraison.arriveeConfirmee = true);
              // TODO: Orange SMS API
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '📍 Arrivée confirmée — ${livraison.nomClient}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          const Icon(
                            Icons.notifications_active_rounded,
                            size: 12,
                            color: Colors.white70,
                          ),
                          const SizedBox(width: 4),
                          const Text(
                            'Notification ✓',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.white70,
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Icon(
                            Icons.sms_rounded,
                            size: 12,
                            color: Colors.white70,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'SMS → ${livraison.telephone}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: Colors.white70,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  backgroundColor: const Color(0xFF2979FF),
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  duration: const Duration(seconds: 4),
                ),
              );
            },
            icon: const Icon(Icons.location_on_rounded, size: 16),
            label: const Text('Confirmer'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2979FF),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Contacter client ─────────────────────────────────────────────────────
  // Corrigé : les boutons "Appeler" et "Message" ne faisaient que fermer
  // le menu (Navigator.pop) sans action réelle. Appeler lance maintenant
  // un vrai appel via url_launcher, Message navigue vers ChatScreen.
  Future<void> _appelerDepuisFiche(BuildContext sheetContext, Livraison livraison) async {
    final Uri uri = Uri(scheme: 'tel', path: livraison.telephone);
    Navigator.pop(sheetContext);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Impossible d'effectuer l'appel")),
      );
    }
  }

  void _messagerDepuisFiche(BuildContext sheetContext, Livraison livraison) {
    Navigator.pop(sheetContext);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatScreen(
          nomInterlocuteur: livraison.nomClient,
          interlocuteurDisponible: true,
        ),
      ),
    );
  }

  void _contacterClient(Livraison livraison) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: const Color(0xFF2979FF).withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.person,
                    color: Color(0xFF2979FF),
                    size: 26,
                  ),
                ),
                const SizedBox(width: 14),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _destinataires[livraison.id] ?? livraison.nomClient,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: Color(0xFF1A1A2E),
                      ),
                    ),
                    if (_destinataires[livraison.id] != null)
                      Text(
                        'Destinataire (commande de ${livraison.nomClient})',
                        style: const TextStyle(fontSize: 11, color: Color(0xFF6B7280)),
                      ),
                    Text(
                      livraison.telephone.isEmpty ? 'Numéro non renseigné' : livraison.telephone,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF6B7280),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => _appelerDepuisFiche(sheetCtx, livraison),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: BoxDecoration(
                        color: const Color(0xFF43A047),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.phone_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Appeler',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: GestureDetector(
                    onTap: () => _messagerDepuisFiche(sheetCtx, livraison),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: BoxDecoration(
                        color: const Color(0xFF2979FF),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.chat_bubble_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Message',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2979FF),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Colors.white,
            size: 20,
          ),
          onPressed: () => Navigator.maybePop(context),
        ),
        title: Text(
          widget.hideHeaders ? 'Livraisons en cours' : 'Mes Livraisons',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 17,
          ),
        ),
        bottom: widget.hideHeaders ? null : TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          labelStyle: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
          onTap: (index) => setState(() => _tabController.animateTo(index)),
          tabs: [
            const Tab(text: 'Tous'),
            Tab(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('À exécuter'),
                  const SizedBox(width: 4),
                  if (_livraisons
                      .where((l) => l.statut == 'en_attente')
                      .isNotEmpty)
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: const BoxDecoration(
                        color: Colors.orange,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '${_livraisons.where((l) => l.statut == 'en_attente').length}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Tab(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('En cours'),
                  const SizedBox(width: 4),
                  if (_livraisons
                      .where((l) => l.statut == 'en_cours')
                      .isNotEmpty)
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: const BoxDecoration(
                        color: Colors.white30,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '${_livraisons.where((l) => l.statut == 'en_cours').length}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const Tab(text: 'Historique'),
          ],
        ),
      ),
      body: Column(
        children: [
          if (!widget.hideHeaders) _buildStatsRapides(),
          if (!widget.hideHeaders) _buildFiltres(),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _livraisonsFiltrees.isEmpty
                ? _buildEmpty()
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _livraisonsFiltrees.length,
                    itemBuilder: (context, index) {
                      return _buildCarteLivraison(_livraisonsFiltrees[index]);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsRapides() {
    final terminees = _livraisons.where((l) => l.statut == 'termine' || l.statut == 'livre').length;
    final enCours = _livraisons.where((l) => l.statut == 'en_cours').length;
    final gainJour = _livraisons
        .where((l) => l.statut == 'termine' && l.date == 'Aujourd\'hui')
        .fold(0.0, (sum, l) => sum + l.montant);

    return Container(
      color: const Color(0xFF2979FF),
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Row(
        children: [
          _buildStat('$terminees', 'Terminées', Icons.check_circle_outline),
          _buildStat('$enCours', 'En cours', Icons.delivery_dining),
          _buildStat(
            '${gainJour.toInt()} F',
            'Gains/jour',
            Icons.account_balance_wallet_outlined,
          ),
        ],
      ),
    );
  }

  Widget _buildStat(String value, String label, IconData icon) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(icon, color: Colors.white, size: 20),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(color: Colors.white70, fontSize: 10),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFiltres() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'Urgence:',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                  color: Color(0xFF1A1A2E),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: ['Tous', 'Urgent', 'Normal', 'Pas pressé']
                        .map(
                          (f) => GestureDetector(
                            onTap: () => setState(() => _filtreUrgence = f),
                            child: Container(
                              margin: const EdgeInsets.only(right: 8),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: _filtreUrgence == f
                                    ? const Color(0xFF2979FF)
                                    : const Color(0xFFF0F0F0),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                f,
                                style: TextStyle(
                                  color: _filtreUrgence == f
                                      ? Colors.white
                                      : Colors.grey,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.route, size: 15, color: Color(0xFF43A047)),
              const SizedBox(width: 6),
              const Text(
                'Distance:',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                  color: Color(0xFF1A1A2E),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: ['Tous', '< 5 km', '5-10 km', '> 10 km']
                        .map(
                          (f) => GestureDetector(
                            onTap: () => setState(() => _filtreDistance = f),
                            child: Container(
                              margin: const EdgeInsets.only(right: 8),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: _filtreDistance == f
                                    ? const Color(0xFF43A047)
                                    : const Color(0xFFF0F0F0),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                f,
                                style: TextStyle(
                                  color: _filtreDistance == f
                                      ? Colors.white
                                      : Colors.grey,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCarteLivraison(Livraison livraison) {
    final ouvrable = _estDemandeService(livraison) && livraison.statut == 'en_cours';
    return GestureDetector(
      onTap: ouvrable ? () => _ouvrirMission(livraison) : null,
      child: _buildCarteContenu(livraison),
    );
  }

  Widget _buildCarteContenu(Livraison livraison) {
    final codeCollecte = _codeCollecteAffiche[livraison.id];
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: _couleurStatut(livraison.statut).withValues(alpha: 0.08),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(16),
              ),
            ),
            child: Row(
              children: [
                Text(
                  livraison.numeroCommande.isNotEmpty
                      ? livraison.numeroCommande
                      : livraison.id,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: Color(0xFF1A1A2E),
                  ),
                ),
                const SizedBox(width: 8),
                _buildBadgeUrgence(livraison.urgence),
                const Spacer(),
                _buildBadgeStatut(livraison.statut),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Client + date
                Row(
                  children: [
                    const Icon(
                      Icons.person_outline,
                      size: 16,
                      color: Color(0xFF2979FF),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      livraison.nomClient,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        color: Color(0xFF1A1A2E),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${livraison.date} ${livraison.heure}',
                      style: const TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Adresses
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Column(
                      children: [
                        const Icon(Icons.radio_button_checked, size: 14, color: Color(0xFF2979FF)),
                        Container(width: 2, height: 20, color: Colors.grey.shade300),
                        const Icon(Icons.location_on, size: 14, color: Color(0xFFE53935)),
                      ],
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            livraison.adresseDepart,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF1A1A2E),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            livraison.adresseArrivee,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF6B7280),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Distance + Temps
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF2979FF).withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.route,
                            size: 13,
                            color: Color(0xFF2979FF),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            livraison.distanceKm > 0
                                ? '${livraison.distanceKm.toStringAsFixed(1)} km'
                                : '— km',
                            style: const TextStyle(
                              fontSize: 11,
                              color: Color(0xFF2979FF),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.orange.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.access_time,
                            size: 13,
                            color: Colors.orange,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '~${livraison.tempsEstimeMin} min',
                            style: const TextStyle(
                              fontSize: 11,
                              color: Colors.orange,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Colis
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5F7FA),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.inventory_2_outlined,
                        size: 14,
                        color: Color(0xFF2979FF),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Colis: ${livraison.natureColis}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF1A1A2E),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                // Code à présenter au vendeur (marketplace). Les demandes de
                // service n'affichent jamais de code au livreur.
                if (codeCollecte != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0FDF4),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: const Color(0xFF86EFAC),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.vpn_key_rounded,
                          size: 14,
                          color: Color(0xFF16A34A),
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'Code récupération :',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF16A34A),
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDCFCE7),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            codeCollecte,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 2,
                              color: Color(0xFF15803D),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 12),

                // Montant
                Text(
                  '${livraison.montant.toInt()} FCFA',
                  style: const TextStyle(
                    color: Color(0xFF2979FF),
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 10),

                // ── Boutons selon statut ──
                _buildBoutonsAction(livraison),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBoutonsAction(Livraison livraison) {
    switch (livraison.statut) {
      // ── En attente / Prêt chez vendeur : Refuser + Accepter ──
      case 'en_attente':
      case 'acceptee':
      case 'en_attente_recuperation':
        return Row(
          children: [
            OutlinedButton(
              onPressed: () => _refuserLivraison(livraison),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Colors.red),
                foregroundColor: Colors.red,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text('Refuser', style: TextStyle(fontSize: 11)),
            ),
            const SizedBox(width: 6),
            ElevatedButton(
              onPressed: () => _accepterLivraison(livraison),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF43A047),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text('Accepter', style: TextStyle(fontSize: 11)),
            ),
          ],
        );

      // ── En cours : Confirmer arrivée + Contacter + Livré ──
      case 'en_cours':
        if (_estDemandeService(livraison)) {
          return _buildBoutonsDemandeService(livraison);
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!livraison.arriveeConfirmee)
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  ElevatedButton.icon(
                    onPressed: () => _confirmerArrivee(livraison),
                    icon: const Icon(Icons.location_on_rounded, size: 12),
                    label: const Text(
                      'Arrivée',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF7C4DFF),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 7,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  OutlinedButton.icon(
                    onPressed: () => _contacterClient(livraison),
                    icon: const Icon(Icons.phone_rounded, size: 12),
                    label: const Text(
                      'Contacter',
                      style: TextStyle(fontSize: 11),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Color(0xFF2979FF)),
                      foregroundColor: const Color(0xFF2979FF),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 7,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  ElevatedButton.icon(
                    onPressed: () => _marquerLivre(livraison),
                    icon: const Icon(Icons.check_rounded, size: 12),
                    label: const Text('Livré', style: TextStyle(fontSize: 11)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF43A047),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 7,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ],
              )
            else
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF7C4DFF).withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: const Color(0xFF7C4DFF).withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        Icon(
                          Icons.check_circle_rounded,
                          size: 12,
                          color: Color(0xFF7C4DFF),
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Arrivée confirmée ✓',
                          style: TextStyle(
                            fontSize: 10,
                            color: Color(0xFF7C4DFF),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  OutlinedButton.icon(
                    onPressed: () => _contacterClient(livraison),
                    icon: const Icon(Icons.phone_rounded, size: 12),
                    label: const Text(
                      'Contacter',
                      style: TextStyle(fontSize: 11),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Color(0xFF2979FF)),
                      foregroundColor: const Color(0xFF2979FF),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 7,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  ElevatedButton.icon(
                    onPressed: () => _marquerLivre(livraison),
                    icon: const Icon(Icons.check_rounded, size: 12),
                    label: const Text('Livré', style: TextStyle(fontSize: 11)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF43A047),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 7,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ],
              ),
          ],
        );

      // ── Terminé / Annulé : Voir détails ──
      default:
        return OutlinedButton(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => DetailLivraisonScreen(livraison: livraison),
            ),
          ),
          style: OutlinedButton.styleFrom(
            side: const BorderSide(color: Color(0xFF2979FF)),
            foregroundColor: const Color(0xFF2979FF),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          child: const Text('Voir détails', style: TextStyle(fontSize: 12)),
        );
    }
  }

  /// Demande de service en cours : un seul bouton, qui indique l'étape suivante
  /// et ouvre la mission (saisie du code de collecte puis de livraison).
  Widget _buildBoutonsDemandeService(Livraison livraison) {
    final infos = _demandesService[livraison.id] ?? const {};
    final paye = infos['paiement_statut'] == 'paye';
    final collecte = infos['code_collecte_verifie'] == true;
    final boutique = infos['boutique'] == true;

    final String libelle;
    final IconData icone;
    final Color couleur;
    if (!paye) {
      libelle = 'Attente paiement client';
      icone = Icons.hourglass_top_rounded;
      couleur = Colors.orange;
    } else if (!collecte && boutique) {
      libelle = 'Aller à la boutique';
      icone = Icons.storefront_rounded;
      couleur = const Color(0xFF7C4DFF);
    } else if (!collecte) {
      libelle = 'Saisir code collecte';
      icone = Icons.key_rounded;
      couleur = const Color(0xFF7C4DFF);
    } else {
      libelle = 'Saisir code livraison';
      icone = Icons.lock_open_rounded;
      couleur = const Color(0xFF43A047);
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        OutlinedButton.icon(
          onPressed: () => _contacterClient(livraison),
          icon: const Icon(Icons.phone_rounded, size: 12),
          label: const Text('Contacter', style: TextStyle(fontSize: 11)),
          style: OutlinedButton.styleFrom(
            side: const BorderSide(color: Color(0xFF2979FF)),
            foregroundColor: const Color(0xFF2979FF),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
        ),
        const SizedBox(width: 6),
        ElevatedButton.icon(
          onPressed: () => _ouvrirMission(livraison),
          icon: Icon(icone, size: 12),
          label: Text(libelle,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
          style: ElevatedButton.styleFrom(
            backgroundColor: couleur,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
        ),
      ],
    );
  }

  Widget _buildBadgeUrgence(String urgence) {
    Color color;
    String label;
    switch (urgence) {
      case 'urgent':
        color = Colors.red;
        label = '🔴 Urgent';
        break;
      case 'normal':
        color = Colors.orange;
        label = '🟡 Normal';
        break;
      default:
        color = Colors.green;
        label = '🟢 Pas pressé';
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildBadgeStatut(String statut) {
    Color color = _couleurStatut(statut);
    String label;
    switch (statut) {
      case 'en_attente':
        label = '⏳ En attente';
        break;
      case 'acceptee':
        label = '👍 Vendeur a accepté';
        break;
      case 'en_attente_recuperation':
        label = '📦 Prêt à récupérer';
        break;
      case 'en_cours':
        label = '🚴 En cours';
        break;
      case 'termine':
      case 'livre':
        label = '✅ Terminé';
        break;
      case 'refuse':
        label = '❌ Refusé';
        break;
      default:
        label = '❌ Annulé';
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Color _couleurStatut(String statut) {
    switch (statut) {
      case 'en_attente':
        return Colors.orange;
      case 'acceptee':
      case 'en_attente_recuperation':
        return const Color(0xFF6366F1);
      case 'en_cours':
        return const Color(0xFF2979FF);
      case 'termine':
      case 'livre':
        return const Color(0xFF43A047);
      default:
        return Colors.red;
    }
  }

  Widget _buildEmpty() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.delivery_dining, size: 60, color: Colors.grey),
          SizedBox(height: 12),
          Text(
            'Aucune livraison trouvée',
            style: TextStyle(color: Colors.grey, fontSize: 15),
          ),
        ],
      ),
    );
  }
}