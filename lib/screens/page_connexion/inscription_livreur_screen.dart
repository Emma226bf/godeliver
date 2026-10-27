import 'package:flutter/material.dart';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:image_picker/image_picker.dart';
import '../../services/supabase_service.dart';
import '../../services/godeliver_state.dart';
import '../../services/verification_document.dart';
import '../page_livreur/home_livreur_screen.dart';
import 'capture_piece.dart';
import 'verification_email_screen.dart';

class InscriptionLivreurScreen extends StatefulWidget {
  final String? firstName;
  final String? lastName;
  final String email;
  final String password;
  final String phone;
  final String role;

  const InscriptionLivreurScreen({
    super.key,
    this.firstName,
    this.lastName,
    required this.email,
    required this.password,
    required this.phone,
    required this.role,
  });

  @override
  State<InscriptionLivreurScreen> createState() => _InscriptionLivreurScreenState();
}

class _InscriptionLivreurScreenState extends State<InscriptionLivreurScreen> {
  int _etape = 0;
  // 0 = infos perso, 1 = véhicule, 2 = documents, 3 = capacités, 4 = récap

  static const Color _blue  = Color(0xFF1A56DB);
  static const Color _teal  = Color(0xFF00BFA5);
  static const Color _bg    = Color(0xFFF0F4FF);
  static const Color _white = Color(0xFFFFFFFF);
  static const Color _dark  = Color(0xFF0F172A);
  static const Color _grey  = Color(0xFF64748B);
  static const Color _green = Color(0xFF16A34A);

  // ── Étape 0 : Infos perso ─────────────────────────────────────
  final _nomCtrl        = TextEditingController();
  final _prenomCtrl     = TextEditingController();
  final _telephoneCtrl  = TextEditingController();
  final _adresseCtrl    = TextEditingController();
  DateTime? _dateNaissance;

  // ── Étape 1 : Véhicule ────────────────────────────────────────
  String _typeVehicule = 'moto';
  final _immatriculationCtrl = TextEditingController();
  final _marqueCtrl          = TextEditingController();
  // Photo de la plaque, contrôlée automatiquement (moto / voiture)
  PieceCapturee? _plaque;
  String _plaqueVerifieePour = ''; // numéro saisi au moment de la photo

  // ── Étape 2 : Documents ───────────────────────────────────────
  // Pièce d'identité : CNIB (recto + verso) OU passeport (page photo).
  String _typePiece = 'CNIB'; // 'CNIB' | 'Passeport'
  PieceCapturee? _cnibRecto;
  PieceCapturee? _cnibVerso;
  PieceCapturee? _passeport;
  XFile? _photoPermis;

  // ── Étape 3 : Capacités ───────────────────────────────────────
  bool _peutLivrerColis  = true;   // coché par défaut
  bool _peutConduire     = false;
  bool _peutCoursierPied = false;
  // Note: si _peutConduire = true, le permis sera soumis pour validation admin

  // ── Soumission ────────────────────────────────────────────────
  bool _isLoading = false;
  String? _erreur;

  @override
  void initState() {
    super.initState();
    if (widget.firstName != null) _prenomCtrl.text = widget.firstName!;
    if (widget.lastName  != null) _nomCtrl.text    = widget.lastName!;
    _telephoneCtrl.text = widget.phone;
    // Si le numéro de plaque change après la photo, la photo doit être reprise
    // (le contrôle compare le numéro saisi à celui lu sur la plaque).
    _immatriculationCtrl.addListener(() {
      if (_plaque != null && _compact(_immatriculationCtrl.text) != _plaqueVerifieePour) {
        setState(() => _plaque = null);
      }
    });
    // Le bouton « Continuer » dépend de ces champs : on le rafraîchit
    for (final c in [_prenomCtrl, _nomCtrl, _telephoneCtrl, _immatriculationCtrl]) {
      c.addListener(() { if (mounted) setState(() {}); });
    }
  }

  static String _compact(String s) =>
      s.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');

  bool get _vehiculeMotorise => _typeVehicule == 'moto' || _typeVehicule == 'voiture';

  /// Raison pour laquelle on ne peut pas passer à l'étape suivante (null = OK).
  String? get _raisonBlocage {
    switch (_etape) {
      case 0:
        if (_prenomCtrl.text.trim().isEmpty || _nomCtrl.text.trim().isEmpty) {
          return 'Renseignez votre nom et votre prénom.';
        }
        if (_telephoneCtrl.text.trim().isEmpty) return 'Renseignez votre téléphone.';
        return null;
      case 1:
        if (_vehiculeMotorise) {
          if (_immatriculationCtrl.text.trim().isEmpty) return 'Saisissez le numéro de plaque.';
          if (_plaque == null) return 'Prenez la photo de la plaque.';
        }
        return null;
      case 2:
        if (_typePiece == 'CNIB') {
          if (_cnibRecto == null) return 'Photographiez le recto de votre CNIB.';
          if (_cnibVerso == null) return 'Photographiez le verso de votre CNIB.';
        } else if (_passeport == null) {
          return 'Photographiez la page photo de votre passeport.';
        }
        return null;
      case 3:
        if (!_peutLivrerColis && !_peutConduire && !_peutCoursierPied) {
          return 'Choisissez au moins une capacité.';
        }
        if (_peutConduire && _photoPermis == null) {
          return 'Le permis est obligatoire pour l\'option Chauffeur (étape Documents).';
        }
        return null;
      default:
        return null;
    }
  }

  Future<void> _capturer(TypePiece type, void Function(PieceCapturee) onOk) async {
    final res = await capturerPiece(
      context,
      type,
      nom: _nomCtrl.text.trim(),
      prenom: _prenomCtrl.text.trim(),
      plaqueSaisie: type == TypePiece.plaque ? _immatriculationCtrl.text : null,
    );
    if (res != null && mounted) setState(() => onOk(res));
  }

  @override
  void dispose() {
    _nomCtrl.dispose(); _prenomCtrl.dispose(); _telephoneCtrl.dispose();
    _adresseCtrl.dispose(); _immatriculationCtrl.dispose(); _marqueCtrl.dispose();
    super.dispose();
  }

  Future<XFile?> _pickImage(ImageSource source) async {
    final picker = ImagePicker();
    return picker.pickImage(source: source, imageQuality: 80);
  }

  void _etapeSuivante() {
    if (_etape < 4) setState(() => _etape++);
  }

  void _etapePrecedente() {
    if (_etape > 0) setState(() => _etape--);
  }

  Future<void> _soumettre() async {
    setState(() { _isLoading = true; _erreur = null; });
    try {
      // 1. Créer le compte Supabase
      final reponse = await SupabaseService.signUp(
        email: widget.email, password: widget.password,
        firstName: _prenomCtrl.text.trim(),
        lastName: _nomCtrl.text.trim(),
        phone: _telephoneCtrl.text.trim(),
        role: widget.role,
      );
      // Code de confirmation par e-mail, si activé dans Supabase
      if (!mounted) return;
      await confirmerEmailSiNecessaire(context, reponse, widget.email);
      final userId = SupabaseService.client.auth.currentUser?.id;
      if (userId == null) throw Exception('Session non ouverte. Connectez-vous puis réessayez.');

      // 2. Envoi des pièces dans le bucket PRIVÉ (avant : les photos
      //    étaient prises mais jamais envoyées)
      final estCnib = _typePiece == 'CNIB';
      final pieceRecto = estCnib ? _cnibRecto! : _passeport!;
      final rectoPath = await SupabaseService.uploadPieceIdentite(
          pieceRecto.fichier, estCnib ? 'cnib_recto' : 'passeport');
      final versoPath = estCnib
          ? await SupabaseService.uploadPieceIdentite(_cnibVerso!.fichier, 'cnib_verso')
          : null;
      final permisPath = _photoPermis != null
          ? await SupabaseService.uploadPieceIdentite(_photoPermis!, 'permis')
          : null;
      final plaquePath = (_vehiculeMotorise && _plaque != null)
          ? await SupabaseService.uploadPieceIdentite(_plaque!.fichier, 'plaque')
          : null;

      // Contrôles automatiques, montrés à l'admin
      final verifAuto = <String, dynamic>{
        (estCnib ? 'cnib_recto' : 'passeport'): pieceRecto.details,
        if (estCnib) 'cnib_verso': _cnibVerso!.details,
        if (_plaque != null && _vehiculeMotorise) 'plaque': _plaque!.details,
      };

      // 3. Profil
      await SupabaseService.updateProfile({
        'city':            _adresseCtrl.text.trim(),
        'vehicle_type':    _typeVehicule,
        'vehicle_plate':   _immatriculationCtrl.text.trim(),
        'vehicle_brand':   _marqueCtrl.text.trim(),
        'document_type':   _typePiece,
        'document_url':    rectoPath,
        'cnib_verso_url':  versoPath,
        if (permisPath != null) 'permis_url': permisPath,
        'verif_auto':      verifAuto,
      });

      // 4. Véhicule (table vehicles : type avec majuscule, cf. contrainte CHECK)
      const typesBdd = {'moto': 'Moto', 'velo': 'Vélo', 'voiture': 'Voiture'};
      if (typesBdd.containsKey(_typeVehicule)) {
        await SupabaseService.upsertVehicle({
          'type': typesBdd[_typeVehicule],
          'license_plate': _immatriculationCtrl.text.trim(),
          if (plaquePath != null) 'photo_url': plaquePath,
        });

        String? cnibUrl, permisUrl, vehiculeUrl;

        // Upload Photo CNIB
        if (_photoCNIB != null) {
          cnibUrl = await SupabaseService.uploadImage(
            _photoCNIB!,
            'documents',
            'cnib_${DateTime.now().millisecondsSinceEpoch}.jpg',
            subfolder: 'cnib',
          );
        }
        // Upload Photo Permis
        if (_photoPermis != null) {
          permisUrl = await SupabaseService.uploadImage(
            _photoPermis!,
            'documents',
            'permis_${DateTime.now().millisecondsSinceEpoch}.jpg',
            subfolder: 'permis',
          );
        }
        // Upload Photo Véhicule
        if (_photoVehicule != null) {
          vehiculeUrl = await SupabaseService.uploadImage(
            _photoVehicule!,
            'documents',
            'vehicule_${DateTime.now().millisecondsSinceEpoch}.jpg',
            subfolder: 'vehicules',
          );
        }

        // Mettre à jour le profil avec les URLs et solde initial
        await SupabaseService.updateProfile({
          'country': 'Burkina Faso',
          'city': _adresseCtrl.text.trim(),
          'wallet_balance': 0.0,
          if (cnibUrl != null) 'document_url': cnibUrl,
          if (permisUrl != null) 'permis_url': permisUrl,
          if (vehiculeUrl != null) 'vehicle_photo_url': vehiculeUrl,
        });

        // Sauvegarder localement
        await goDeliverState.saveProfileToPrefs(
          name: '${_prenomCtrl.text.trim()} ${_nomCtrl.text.trim()}',
          email: widget.email,
          phone: _telephoneCtrl.text.trim(),
        );
      }

      // 5. Capacités
      await SupabaseService.client.from('capacites_acteurs').upsert({
        'acteur_id':          userId,
        'peut_livrer_colis':  _peutLivrerColis,
        'peut_conduire':      _peutConduire,
        'peut_coursier_pied': _peutCoursierPied,
        'permis_valide':      false, // toujours false à l'inscription
        if (permisPath != null) 'permis_url': permisPath,
      });

      // 6. Envoi du dossier à l'administration → « en attente de validation »
      final erreurDossier = await SupabaseService.soumettreDossierLivreur();
      if (erreurDossier != null) throw Exception(erreurDossier);

      // 7. Charger le profil dans goDeliverState
      await goDeliverState.loadProfileFromPrefs();

      if (!mounted) return;
      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Row(children: [
            Icon(Icons.hourglass_top_rounded, color: Colors.orange),
            SizedBox(width: 8),
            Expanded(child: Text('Dossier envoyé', style: TextStyle(fontSize: 17))),
          ]),
          content: const Text(
            'Notre équipe vérifie vos documents (sous 24 h en général).\n\n'
            'Vous pourrez accepter des courses dès que votre compte sera validé. '
            'Vous suivez l\'avancement dans « Mes documents ».',
            style: TextStyle(height: 1.4),
          ),
          actions: [
            ElevatedButton(onPressed: () => Navigator.pop(ctx), child: const Text('Compris')),
          ],
        ),
      );
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(context,
          MaterialPageRoute(builder: (_) => const HomeLivreurScreen()),
          (route) => false);
    } catch (e) {
      if (mounted) setState(() { _isLoading = false; _erreur = messageErreurInscription(e); });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _blue, elevation: 0,
        leading: _etape > 0
            ? IconButton(icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
                onPressed: _etapePrecedente)
            : IconButton(icon: const Icon(Icons.close_rounded, color: Colors.white),
                onPressed: () => Navigator.pop(context)),
        title: Text(_titreBarre, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
        centerTitle: true,
        bottom: PreferredSize(preferredSize: const Size.fromHeight(4), child: _buildProgressBar()),
      ),
      body: _buildBody(),
      bottomNavigationBar: _buildBottomBar(),
    );
  }

  String get _titreBarre {
    switch (_etape) {
      case 0: return 'Informations personnelles';
      case 1: return 'Votre véhicule';
      case 2: return 'Documents';
      case 3: return 'Mes capacités';
      case 4: return 'Récapitulatif';
      default: return '';
    }
  }

  Widget _buildProgressBar() {
    return Container(height: 4, color: Colors.white.withOpacity(0.3),
      child: FractionallySizedBox(alignment: Alignment.centerLeft,
          widthFactor: (_etape + 1) / 5, child: Container(color: Colors.white)));
  }

  Widget _buildBody() {
    switch (_etape) {
      case 0: return _buildInfosPerso();
      case 1: return _buildVehicule();
      case 2: return _buildDocuments();
      case 3: return _buildCapacites();
      case 4: return _buildRecap();
      default: return const SizedBox();
    }
  }

  // ── Étape 0 : Infos perso ─────────────────────────────────────
  Widget _buildInfosPerso() {
    return SingleChildScrollView(padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _sectionTitre('Vos informations personnelles'),
        _champ(label: 'Prénom', controller: _prenomCtrl, icon: Icons.person_outline_rounded, hint: 'Votre prénom'),
        const SizedBox(height: 14),
        _champ(label: 'Nom', controller: _nomCtrl, icon: Icons.person_outline_rounded, hint: 'Votre nom de famille'),
        const SizedBox(height: 14),
        _champ(label: 'Téléphone', controller: _telephoneCtrl, icon: Icons.phone_outlined,
            hint: '+226 XX XX XX XX', type: TextInputType.phone),
        const SizedBox(height: 14),
        _champ(label: 'Adresse / Secteur', controller: _adresseCtrl, icon: Icons.location_on_outlined,
            hint: 'Ex: Secteur 15, Ouagadougou'),
        const SizedBox(height: 14),
        Text('Date de naissance', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: _dark)),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: () async {
            final d = await showDatePicker(context: context,
                initialDate: DateTime(1995), firstDate: DateTime(1950), lastDate: DateTime(2006));
            if (d != null) setState(() => _dateNaissance = d);
          },
          child: Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(color: _white, borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.grey.shade300)),
            child: Row(children: [
              const Icon(Icons.calendar_today_rounded, color: _blue, size: 20),
              const SizedBox(width: 10),
              Text(_dateNaissance != null
                  ? '${_dateNaissance!.day}/${_dateNaissance!.month}/${_dateNaissance!.year}'
                  : 'Sélectionnez votre date de naissance',
                  style: TextStyle(color: _dateNaissance != null ? _dark : _grey, fontSize: 14)),
            ])),
        ),
        const SizedBox(height: 20),
      ]));
  }

  // ── Étape 1 : Véhicule ────────────────────────────────────────
  Widget _buildVehicule() {
    final types = [
      {'code': 'moto',   'label': 'Moto',   'icon': Icons.two_wheeler_rounded},
      {'code': 'velo',   'label': 'Vélo',   'icon': Icons.pedal_bike_rounded},
      {'code': 'voiture','label': 'Voiture','icon': Icons.directions_car_rounded},
      {'code': 'aucun',  'label': 'À pied', 'icon': Icons.directions_walk_rounded},
    ];
    return SingleChildScrollView(padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _sectionTitre('Type de véhicule'),
        GridView.count(crossAxisCount: 2, shrinkWrap: true, crossAxisSpacing: 12, mainAxisSpacing: 12,
          childAspectRatio: 2.5, physics: const NeverScrollableScrollPhysics(),
          children: types.map((t) {
            final selected = _typeVehicule == t['code'];
            return GestureDetector(
              onTap: () => setState(() => _typeVehicule = t['code'] as String),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: selected ? _blue.withOpacity(0.1) : _white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: selected ? _blue : Colors.grey.shade300, width: selected ? 2 : 1)),
                child: Row(children: [
                  Icon(t['icon'] as IconData, color: selected ? _blue : _grey, size: 22),
                  const SizedBox(width: 8),
                  Text(t['label'] as String, style: TextStyle(fontWeight: FontWeight.w600,
                      color: selected ? _blue : _dark, fontSize: 13)),
                  if (selected) ...[const Spacer(), Icon(Icons.check_circle_rounded, color: _blue, size: 16)],
                ])));
          }).toList()),
        if (_typeVehicule != 'aucun') ...[
          const SizedBox(height: 20),
          _sectionTitre('Informations du véhicule'),
          _champ(label: 'Plaque d\'immatriculation', controller: _immatriculationCtrl,
              icon: Icons.credit_card_rounded, hint: 'Ex: 12 AB 345'),
          const SizedBox(height: 14),
          _champ(label: 'Marque / Modèle', controller: _marqueCtrl,
              icon: Icons.directions_car_rounded, hint: 'Ex: Honda CG 125'),
          const SizedBox(height: 20),
          if (_vehiculeMotorise) ...[
            _sectionTitre('Photo de la plaque d\'immatriculation'),
            _infoBox(Icons.info_outline_rounded, _blue,
                'Saisissez d\'abord le numéro, puis photographiez la plaque : '
                'nous vérifions que les deux correspondent.'),
            const SizedBox(height: 12),
            _boutonPiece(_plaque, 'Photographier la plaque', () {
              if (_immatriculationCtrl.text.trim().isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                    content: Text('Saisissez d\'abord le numéro de plaque.')));
                return;
              }
              _capturer(TypePiece.plaque, (p) {
                _plaque = p;
                _plaqueVerifieePour = _compact(_immatriculationCtrl.text);
              });
            }),
          ],
        ],
        const SizedBox(height: 20),
      ]));
  }

  // ── Étape 2 : Documents ───────────────────────────────────────
  Widget _buildDocuments() {
    return SingleChildScrollView(padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _sectionTitre('Pièce d\'identité'),
        _infoBox(Icons.info_outline_rounded, _blue,
            'Vos documents sont vérifiés automatiquement, puis par notre équipe sous 24h. '
            'Ils restent privés : seuls vous et l\'administration GoDeliver y avez accès.'),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: _choixPiece('CNIB', Icons.badge_outlined, 'Recto + verso')),
          const SizedBox(width: 12),
          Expanded(child: _choixPiece('Passeport', Icons.menu_book_rounded, 'Page photo')),
        ]),
        const SizedBox(height: 14),
        if (_typePiece == 'CNIB') ...[
          _boutonPiece(_cnibRecto, 'Recto de la CNIB (face avec photo)',
              () => _capturer(TypePiece.cnibRecto, (p) => _cnibRecto = p)),
          const SizedBox(height: 12),
          _boutonPiece(_cnibVerso, 'Verso de la CNIB',
              () => _capturer(TypePiece.cnibVerso, (p) => _cnibVerso = p)),
        ] else
          _boutonPiece(_passeport, 'Page photo du passeport',
              () => _capturer(TypePiece.passeport, (p) => _passeport = p)),
        const SizedBox(height: 20),
        _sectionTitre('Permis de conduire (optionnel)'),
        _infoBox(Icons.info_outline_rounded, _teal,
            'Le permis est requis uniquement si vous souhaitez proposer des services de chauffeur. '
            'Il sera validé manuellement par notre équipe avant que vous apparaissiez comme chauffeur.'),
        const SizedBox(height: 12),
        _boutonPhoto(_photoPermis, 'Photographier votre permis (optionnel)', () async {
          final f = await _pickImage(ImageSource.camera);
          if (f != null) setState(() => _photoPermis = f);
        }),
        const SizedBox(height: 20),
      ]));
  }

  // ── Étape 3 : Capacités ───────────────────────────────────────
  Widget _buildCapacites() {
    return SingleChildScrollView(padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _sectionTitre('Mes capacités'),
        _infoBox(Icons.info_outline_rounded, _blue,
            'Choisissez les services que vous souhaitez proposer. '
            'Vous pouvez en choisir plusieurs. Vous pourrez modifier ces choix plus tard dans votre profil.'),
        const SizedBox(height: 20),

        // ── Livreur de colis ──
        _carteCapacite(
          icon: Icons.delivery_dining_rounded,
          couleur: _blue,
          titre: 'Livreur de colis',
          description: 'Livrez des colis et produits achetés sur l\'application. '
              'Disponible pour tous les livreurs inscrits.',
          badge: 'Disponible immédiatement',
          badgeColor: _green,
          checked: _peutLivrerColis,
          onChanged: (val) => setState(() => _peutLivrerColis = val),
          documentsRequis: ['CNIB'],
          validationAuto: true,
        ),
        const SizedBox(height: 14),

        // ── Chauffeur ──
        _carteCapacite(
          icon: Icons.drive_eta_rounded,
          couleur: const Color(0xFF00897B),
          titre: 'Chauffeur (transport de personnes)',
          description: 'Transportez des personnes avec votre véhicule. '
              'Nécessite un permis de conduire valide qui sera vérifié par notre équipe.',
          badge: 'Validation admin requise',
          badgeColor: Colors.orange,
          checked: _peutConduire,
          onChanged: (val) {
            setState(() => _peutConduire = val);
            if (val && _photoPermis == null) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('N\'oubliez pas d\'ajouter votre permis à l\'étape précédente !'),
                    backgroundColor: Colors.orange));
            }
          },
          documentsRequis: ['CNIB', 'Permis de conduire'],
          validationAuto: false,
          avertissement: _peutConduire && _photoPermis == null
              ? 'Vous n\'avez pas encore ajouté votre permis. Revenez à l\'étape Documents.'
              : null,
        ),
        const SizedBox(height: 14),

        // ── Expédition à la gare ──
        _carteCapacite(
          icon: Icons.directions_bus_rounded,
          couleur: const Color(0xFFF59E0B),
          titre: 'Expédition à la gare',
          description: 'Effectuez des dépôts, réceptions et expéditions de colis en gare '
              'routière ou ferroviaire. Idéal pour les liaisons interurbaines.',
          badge: 'Disponible immédiatement',
          badgeColor: _green,
          checked: _peutCoursierPied,
          onChanged: (val) => setState(() => _peutCoursierPied = val),
          documentsRequis: ['CNIB'],
          validationAuto: true,
        ),

        const SizedBox(height: 20),

        // Message si rien de coché
        if (!_peutLivrerColis && !_peutConduire && !_peutCoursierPied)
          _infoBox(Icons.warning_amber_rounded, Colors.red,
              'Vous devez choisir au moins une capacité pour continuer.'),

        // Récap des capacités choisies
        if (_peutLivrerColis || _peutConduire || _peutCoursierPied) ...[
          const SizedBox(height: 8),
          Container(padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: _green.withOpacity(0.06), borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _green.withOpacity(0.2))),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Icon(Icons.check_circle_rounded, color: _green, size: 16),
                const SizedBox(width: 6),
                const Text('Capacités sélectionnées', style: TextStyle(fontWeight: FontWeight.bold,
                    color: _green, fontSize: 13)),
              ]),
              const SizedBox(height: 8),
              if (_peutLivrerColis)  _recapCapacite('Livreur de colis', Icons.delivery_dining_rounded, _blue),
              if (_peutConduire)     _recapCapacite('Chauffeur (en attente de validation)', Icons.drive_eta_rounded, Colors.orange),
              if (_peutCoursierPied) _recapCapacite('Expédition à la gare', Icons.directions_bus_rounded, const Color(0xFFF59E0B)),
            ])),
        ],
        const SizedBox(height: 20),
      ]));
  }

  Widget _carteCapacite({
    required IconData icon, required Color couleur,
    required String titre, required String description,
    required String badge, required Color badgeColor,
    required bool checked, required Function(bool) onChanged,
    required List<String> documentsRequis, required bool validationAuto,
    String? avertissement,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: checked ? couleur.withOpacity(0.06) : _white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: checked ? couleur : Colors.grey.shade200, width: checked ? 2 : 1)),
      child: Column(children: [
        // En-tête cliquable
        InkWell(
          onTap: () => onChanged(!checked),
          borderRadius: BorderRadius.circular(16),
          child: Padding(padding: const EdgeInsets.all(16),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(width: 48, height: 48,
                decoration: BoxDecoration(
                    color: checked ? couleur.withOpacity(0.15) : Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(12)),
                child: Icon(icon, color: checked ? couleur : Colors.grey, size: 24)),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: Text(titre, style: TextStyle(fontWeight: FontWeight.bold,
                      fontSize: 14, color: checked ? couleur : _dark))),
                  Checkbox(value: checked, onChanged: (v) => onChanged(v ?? false),
                      activeColor: couleur, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4))),
                ]),
                Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: badgeColor.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                  child: Text(badge, style: TextStyle(fontSize: 11, color: badgeColor, fontWeight: FontWeight.w600))),
                const SizedBox(height: 6),
                Text(description, style: const TextStyle(fontSize: 12, color: _grey, height: 1.4)),
              ])),
            ])),
        ),

        // Documents requis
        if (checked) ...[
          Divider(height: 1, color: couleur.withOpacity(0.2)),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Documents requis :', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: couleur)),
              const SizedBox(height: 6),
              ...documentsRequis.map((d) => Padding(padding: const EdgeInsets.only(bottom: 4),
                child: Row(children: [
                  Icon(Icons.check_circle_outline_rounded, size: 14, color: couleur),
                  const SizedBox(width: 6),
                  Text(d, style: const TextStyle(fontSize: 12, color: _grey)),
                ]))),
              if (!validationAuto) ...[
                const SizedBox(height: 4),
                Row(children: [
                  Icon(Icons.admin_panel_settings_rounded, size: 14, color: Colors.orange),
                  const SizedBox(width: 6),
                  const Text('Validation manuelle par l\'équipe GoDeliver', style: TextStyle(fontSize: 12, color: Colors.orange)),
                ]),
              ],
              if (avertissement != null) ...[
                const SizedBox(height: 8),
                _infoBox(Icons.warning_amber_rounded, Colors.orange, avertissement),
              ],
            ])),
        ],
      ]),
    );
  }

  Widget _recapCapacite(String label, IconData icon, Color couleur) {
    return Padding(padding: const EdgeInsets.only(bottom: 6),
      child: Row(children: [
        Icon(icon, size: 14, color: couleur),
        const SizedBox(width: 6),
        Text(label, style: TextStyle(fontSize: 12, color: couleur, fontWeight: FontWeight.w500)),
      ]));
  }

  // ── Étape 4 : Récapitulatif ───────────────────────────────────
  Widget _buildRecap() {
    return SingleChildScrollView(padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _sectionTitre('Récapitulatif de votre inscription'),

        Container(decoration: BoxDecoration(color: _white, borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.shade200)),
          child: Column(children: [
            _recapLigne('Prénom', _prenomCtrl.text, Icons.person_outline_rounded),
            _div(),
            _recapLigne('Nom', _nomCtrl.text, Icons.person_outline_rounded),
            _div(),
            _recapLigne('Téléphone', _telephoneCtrl.text, Icons.phone_outlined),
            _div(),
            _recapLigne('Email', widget.email, Icons.email_outlined),
            _div(),
            _recapLigne('Adresse', _adresseCtrl.text, Icons.location_on_outlined),
            _div(),
            _recapLigne('Véhicule', _typeVehicule == 'aucun' ? 'À pied' : _typeVehicule.capitalize(), Icons.two_wheeler_rounded),
            if (_typeVehicule != 'aucun') ...[
              _div(),
              _recapLigne('Immatriculation', _immatriculationCtrl.text, Icons.credit_card_rounded),
            ],
            _div(),
            _recapLigne('Pièce d\'identité',
                _typePiece == 'CNIB' ? 'CNIB (recto + verso)' : 'Passeport', Icons.badge_outlined),
          ])),

        const SizedBox(height: 16),
        _sectionTitre('Capacités sélectionnées'),
        Container(padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: _white, borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey.shade200)),
          child: Column(children: [
            _capaciteRecapLigne('Livreur de colis', Icons.delivery_dining_rounded, _blue, _peutLivrerColis),
            const SizedBox(height: 8),
            _capaciteRecapLigne('Chauffeur', Icons.drive_eta_rounded, const Color(0xFF00897B), _peutConduire,
                note: _peutConduire ? '(en attente validation permis)' : null),
            const SizedBox(height: 8),
            _capaciteRecapLigne('Expédition à la gare', Icons.directions_bus_rounded, const Color(0xFFF59E0B), _peutCoursierPied),
          ])),

        if (_erreur != null) ...[
          const SizedBox(height: 12),
          _infoBox(Icons.error_outline_rounded, Colors.red, _erreur!),
        ],
        const SizedBox(height: 20),
      ]));
  }

  Widget _capaciteRecapLigne(String label, IconData icon, Color couleur, bool actif, {String? note}) {
    return Row(children: [
      Icon(icon, size: 20, color: actif ? couleur : Colors.grey.shade300),
      const SizedBox(width: 10),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500,
            color: actif ? _dark : Colors.grey.shade400)),
        if (note != null && actif)
          Text(note, style: TextStyle(fontSize: 11, color: Colors.orange)),
      ])),
      Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
            color: actif ? couleur.withOpacity(0.1) : Colors.grey.shade100,
            borderRadius: BorderRadius.circular(10)),
        child: Text(actif ? 'Activé' : 'Non activé',
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600,
                color: actif ? couleur : Colors.grey.shade400))),
    ]);
  }

  // ── Bottom bar ────────────────────────────────────────────────
  Widget _buildBottomBar() {
    final blocage = _raisonBlocage;
    final canContinue = blocage == null && !_isLoading;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      decoration: BoxDecoration(color: _white,
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 10, offset: const Offset(0, -3))]),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        // Indicateur d'étapes
        Row(mainAxisAlignment: MainAxisAlignment.center, children: List.generate(5, (i) =>
            Container(margin: const EdgeInsets.symmetric(horizontal: 3),
              width: _etape == i ? 20 : 8, height: 8,
              decoration: BoxDecoration(
                  color: _etape >= i ? _blue : Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(4))))),
        const SizedBox(height: 12),
        if (blocage != null) ...[
          Text(blocage, textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: _grey)),
          const SizedBox(height: 8),
        ],
        SizedBox(width: double.infinity, height: 50,
          child: ElevatedButton(
            onPressed: canContinue ? (_etape == 4 ? _soumettre : _etapeSuivante) : null,
            style: ElevatedButton.styleFrom(
                backgroundColor: _blue,
                disabledBackgroundColor: Colors.grey.shade300,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), elevation: 0),
            child: _isLoading
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : Text(_etape == 4 ? 'Finaliser l\'inscription' : 'Continuer',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)))),
      ]));
  }

  // ── Helpers UI ────────────────────────────────────────────────
  Widget _sectionTitre(String t) => Padding(padding: const EdgeInsets.only(bottom: 12),
      child: Text(t, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: _dark)));

  Widget _champ({required String label, required TextEditingController controller,
      required IconData icon, required String hint, TextInputType type = TextInputType.text}) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: _dark)),
      const SizedBox(height: 6),
      TextField(controller: controller, keyboardType: type,
        decoration: InputDecoration(prefixIcon: Icon(icon, color: _blue, size: 20),
          hintText: hint, hintStyle: const TextStyle(color: _grey, fontSize: 13),
          filled: true, fillColor: _white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.grey.shade300)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.grey.shade300)),
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12))),
    ]);
  }

  Widget _boutonPhoto(XFile? photo, String label, VoidCallback onTap) {
    return GestureDetector(onTap: onTap,
      child: Container(height: 120,
        decoration: BoxDecoration(
            color: photo != null ? _green.withOpacity(0.05) : _white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: photo != null ? _green : Colors.grey.shade300,
                style: photo == null ? BorderStyle.solid : BorderStyle.solid, width: 1.5)),
        child: photo == null
            ? Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(Icons.camera_alt_rounded, color: _blue, size: 32),
                const SizedBox(height: 8),
                Text(label, style: const TextStyle(color: _blue, fontWeight: FontWeight.w600, fontSize: 13)),
              ])
            : Stack(alignment: Alignment.center, children: [
                ClipRRect(borderRadius: BorderRadius.circular(11),
                  child: kIsWeb
                      ? Container(color: _green.withOpacity(0.1),
                          child: const Icon(Icons.check_circle_rounded, color: _green, size: 48))
                      : Image.file(File(photo.path), fit: BoxFit.cover, width: double.infinity)),
                Positioned(top: 8, right: 8,
                  child: Container(padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(shape: BoxShape.circle, color: _green),
                    child: const Icon(Icons.check_rounded, color: Colors.white, size: 14))),
              ])));
  }

  Widget _choixPiece(String code, IconData icon, String sousTitre) {
    final selected = _typePiece == code;
    return GestureDetector(
      onTap: () => setState(() => _typePiece = code),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? _blue.withOpacity(0.1) : _white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: selected ? _blue : Colors.grey.shade300, width: selected ? 2 : 1)),
        child: Row(children: [
          Icon(icon, color: selected ? _blue : _grey),
          const SizedBox(width: 8),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(code, style: TextStyle(fontWeight: FontWeight.bold, color: selected ? _blue : _dark)),
            Text(sousTitre, style: const TextStyle(fontSize: 11, color: _grey)),
          ])),
          if (selected) const Icon(Icons.check_circle_rounded, color: _blue, size: 18),
        ]),
      ),
    );
  }

  /// Zone photo d'une pièce contrôlée : aperçu + état du contrôle.
  Widget _boutonPiece(PieceCapturee? piece, String label, VoidCallback onTap) {
    if (piece == null) return _boutonPhoto(null, label, onTap);
    final v = piece.verification;
    final (Color c, IconData i, String txt) = piece.forcee
        ? (Colors.red, Icons.report_gmailerrorred_rounded, 'Non reconnue — vérification manuelle')
        : v.verifie
            ? (_green, Icons.verified_rounded, v.message)
            : (Colors.orange, Icons.hourglass_top_rounded, 'Sera vérifiée par notre équipe');
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: _dark)),
      const SizedBox(height: 6),
      _boutonPhoto(piece.fichier, 'Reprendre', onTap),
      const SizedBox(height: 6),
      Row(children: [
        Icon(i, size: 16, color: c),
        const SizedBox(width: 6),
        Expanded(child: Text(txt, style: TextStyle(fontSize: 12, color: c, fontWeight: FontWeight.w600))),
        TextButton(onPressed: onTap, child: const Text('Reprendre')),
      ]),
    ]);
  }

  Widget _recapLigne(String label, String value, IconData icon) {
    return Padding(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(children: [
        Icon(icon, size: 18, color: _blue), const SizedBox(width: 10),
        Expanded(child: Text(label, style: const TextStyle(color: _grey, fontSize: 13))),
        Text(value.isEmpty ? '-' : value, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: _dark)),
      ]));
  }

  Widget _div() => Divider(height: 1, color: Colors.grey.shade100, indent: 16, endIndent: 16);

  Widget _infoBox(IconData icon, Color color, String texte) {
    return Container(padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: color.withOpacity(0.06), borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withOpacity(0.15))),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: color, size: 16), const SizedBox(width: 8),
        Expanded(child: Text(texte, style: TextStyle(color: color, fontSize: 12, height: 1.4))),
      ]));
  }
}

extension StringExtension on String {
  String capitalize() => isEmpty ? this : '${this[0].toUpperCase()}${substring(1)}';
}