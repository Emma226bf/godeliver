import 'package:flutter/material.dart';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:image_picker/image_picker.dart';
import 'package:geolocator/geolocator.dart';
import '../../services/supabase_service.dart';
import '../../services/godeliver_state.dart';
import '../../services/verification_document.dart';
import '../../Backend/notification_triggers.dart';
import 'capture_piece.dart';
import 'verification_email_screen.dart';
import '../page_vendeur/home_vendeur_screen.dart';

class InscriptionVendeurScreen extends StatefulWidget {
  // ── Données de l'étape 1 (register_screen) ─────────────────────
  // Transmises ici pour que le compte ne soit créé dans Supabase
  // qu'une fois toutes les étapes complétées (dans _soumettre()).
  final String firstName;
  final String lastName;
  final String email;
  final String password;
  final String phone;
  final String role;

  const InscriptionVendeurScreen({
    super.key,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.password,
    required this.phone,
    required this.role,
  });

  @override
  State<InscriptionVendeurScreen> createState() =>
      _InscriptionVendeurScreenState();
}

class _InscriptionVendeurScreenState extends State<InscriptionVendeurScreen>
    with TickerProviderStateMixin {
  // ─── Couleurs ──────────────────────────────────────────────────
  static const Color _primary = Color(0xFF2196F3);
  static const Color _teal    = Color(0xFF00BFA5);
  static const Color _surface = Color(0xFFF4F7FB);
  static const Color _dark    = Color(0xFF1A1A2E);
  static const Color _grey    = Color(0xFF6B7280);

  // ─── Étape actuelle ────────────────────────────────────────────
  int _etapeActuelle = 0;
  final int _totalEtapes = 4;

  // ─── Contrôleurs Étape 1 — Infos personnelles ──────────────────
  final _nomCtrl        = TextEditingController();
  final _prenomCtrl     = TextEditingController();
  final _dateNaissCtrl  = TextEditingController();
  final _professionCtrl = TextEditingController();
  String _pays = 'Burkina Faso';
  final _villeCtrl      = TextEditingController();
  final _formKey1       = GlobalKey<FormState>();

  // ─── Contrôleurs Étape 2 — Infos boutique ──────────────────────
  final _nomBoutiqueCtrl  = TextEditingController();
  final _descCtrl         = TextEditingController();
  String _categorieBoutique = 'Alimentation';
  // Type de produits vendus par la boutique
  String _typeProduitBoutique = 'Alimentation';
  final _adresseCtrl      = TextEditingController();
  final _formKey2         = GlobalKey<FormState>();

  // ── Géolocalisation de la boutique ──────────────────────────
  // Capturée explicitement par l'utilisateur via le bouton
  // "Localiser ma boutique" à l'étape 2. Les clés "Latitude"/"Longitude"
  // (majuscules) correspondent exactement aux colonnes créées sur
  // la table `shops` côté backend.
  double? _shopLatitude;
  double? _shopLongitude;
  bool _isLocating = false;
  String? _locationError;

  Future<void> _localiserBoutique() async {
    setState(() {
      _isLocating = true;
      _locationError = null;
    });
    try {
      // 1. Vérifier que le service de localisation est activé
      final serviceActive = await Geolocator.isLocationServiceEnabled();
      if (!serviceActive) {
        setState(() {
          _isLocating = false;
          _locationError = 'Activez la localisation sur votre appareil.';
        });
        return;
      }

      // 2. Vérifier / demander la permission
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        setState(() {
          _isLocating = false;
          _locationError = 'Autorisez l\'accès à la localisation pour continuer.';
        });
        return;
      }

      // 3. Récupérer la position GPS actuelle (celle de la boutique,
      // l'utilisateur doit s'y trouver au moment de l'appui)
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      if (!mounted) return;
      setState(() {
        _shopLatitude  = position.latitude;
        _shopLongitude = position.longitude;
        _isLocating    = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLocating = false;
        _locationError = 'Impossible de récupérer la position. Réessayez.';
      });
    }
  }

  // ─── Contrôleurs Étape 3 — Documents ───────────────────────────
  String _typeDocument    = 'CNIB';
  final _numDocCtrl       = TextEditingController();
  // CNIB : recto + verso contrôlés ; Passeport : page photo contrôlée ;
  // Carte de résident : recto + verso, contrôlés par l'admin uniquement.
  PieceCapturee? _rectoVerifie;
  PieceCapturee? _versoVerifie;
  XFile? _rectoResident;
  XFile? _versoResident;
  XFile? _photoBoutiqueFile;

  bool get _estResident => _typeDocument == 'Carte de résident';
  bool get _documentsComplets => switch (_typeDocument) {
        'CNIB' => _rectoVerifie != null && _versoVerifie != null,
        'Passeport' => _rectoVerifie != null,
        _ => _rectoResident != null && _versoResident != null,
      };

  Future<void> _capturer(TypePiece type, void Function(PieceCapturee) onOk) async {
    final res = await capturerPiece(
      context,
      type,
      nom: _nomCtrl.text.trim(),
      prenom: _prenomCtrl.text.trim(),
    );
    if (res != null && mounted) setState(() => onOk(res));
  }
  final _formKey3         = GlobalKey<FormState>();

  // ─── Listes ────────────────────────────────────────────────────
  final List<String> _paysList = [
    'Burkina Faso', 'Côte d\'Ivoire', 'Mali', 'Sénégal',
    'Niger', 'Ghana', 'Bénin', 'Togo', 'Guinée', 'Autre'
  ];
  final List<String> _categories = [
    'Alimentation', 'Vêtements', 'Textile', 'Électronique',
    'Beauté & Cosmétiques', 'Mobilier', 'Agriculture', 'Autre'
  ];
  // Types de produits vendus (could be same as categories or refined)
  final List<String> _productTypes = [
    'Alimentation', 'Vêtements', 'Électronique', 'Cosmétiques', 'Mobilier', 'Agriculture', 'Autre'
  ];
  final List<String> _documents = ['CNIB', 'Passeport', 'Carte de résident'];

  late AnimationController _animController;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _fadeAnim = CurvedAnimation(
        parent: _animController, curve: Curves.easeOut);
    _animController.forward();

    // Pré-remplir prénom et nom depuis l'écran d'inscription
    if (widget.firstName.isNotEmpty) _prenomCtrl.text = widget.firstName;
    if (widget.lastName.isNotEmpty)  _nomCtrl.text    = widget.lastName;
  }

  @override
  void dispose() {
    _animController.dispose();
    _nomCtrl.dispose();
    _prenomCtrl.dispose();
    _dateNaissCtrl.dispose();
    _professionCtrl.dispose();
    _villeCtrl.dispose();
    _nomBoutiqueCtrl.dispose();
    _descCtrl.dispose();
    _adresseCtrl.dispose();
    _numDocCtrl.dispose();
    super.dispose();
  }

  // ─── Navigation entre étapes ───────────────────────────────────
  void _etapeSuivante() {
    bool valide = false;
    switch (_etapeActuelle) {
      case 0: valide = _formKey1.currentState?.validate() ?? false; break;
      case 1: valide = _formKey2.currentState?.validate() ?? false; break;
      case 2:
        valide = _formKey3.currentState?.validate() ?? false;
        if (valide && !_documentsComplets) {
          valide = false;
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(_typeDocument == 'Passeport'
                ? 'Photographiez la page photo de votre passeport.'
                : 'Photographiez le recto ET le verso de votre $_typeDocument.'),
            backgroundColor: Colors.orange,
          ));
        }
        break;
      case 3: valide = true; break;
    }
    if (!valide) return;

    if (_etapeActuelle < _totalEtapes - 1) {
      setState(() => _etapeActuelle++);
      _animController.reset();
      _animController.forward();
    } else {
      _soumettre();
    }
  }

  void _etapePrecedente() {
    if (_etapeActuelle > 0) {
      setState(() => _etapeActuelle--);
      _animController.reset();
      _animController.forward();
    }
  }

  void _soumettre() async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );
    var chargementOuvert = true; // le dialogue de chargement est affiché
    try {
      // ── ÉTAPE 1 : Créer le compte Auth (signUp différé) ────────
      // Le compte n'a PAS encore été créé dans Supabase. On le fait
      // ici, une fois que TOUTES les étapes sont terminées.
      final reponse = await SupabaseService.signUp(
        email:     widget.email,
        password:  widget.password,
        firstName: _prenomCtrl.text.trim().isNotEmpty
            ? _prenomCtrl.text.trim()
            : widget.firstName,
        lastName:  _nomCtrl.text.trim().isNotEmpty
            ? _nomCtrl.text.trim()
            : widget.lastName,
        phone:     widget.phone,
        role:      widget.role,
      );

      // Code de confirmation par e-mail, si activé dans Supabase.
      // On ferme d'abord le chargement pour afficher l'écran du code.
      if (!mounted) return;
      if (reponse.session == null && SupabaseService.client.auth.currentSession == null) {
        Navigator.pop(context);
        chargementOuvert = false;
        await confirmerEmailSiNecessaire(context, reponse, widget.email);
        if (!mounted) return;
        chargementOuvert = true;
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (_) => const Center(child: CircularProgressIndicator()),
        );
      }

      // ── ÉTAPE 2 : Sauvegarder localement ──────────────────────
      await goDeliverState.saveProfileToPrefs(
        name:  '${widget.firstName} ${widget.lastName}',
        email: widget.email,
        phone: widget.phone,
      );

      // ── ÉTAPE 3 : Vérifier l'authentification et uploader ─────
      final userId = SupabaseService.client.auth.currentUser?.id;

      if (userId == null) {
        throw Exception('Compte créé : confirmez votre adresse e-mail, puis connectez-vous '
            'pour terminer la création de votre boutique.');
      }
      {
        String? photoBoutiqueUrl;

        // Pièce d'identité → bucket PRIVÉ (avant : bucket public « documents »,
        // lisible par quiconque avait le lien)
        final estCnib = _typeDocument == 'CNIB';
        final rectoPath = await SupabaseService.uploadPieceIdentite(
          _estResident ? _rectoResident! : _rectoVerifie!.fichier,
          estCnib ? 'cnib_recto' : (_estResident ? 'resident_recto' : 'passeport'),
        );
        String? versoPath;
        if (estCnib) {
          versoPath = await SupabaseService.uploadPieceIdentite(_versoVerifie!.fichier, 'cnib_verso');
        } else if (_estResident) {
          versoPath = await SupabaseService.uploadPieceIdentite(_versoResident!, 'resident_verso');
        }
        final verifAuto = <String, dynamic>{
          if (estCnib) 'cnib_recto': _rectoVerifie!.details,
          if (estCnib) 'cnib_verso': _versoVerifie!.details,
          if (_typeDocument == 'Passeport') 'passeport': _rectoVerifie!.details,
        };

        if (_photoBoutiqueFile != null) {
          photoBoutiqueUrl = await SupabaseService.uploadImage(_photoBoutiqueFile!, 'documents', 'boutique_${DateTime.now().millisecondsSinceEpoch}.jpg', subfolder: 'boutiques');
        }

        // 1. Mettre à jour le profil avec les infos personnelles
        await SupabaseService.updateProfile({
          'birth_date': _dateNaissCtrl.text,
          'profession': _professionCtrl.text,
          'country': _pays,
          'city': _villeCtrl.text,
          'document_type': _typeDocument,
          'document_url': rectoPath,
          'cnib_verso_url': versoPath,
          if (verifAuto.isNotEmpty) 'verif_auto': verifAuto,
        });

        // 2. Créer la boutique (avec position GPS si capturée)
        await SupabaseService.createShop({
              'name': _nomBoutiqueCtrl.text,
              'description': _descCtrl.text,
              'category': _categorieBoutique,
              'product_type': _typeProduitBoutique,
              'address': _adresseCtrl.text,
              if (photoBoutiqueUrl != null) 'photo_url': photoBoutiqueUrl,
              if (_shopLatitude != null) 'Latitude': _shopLatitude,
              if (_shopLongitude != null) 'Longitude': _shopLongitude,
            });
      }

      if (!mounted) return;
      // Notification de bienvenue (non bloquante)
      try {
        final userId = SupabaseService.client.auth.currentUser?.id;
        if (userId != null) {
          await NotificationTriggers.bienvenue(
            userId: userId,
            prenom: _prenomCtrl.text.trim().isNotEmpty
                ? _prenomCtrl.text.trim()
                : widget.firstName,
            role: widget.role,
            email: widget.email,
          );
        }
      } catch (e) {
        debugPrint('⚠️ Notif bienvenue vendeur : $e');
      }
      if (!mounted) return;
      Navigator.pop(context); // Close loading

      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F5E9),
                  borderRadius: BorderRadius.circular(32),
                ),
                child: const Icon(Icons.check_circle_outline,
                    color: Color(0xFF2E7D32), size: 36),
              ),
              const SizedBox(height: 16),
              const Text('Inscription terminée !',
                  style: TextStyle(
                      fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              Text(
                'Votre boutique "${_nomBoutiqueCtrl.text}" a été créée avec succès.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 13, color: Color(0xFF6B7280)),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const HomeVendeurScreen()),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _primary,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  child: const Text('Commencer',
                      style: TextStyle(color: Colors.white)),
                ),
              ),
            ],
          ),
        ),
      );
    } catch (e) {
      if (mounted && chargementOuvert) Navigator.pop(context); // fermer le loading
      
      if (!mounted) return;
      // Afficher l'erreur réelle pour debug
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(messageErreurInscription(e)),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 6),
        ),
      );
    }
  }

  // ─── BUILD ─────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _surface,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: _dark),
          onPressed: _etapeActuelle == 0
              ? () => Navigator.pop(context)
              : _etapePrecedente,
        ),
        title: const Text(
          'Inscription Vendeur',
          style: TextStyle(
              color: _dark, fontWeight: FontWeight.bold, fontSize: 16),
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          _buildProgressBar(),
          Expanded(
            child: FadeTransition(
              opacity: _fadeAnim,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                physics: const BouncingScrollPhysics(),
                child: _buildEtapeActuelle(),
              ),
            ),
          ),
          _buildBoutonsNavigation(),
        ],
      ),
    );
  }

  // ─── BARRE DE PROGRESSION ──────────────────────────────────────
  Widget _buildProgressBar() {
    final etapes = ['Infos perso.', 'Boutique', 'Documents', 'Confirmation'];

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: List.generate(_totalEtapes, (i) {
          final fait     = i < _etapeActuelle;
          final actuelle = i == _etapeActuelle;
          return Expanded(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 14,
                        backgroundColor: fait
                            ? _teal
                            : actuelle
                                ? _primary
                                : Colors.grey.shade200,
                        child: fait
                            ? const Icon(Icons.check,
                                color: Colors.white, size: 14)
                            : Text(
                                '${i + 1}',
                                style: TextStyle(
                                  color: actuelle
                                      ? Colors.white
                                      : Colors.grey,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        etapes[i],
                        style: TextStyle(
                          fontSize: 9,
                          color: actuelle ? _primary : Colors.grey,
                          fontWeight: actuelle
                              ? FontWeight.bold
                              : FontWeight.normal,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
                if (i < _totalEtapes - 1)
                  Expanded(
                    child: Container(
                      height: 2,
                      margin: const EdgeInsets.only(bottom: 16),
                      color: i < _etapeActuelle
                          ? _teal
                          : Colors.grey.shade200,
                    ),
                  ),
              ],
            ),
          );
        }),
      ),
    );
  }

  // ─── ÉTAPE ACTUELLE ────────────────────────────────────────────
  Widget _buildEtapeActuelle() {
    switch (_etapeActuelle) {
      case 0: return _buildEtape1();
      case 1: return _buildEtape2();
      case 2: return _buildEtape3();
      case 3: return _buildEtape4();
      default: return _buildEtape1();
    }
  }

  // ══════════════════════════════════════════════════════════════
  // ÉTAPE 1 — Informations personnelles
  // ══════════════════════════════════════════════════════════════
  Widget _buildEtape1() {
    return Form(
      key: _formKey1,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _titreEtape('Informations personnelles',
              'Renseignez vos informations de base'),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _champTexte(
                  controller: _prenomCtrl,
                  label: 'Prénom',
                  hint: 'Emmanuel',
                  icon: Icons.person_outline,
                  validator: (v) => v!.isEmpty ? 'Champ requis' : null,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _champTexte(
                  controller: _nomCtrl,
                  label: 'Nom',
                  hint: 'Sawadogo',
                  icon: Icons.person_outline,
                  validator: (v) => v!.isEmpty ? 'Champ requis' : null,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _champTexte(
            controller: _dateNaissCtrl,
            label: 'Date de naissance',
            hint: 'JJ/MM/AAAA',
            icon: Icons.calendar_today_outlined,
            validator: (v) => v!.isEmpty ? 'Champ requis' : null,
            onTap: () async {
              final date = await showDatePicker(
                context: context,
                initialDate: DateTime(2000),
                firstDate: DateTime(1950),
                lastDate: DateTime.now(),
              );
              if (date != null) {
                _dateNaissCtrl.text =
                    '${date.day.toString().padLeft(2, '0')}/'
                    '${date.month.toString().padLeft(2, '0')}/'
                    '${date.year}';
              }
            },
          ),
          const SizedBox(height: 16),
          _champTexte(
            controller: _professionCtrl,
            label: 'Profession actuelle',
            hint: 'Ex: Commerçant, Entrepreneur...',
            icon: Icons.work_outline,
            validator: (v) => v!.isEmpty ? 'Champ requis' : null,
          ),
          const SizedBox(height: 16),
          _buildLabel('Pays'),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            value: _pays,
            decoration: _inputDeco('Pays', Icons.flag_outlined),
            items: _paysList
                .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                .toList(),
            onChanged: (val) => setState(() => _pays = val!),
          ),
          const SizedBox(height: 16),
          _champTexte(
            controller: _villeCtrl,
            label: 'Ville',
            hint: 'Ex: Ouagadougou',
            icon: Icons.location_city_outlined,
            validator: (v) => v!.isEmpty ? 'Champ requis' : null,
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════
  // ÉTAPE 2 — Informations boutique
  // ══════════════════════════════════════════════════════════════
  Widget _buildEtape2() {
    return Form(
      key: _formKey2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _titreEtape('Informations boutique',
              'Décrivez votre activité commerciale'),
          const SizedBox(height: 20),

          // Nom boutique
          _champTexte(
            controller: _nomBoutiqueCtrl,
            label: 'Nom de la boutique',
            hint: 'Ex: Boutique Sahel',
            icon: Icons.storefront_outlined,
            validator: (v) => v!.isEmpty ? 'Champ requis' : null,
          ),
          const SizedBox(height: 16),

          // Description
          _buildLabel('Description'),
          const SizedBox(height: 6),
          TextFormField(
            controller: _descCtrl,
            maxLines: 3,
            validator: (v) => v!.isEmpty ? 'Champ requis' : null,
            style: const TextStyle(fontSize: 14, color: _dark),
            decoration: InputDecoration(
              hintText: 'Décrivez votre boutique et vos produits...',
              hintStyle: const TextStyle(
                  color: Color(0xFFD1D5DB), fontSize: 13),
              contentPadding: const EdgeInsets.all(14),
              filled: true,
              fillColor: Colors.white,
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide:
                    const BorderSide(color: Color(0xFFD1D5DB)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide:
                    const BorderSide(color: _primary, width: 1.6),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide:
                    const BorderSide(color: Color(0xFFEF4444)),
              ),
              focusedErrorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(
                    color: Color(0xFFEF4444), width: 1.6),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Catégorie boutique
          _buildLabel('Catégorie principale'),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
              value: _categorieBoutique,
              decoration:
                  _inputDeco('Catégorie', Icons.category_outlined),
              items: _categories
                  .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                  .toList(),
              onChanged: (val) =>
                  setState(() => _categorieBoutique = val!),
            ),
            const SizedBox(height: 16),
            // Type de produits vendus
            _buildLabel('Type de produits vendus'),
            const SizedBox(height: 6),
            DropdownButtonFormField<String>(
              value: _typeProduitBoutique,
              decoration:
                  _inputDeco('Type de produit', Icons.category_outlined),
              items: _productTypes
                  .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                  .toList(),
              onChanged: (val) =>
                  setState(() => _typeProduitBoutique = val!),
            ),
          const SizedBox(height: 16),

          // Adresse boutique
          _champTexte(
            controller: _adresseCtrl,
            label: 'Adresse de la boutique',
            hint: 'Ex: Secteur 15, Ouagadougou',
            icon: Icons.location_on_outlined,
            validator: (v) => v!.isEmpty ? 'Champ requis' : null,
          ),
          const SizedBox(height: 16),

          // ── Localisation GPS de la boutique ─────────────────────
          _buildLabel('Position GPS de la boutique'),
          const SizedBox(height: 6),
          Text(
            'Rendez-vous sur place puis appuyez sur le bouton ci-dessous '
            'pour permettre aux clients et livreurs de vous localiser facilement.',
            style: TextStyle(fontSize: 11.5, color: _grey),
          ),
          const SizedBox(height: 8),
          _boutonLocaliser(),
          const SizedBox(height: 16),

          // Photo boutique
          _buildLabel('Photo de la boutique (optionnel)'),
          const SizedBox(height: 8),
          _uploadZone(
            label: 'Prendre photo de la boutique',
            icone: Icons.camera_alt_outlined,
            file: _photoBoutiqueFile,
            onTap: () => _prendrePhoto((f) => setState(() => _photoBoutiqueFile = f)),
          ),
        ],
      ),
    );
  }

  // ── Widget bouton "Localiser ma boutique" ─────────────────────
  Widget _boutonLocaliser() {
    final localise = _shopLatitude != null && _shopLongitude != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: _isLocating ? null : _localiserBoutique,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
            decoration: BoxDecoration(
              color: localise ? const Color(0xFFE8F5E9) : Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: localise ? const Color(0xFF81C784) : const Color(0xFFD1D5DB),
                width: localise ? 2 : 1,
              ),
            ),
            child: Row(
              children: [
                if (_isLocating)
                  const SizedBox(
                    width: 20, height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2.4, color: _primary),
                  )
                else
                  Icon(
                    localise ? Icons.check_circle : Icons.my_location_rounded,
                    color: localise ? const Color(0xFF2E7D32) : _primary,
                    size: 22,
                  ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _isLocating
                        ? 'Localisation en cours...'
                        : localise
                            ? 'Position enregistrée'
                            : 'Localiser ma boutique',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: localise ? const Color(0xFF2E7D32) : _dark,
                    ),
                  ),
                ),
                if (localise && !_isLocating)
                  TextButton(
                    onPressed: _localiserBoutique,
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    child: const Text('Actualiser',
                        style: TextStyle(fontSize: 12, color: _primary)),
                  ),
              ],
            ),
          ),
        ),
        if (_locationError != null) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(Icons.error_outline, size: 14, color: Color(0xFFEF4444)),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  _locationError!,
                  style: const TextStyle(fontSize: 11, color: Color(0xFFEF4444)),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  // ══════════════════════════════════════════════════════════════
  // ÉTAPE 3 — Documents d'identité
  // ══════════════════════════════════════════════════════════════
  Widget _buildEtape3() {
    return Form(
      key: _formKey3,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _titreEtape('Documents d\'identité',
              'Fournissez vos pièces justificatives'),
          const SizedBox(height: 20),

          // Type de document
          _buildLabel('Type de document'),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            value: _typeDocument,
            decoration:
                _inputDeco('Type de document', Icons.badge_outlined),
            items: _documents
                .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                .toList(),
            onChanged: (val) => setState(() {
              _typeDocument = val!;
              _rectoVerifie = null;
              _versoVerifie = null;
              _rectoResident = null;
              _versoResident = null;
            }),
          ),
          const SizedBox(height: 16),

          // Numéro document
          _champTexte(
            controller: _numDocCtrl,
            label: 'Numéro du document',
            hint: 'Ex: B1234567',
            icon: Icons.numbers_outlined,
            validator: (v) => v!.isEmpty ? 'Champ requis' : null,
          ),
          const SizedBox(height: 20),

          // Photos de la pièce
          if (_typeDocument == 'CNIB') ...[
            _zonePiece('Recto de la CNIB (face avec photo)', _rectoVerifie,
                () => _capturer(TypePiece.cnibRecto, (p) => _rectoVerifie = p)),
            const SizedBox(height: 14),
            _zonePiece('Verso de la CNIB', _versoVerifie,
                () => _capturer(TypePiece.cnibVerso, (p) => _versoVerifie = p)),
          ] else if (_typeDocument == 'Passeport')
            _zonePiece('Page photo du passeport', _rectoVerifie,
                () => _capturer(TypePiece.passeport, (p) => _rectoVerifie = p))
          else ...[
            _buildLabel('Recto de la carte de résident'),
            const SizedBox(height: 8),
            _uploadZone(
              label: 'Prendre le recto',
              icone: Icons.camera_alt_outlined,
              file: _rectoResident,
              onTap: () => _prendrePhoto((f) => setState(() => _rectoResident = f)),
            ),
            const SizedBox(height: 14),
            _buildLabel('Verso de la carte de résident'),
            const SizedBox(height: 8),
            _uploadZone(
              label: 'Prendre le verso',
              icone: Icons.camera_alt_outlined,
              file: _versoResident,
              onTap: () => _prendrePhoto((f) => setState(() => _versoResident = f)),
            ),
          ],
          const SizedBox(height: 12),

          // Note sécurité
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF8E1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFFFCC02)),
            ),
            child: const Row(
              children: [
                Icon(Icons.lock_outline,
                    size: 16, color: Color(0xFF856404)),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Vos documents sont stockés dans un espace privé : seuls vous et '
                    'l\'administration GoDeliver y avez accès.',
                    style: TextStyle(
                        fontSize: 11, color: Color(0xFF856404)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════
  // ÉTAPE 4 — Confirmation
  // ══════════════════════════════════════════════════════════════
  Widget _buildEtape4() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _titreEtape('Confirmation',
            'Vérifiez vos informations avant de soumettre'),
        const SizedBox(height: 20),

        _carteRecap('Informations personnelles', [
          _ligneRecap('Prénom', _prenomCtrl.text),
          _ligneRecap('Nom', _nomCtrl.text),
          _ligneRecap('Date de naissance', _dateNaissCtrl.text),
          _ligneRecap('Profession', _professionCtrl.text),
          _ligneRecap('Pays', _pays),
          _ligneRecap('Ville', _villeCtrl.text),
        ]),
        const SizedBox(height: 12),

        _carteRecap('Boutique', [
          _ligneRecap('Nom', _nomBoutiqueCtrl.text),
          _ligneRecap('Catégorie', _categorieBoutique),
          _ligneRecap('Adresse', _adresseCtrl.text),
          _ligneRecap('Position GPS',
              (_shopLatitude != null && _shopLongitude != null)
                  ? '✅ Enregistrée'
                  : '⚠️ Non renseignée'),
          _ligneRecap('Photo', _photoBoutiqueFile != null ? '✅ Ajoutée' : 'Non ajoutée'),
        ]),
        const SizedBox(height: 12),

        _carteRecap('Documents', [
          _ligneRecap('Type', _typeDocument),
          _ligneRecap('Numéro', _numDocCtrl.text),
          _ligneRecap('Photos',
              _documentsComplets ? '✅ Ajoutées' : '❌ Manquantes'),
        ]),
        const SizedBox(height: 16),

        // Avertissement si pas de GPS
        if (_shopLatitude == null || _shopLongitude == null) ...[
          Container(
            padding: const EdgeInsets.all(14),
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF8E1),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFFFCC02)),
            ),
            child: Row(
              children: [
                const Icon(Icons.warning_amber_rounded, color: Color(0xFF856404), size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Votre boutique n\'a pas de position GPS. Revenez à l\'étape '
                    '"Boutique" pour la localiser et faciliter votre repérage par les clients.',
                    style: const TextStyle(fontSize: 12, color: Color(0xFF856404)),
                  ),
                ),
              ],
            ),
          ),
        ],

        // Message attente
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFE8F5E9),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFF81C784)),
          ),
          child: const Row(
            children: [
              Icon(Icons.schedule, color: Color(0xFF2E7D32), size: 20),
              SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Validation sous 24-48h',
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF2E7D32))),
                    Text(
                      'L\'administrateur Ibrahim KOURAOGO examinera votre dossier.',
                      style: TextStyle(
                          fontSize: 11, color: Color(0xFF388E3C)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ══════════════════════════════════════════════════════════════
  // BOUTONS NAVIGATION
  // ══════════════════════════════════════════════════════════════
  Widget _buildBoutonsNavigation() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          if (_etapeActuelle > 0)
            Expanded(
              child: OutlinedButton(
                onPressed: _etapePrecedente,
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  side: const BorderSide(color: _primary),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                child: const Text('Retour',
                    style: TextStyle(color: _primary)),
              ),
            ),
          if (_etapeActuelle > 0) const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF2196F3), Color(0xFF00C48C)],
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              child: ElevatedButton(
                onPressed: _etapeSuivante,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                child: Text(
                  _etapeActuelle == _totalEtapes - 1
                      ? 'Soumettre le dossier'
                      : 'Continuer',
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════
  // WIDGETS HELPERS
  // ══════════════════════════════════════════════════════════════
  Widget _titreEtape(String titre, String sous) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(titre,
            style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: _dark)),
        const SizedBox(height: 4),
        Text(sous,
            style: const TextStyle(fontSize: 13, color: _grey)),
      ],
    );
  }

  Future<void> _prendrePhoto(Function(XFile) onPicked) async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.camera);
    if (image != null) {
      onPicked(image);
    }
  }

  /// Zone photo d'une pièce contrôlée automatiquement.
  Widget _zonePiece(String label, PieceCapturee? piece, VoidCallback onTap) {
    final v = piece?.verification;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _buildLabel(label),
      const SizedBox(height: 8),
      _uploadZone(
        label: 'Prendre la photo',
        icone: Icons.camera_alt_outlined,
        file: piece?.fichier,
        onTap: onTap,
      ),
      if (piece != null) ...[
        const SizedBox(height: 6),
        Row(children: [
          Icon(
            piece.forcee
                ? Icons.report_gmailerrorred_rounded
                : v!.verifie ? Icons.verified_rounded : Icons.hourglass_top_rounded,
            size: 16,
            color: piece.forcee
                ? Colors.red
                : v!.verifie ? const Color(0xFF2E7D32) : Colors.orange,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              piece.forcee
                  ? 'Non reconnue — vérification manuelle'
                  : v!.verifie ? v.message : 'Sera vérifiée par notre équipe',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
          TextButton(onPressed: onTap, child: const Text('Reprendre')),
        ]),
      ],
    ]);
  }

  Widget _buildLabel(String text) {
    return Text(text,
        style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: _dark));
  }

  Widget _champTexte({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
    VoidCallback? onTap,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel(label),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          validator: validator,
          readOnly: onTap != null,
          onTap: onTap,
          style: const TextStyle(fontSize: 14, color: _dark),
          decoration: _inputDeco(hint, icon),
        ),
      ],
    );
  }

  InputDecoration _inputDeco(String hint, IconData icon) {
    return InputDecoration(
      hintText: hint,
      hintStyle:
          const TextStyle(color: Color(0xFFD1D5DB), fontSize: 13),
      prefixIcon: Icon(icon, size: 18, color: Colors.grey),
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      filled: true,
      fillColor: Colors.white,
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Color(0xFFD1D5DB)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: _primary, width: 1.6),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Color(0xFFEF4444)),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide:
            const BorderSide(color: Color(0xFFEF4444), width: 1.6),
      ),
    );
  }

  Widget _uploadZone({
    required String label,
    required IconData icone,
    required XFile? file,
    required VoidCallback onTap,
  }) {
    final uploaded = file != null;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        width: double.infinity,
        padding: uploaded ? EdgeInsets.zero : const EdgeInsets.symmetric(vertical: 20),
        decoration: BoxDecoration(
          color: uploaded
              ? const Color(0xFFE8F5E9)
              : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: uploaded
                ? const Color(0xFF81C784)
                : Colors.grey.shade300,
            width: uploaded ? 2 : 1,
          ),
        ),
        child: uploaded
            ? ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: kIsWeb
                    ? Image.network(
                        file.path,
                        height: 120,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      )
                    : Image.file(
                        File(file.path),
                        height: 120,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
              )
            : Column(
                children: [
                  Icon(
                    icone,
                    color: Colors.grey,
                    size: 32,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Colors.grey,
                      fontWeight: FontWeight.normal,
                    ),
                  ),
                  const Text(
                    'Appuyez pour prendre la photo',
                    style: TextStyle(fontSize: 11, color: Colors.grey),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _carteRecap(String titre, List<Widget> lignes) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(titre,
              style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: _primary)),
          const Divider(height: 16),
          ...lignes,
        ],
      ),
    );
  }

  Widget _ligneRecap(String label, String valeur) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(label,
                style: const TextStyle(fontSize: 12, color: _grey)),
          ),
          Expanded(
            child: Text(
              valeur.isEmpty ? '—' : valeur,
              style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: _dark),
            ),
          ),
        ],
      ),
    );
  }
}
