import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../services/supabase_service.dart';
import '../../services/godeliver_state.dart';
import '../../services/verification_document.dart';
import '../../Backend/notification_triggers.dart';
import '../page_livreur/home_livreur_screen.dart';
import 'capture_piece.dart';
import 'ui_inscription.dart';
import 'verification_email_screen.dart';

/// Inscription livreur en 5 étapes : Vous → Véhicule → Identité →
/// Services → Validation. Le compte n'est créé qu'à la fin (_soumettre).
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
  static const _etapes = ['Vous', 'Véhicule', 'Identité', 'Services', 'Validation'];
  int _etape = 0;

  static const Color _blue = UiInscription.bleu;
  static const Color _green = UiInscription.succes;
  static const Color _chauffeur = Color(0xFF00897B);
  static const Color _gare = Color(0xFFF59E0B);

  // ── Étape 0 : Vous ────────────────────────────────────────────
  final _nomCtrl = TextEditingController();
  final _prenomCtrl = TextEditingController();
  final _telephoneCtrl = TextEditingController();
  final _adresseCtrl = TextEditingController();
  final _dateNaissCtrl = TextEditingController();

  // ── Étape 1 : Véhicule ────────────────────────────────────────
  String _typeVehicule = 'moto';
  final _immatriculationCtrl = TextEditingController();
  final _marqueCtrl = TextEditingController();
  PieceCapturee? _plaque; // photo de la plaque, contrôlée (moto / voiture)
  String _plaqueVerifieePour = '';

  // ── Étape 2 : Identité ────────────────────────────────────────
  // CNIB (recto + verso), passeport (page photo) ou carte AES (recto + verso)
  String _typePiece = 'CNIB';
  PieceCapturee? _recto;
  PieceCapturee? _verso;
  XFile? _photoPermis;

  // ── Étape 3 : Services ────────────────────────────────────────
  bool _peutLivrerColis = true;
  bool _peutConduire = false;
  bool _peutCoursierPied = false;

  bool _isLoading = false;
  String? _erreur;

  bool get _avecVerso => _typePiece != 'Passeport';
  bool get _vehiculeMotorise => _typeVehicule == 'moto' || _typeVehicule == 'voiture';

  @override
  void initState() {
    super.initState();
    if (widget.firstName != null) _prenomCtrl.text = widget.firstName!;
    if (widget.lastName != null) _nomCtrl.text = widget.lastName!;
    _telephoneCtrl.text = widget.phone;
    // Si le numéro de plaque change après la photo, la photo doit être reprise
    _immatriculationCtrl.addListener(() {
      if (_plaque != null && _compact(_immatriculationCtrl.text) != _plaqueVerifieePour) {
        setState(() => _plaque = null);
      }
    });
    for (final c in [_prenomCtrl, _nomCtrl, _telephoneCtrl, _immatriculationCtrl]) {
      c.addListener(() {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void dispose() {
    for (final c in [
      _nomCtrl, _prenomCtrl, _telephoneCtrl, _adresseCtrl, _dateNaissCtrl,
      _immatriculationCtrl, _marqueCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  static String _compact(String s) => s.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');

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
        if (_recto == null) {
          return _typePiece == 'Passeport'
              ? 'Photographiez la page photo de votre passeport.'
              : 'Photographiez le recto de votre $_typePiece.';
        }
        if (_avecVerso && _verso == null) return 'Photographiez le verso de votre $_typePiece.';
        return null;
      case 3:
        if (!_peutLivrerColis && !_peutConduire && !_peutCoursierPied) {
          return 'Choisissez au moins un service.';
        }
        if (_peutConduire && _photoPermis == null) {
          return 'Le permis est obligatoire pour l\'option Chauffeur (étape Identité).';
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

  void _suivant() {
    if (_etape < 4) setState(() => _etape++);
  }

  void _retour() {
    if (_etape == 0) {
      Navigator.pop(context);
    } else {
      setState(() => _etape--);
    }
  }

  Future<void> _soumettre() async {
    setState(() {
      _isLoading = true;
      _erreur = null;
    });
    try {
      // 1. Créer le compte Supabase
      final reponse = await SupabaseService.signUp(
        email: widget.email,
        password: widget.password,
        firstName: _prenomCtrl.text.trim(),
        lastName: _nomCtrl.text.trim(),
        phone: _telephoneCtrl.text.trim(),
        role: widget.role,
      );
      if (!mounted) return;
      await confirmerEmailSiNecessaire(context, reponse, widget.email);
      final userId = SupabaseService.client.auth.currentUser?.id;
      if (userId == null) throw Exception('Session non ouverte. Connectez-vous puis réessayez.');

      // 2. Pièces → espace PRIVÉ « pieces_identite »
      final (String cleRecto, String cleVerso) = switch (_typePiece) {
        'Passeport' => ('passeport', ''),
        'Carte AES' => ('aes_recto', 'aes_verso'),
        _ => ('cnib_recto', 'cnib_verso'),
      };
      final rectoPath = await SupabaseService.uploadPieceIdentite(_recto!.fichier, cleRecto);
      final versoPath = _avecVerso
          ? await SupabaseService.uploadPieceIdentite(_verso!.fichier, cleVerso)
          : null;
      final permisPath = _photoPermis != null
          ? await SupabaseService.uploadPieceIdentite(_photoPermis!, 'permis')
          : null;
      final plaquePath = (_vehiculeMotorise && _plaque != null)
          ? await SupabaseService.uploadPieceIdentite(_plaque!.fichier, 'plaque')
          : null;

      // Contrôles automatiques, montrés à l'admin
      final verifAuto = <String, dynamic>{
        cleRecto: _recto!.details,
        if (_avecVerso) cleVerso: _verso!.details,
        if (_plaque != null && _vehiculeMotorise) 'plaque': _plaque!.details,
      };

      // 3. Profil
      await SupabaseService.updateProfile({
        'city': _adresseCtrl.text.trim(),
        if (_dateNaissCtrl.text.isNotEmpty) 'birth_date': _dateNaissCtrl.text,
        'vehicle_type': _typeVehicule,
        'vehicle_plate': _immatriculationCtrl.text.trim(),
        'vehicle_brand': _marqueCtrl.text.trim(),
        'document_type': _typePiece,
        'document_url': rectoPath,
        'cnib_verso_url': versoPath,
        if (permisPath != null) 'permis_url': permisPath,
        'verif_auto': verifAuto,
        'country': 'Burkina Faso',
      });

      // 4. Véhicule (table vehicles : type avec majuscule, cf. contrainte CHECK)
      const typesBdd = {'moto': 'Moto', 'velo': 'Vélo', 'voiture': 'Voiture'};
      if (typesBdd.containsKey(_typeVehicule)) {
        await SupabaseService.upsertVehicle({
          'type': typesBdd[_typeVehicule],
          'license_plate': _immatriculationCtrl.text.trim(),
          if (plaquePath != null) 'photo_url': plaquePath,
        });
      }

      await goDeliverState.saveProfileToPrefs(
        name: '${_prenomCtrl.text.trim()} ${_nomCtrl.text.trim()}',
        email: widget.email,
        phone: _telephoneCtrl.text.trim(),
      );

      // 5. Services proposés
      await SupabaseService.client.from('capacites_acteurs').upsert({
        'acteur_id': userId,
        'peut_livrer_colis': _peutLivrerColis,
        'peut_conduire': _peutConduire,
        'peut_coursier_pied': _peutCoursierPied,
        'permis_valide': false, // toujours false à l'inscription
        if (permisPath != null) 'permis_url': permisPath,
      });

      // 6. Envoi du dossier à l'administration → « en attente de validation »
      final erreurDossier = await SupabaseService.soumettreDossierLivreur();
      if (erreurDossier != null) throw Exception(erreurDossier);

      await goDeliverState.loadProfileFromPrefs();

      try {
        await NotificationTriggers.bienvenue(
          userId: userId,
          prenom: _prenomCtrl.text.trim(),
          role: 'livreur',
          email: widget.email,
        );
      } catch (e) {
        debugPrint('⚠️ Notif bienvenue livreur : $e');
      }

      if (!mounted) return;
      setState(() => _isLoading = false);
      await _afficherSucces();
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _erreur = messageErreurInscription(e);
        });
      }
    }
  }

  Future<void> _afficherSucces() async {
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(gradient: UiInscription.degrade, shape: BoxShape.circle),
              child: const Icon(Icons.hourglass_top_rounded, color: Colors.white, size: 34),
            ),
            const SizedBox(height: 16),
            const Text('Dossier envoyé !',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: UiInscription.texte)),
            const SizedBox(height: 8),
            const Text(
              'Notre équipe vérifie vos documents (sous 24 h en général). Vous pourrez '
              'accepter des courses dès que votre compte sera validé. Suivez l\'avancement '
              'dans « Mes documents ».',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: UiInscription.gris, height: 1.45),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: DecoratedBox(
                decoration: BoxDecoration(gradient: UiInscription.degrade, borderRadius: BorderRadius.circular(14)),
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text('Compris', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const HomeLivreurScreen()),
      (route) => false,
    );
  }

  // ── Interface ─────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final (String titre, String sous, IconData icone) = switch (_etape) {
      0 => ('Parlez-nous de vous', 'Vos coordonnées de livreur', Icons.person_rounded),
      1 => ('Votre véhicule', 'Comment livrez-vous ?', Icons.two_wheeler_rounded),
      2 => ('Pièce d\'identité', 'Vérifiée automatiquement puis par notre équipe', Icons.verified_user_rounded),
      3 => ('Vos services', 'Ce que vous proposez aux clients', Icons.handshake_rounded),
      _ => ('Tout est prêt', 'Vérifiez avant d\'envoyer votre dossier', Icons.rocket_launch_rounded),
    };
    final blocage = _raisonBlocage;

    return PopScope(
      canPop: _etape == 0 && !_isLoading,
      onPopInvokedWithResult: (aQuitte, _) {
        if (!aQuitte && !_isLoading && _etape > 0) setState(() => _etape--);
      },
      child: Scaffold(
        backgroundColor: UiInscription.fond,
        body: Column(children: [
          EnTeteInscription(
            titre: titre,
            sousTitre: sous,
            icone: icone,
            etapes: _etapes,
            etapeActuelle: _etape,
            onRetour: _isLoading ? () {} : _retour,
          ),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: SingleChildScrollView(
                    key: ValueKey(_etape),
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                    physics: const BouncingScrollPhysics(),
                    child: switch (_etape) {
                      0 => _etapeVous(),
                      1 => _etapeVehicule(),
                      2 => _etapeIdentite(),
                      3 => _etapeServices(),
                      _ => _etapeValidation(),
                    },
                  ),
                ),
              ),
            ),
          ),
          BarreActionsInscription(
            afficherRetour: _etape > 0,
            onRetour: _retour,
            onContinuer: blocage == null ? (_etape == 4 ? _soumettre : _suivant) : null,
            chargement: _isLoading,
            aide: blocage,
            libelle: _etape == 4 ? 'Envoyer mon dossier' : 'Continuer',
          ),
        ]),
      ),
    );
  }

  // ── Étape 0 : Vous ────────────────────────────────────────────
  Widget _etapeVous() {
    return Column(children: [
      CarteSection(
        icone: Icons.badge_outlined,
        titre: 'Identité',
        sousTitre: 'Doit correspondre à votre pièce d\'identité',
        child: Column(children: [
          Row(children: [
            Expanded(
              child: ChampInscription(
                controller: _prenomCtrl, label: 'Prénom', hint: 'Ibrahim', icone: Icons.person_outline_rounded),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ChampInscription(
                controller: _nomCtrl, label: 'Nom', hint: 'KOURAOGO', icone: Icons.person_outline_rounded),
            ),
          ]),
          const SizedBox(height: 12),
          ChampInscription(
            controller: _dateNaissCtrl,
            label: 'Date de naissance',
            hint: 'JJ/MM/AAAA',
            icone: Icons.cake_outlined,
            onTap: () async {
              final d = await showDatePicker(
                context: context,
                initialDate: DateTime(1995),
                firstDate: DateTime(1950),
                lastDate: DateTime(DateTime.now().year - 18),
              );
              if (d != null) {
                _dateNaissCtrl.text =
                    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
              }
            },
          ),
        ]),
      ),
      CarteSection(
        icone: Icons.contact_phone_outlined,
        titre: 'Coordonnées',
        child: Column(children: [
          ChampInscription(
            controller: _telephoneCtrl, label: 'Téléphone', hint: '+226 67 56 71 84',
            icone: Icons.phone_outlined, clavier: TextInputType.phone,
          ),
          const SizedBox(height: 12),
          ChampInscription(
            controller: _adresseCtrl, label: 'Quartier / Secteur', hint: 'Ex : Secteur 15, Ouagadougou',
            icone: Icons.location_on_outlined,
          ),
        ]),
      ),
    ]);
  }

  // ── Étape 1 : Véhicule ────────────────────────────────────────
  Widget _etapeVehicule() {
    const types = [
      ('moto', 'Moto', Icons.two_wheeler_rounded),
      ('velo', 'Vélo', Icons.pedal_bike_rounded),
      ('voiture', 'Voiture', Icons.directions_car_rounded),
      ('aucun', 'À pied', Icons.directions_walk_rounded),
    ];
    return Column(children: [
      CarteSection(
        icone: Icons.commute_rounded,
        titre: 'Type de véhicule',
        child: Row(
          children: types.map((t) {
            final sel = _typeVehicule == t.$1;
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: t.$1 == 'aucun' ? 0 : 8),
                child: GestureDetector(
                  onTap: () => setState(() => _typeVehicule = t.$1),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      gradient: sel ? UiInscription.degrade : null,
                      color: sel ? null : const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: sel ? Colors.transparent : UiInscription.bord),
                    ),
                    child: Column(children: [
                      Icon(t.$3, color: sel ? Colors.white : UiInscription.gris, size: 24),
                      const SizedBox(height: 4),
                      Text(t.$2,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: sel ? Colors.white : UiInscription.texte,
                          )),
                    ]),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
      if (_typeVehicule != 'aucun')
        CarteSection(
          icone: Icons.pin_outlined,
          titre: 'Informations du véhicule',
          child: Column(children: [
            ChampInscription(
              controller: _immatriculationCtrl, label: 'Plaque d\'immatriculation', hint: 'Ex : 0920 1DQ 03',
              icone: Icons.credit_card_rounded,
            ),
            const SizedBox(height: 12),
            ChampInscription(
              controller: _marqueCtrl, label: 'Marque / Modèle', hint: 'Ex : Honda CG 125',
              icone: Icons.two_wheeler_rounded,
            ),
            if (_vehiculeMotorise) ...[
              const SizedBox(height: 14),
              TuilePhoto(
                titre: 'Photo de la plaque',
                sousTitre: 'Saisissez d\'abord le numéro',
                piece: _plaque,
                icone: Icons.pin_outlined,
                onTap: () {
                  if (_immatriculationCtrl.text.trim().isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Saisissez d\'abord le numéro de plaque.')));
                    return;
                  }
                  _capturer(TypePiece.plaque, (p) {
                    _plaque = p;
                    _plaqueVerifieePour = _compact(_immatriculationCtrl.text);
                  });
                },
              ),
              const BulleInfo(
                texte: 'Nous vérifions que le numéro saisi correspond à la plaque photographiée.',
              ),
            ],
          ]),
        ),
    ]);
  }

  // ── Étape 2 : Identité ────────────────────────────────────────
  Widget _etapeIdentite() {
    final (TypePiece typeRecto, TypePiece? typeVerso, String nomRecto, String nomVerso) = switch (_typePiece) {
      'Passeport' => (TypePiece.passeport, null, 'Page photo du passeport', ''),
      'Carte AES' => (TypePiece.aesRecto, TypePiece.aesVerso, 'Recto de la carte AES', 'Verso de la carte AES'),
      _ => (TypePiece.cnibRecto, TypePiece.cnibVerso, 'Recto de la CNIB', 'Verso de la CNIB'),
    };
    return Column(children: [
      CarteSection(
        icone: Icons.badge_outlined,
        titre: 'Quelle pièce avez-vous ?',
        child: ChoixPieceIdentite(
          valeur: _typePiece,
          onChange: (v) => setState(() {
            if (v == _typePiece) return;
            _typePiece = v;
            _recto = null;
            _verso = null;
          }),
        ),
      ),
      CarteSection(
        icone: Icons.document_scanner_outlined,
        titre: 'Photos de la pièce',
        sousTitre: 'Vérifiées automatiquement',
        child: Column(children: [
          TuilePhoto(
            titre: nomRecto,
            sousTitre: 'Face avec votre photo',
            piece: _recto,
            icone: Icons.badge_outlined,
            onTap: () => _capturer(typeRecto, (p) => _recto = p),
          ),
          if (typeVerso != null)
            TuilePhoto(
              titre: nomVerso,
              sousTitre: 'Retournez la carte',
              piece: _verso,
              icone: Icons.flip_rounded,
              onTap: () => _capturer(typeVerso, (p) => _verso = p),
            ),
          const SizedBox(height: 4),
          const BulleInfo(
            icone: Icons.lock_outline_rounded,
            texte: 'Vos documents restent privés : seuls vous et l\'administration GoDeliver y avez accès.',
          ),
        ]),
      ),
      CarteSection(
        icone: Icons.drive_eta_outlined,
        titre: 'Permis de conduire',
        sousTitre: 'Obligatoire seulement pour le service Chauffeur',
        couleur: _chauffeur,
        child: TuilePhoto(
          titre: 'Permis de conduire',
          fichier: _photoPermis,
          icone: Icons.credit_card_rounded,
          optionnelle: true,
          onTap: () async {
            final f = await ImagePicker().pickImage(source: ImageSource.camera, imageQuality: 80);
            if (f != null && mounted) setState(() => _photoPermis = f);
          },
        ),
      ),
    ]);
  }

  // ── Étape 3 : Services ────────────────────────────────────────
  Widget _etapeServices() {
    return Column(children: [
      const Padding(
        padding: EdgeInsets.only(bottom: 12),
        child: BulleInfo(
          texte: 'Choisissez un ou plusieurs services. Vous pourrez les modifier plus tard dans votre profil.',
        ),
      ),
      _carteService(
        icone: Icons.delivery_dining_rounded,
        couleur: _blue,
        titre: 'Livreur de colis',
        description: 'Livrez les colis et les achats faits sur l\'application.',
        badge: 'Disponible dès validation',
        coche: _peutLivrerColis,
        onChange: (v) => setState(() => _peutLivrerColis = v),
      ),
      _carteService(
        icone: Icons.drive_eta_rounded,
        couleur: _chauffeur,
        titre: 'Chauffeur',
        description: 'Transportez des personnes. Permis vérifié par notre équipe.',
        badge: 'Permis requis',
        coche: _peutConduire,
        onChange: (v) => setState(() => _peutConduire = v),
        avertissement: _peutConduire && _photoPermis == null
            ? 'Ajoutez votre permis à l\'étape « Identité ».'
            : null,
      ),
      _carteService(
        icone: Icons.directions_bus_rounded,
        couleur: _gare,
        titre: 'Expédition à la gare',
        description: 'Dépôts et retraits de colis en gare routière.',
        badge: 'Disponible dès validation',
        coche: _peutCoursierPied,
        onChange: (v) => setState(() => _peutCoursierPied = v),
      ),
    ]);
  }

  Widget _carteService({
    required IconData icone,
    required Color couleur,
    required String titre,
    required String description,
    required String badge,
    required bool coche,
    required ValueChanged<bool> onChange,
    String? avertissement,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: coche ? couleur.withValues(alpha: 0.06) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: () => onChange(!coche),
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: coche ? couleur : UiInscription.bord, width: coche ? 1.6 : 1),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: couleur.withValues(alpha: coche ? 0.15 : 0.08),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icone, color: couleur, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(titre,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: UiInscription.texte)),
                    const SizedBox(height: 2),
                    Text(description, style: const TextStyle(fontSize: 11.5, color: UiInscription.gris, height: 1.3)),
                  ]),
                ),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: coche ? couleur : Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: coche ? couleur : UiInscription.bord, width: 2),
                  ),
                  child: coche ? const Icon(Icons.check_rounded, color: Colors.white, size: 15) : null,
                ),
              ]),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: couleur.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
                child: Text(badge, style: TextStyle(fontSize: 10.5, color: couleur, fontWeight: FontWeight.w700)),
              ),
              if (avertissement != null) ...[
                const SizedBox(height: 8),
                BulleInfo(icone: Icons.warning_amber_rounded, couleur: Colors.orange.shade800, texte: avertissement),
              ],
            ]),
          ),
        ),
      ),
    );
  }

  // ── Étape 4 : Validation ──────────────────────────────────────
  Widget _etapeValidation() {
    const libellesVehicule = {'moto': 'Moto', 'velo': 'Vélo', 'voiture': 'Voiture', 'aucun': 'À pied'};
    final services = [
      if (_peutLivrerColis) 'Livraison de colis',
      if (_peutConduire) 'Chauffeur (permis à valider)',
      if (_peutCoursierPied) 'Expédition à la gare',
    ];
    return Column(children: [
      CarteSection(
        icone: Icons.person_outline_rounded,
        titre: 'Vous',
        child: Column(children: [
          LigneRecap(icone: Icons.badge_outlined, label: 'Nom', valeur: '${_prenomCtrl.text} ${_nomCtrl.text}'),
          LigneRecap(icone: Icons.phone_outlined, label: 'Téléphone', valeur: _telephoneCtrl.text),
          LigneRecap(icone: Icons.mail_outline_rounded, label: 'E-mail', valeur: widget.email),
          LigneRecap(icone: Icons.location_on_outlined, label: 'Secteur', valeur: _adresseCtrl.text),
        ]),
      ),
      CarteSection(
        icone: Icons.two_wheeler_rounded,
        titre: 'Véhicule',
        child: Column(children: [
          LigneRecap(icone: Icons.commute_rounded, label: 'Type', valeur: libellesVehicule[_typeVehicule] ?? _typeVehicule),
          if (_typeVehicule != 'aucun')
            LigneRecap(icone: Icons.credit_card_rounded, label: 'Plaque', valeur: _immatriculationCtrl.text),
        ]),
      ),
      CarteSection(
        icone: Icons.verified_user_outlined,
        titre: 'Identité et services',
        child: Column(children: [
          LigneRecap(
            icone: Icons.badge_outlined,
            label: 'Pièce',
            valeur: _typePiece == 'Passeport' ? 'Passeport' : '$_typePiece (recto + verso)',
          ),
          LigneRecap(
            icone: Icons.drive_eta_outlined,
            label: 'Permis',
            valeur: _photoPermis != null ? 'Ajouté ✓' : 'Non fourni',
            couleurValeur: _photoPermis != null ? _green : UiInscription.gris,
          ),
          LigneRecap(icone: Icons.handshake_outlined, label: 'Services', valeur: services.join('\n')),
        ]),
      ),
      if (_erreur != null)
        BulleInfo(icone: Icons.error_outline_rounded, couleur: Colors.red, texte: _erreur!),
    ]);
  }
}

extension StringExtension on String {
  String capitalize() => isEmpty ? this : '${this[0].toUpperCase()}${substring(1)}';
}
