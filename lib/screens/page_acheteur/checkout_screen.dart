import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../Backend/notification_repository.dart';
import '../../Backend/notification_triggers.dart';
import '../../Backend/notification_model.dart';
import '../../services/supabase_service.dart';
import 'panier_screen.dart' show globalCartItems;
import 'receipt_screen.dart';
import 'package:flutter/services.dart';
import '../page_livreur/profil_public_livreur_screen.dart';

// ─── Modèle article caisse ───────────────────────────────────────────────────

class CheckoutItem {
  final String name;
  final String detail;
  final int price;
  final int quantity;
  final IconData icon;
  final String? productId; // ID Supabase pour décrémenter le stock
  final String? shopId; // ID Supabase de la boutique

  const CheckoutItem({
    required this.name,
    required this.detail,
    required this.price,
    required this.quantity,
    required this.icon,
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
    _livreurs = List.from(_mockLivreurs);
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
          final phone = profile['phone'] as String? ?? '+226 70 00 00 00';
          final email = profile['email'] as String? ?? 'livreur@godeliver.com';

          loaded.add(
            Livreur(
              id: profileId,
              nom: nom,
              email: email,
              telephone: phone,
              biographie: biographie,
              noteClients: 4.5 + (i % 5) * 0.1,
              noteApp: 4.4 + (i % 4) * 0.1,
              tauxSatisfaction: 85.0 + (i % 3) * 5,
              totalLivraisons: 10 + i * 5,
              distanceTotale: 100.0 + i * 50,
              disponible: disponible,
              zone: zone,
              tempsEstime: disponible
                  ? '${15 + (i % 3) * 5} min'
                  : 'Indisponible',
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

  static const List<Livreur> _mockLivreurs = [
    Livreur(
      id: 'L001',
      nom: 'Madi Konaté',
      email: 'madi.konate@gmail.com',
      telephone: '+226 70 12 34 56',
      biographie:
          'Livreur expérimenté avec 2 ans d\'expérience à Ouagadougou. Rapide et fiable.',
      noteClients: 4.8,
      noteApp: 4.5,
      tauxSatisfaction: 92.5,
      totalLivraisons: 47,
      distanceTotale: 320,
      disponible: true,
      zone: 'Secteur 15 - SIAO',
      tempsEstime: '15-20 min',
    ),
    Livreur(
      id: 'L002',
      nom: 'Adama Sawadogo',
      email: 'adama.saw@gmail.com',
      telephone: '+226 76 98 76 54',
      biographie:
          'Spécialiste des livraisons urgentes. Connaissance parfaite de Ouagadougou.',
      noteClients: 4.6,
      noteApp: 4.7,
      tauxSatisfaction: 88.0,
      totalLivraisons: 63,
      distanceTotale: 510,
      disponible: true,
      zone: "Patte d'Oie - Pissy",
      tempsEstime: '20-30 min',
    ),
    Livreur(
      id: 'L003',
      nom: 'Fatou Traoré',
      email: 'fatou.traore@gmail.com',
      telephone: '+226 65 43 21 09',
      biographie:
          'Livreuse sérieuse et ponctuelle. Spécialisée dans les colis fragiles.',
      noteClients: 4.9,
      noteApp: 4.8,
      tauxSatisfaction: 95.0,
      totalLivraisons: 89,
      distanceTotale: 720,
      disponible: false,
      zone: 'Gounghin - Ouaga 2000',
      tempsEstime: 'Indisponible',
    ),
    Livreur(
      id: 'L004',
      nom: 'Issouf Compaoré',
      email: 'issouf.comp@gmail.com',
      telephone: '+226 71 11 22 33',
      biographie:
          'Nouveau livreur motivé. Disponible 7j/7 pour toutes vos livraisons.',
      noteClients: 4.3,
      noteApp: 4.2,
      tauxSatisfaction: 82.0,
      totalLivraisons: 21,
      distanceTotale: 180,
      disponible: true,
      zone: 'Zone du Bois - Wemtenga',
      tempsEstime: '25-35 min',
    ),
    Livreur(
      id: 'L005',
      nom: 'Salif Ouédraogo',
      email: 'salif.oued@gmail.com',
      telephone: '+226 78 55 44 33',
      biographie:
          'Livreur senior avec excellente connaissance du réseau routier de Ouaga.',
      noteClients: 4.7,
      noteApp: 4.6,
      tauxSatisfaction: 91.0,
      totalLivraisons: 134,
      distanceTotale: 980,
      disponible: true,
      zone: 'Ouaga 2000 - Hamdalaye',
      tempsEstime: '10-15 min',
    ),
  ];

  List<Livreur> get _livreursFiltres {
    final q = _livreurRecherche.toLowerCase();
    return _livreurs.where((l) {
      return l.nom.toLowerCase().contains(q) ||
          l.zone.toLowerCase().contains(q);
    }).toList();
  }

  Livreur? get _livreurChoisi => _selectedLivreurId == null
      ? null
      : _livreurs.firstWhere(
          (l) => l.id == _selectedLivreurId,
          orElse: () => _livreurs.first,
        );

  // ─── Logique ───────────────────────────────────────────────────────────────

  int get _deliveryFee => _selectedDelivery == 0 ? 1500 : 0;
  int get _grandTotal => widget.total + _deliveryFee;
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
    setState(() => _isPlacingOrder = true);
    bool success = false;
    String? errorMessage;
    final numeroCommande = ReceiptData.genererNumero();
    final codePin = ReceiptData.genererPIN();
    final codeReception = ReceiptData.genererCodeReception();
    try {
      final userId = Supabase.instance.client.auth.currentUser?.id;
      final livreurCible = _selectedLivreurId ?? widget.livreurId;
      debugPrint(
        '🛒 _placeOrder (livraison directe) → userId=$userId, numCmd=$numeroCommande, livreurId=$livreurCible, codeReception=$codeReception',
      );

      if (userId != null) {
        // ─── Résolution de la boutique et du vendeur associé ─────────────────
        String? resolvedShopId = widget.shopId;
        if (resolvedShopId == null || resolvedShopId.isEmpty) {
          // Chercher dans les articles du panier
          for (final it in widget.items) {
            if (it.shopId != null && it.shopId!.isNotEmpty) {
              resolvedShopId = it.shopId;
              break;
            }
          }
          // Si toujours pas trouvé, chercher via productId dans la table products
          if (resolvedShopId == null || resolvedShopId.isEmpty) {
            for (final it in widget.items) {
              if (it.productId != null && it.productId!.isNotEmpty) {
                try {
                  final pRow = await SupabaseService.client
                      .from('products')
                      .select('shop_id')
                      .eq('id', it.productId!)
                      .maybeSingle();
                  if (pRow != null && pRow['shop_id'] != null) {
                    resolvedShopId = pRow['shop_id'].toString();
                    break;
                  }
                } catch (_) {}
              }
            }
          }
        }

        // Trouver l'owner_id (le vendeur) de la boutique pour lui envoyer la commande
        String? resolvedVendeurId;
        if (resolvedShopId != null && resolvedShopId.isNotEmpty) {
          try {
            final shopRow = await SupabaseService.client
                .from('shops')
                .select('owner_id')
                .eq('id', resolvedShopId)
                .maybeSingle();
            resolvedVendeurId = shopRow?['owner_id']?.toString();
          } catch (_) {}
        }

        debugPrint(
          '🛒 Boutique résolue : $resolvedShopId | Vendeur propriétaire : $resolvedVendeurId',
        );

        // ─── Insertion DIRECTE dans la table 'livraisons' ─────────────────────
        final result = await SupabaseService.createOrder({
          'numero_commande': numeroCommande,
          'acheteur_id': userId,
          'acheteur_nom': widget.acheteurNom ?? 'Acheteur',
          'acheteur_tel': widget.acheteurTel ?? '',
          'livreur_id': livreurCible,
          'livreur_nom': widget.livreurNom ?? 'Livreur',
          'nature_colis': widget.items
              .map((i) => '${i.quantity}x ${i.name}')
              .join(', '),
          'articles': widget.items
              .map(
                (i) => {
                  'name': i.name,
                  'quantity': i.quantity,
                  'price': i.price,
                  if (i.productId != null) 'product_id': i.productId,
                  if (i.productId != null) 'productId': i.productId,
                  if (i.shopId != null || resolvedShopId != null)
                    'shop_id': i.shopId ?? resolvedShopId,
                },
              )
              .toList(),
          'montant': _grandTotal,
          'montant_total': _grandTotal,
          'frais_livraison': _deliveryFee,
          'adresse_depart': widget.adresseDepart ?? 'Boutique',
          'adresse_arrivee': widget.adresseLivraison ?? 'Ouagadougou',
          'statut': 'en_attente',
          'code_pin': codePin,
          'code_confirmation': codePin,
          'code_reception': codeReception,
          if (resolvedShopId != null) 'nom_boutique': resolvedShopId,
        });
        final orderId = result['id'] as String;
        debugPrint(
          '✅ Livraison créée directement: $orderId — boutique: $resolvedShopId — livreur: $livreurCible',
        );

        // ─── Notifier le Vendeur propriétaire de la boutique ─────────────────
        if (resolvedVendeurId != null && resolvedVendeurId.isNotEmpty) {
          try {
            await NotificationRepository.envoyer(
              userId: resolvedVendeurId,
              titre: 'Nouvelle commande reçue ! 🛍️',
              corps:
                  'Une commande de ${_formatPrice(_grandTotal)} (#${orderId.substring(0, 8.clamp(0, orderId.length))}) a été passée pour vos produits.',
              type: NotifType.nouvelleDemande,
              referenceId: orderId,
            );
            debugPrint(
              '🔔 Notification envoyée au vendeur: $resolvedVendeurId',
            );
          } catch (e) {
            debugPrint('⚠️ Erreur notification vendeur: $e');
          }
        }

        // Notifier le livreur sélectionné (ou tous si aucun sélectionné)
        if (_selectedLivreurId != null) {
          await NotificationRepository.envoyer(
            userId: _selectedLivreurId!,
            titre: 'Nouvelle demande de livraison 📦',
            corps:
                'Une nouvelle demande vous a été assignée. Adresse: ${widget.adresseLivraison ?? 'Non spécifiée'}',
            type: NotifType.nouvelleDemande,
            referenceId: orderId,
          );
        } else {
          // Notifier tous les livreurs disponibles
          await NotificationTriggers.nouvelleDemande(
            orderId: orderId,
            adresse: widget.adresseLivraison ?? 'Ouagadougou',
            montant: _grandTotal.toString(),
            vendeurId: resolvedVendeurId,
          );
        }

        // ─── Décrémenter le stock si applicable ──────────────────────────────
        for (final item in widget.items) {
          if (item.productId != null) {
            debugPrint(
              '📦 Décrément stock: ${item.productId} -${item.quantity}',
            );
            await SupabaseService.decrementStock(
              item.productId!,
              item.quantity,
            );
            debugPrint('✅ Stock décrémenté pour ${item.name}');
          } else {
            debugPrint(
              '⚠️ productId NULL pour ${item.name} — décrément ignoré',
            );
          }
        }

        // Note: total_sales est incrémenté automatiquement par le trigger
        // Supabase "on_livraison_created_increment_sales" sur la table livraisons.

        // ─── Vider le panier ─────────────────────────────────────────────────
        globalCartItems.clear();
        success = true;
      } else {
        throw Exception(
          'Utilisateur non authentifié. Veuillez vous reconnecter.',
        );
      }
    } catch (e) {
      debugPrint('❌ Erreur _placeOrder: $e');
      errorMessage = e.toString();
    }
    setState(() => _isPlacingOrder = false);

    if (!mounted) return;

    if (!success) {
      // Afficher l'erreur réelle à l'utilisateur
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur lors de la commande: $errorMessage'),
          backgroundColor: Colors.red.shade700,
          duration: const Duration(seconds: 8),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final receipt = ReceiptData(
      numeroCommande: numeroCommande,
      codePIN: codePin,
      codeReception: codeReception,
      heuresPaiement: DateTime.now(),
      acheteurNom: widget.acheteurNom ?? 'Acheteur',
      acheteurTel: widget.acheteurTel ?? '-',
      boutique: 'Boutique GoDeliver',
      livreurNom: widget.livreurNom ?? 'Livreur assigné',
      adresseLivraison: widget.adresseLivraison ?? 'Ouagadougou',
      modePaiement: [
        'Mobile Money',
        'Carte bancaire',
        'Espèces à la livraison',
      ][_selectedPayment],
      articles: widget.items
          .map(
            (i) => ReceiptItem(
              nom: i.name,
              detail: i.detail,
              prix: i.price,
              quantite: i.quantity,
            ),
          )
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
            hint: 'Ex. Ouédraogo Issouf',
            icon: Icons.person_outline_rounded,
            validator: (v) =>
                (v == null || v.isEmpty) ? 'Champ obligatoire' : null,
          ),
          const SizedBox(height: 14),
          _buildField(
            controller: _telephoneController,
            label: 'Téléphone',
            hint: 'Ex. 70 00 00 00',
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
        label: 'Espèces à la livraison',
        sub: 'Paiement au livreur',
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
            hint: 'Ex. 70 00 00 00',
            icon: Icons.phone_outlined,
            keyboardType: TextInputType.phone,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          ),
        ],
        const SizedBox(height: 24),
      ],
    );
  }

  // ── Étape 4 : Récapitulatif ────────────────────────────────────────────────

  Widget _buildSummaryStep() {
    final paymentLabels = [
      'Mobile Money',
      'Carte bancaire',
      'Espèces à la livraison',
    ];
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
        _sectionTitle(Icons.delivery_dining, 'Livreur assigné'),
        const SizedBox(height: 12),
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
                      '⭐ ${_livreurChoisi!.noteClients}',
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

        _sectionTitle(Icons.location_on_outlined, 'Livraison'),
        const SizedBox(height: 12),
        _infoCard(
          children: [
            _infoRow(Icons.person_outline_rounded, widget.nomRecepteur ?? '—'),
            _infoRow(Icons.phone_outlined, widget.telRecepteur ?? '—'),
            _infoRow(Icons.home_outlined, widget.adresseLivraison ?? '—'),
          ],
        ),
        const SizedBox(height: 20),
        _sectionTitle(Icons.payment_outlined, 'Paiement'),
        const SizedBox(height: 12),
        _infoCard(
          children: [
            _infoRow(
              paymentIcons[_selectedPayment],
              paymentLabels[_selectedPayment],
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
              _deliveryFee == 0 ? 'Gratuit' : _formatPrice(_deliveryFee),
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
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              color: _textDark,
              fontWeight: FontWeight.w500,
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