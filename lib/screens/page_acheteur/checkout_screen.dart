import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../Backend/notification_repository.dart';
import '../../Backend/notification_triggers.dart';
import '../../Backend/notification_model.dart';
import '../../services/supabase_service.dart';
import 'panier_screen.dart' show globalCartItems;
import 'receipt_screen.dart';
import 'suivi_commande_screen.dart';
import 'package:flutter/services.dart';
import '../page_livreur/profil_public_livreur_screen.dart';

// ─── Modèle article caisse ───────────────────────────────────────────────────

class CheckoutItem {
  final String name;
  final String detail;
  final int price;
  final int quantity;
  final IconData icon;
  final String? imageUrl;
  final String? productId; // ID Supabase pour décrémenter le stock
  final String? shopId; // ID Supabase de la boutique

  const CheckoutItem({
    required this.name,
    required this.detail,
    required this.price,
    required this.quantity,
    required this.icon,
    this.imageUrl,
    this.productId,
    this.shopId,
  });
}

// ─── Modèle Livreur ───────────────────────────────────────────────────────────

class Livreur {
  final String id;
  final String nom;
  final String email;
  final String telephone;
  final String biographie;
  final double noteClients;
  final double noteApp;
  final double tauxSatisfaction;
  final int totalLivraisons;
  final double distanceTotale;
  final bool disponible;
  final String zone;
  final String tempsEstime;

  const Livreur({
    required this.id,
    required this.nom,
    required this.email,
    required this.telephone,
    required this.biographie,
    required this.noteClients,
    required this.noteApp,
    required this.tauxSatisfaction,
    required this.totalLivraisons,
    required this.distanceTotale,
    required this.disponible,
    required this.zone,
    required this.tempsEstime,
  });
}

// ─── Écran principal ─────────────────────────────────────────────────────────

class CheckoutScreen extends StatefulWidget {
  final List<CheckoutItem> items;
  final int subTotal;
  final int discount;
  final int total;
  final String? livreurId;
  final String? livreurNom;
  final String? adresseLivraison;
  final String? nomRecepteur;
  final String? telRecepteur;
  final String? acheteurNom;
  final String? acheteurTel;
  final String? shopId;
  final String? adresseDepart;
  final double? distanceKm;
  /// true = l'acheteur récupère lui-même la commande à la boutique (pas de livreur)
  final bool retraitEnBoutique;

  const CheckoutScreen({
    super.key,
    required this.items,
    required this.subTotal,
    required this.discount,
    required this.total,
    this.livreurId,
    this.livreurNom,
    this.adresseLivraison,
    this.nomRecepteur,
    this.telRecepteur,
    this.acheteurNom,
    this.acheteurTel,
    this.shopId,
    this.adresseDepart,
    this.distanceKm,
    this.retraitEnBoutique = false,
  });

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  static const _blue = Color(0xFF2196F3);
  static const _teal = Color(0xFF00BFA5);
  static const _textDark = Color(0xFF1A1A1E);
  static const _textGrey = Color(0xFF6B7280);
  static const _bgLight = Color(0xFFF4F7FB);
  static const _green = Color(0xFF43A047);

  // Étapes : 0=Livraison, 1=Livreur, 2=Paiement, 3=Récapitulatif
  int _currentStep = 0;
  List<Livreur> _livreurs = [];

  @override
  void initState() {
    super.initState();
    _currentStep = 0;
    _chargerLivreursReal();
    if (widget.livreurId != null) {
      _selectedLivreurId = widget.livreurId;
    }
    if (widget.nomRecepteur != null) _nomController.text = widget.nomRecepteur!;
    if (widget.telRecepteur != null)
      _telephoneController.text = widget.telRecepteur!;
    if (widget.adresseLivraison != null)
      _adresseController.text = widget.adresseLivraison!;
  }

  Future<void> _chargerLivreursReal() async {
    try {
      final list = await SupabaseService.fetchLivreurs();
      if (list.isNotEmpty) {
        final List<Livreur> loaded = [];
        for (int i = 0; i < list.length; i++) {
          final profile = list[i];
          final profileId = profile['id'] as String? ?? 'L_real_$i';
          final first = profile['first_name'] as String? ?? '';
          final last = profile['last_name'] as String? ?? '';
          final fullName = '$first $last'.trim();
          final nom = fullName.isNotEmpty ? fullName : 'Livreur ${i + 1}';

          final biographie =
              profile['profession'] as String? ??
              'Livreur professionnel GoDeliver.';
          final disponible = profile['is_active'] as bool? ?? true;
          final zone = profile['city'] as String? ?? 'Ouagadougou';
          final phone = profile['phone'] as String? ?? '';
          final email = profile['email'] as String? ?? '';
          // Vraies statistiques (avant : valeurs inventées selon la position dans la liste)
          final note = (profile['note_moyenne'] as num?)?.toDouble() ?? 0.0;
          final missions = (profile['total_missions'] as num?)?.toInt() ?? 0;

          loaded.add(
            Livreur(
              id: profileId,
              nom: nom,
              email: email,
              telephone: phone,
              biographie: biographie,
              noteClients: note,
              noteApp: note,
              tauxSatisfaction: 0,
              totalLivraisons: missions,
              distanceTotale: 0,
              disponible: disponible,
              zone: zone,
              tempsEstime: disponible ? '—' : 'Indisponible',
            ),
          );
        }
        if (mounted) {
          setState(() {
            _livreurs = loaded;
          });
        }
      }
    } catch (e) {
      print('Erreur chargement livreurs reels dans checkout: $e');
    }
  }

  final _nomController = TextEditingController();
  final _adresseController = TextEditingController();
  final _villeController = TextEditingController();
  final _telephoneController = TextEditingController();
  final _mobileController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  int _selectedPayment = 0;
  int _selectedDelivery = 0; // 0=express, 1=standard
  String? _selectedLivreurId;
  bool _isPlacingOrder = false;
  bool _retraitEnPersonne = false;

  String _livreurRecherche = '';
  final _livreurRechercheController = TextEditingController();

  // ─── Données livreurs ──────────────────────────────────────────────────────


  List<Livreur> get _livreursFiltres {
    final q = _livreurRecherche.toLowerCase();
    return _livreurs.where((l) {
      return l.nom.toLowerCase().contains(q) ||
          l.zone.toLowerCase().contains(q);
    }).toList();
  }

  /// Livreur choisi dans le panier. Avant : si l'id n'était pas dans la liste,
  /// le PREMIER livreur de la liste s'affichait à sa place.
  Livreur? get _livreurChoisi {
    if (widget.retraitEnBoutique || _selectedLivreurId == null) return null;
    for (final l in _livreurs) {
      if (l.id == _selectedLivreurId) return l;
    }
    if (widget.livreurNom == null) return null;
    return Livreur(
      id: _selectedLivreurId!, nom: widget.livreurNom!, email: '', telephone: '',
      biographie: '', noteClients: 0, noteApp: 0, tauxSatisfaction: 0,
      totalLivraisons: 0, distanceTotale: 0, disponible: true, zone: '', tempsEstime: '—',
    );
  }

  static final _uuid = RegExp(
      r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$');

  // ─── Logique ───────────────────────────────────────────────────────────────

  // Le panier a DÉJÀ ajouté les frais du livreur dans widget.total.
  // Avant : +1 500 FCFA « express » étaient rajoutés ici → frais comptés deux fois.
  int get _deliveryFee => widget.retraitEnBoutique
      ? 0
      : (widget.total - (widget.subTotal - widget.discount)).clamp(0, 1 << 31);
  int get _grandTotal => widget.subTotal - widget.discount + _deliveryFee;

  List<String> get _paymentLabels => [
        'Mobile Money',
        'Carte bancaire',
        widget.retraitEnBoutique ? 'Espèces en boutique' : 'Espèces à la livraison',
      ];
  // 4 étapes maintenant
  static const _totalSteps = 2;

  String _formatPrice(num amount) {
    final str = amount.toInt().toString();
    final buffer = StringBuffer();
    final mod = str.length % 3;
    for (int i = 0; i < str.length; i++) {
      if (i != 0 && (i - mod) % 3 == 0) buffer.write('\u202F');
      buffer.write(str[i]);
    }
    return '${buffer.toString()} FCFA';
  }

  void _nextStep() {
    // Vérifier numéro mobile money si sélectionné
    if (_currentStep == 0 &&
        widget.retraitEnBoutique &&
        _selectedPayment == 0 &&
        _mobileController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Entrez votre numéro Mobile Money'),
          backgroundColor: Colors.red.shade400,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    if (_currentStep < _totalSteps - 1) setState(() => _currentStep++);
  }

  void _prevStep() {
    if (_currentStep > 0) setState(() => _currentStep--);
  }

  Future<void> _placeOrder() async {
    if (_isPlacingOrder) return; // évite les doubles commandes (double tap)
    setState(() => _isPlacingOrder = true);

    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) {
      setState(() => _isPlacingOrder = false);
      _erreur('Utilisateur non authentifié. Veuillez vous reconnecter.');
      return;
    }

    // Seul un vrai livreur (identifiant Supabase) peut être assigné
    final livreurChoisi = widget.retraitEnBoutique ? null : (_selectedLivreurId ?? widget.livreurId);
    final livreurCible = (livreurChoisi != null && _uuid.hasMatch(livreurChoisi)) ? livreurChoisi : null;

    // ─── Boutique et vendeur ─────────────────────────────────────────────
    String? resolvedShopId = widget.shopId;
    if (resolvedShopId == null || resolvedShopId.isEmpty) {
      for (final it in widget.items) {
        if (it.shopId != null && it.shopId!.isNotEmpty) {
          resolvedShopId = it.shopId;
          break;
        }
      }
    }
    if (resolvedShopId == null || resolvedShopId.isEmpty) {
      for (final it in widget.items) {
        if (it.productId == null || it.productId!.isEmpty) continue;
        try {
          final pRow = await SupabaseService.client
              .from('products').select('shop_id').eq('id', it.productId!).maybeSingle();
          if (pRow?['shop_id'] != null) {
            resolvedShopId = pRow!['shop_id'].toString();
            break;
          }
        } catch (_) {}
      }
    }

    String? resolvedVendeurId;
    String nomBoutique = 'Boutique GoDeliver';
    String? adresseBoutique;
    if (resolvedShopId != null && resolvedShopId.isNotEmpty) {
      try {
        final shopRow = await SupabaseService.client
            .from('shops').select('*').eq('id', resolvedShopId).maybeSingle();
        resolvedVendeurId = shopRow?['owner_id']?.toString();
        final n = (shopRow?['name'] ?? shopRow?['nom'] ?? shopRow?['shop_name'])?.toString();
        if (n != null && n.isNotEmpty) nomBoutique = n;
        final a = (shopRow?['address'] ?? shopRow?['adresse'] ?? shopRow?['location'])?.toString();
        if (a != null && a.isNotEmpty) adresseBoutique = a;
      } catch (_) {}
    }

    // ─── Création de la commande (sans aucun code : le serveur les génère) ─
    String orderId;
    try {
      final result = await SupabaseService.createOrder({
        'acheteur_id': userId,
        'acheteur_nom': widget.acheteurNom ?? 'Acheteur',
        'acheteur_tel': widget.acheteurTel ?? '',
        'livreur_id': livreurCible,
        if (livreurCible != null) 'livreur_nom': widget.livreurNom ?? 'Livreur',
        'nature_colis': widget.items.map((i) => '${i.quantity}x ${i.name}').join(', '),
        'articles': widget.items
            .map((i) => {
                  'name': i.name,
                  'quantity': i.quantity,
                  'price': i.price,
                  if (i.imageUrl != null && i.imageUrl!.isNotEmpty)
                    'image_url': i.imageUrl,
                  if (i.imageUrl != null && i.imageUrl!.isNotEmpty)
                    'imageUrl': i.imageUrl,
                  if (i.productId != null) 'product_id': i.productId,
                  if (i.productId != null) 'productId': i.productId,
                  if (i.shopId != null || resolvedShopId != null)
                    'shop_id': i.shopId ?? resolvedShopId,
                })
            .toList(),
        'montant': _grandTotal,
        'montant_total': _grandTotal,
        'frais_livraison': _deliveryFee,
        'adresse_depart': adresseBoutique ?? widget.adresseDepart ?? nomBoutique,
        'adresse_arrivee': widget.retraitEnBoutique
            ? 'Retrait en boutique'
            : (widget.adresseLivraison ?? 'Ouagadougou'),
        // 'retrait_boutique' : invisible pour les livreurs (pas une demande ouverte)
        'statut': widget.retraitEnBoutique ? 'retrait_boutique' : 'en_attente',
        if (resolvedShopId != null) 'nom_boutique': resolvedShopId,
        // Livraison : l'acheteur paiera quand le livreur aura accepté.
        // L'argent reste chez GoDeliver jusqu'au code de livraison.
        if (!widget.retraitEnBoutique) 'paiement_statut': 'en_attente',
        // Distance boutique → adresse (affichée au livreur avant d'accepter)
        if (!widget.retraitEnBoutique && widget.distanceKm != null)
          'distance_km': double.parse(widget.distanceKm!.toStringAsFixed(2)),
        // Personne qui reçoit le colis (l'acheteur ou une autre personne)
        if (!widget.retraitEnBoutique && (widget.nomRecepteur ?? '').trim().isNotEmpty)
          'nom_destinataire': widget.nomRecepteur!.trim(),
        if (!widget.retraitEnBoutique && (widget.telRecepteur ?? '').trim().isNotEmpty)
          'tel_destinataire': widget.telRecepteur!.trim(),
      });
      orderId = result['id'].toString();
    } catch (e) {
      debugPrint('❌ Erreur création commande: $e');
      if (mounted) setState(() => _isPlacingOrder = false);
      _erreur('La commande n\'a pas pu être créée : $e');
      return;
    }

    // À partir d'ici la commande EXISTE : aucune erreur secondaire ne doit
    // faire croire à l'acheteur qu'elle a échoué (il recommanderait en double).

    if (!widget.retraitEnBoutique) {
      await _apresCommandeLivraison(orderId, livreurCible);
      return;
    }

    // ─── Codes de sécurité générés par le serveur ────────────────────────
    Map<String, String>? codes;
    for (var essai = 0; essai < 2 && codes == null; essai++) {
      try {
        codes = await SupabaseService.codesCommande(orderId);
      } catch (e) {
        debugPrint('⚠️ Génération des codes (essai ${essai + 1}) : $e');
      }
    }

    // ─── Notifications (non bloquantes) ──────────────────────────────────
    final montantTxt = _formatPrice(_grandTotal);
    if (resolvedVendeurId != null && resolvedVendeurId.isNotEmpty) {
      try {
        await NotificationRepository.envoyer(
          userId: resolvedVendeurId,
          titre: widget.retraitEnBoutique
              ? 'Commande à préparer (retrait en boutique) 🛍️'
              : 'Nouvelle commande reçue ! 🛍️',
          corps: 'Une commande de $montantTxt (${codes?['numero_commande'] ?? '#${orderId.substring(0, 8.clamp(0, orderId.length))}'}) a été passée pour vos produits.',
          type: NotifType.nouvelleDemande,
          referenceId: orderId,
        );
      } catch (e) {
        debugPrint('⚠️ Notification vendeur: $e');
      }
    }

    // ─── Notification de confirmation à l'acheteur ────────────────────────
    try {
      final numCmd = codes?['numero_commande'] ?? 'GD-${orderId.substring(0, 8.clamp(0, orderId.length)).toUpperCase()}';
      await NotificationRepository.envoyer(
        userId: userId,
        titre: 'Commande enregistrée avec succès 🎉',
        corps: widget.retraitEnBoutique
            ? 'Votre commande $numCmd ($montantTxt) est transmise à la boutique pour préparation.'
            : 'Votre commande $numCmd ($montantTxt) a été transmise. En attente d\'un livreur.',
        type: NotifType.nouvelleCommande,
        referenceId: orderId,
      );
    } catch (e) {
      debugPrint('⚠️ Notification confirmation acheteur: $e');
    }
    if (!widget.retraitEnBoutique) {
      try {
        if (livreurCible != null) {
          await NotificationRepository.envoyer(
            userId: livreurCible,
            titre: 'Nouvelle demande de livraison 📦',
            corps: 'Une nouvelle demande vous a été assignée. Adresse: ${widget.adresseLivraison ?? 'Non spécifiée'}',
            type: NotifType.nouvelleDemande,
            referenceId: orderId,
          );
        } else {
          await NotificationTriggers.nouvelleDemande(
            orderId: orderId,
            adresse: widget.adresseLivraison ?? 'Ouagadougou',
            montant: _grandTotal.toString(),
            vendeurId: resolvedVendeurId,
          );
        }
      } catch (e) {
        debugPrint('⚠️ Notification livreur: $e');
      }
    }

    // ─── Stock (non bloquant) ────────────────────────────────────────────
    for (final item in widget.items) {
      if (item.productId == null) continue;
      try {
        await SupabaseService.decrementStock(item.productId!, item.quantity);
      } catch (e) {
        debugPrint('⚠️ Stock ${item.name}: $e');
      }
    }

    globalCartItems.clear();
    if (!mounted) return;
    setState(() => _isPlacingOrder = false);

    final receipt = ReceiptData(
      numeroCommande: codes?['numero_commande'] ??
          'GD-${orderId.substring(0, 8.clamp(0, orderId.length)).toUpperCase()}',
      codePIN: codes?['code_collecte'] ?? '',
      codeReception: widget.retraitEnBoutique ? '' : (codes?['code_livraison'] ?? ''),
      retraitEnBoutique: widget.retraitEnBoutique,
      heuresPaiement: DateTime.now(),
      acheteurNom: widget.acheteurNom ?? 'Acheteur',
      acheteurTel: widget.acheteurTel ?? '-',
      boutique: nomBoutique,
      livreurNom: widget.retraitEnBoutique
          ? 'Aucun (retrait en boutique)'
          : (widget.livreurNom ?? 'Livreur assigné'),
      adresseLivraison: widget.retraitEnBoutique
          ? (adresseBoutique ?? nomBoutique)
          : (widget.adresseLivraison ?? 'Ouagadougou'),
      modePaiement: _paymentLabels[_selectedPayment],
      articles: widget.items
          .map((i) => ReceiptItem(nom: i.name, detail: i.detail, prix: i.price, quantite: i.quantity))
          .toList(),
      sousTotal: widget.subTotal,
      remise: widget.discount,
      fraisLivraison: _deliveryFee,
      total: _grandTotal,
    );

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => ReceiptScreen(data: receipt)),
    );
  }

  /// Commande livrée : pas de codes, pas de stock, pas de vendeur prévenu
  /// tant que l'acheteur n'a pas payé. Le serveur s'en charge au paiement.
  Future<void> _apresCommandeLivraison(String orderId, String? livreurCible) async {
    try {
      if (livreurCible != null) {
        await NotificationRepository.envoyer(
          userId: livreurCible,
          titre: 'Nouvelle course boutique 📦',
          corps: 'Une commande vous est proposée. Livraison : ${widget.adresseLivraison ?? 'Non spécifiée'}. '
              'Acceptez-la : le client paiera ensuite.',
          type: NotifType.nouvelleDemande,
          referenceId: orderId,
        );
      } else {
        await NotificationTriggers.nouvelleDemande(
          orderId: orderId,
          adresse: widget.adresseLivraison ?? 'Ouagadougou',
          montant: _grandTotal.toString(),
          vendeurId: null,
        );
      }
    } catch (e) {
      debugPrint('⚠️ Notification livreur: $e');
    }

    globalCartItems.clear();
    if (!mounted) return;
    setState(() => _isPlacingOrder = false);
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => SuiviCommandeScreen(livraisonId: orderId)),
    );
  }

  void _erreur(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(message),
      backgroundColor: Colors.red.shade700,
      duration: const Duration(seconds: 8),
      behavior: SnackBarBehavior.floating,
    ));
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: const BoxDecoration(
                  color: Color(0xFFE8F5E9),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check_rounded, color: _green, size: 40),
              ),
              const SizedBox(height: 20),
              const Text(
                'Commande confirmée !',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: _textDark,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _livreurChoisi != null
                    ? '${_livreurChoisi!.nom} prend en charge votre livraison. Vous recevrez un SMS de confirmation.'
                    : 'Vous recevrez une confirmation par SMS.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  color: _textGrey,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    Navigator.of(context).popUntil((route) => route.isFirst);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _blue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text(
                    "Retour à l'accueil",
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: _textDark),
          onPressed: () =>
              _currentStep > 0 ? _prevStep() : Navigator.pop(context),
        ),
        title: const Text(
          'Passer à la caisse',
          style: TextStyle(
            color: _textDark,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          _buildStepIndicator(),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              physics: const BouncingScrollPhysics(),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 280),
                transitionBuilder: (child, anim) => FadeTransition(
                  opacity: anim,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0.04, 0),
                      end: Offset.zero,
                    ).animate(anim),
                    child: child,
                  ),
                ),
                child: _buildCurrentStep(),
              ),
            ),
          ),
          _buildBottomBar(),
        ],
      ),
    );
  }

  // ── Indicateur d'étapes ────────────────────────────────────────────────────

  Widget _buildStepIndicator() {
    final steps = ['Paiement', 'Résumé'];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(color: Colors.grey.withValues(alpha: 0.12)),
        ),
      ),
      child: Row(
        children: List.generate(steps.length * 2 - 1, (i) {
          if (i.isOdd) {
            final isCompleted = _currentStep > i ~/ 2;
            return Expanded(
              child: Container(
                height: 2,
                color: isCompleted ? _blue : const Color(0xFFE5E7EB),
              ),
            );
          }
          final idx = i ~/ 2;
          final isActive = idx == _currentStep;
          final isDone = idx < _currentStep;
          return Column(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: isDone
                      ? _blue
                      : isActive
                      ? _blue.withValues(alpha: 0.12)
                      : const Color(0xFFF3F4F6),
                  shape: BoxShape.circle,
                  border: isActive ? Border.all(color: _blue, width: 2) : null,
                ),
                child: Center(
                  child: isDone
                      ? const Icon(
                          Icons.check_rounded,
                          color: Colors.white,
                          size: 15,
                        )
                      : Text(
                          '${idx + 1}',
                          style: TextStyle(
                            color: isActive ? _blue : _textGrey,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                steps[idx],
                style: TextStyle(
                  fontSize: 10,
                  color: isActive || isDone ? _blue : _textGrey,
                  fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ],
          );
        }),
      ),
    );
  }

  // ── Contenu de l'étape ─────────────────────────────────────────────────────

  Widget _buildCurrentStep() {
    switch (_currentStep) {
      case 0:
        return _buildPaymentStep();
      case 1:
        return _buildSummaryStep();
      case 2:
        return _buildPaymentStep();
      case 3:
        return _buildSummaryStep();
      default:
        return const SizedBox.shrink();
    }
  }

  // ── Étape 1 : Livraison ────────────────────────────────────────────────────

  Widget _buildDeliveryStep() {
    return Form(
      key: _formKey,
      child: Column(
        key: const ValueKey('delivery'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Choix retrait / livraison ──
          _sectionTitle(Icons.storefront_outlined, 'Mode de reception'),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: GestureDetector(
              onTap: () => setState(() => _retraitEnPersonne = false),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: !_retraitEnPersonne ? _blue.withOpacity(0.08) : Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: !_retraitEnPersonne ? _blue : Colors.grey.shade300, width: !_retraitEnPersonne ? 2 : 1)),
                child: Column(children: [
                  Icon(Icons.delivery_dining_rounded, color: !_retraitEnPersonne ? _blue : Colors.grey, size: 28),
                  const SizedBox(height: 6),
                  Text('Se faire livrer', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: !_retraitEnPersonne ? _blue : Colors.grey)),
                ])))),
            const SizedBox(width: 12),
            Expanded(child: GestureDetector(
              onTap: () => setState(() => _retraitEnPersonne = true),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _retraitEnPersonne ? const Color(0xFF00897B).withOpacity(0.08) : Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _retraitEnPersonne ? const Color(0xFF00897B) : Colors.grey.shade300, width: _retraitEnPersonne ? 2 : 1)),
                child: Column(children: [
                  Icon(Icons.store_rounded, color: _retraitEnPersonne ? const Color(0xFF00897B) : Colors.grey, size: 28),
                  const SizedBox(height: 6),
                  Text('Retrait en boutique', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: _retraitEnPersonne ? const Color(0xFF00897B) : Colors.grey)),
                ])))),
          ]),
          const SizedBox(height: 16),
          if (_retraitEnPersonne)
            Container(padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: const Color(0xFF00897B).withOpacity(0.06), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFF00897B).withOpacity(0.2))),
              child: Row(children: [
                const Icon(Icons.info_outline_rounded, color: Color(0xFF00897B), size: 18),
                const SizedBox(width: 10),
                const Expanded(child: Text('Recuperez votre commande directement a la boutique. Presentez votre code a la caisse.', style: TextStyle(fontSize: 12, color: Color(0xFF00897B)))),
              ])),
          if (!_retraitEnPersonne) ...[
          _sectionTitle(Icons.location_on_outlined, 'Adresse de livraison'),
          const SizedBox(height: 16),
          _buildField(
            controller: _nomController,
            label: 'Nom complet',
            hint: 'Ex. KOURAOGO Ibrahim',
            icon: Icons.person_outline_rounded,
            validator: (v) =>
                (v == null || v.isEmpty) ? 'Champ obligatoire' : null,
          ),
          const SizedBox(height: 14),
          _buildField(
            controller: _telephoneController,
            label: 'Téléphone',
            hint: 'Ex. 67 56 71 84',
            icon: Icons.phone_outlined,
            keyboardType: TextInputType.phone,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            validator: (v) =>
                (v == null || v.length < 8) ? 'Numéro invalide' : null,
          ),
          const SizedBox(height: 14),
          _buildField(
            controller: _adresseController,
            label: 'Adresse',
            hint: 'Secteur, quartier, rue...',
            icon: Icons.home_outlined,
            validator: (v) =>
                (v == null || v.isEmpty) ? 'Champ obligatoire' : null,
          ),
          const SizedBox(height: 14),
          _buildField(
            controller: _villeController,
            label: 'Ville',
            hint: 'Ex. Ouagadougou',
            icon: Icons.location_city_outlined,
            validator: (v) =>
                (v == null || v.isEmpty) ? 'Champ obligatoire' : null,
          ),
          const SizedBox(height: 24),
          _sectionTitle(Icons.local_shipping_outlined, 'Mode de livraison'),
          const SizedBox(height: 12),
          _buildDeliveryOption(
            index: 0,
            icon: Icons.flash_on_rounded,
            title: 'Livraison express',
            subtitle: "Aujourd'hui entre 14h – 18h",
            priceLabel: '1 500 FCFA',
          ),
          const SizedBox(height: 10),
          _buildDeliveryOption(
            index: 1,
            icon: Icons.schedule_rounded,
            title: 'Livraison standard',
            subtitle: '2 à 3 jours ouvrés',
            priceLabel: 'Gratuit',
          ),
          const SizedBox(height: 24),
          ],
        ],
      ),
    );
  }

  Widget _buildDeliveryOption({
    required int index,
    required IconData icon,
    required String title,
    required String subtitle,
    required String priceLabel,
  }) {
    final sel = _selectedDelivery == index;
    return GestureDetector(
      onTap: () => setState(() => _selectedDelivery = index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: sel ? _blue.withValues(alpha: 0.05) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: sel ? _blue : const Color(0xFFE5E7EB),
            width: sel ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: sel
                    ? _blue.withValues(alpha: 0.1)
                    : const Color(0xFFF3F4F6),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: sel ? _blue : _textGrey, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: _textDark,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(fontSize: 12, color: _textGrey),
                  ),
                ],
              ),
            ),
            Text(
              priceLabel,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: priceLabel == 'Gratuit' ? _green : _blue,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Étape 2 : Choix du livreur ─────────────────────────────────────────────

  Widget _buildLivreurStep() {
    final disponibles = _livreurs.where((l) => l.disponible).length;

    return Column(
      key: const ValueKey('livreur'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // En-tête info
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                _blue.withValues(alpha: 0.08),
                _teal.withValues(alpha: 0.05),
              ],
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _blue.withValues(alpha: 0.15)),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: _blue.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.delivery_dining,
                  color: _blue,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Choisissez votre livreur',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: _textDark,
                      ),
                    ),
                    Text(
                      '$disponibles livreurs disponibles près de vous',
                      style: const TextStyle(fontSize: 12, color: _textGrey),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Barre de recherche
        Container(
          decoration: BoxDecoration(
            color: _bgLight,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE5E7EB)),
          ),
          child: TextField(
            controller: _livreurRechercheController,
            onChanged: (v) => setState(() => _livreurRecherche = v),
            style: const TextStyle(fontSize: 14, color: _textDark),
            decoration: const InputDecoration(
              hintText: 'Rechercher par nom ou zone...',
              hintStyle: TextStyle(color: _textGrey, fontSize: 13),
              prefixIcon: Icon(Icons.search, color: _textGrey, size: 20),
              border: InputBorder.none,
              contentPadding: EdgeInsets.symmetric(vertical: 13, horizontal: 4),
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Liste livreurs
        ..._livreursFiltres.map((livreur) => _buildLivreurCard(livreur)),

        if (_livreursFiltres.isEmpty)
          Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                children: [
                  Icon(
                    Icons.people_outline,
                    size: 48,
                    color: _textGrey.withValues(alpha: 0.5),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Aucun livreur trouvé',
                    style: TextStyle(color: _textGrey),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildLivreurCard(Livreur livreur) {
    final isSel = _selectedLivreurId == livreur.id;
    final isDisponible = livreur.disponible;

    return GestureDetector(
      onTap: isDisponible
          ? () => setState(() => _selectedLivreurId = livreur.id)
          : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: isSel
              ? _blue.withValues(alpha: 0.04)
              : isDisponible
              ? Colors.white
              : const Color(0xFFFAFAFA),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSel
                ? _blue
                : isDisponible
                ? const Color(0xFFE5E7EB)
                : const Color(0xFFEEEEEE),
            width: isSel ? 2 : 1,
          ),
          boxShadow: isSel
              ? [
                  BoxShadow(
                    color: _blue.withValues(alpha: 0.1),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              // Avatar + badge disponibilité
              Stack(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isDisponible
                          ? _blue.withValues(alpha: 0.1)
                          : Colors.grey.withValues(alpha: 0.1),
                      border: Border.all(
                        color: isDisponible
                            ? _blue.withValues(alpha: 0.3)
                            : Colors.grey.withValues(alpha: 0.3),
                        width: 2,
                      ),
                    ),
                    child: Icon(
                      Icons.person,
                      color: isDisponible ? _blue : Colors.grey,
                      size: 26,
                    ),
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(
                        color: isDisponible ? _green : Colors.red,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 12),

              // Infos
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          livreur.nom,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: isDisponible ? _textDark : _textGrey,
                          ),
                        ),
                        if (!isDisponible) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.red.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'Occupé',
                              style: TextStyle(
                                fontSize: 9,
                                color: Colors.red,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on,
                          size: 11,
                          color: _textGrey,
                        ),
                        const SizedBox(width: 2),
                        Expanded(
                          child: Text(
                            livreur.zone,
                            style: const TextStyle(
                              fontSize: 11,
                              color: _textGrey,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        _miniChip('⭐ ${livreur.noteClients}', _blue),
                        const SizedBox(width: 6),
                        _miniChip(
                          '${livreur.totalLivraisons} livr.',
                          _textGrey,
                        ),
                        const SizedBox(width: 6),
                        if (isDisponible)
                          _miniChip('⏱ ${livreur.tempsEstime}', _green),
                      ],
                    ),
                    const SizedBox(height: 8),
                    GestureDetector(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ProfilPublicLivreurScreen(
                            nom: livreur.nom,
                            email: livreur.email,
                            telephone: livreur.telephone,
                            biographie: livreur.biographie,
                            noteClients: livreur.noteClients,
                            noteApp: livreur.noteApp,
                            tauxSatisfaction: livreur.tauxSatisfaction,
                            totalLivraisons: livreur.totalLivraisons,
                            distanceTotale: livreur.distanceTotale,
                            disponible: livreur.disponible,
                            zone: livreur.zone,
                          ),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.visibility_outlined,
                            size: 13,
                            color: _blue.withValues(alpha: 0.7),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Voir profil',
                            style: TextStyle(
                              fontSize: 11,
                              color: _blue.withValues(alpha: 0.7),
                              fontWeight: FontWeight.w600,
                              decoration: TextDecoration.underline,
                              decorationColor: _blue.withValues(alpha: 0.4),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Radio sélection
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isSel ? _blue : Colors.white,
                  border: Border.all(
                    color: isSel
                        ? _blue
                        : isDisponible
                        ? const Color(0xFFD1D5DB)
                        : const Color(0xFFEEEEEE),
                    width: 2,
                  ),
                ),
                child: isSel
                    ? const Icon(
                        Icons.check_rounded,
                        color: Colors.white,
                        size: 14,
                      )
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _miniChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          color: color == _textGrey ? _textGrey : color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  // ── Étape 3 : Paiement ─────────────────────────────────────────────────────

  Widget _buildPaymentStep() {
    if (!widget.retraitEnBoutique) return _buildPaiementApresAcceptation();
    final methods = [
      _PaymentMethod(
        icon: Icons.phone_android_rounded,
        label: 'Mobile Money',
        sub: 'Orange Money, Moov Money',
      ),
      _PaymentMethod(
        icon: Icons.credit_card_rounded,
        label: 'Carte bancaire',
        sub: 'Visa, Mastercard',
      ),
      _PaymentMethod(
        icon: Icons.payments_outlined,
        label: _paymentLabels[2],
        sub: widget.retraitEnBoutique ? 'Paiement à la boutique' : 'Paiement au livreur',
      ),
    ];

    return Column(
      key: const ValueKey('payment'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(Icons.payment_outlined, 'Mode de paiement'),
        const SizedBox(height: 16),
        ...List.generate(methods.length, (i) {
          final m = methods[i];
          final sel = _selectedPayment == i;
          return GestureDetector(
            onTap: () => setState(() => _selectedPayment = i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: sel ? _blue.withValues(alpha: 0.05) : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: sel ? _blue : const Color(0xFFE5E7EB),
                  width: sel ? 1.5 : 1,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: sel ? _blue.withValues(alpha: 0.1) : _bgLight,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      m.icon,
                      color: sel ? _blue : _textGrey,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          m.label,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 15,
                            color: _textDark,
                          ),
                        ),
                        Text(
                          m.sub,
                          style: const TextStyle(
                            fontSize: 12,
                            color: _textGrey,
                          ),
                        ),
                      ],
                    ),
                  ),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: sel ? _blue : Colors.white,
                      border: Border.all(
                        color: sel ? _blue : const Color(0xFFD1D5DB),
                        width: 2,
                      ),
                    ),
                    child: sel
                        ? const Icon(
                            Icons.check_rounded,
                            color: Colors.white,
                            size: 12,
                          )
                        : null,
                  ),
                ],
              ),
            ),
          );
        }),
        if (_selectedPayment == 0) ...[
          const SizedBox(height: 4),
          _buildField(
            controller: _mobileController,
            label: 'Numéro Mobile Money',
            hint: 'Ex. 67 56 71 84',
            icon: Icons.phone_outlined,
            keyboardType: TextInputType.phone,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          ),
        ],
        const SizedBox(height: 24),
      ],
    );
  }

  /// Livraison : le paiement se fait après l'acceptation du livreur.
  Widget _buildPaiementApresAcceptation() {
    Widget etape(String numero, String texte) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: 26,
              height: 26,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _blue.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Text(numero,
                  style: const TextStyle(color: _blue, fontWeight: FontWeight.bold, fontSize: 12)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(texte,
                  style: const TextStyle(fontSize: 13, color: _textDark, height: 1.4)),
            ),
          ]),
        );
    return Column(
      key: const ValueKey('payment'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(Icons.payment_outlined, 'Comment se passe le paiement'),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE5E7EB)),
          ),
          child: Column(children: [
            etape('1', 'Vous confirmez la commande : rien n\'est payé pour l\'instant.'),
            etape('2', 'Le livreur accepte la course. Vous avez alors 10 minutes pour payer (Mobile Money ou carte).'),
            etape('3', 'Le livreur récupère le colis à la boutique, puis vous le remet.'),
            etape('4', 'Vous lui donnez votre code de livraison : c\'est seulement à ce moment que la boutique et le livreur sont payés.'),
          ]),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: _green.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _green.withValues(alpha: 0.25)),
          ),
          child: const Row(children: [
            Icon(Icons.verified_user_rounded, color: _green, size: 20),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Votre argent est gardé par GoDeliver jusqu\'à la livraison. '
                'Si le livreur refuse, vous en choisissez un autre sans repayer.',
                style: TextStyle(fontSize: 12, color: _textDark, height: 1.4),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  // ── Étape 4 : Récapitulatif ────────────────────────────────────────────────

  Widget _buildSummaryStep() {
    final paymentLabels = _paymentLabels;
    final paymentIcons = [
      Icons.phone_android_rounded,
      Icons.credit_card_rounded,
      Icons.payments_outlined,
    ];
    final deliveryLabel = _selectedDelivery == 0
        ? 'Express (14h–18h)'
        : 'Standard (2–3 jours)';

    return Column(
      key: const ValueKey('summary'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(Icons.receipt_long_outlined, 'Articles commandés'),
        const SizedBox(height: 12),
        ...widget.items.map((item) => _buildSummaryItem(item)),
        const SizedBox(height: 20),

        // ── Livreur choisi ──
        _sectionTitle(
            widget.retraitEnBoutique ? Icons.store_rounded : Icons.delivery_dining,
            widget.retraitEnBoutique ? 'Retrait en boutique' : 'Livreur assigné'),
        const SizedBox(height: 12),
        if (widget.retraitEnBoutique)
          _infoCard(children: [
            _infoRow(Icons.info_outline_rounded,
                'Vous récupérez la commande à la boutique avec votre code.'),
          ]),
        if (!widget.retraitEnBoutique && _livreurChoisi == null)
          _infoCard(children: [
            _infoRow(Icons.campaign_outlined,
                'Votre demande sera proposée aux livreurs disponibles.'),
          ]),
        if (_livreurChoisi != null)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _green.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _green.withValues(alpha: 0.2)),
            ),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _blue.withValues(alpha: 0.1),
                    border: Border.all(
                      color: _blue.withValues(alpha: 0.3),
                      width: 2,
                    ),
                  ),
                  child: const Icon(Icons.person, color: _blue, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _livreurChoisi!.nom,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: _textDark,
                        ),
                      ),
                      Text(
                        _livreurChoisi!.zone,
                        style: const TextStyle(fontSize: 12, color: _textGrey),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      _livreurChoisi!.noteClients > 0
                          ? '⭐ ${_livreurChoisi!.noteClients.toStringAsFixed(1)}'
                          : 'Nouveau',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: _textDark,
                      ),
                    ),
                    Text(
                      '⏱ ${_livreurChoisi!.tempsEstime}',
                      style: const TextStyle(fontSize: 11, color: _green),
                    ),
                  ],
                ),
              ],
            ),
          ),
        const SizedBox(height: 20),

        if (!widget.retraitEnBoutique) ...[
          _sectionTitle(Icons.location_on_outlined, 'Livraison'),
          const SizedBox(height: 12),
          _infoCard(
            children: [
              _infoRow(Icons.person_outline_rounded, widget.nomRecepteur ?? '—'),
              _infoRow(Icons.phone_outlined, widget.telRecepteur ?? '—'),
              _infoRow(Icons.home_outlined, widget.adresseLivraison ?? '—'),
              if (widget.distanceKm != null)
                _infoRow(Icons.route_rounded,
                    'Distance : ${widget.distanceKm!.toStringAsFixed(1)} km depuis la boutique'),
            ],
          ),
          const SizedBox(height: 20),
        ],
        _sectionTitle(Icons.payment_outlined, 'Paiement'),
        const SizedBox(height: 12),
        _infoCard(
          children: [
            widget.retraitEnBoutique
                ? _infoRow(
                    paymentIcons[_selectedPayment],
                    paymentLabels[_selectedPayment],
                  )
                : _infoRow(
                    Icons.lock_clock_outlined,
                    'Après acceptation du livreur (argent bloqué jusqu\'à la livraison)',
                  ),
          ],
        ),
        const SizedBox(height: 20),
        _sectionTitle(Icons.calculate_outlined, 'Montant'),
        const SizedBox(height: 12),
        _infoCard(
          children: [
            _totalRow('Sous-total', _formatPrice(widget.subTotal)),
            const SizedBox(height: 8),
            _totalRow(
              'Remise',
              '- ${_formatPrice(widget.discount)}',
              isDiscount: true,
            ),
            const SizedBox(height: 8),
            _totalRow(
              'Livraison',
              widget.retraitEnBoutique
                  ? 'Retrait en boutique'
                  : (_deliveryFee == 0 ? 'Gratuit' : _formatPrice(_deliveryFee)),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Divider(height: 1),
            ),
            _totalRow(
              'Total à payer',
              _formatPrice(_grandTotal),
              isTotal: true,
            ),
          ],
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildSummaryItem(CheckoutItem item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: _bgLight,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              item.icon,
              color: _blue.withValues(alpha: 0.5),
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    color: _textDark,
                  ),
                ),
                Text(
                  item.detail,
                  style: const TextStyle(fontSize: 12, color: _textGrey),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                _formatPrice(item.price),
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: _blue,
                ),
              ),
              Text(
                'x${item.quantity}',
                style: const TextStyle(fontSize: 12, color: _textGrey),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Barre de navigation ────────────────────────────────────────────────────

  Widget _buildBottomBar() {
    final isLast = _currentStep == _totalSteps - 1;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 20,
            offset: const Offset(0, -8),
          ),
        ],
      ),
      child: Row(
        children: [
          if (_currentStep > 0)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: GestureDetector(
                onTap: _prevStep,
                child: Container(
                  height: 56,
                  width: 56,
                  decoration: BoxDecoration(
                    color: _bgLight,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(Icons.arrow_back_rounded, color: _textDark),
                ),
              ),
            ),
          Expanded(
            child: GestureDetector(
              onTap: isLast ? _placeOrder : _nextStep,
              child: Container(
                height: 56,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [_blue, _teal]),
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: _blue.withValues(alpha: 0.3),
                      blurRadius: 12,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Center(
                  child: _isPlacingOrder
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2.5,
                          ),
                        )
                      : Text(
                          isLast ? 'Confirmer la commande' : 'Continuer',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 17,
                          ),
                        ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Widgets utilitaires ────────────────────────────────────────────────────

  Widget _sectionTitle(IconData icon, String title) {
    return Row(
      children: [
        Icon(icon, size: 18, color: _blue),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: _textDark,
          ),
        ),
      ],
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    List<TextInputFormatter>? inputFormatters,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      validator: validator,
      style: const TextStyle(fontSize: 15, color: _textDark),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon, color: _textGrey, size: 20),
        labelStyle: const TextStyle(color: _textGrey, fontSize: 14),
        filled: true,
        fillColor: _bgLight,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _blue, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Colors.red, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Colors.red, width: 1.5),
        ),
      ),
    );
  }

  Widget _infoCard({required List<Widget> children}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _bgLight,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }

  Widget _infoRow(IconData icon, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 16, color: _textGrey),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 14,
                color: _textDark,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _totalRow(
    String label,
    String value, {
    bool isDiscount = false,
    bool isTotal = false,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            color: isTotal ? _textDark : _textGrey,
            fontSize: isTotal ? 16 : 14,
            fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: isDiscount ? _green : (isTotal ? _blue : _textDark),
            fontWeight: isTotal ? FontWeight.bold : FontWeight.w600,
            fontSize: isTotal ? 18 : 14,
          ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _nomController.dispose();
    _adresseController.dispose();
    _villeController.dispose();
    _telephoneController.dispose();
    _mobileController.dispose();
    _livreurRechercheController.dispose();
    super.dispose();
  }
}

class _PaymentMethod {
  final IconData icon;
  final String label;
  final String sub;
  const _PaymentMethod({
    required this.icon,
    required this.label,
    required this.sub,
  });
}