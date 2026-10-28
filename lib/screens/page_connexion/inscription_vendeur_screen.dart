import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import '../../services/supabase_service.dart';
import '../../services/godeliver_state.dart';
import '../../services/verification_document.dart';
import '../../Backend/notification_triggers.dart';
import 'capture_piece.dart';
import 'ui_inscription.dart';
import 'verification_email_screen.dart';
import '../../widgets/selecteur_position_boutique.dart';
import '../page_vendeur/home_vendeur_screen.dart';

/// Création d'une boutique en 4 étapes :
///   1. Vous            — identité du vendeur
///   2. Votre boutique  — nom, catégorie, description, position, photo
///   3. Pièce d'identité — CNIB, passeport ou carte AES (même contrôle que
///                         pour les livreurs, stockée dans l'espace privé)
///   4. Validation      — récapitulatif puis envoi
/// Le compte n'est créé dans Supabase qu'à la toute fin (_soumettre).
class InscriptionVendeurScreen extends StatefulWidget {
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
  State<InscriptionVendeurScreen> createState() => _InscriptionVendeurScreenState();
}

class _InscriptionVendeurScreenState extends State<InscriptionVendeurScreen> {
  static const _etapes = ['Vous', 'Boutique', 'Identité', 'Validation'];
  int _etape = 0;

  // ── Étape 1 : Vous ──────────────────────────────────────────────
  final _formVous = GlobalKey<FormState>();
  final _prenomCtrl = TextEditingController();
  final _nomCtrl = TextEditingController();
  final _dateNaissCtrl = TextEditingController();
  final _professionCtrl = TextEditingController();
  final _villeCtrl = TextEditingController();
  String _pays = 'Burkina Faso';

  // ── Étape 2 : Boutique ──────────────────────────────────────────
  final _formBoutique = GlobalKey<FormState>();
  final _nomBoutiqueCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _adresseCtrl = TextEditingController();
  String _categorie = 'Alimentation';
  LatLng? _positionBoutique; // OBLIGATOIRE (colonnes latitude / longitude)
  bool _positionManquante = false;
  XFile? _photoBoutique;

  // ── Étape 3 : Pièce d'identité ──────────────────────────────────
  String _typePiece = 'CNIB'; // 'CNIB' | 'Passeport' | 'Carte AES'
  PieceCapturee? _recto; // CNIB / AES recto, ou page photo du passeport
  PieceCapturee? _verso; // CNIB / AES verso

  bool _envoi = false;

  static const _paysListe = [
    'Burkina Faso', 'Mali', 'Niger', 'Côte d\'Ivoire', 'Sénégal',
    'Ghana', 'Bénin', 'Togo', 'Guinée', 'Autre',
  ];

  static const _categories = [
    ('Alimentation', Icons.restaurant_rounded),
    ('Vêtements', Icons.checkroom_rounded),
    ('Électronique', Icons.devices_other_rounded),
    ('Beauté & Cosmétiques', Icons.spa_rounded),
    ('Mobilier', Icons.chair_rounded),
    ('Agriculture', Icons.agriculture_rounded),
    ('Textile', Icons.dry_cleaning_rounded),
    ('Autre', Icons.category_rounded),
  ];

  bool get _avecVerso => _typePiece != 'Passeport';

  bool get _pieceComplete => _recto != null && (!_avecVerso || _verso != null);

  @override
  void initState() {
    super.initState();
    _prenomCtrl.text = widget.firstName;
    _nomCtrl.text = widget.lastName;
  }

  @override
  void dispose() {
    for (final c in [
      _prenomCtrl, _nomCtrl, _dateNaissCtrl, _professionCtrl, _villeCtrl,
      _nomBoutiqueCtrl, _descCtrl, _adresseCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  // ── Navigation ──────────────────────────────────────────────────
  void _suivant() {
    switch (_etape) {
      case 0:
        if (!(_formVous.currentState?.validate() ?? false)) return;
        break;
      case 1:
        final ok = _formBoutique.currentState?.validate() ?? false;
        if (_positionBoutique == null) {
          setState(() => _positionManquante = true);
          _message('Indiquez la position de votre boutique sur la carte.');
          return;
        }
        if (!ok) return;
        break;
      case 2:
        if (!_pieceComplete) {
          _message(_typePiece == 'Passeport'
              ? 'Photographiez la page photo de votre passeport.'
              : 'Photographiez le recto et le verso de votre $_typePiece.');
          return;
        }
        break;
      case 3:
        _soumettre();
        return;
    }
    setState(() => _etape++);
  }

  void _retour() {
    if (_etape == 0) {
      Navigator.pop(context);
    } else {
      setState(() => _etape--);
    }
  }

  void _message(String texte) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(texte),
      backgroundColor: Colors.orange.shade700,
      behavior: SnackBarBehavior.floating,
    ));
  }

  Future<void> _capturer(TypePiece type, void Function(PieceCapturee) onOk) async {
    final res = await capturerPiece(
      context,
      type,
      nom: _nomCtrl.text.trim(),
      prenom: _prenomCtrl.text.trim(),
    );
    if (res != null && mounted) setState(() => onOk(res));
  }

  Future<void> _photoDeLaBoutique() async {
    final f = await ImagePicker().pickImage(source: ImageSource.camera, imageQuality: 80, maxWidth: 1600);
    if (f != null && mounted) setState(() => _photoBoutique = f);
  }

  // ── Envoi ───────────────────────────────────────────────────────
  Future<void> _soumettre() async {
    setState(() => _envoi = true);
    try {
      final prenom = _prenomCtrl.text.trim();
      final nom = _nomCtrl.text.trim();

      // 1. Création du compte (seulement maintenant)
      final reponse = await SupabaseService.signUp(
        email: widget.email,
        password: widget.password,
        firstName: prenom,
        lastName: nom,
        phone: widget.phone,
        role: widget.role,
      );
      if (!mounted) return;
      await confirmerEmailSiNecessaire(context, reponse, widget.email);

      final userId = SupabaseService.client.auth.currentUser?.id;
      if (userId == null) {
        throw Exception('Compte créé : confirmez votre adresse e-mail, puis connectez-vous '
            'pour terminer la création de votre boutique.');
      }

      await goDeliverState.saveProfileToPrefs(
        name: '$prenom $nom',
        email: widget.email,
        phone: widget.phone,
      );

      // 2. Pièce d'identité → espace PRIVÉ « pieces_identite »
      final (String cleRecto, String cleVerso) = switch (_typePiece) {
        'Passeport' => ('passeport', ''),
        'Carte AES' => ('aes_recto', 'aes_verso'),
        _ => ('cnib_recto', 'cnib_verso'),
      };
      final rectoPath = await SupabaseService.uploadPieceIdentite(_recto!.fichier, cleRecto);
      final versoPath = _avecVerso
          ? await SupabaseService.uploadPieceIdentite(_verso!.fichier, cleVerso)
          : null;
      final verifAuto = <String, dynamic>{
        cleRecto: _recto!.details,
        if (_avecVerso) cleVerso: _verso!.details,
      };

      // 3. Photo de la boutique (publique : elle s'affiche aux clients)
      String? photoBoutiqueUrl;
      if (_photoBoutique != null) {
        photoBoutiqueUrl = await SupabaseService.uploadImage(
          _photoBoutique!,
          'documents',
          'boutique_${DateTime.now().millisecondsSinceEpoch}.jpg',
          subfolder: 'boutiques',
        );
      }

      // 4. Profil
      await SupabaseService.updateProfile({
        'birth_date': _dateNaissCtrl.text,
        'profession': _professionCtrl.text.trim(),
        'country': _pays,
        'city': _villeCtrl.text.trim(),
        'document_type': _typePiece,
        'document_url': rectoPath,
        'cnib_verso_url': versoPath,
        'verif_auto': verifAuto,
      });

      // 5. Boutique, avec sa position
      await SupabaseService.createShop({
        'name': _nomBoutiqueCtrl.text.trim(),
        'description': _descCtrl.text.trim(),
        'category': _categorie,
        'product_type': _categorie,
        'address': _adresseCtrl.text.trim(),
        if (photoBoutiqueUrl != null) 'photo_url': photoBoutiqueUrl,
        'latitude': _positionBoutique!.latitude,
        'longitude': _positionBoutique!.longitude,
      });

      // Notification de bienvenue (non bloquante)
      try {
        await NotificationTriggers.bienvenue(
          userId: userId,
          prenom: prenom,
          role: widget.role,
          email: widget.email,
        );
      } catch (e) {
        debugPrint('⚠️ Notif bienvenue vendeur : $e');
      }

      if (!mounted) return;
      setState(() => _envoi = false);
      await _afficherSucces();
    } catch (e) {
      if (!mounted) return;
      setState(() => _envoi = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(messageErreurInscription(e)),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 6),
      ));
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
              child: const Icon(Icons.storefront_rounded, color: Colors.white, size: 36),
            ),
            const SizedBox(height: 16),
            const Text('Votre boutique est créée !',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: UiInscription.texte)),
            const SizedBox(height: 8),
            Text(
              '« ${_nomBoutiqueCtrl.text.trim()} » est prête. Ajoutez vos premiers produits : '
              'notre équipe vérifie votre pièce d\'identité sous 24 à 48 h.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: UiInscription.gris, height: 1.45),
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
                  child: const Text('Ouvrir ma boutique',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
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
      MaterialPageRoute(builder: (_) => const HomeVendeurScreen()),
      (route) => false,
    );
  }

  // ── Interface ───────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final (String titre, String sous, IconData icone) = switch (_etape) {
      0 => ('Parlez-nous de vous', 'Quelques informations sur le gérant', Icons.person_rounded),
      1 => ('Votre boutique', 'Ce que verront vos futurs clients', Icons.storefront_rounded),
      2 => ('Pièce d\'identité', 'Pour sécuriser les ventes sur GoDeliver', Icons.verified_user_rounded),
      _ => ('Tout est prêt', 'Vérifiez avant de créer votre boutique', Icons.rocket_launch_rounded),
    };

    return PopScope(
      canPop: _etape == 0 && !_envoi,
      onPopInvokedWithResult: (aQuitte, _) {
        if (!aQuitte && !_envoi && _etape > 0) setState(() => _etape--);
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
            onRetour: _envoi ? () {} : _retour,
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
                      1 => _etapeBoutique(),
                      2 => _etapeIdentite(),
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
            onContinuer: _suivant,
            chargement: _envoi,
            libelle: _etape == 3 ? 'Créer ma boutique' : 'Continuer',
          ),
        ]),
      ),
    );
  }

  // ── Étape 1 : Vous ──────────────────────────────────────────────
  Widget _etapeVous() {
    String? requis(String? v) => (v == null || v.trim().isEmpty) ? 'Champ requis' : null;
    return Form(
      key: _formVous,
      child: Column(children: [
        CarteSection(
          icone: Icons.badge_outlined,
          titre: 'Identité du gérant',
          sousTitre: 'Doit correspondre à votre pièce d\'identité',
          child: Column(children: [
            Row(children: [
              Expanded(
                child: ChampInscription(
                  controller: _prenomCtrl, label: 'Prénom', hint: 'Ibrahim',
                  icone: Icons.person_outline_rounded, validator: requis,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ChampInscription(
                  controller: _nomCtrl, label: 'Nom', hint: 'KOURAOGO',
                  icone: Icons.person_outline_rounded, validator: requis,
                ),
              ),
            ]),
            const SizedBox(height: 12),
            ChampInscription(
              controller: _dateNaissCtrl,
              label: 'Date de naissance',
              hint: 'JJ/MM/AAAA',
              icone: Icons.cake_outlined,
              validator: requis,
              onTap: () async {
                final d = await showDatePicker(
                  context: context,
                  initialDate: DateTime(1995),
                  firstDate: DateTime(1940),
                  lastDate: DateTime(DateTime.now().year - 16),
                );
                if (d != null) {
                  _dateNaissCtrl.text =
                      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
                }
              },
            ),
            const SizedBox(height: 12),
            ChampInscription(
              controller: _professionCtrl,
              label: 'Activité (facultatif)',
              hint: 'Ex : Commerçant, Entrepreneur…',
              icone: Icons.work_outline_rounded,
            ),
          ]),
        ),
        CarteSection(
          icone: Icons.place_outlined,
          titre: 'Où êtes-vous ?',
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Pays',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: UiInscription.texte)),
            const SizedBox(height: 6),
            DropdownButtonFormField<String>(
              initialValue: _pays,
              decoration: UiInscription.decoration('Pays', Icons.flag_outlined),
              items: _paysListe.map((p) => DropdownMenuItem(value: p, child: Text(p))).toList(),
              onChanged: (v) => setState(() => _pays = v ?? _pays),
            ),
            const SizedBox(height: 12),
            ChampInscription(
              controller: _villeCtrl, label: 'Ville', hint: 'Ex : Ouagadougou',
              icone: Icons.location_city_outlined, validator: requis,
            ),
          ]),
        ),
      ]),
    );
  }

  // ── Étape 2 : Boutique ──────────────────────────────────────────
  Widget _etapeBoutique() {
    String? requis(String? v) => (v == null || v.trim().isEmpty) ? 'Champ requis' : null;
    return Form(
      key: _formBoutique,
      child: Column(children: [
        CarteSection(
          icone: Icons.storefront_outlined,
          titre: 'Présentation',
          sousTitre: 'Visible par tous les clients',
          child: Column(children: [
            ChampInscription(
              controller: _nomBoutiqueCtrl, label: 'Nom de la boutique', hint: 'Ex : Boutique Sahel',
              icone: Icons.storefront_outlined, validator: requis,
            ),
            const SizedBox(height: 12),
            ChampInscription(
              controller: _descCtrl,
              label: 'Description',
              hint: 'Ce que vous vendez, vos points forts…',
              icone: Icons.notes_rounded,
              lignes: 3,
              validator: requis,
            ),
          ]),
        ),
        CarteSection(
          icone: Icons.category_outlined,
          titre: 'Catégorie',
          sousTitre: 'Aide les clients à vous trouver',
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _categories.map((c) {
              final sel = _categorie == c.$1;
              return GestureDetector(
                onTap: () => setState(() => _categorie = c.$1),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    gradient: sel ? UiInscription.degrade : null,
                    color: sel ? null : const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: sel ? Colors.transparent : UiInscription.bord),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(c.$2, size: 15, color: sel ? Colors.white : UiInscription.gris),
                    const SizedBox(width: 6),
                    Text(c.$1,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: sel ? Colors.white : UiInscription.texte,
                        )),
                  ]),
                ),
              );
            }).toList(),
          ),
        ),
        CarteSection(
          icone: Icons.map_outlined,
          titre: 'Emplacement',
          sousTitre: 'Les livreurs et les clients s\'y rendent',
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            ChampInscription(
              controller: _adresseCtrl, label: 'Adresse', hint: 'Ex : Secteur 15, face à la pharmacie',
              icone: Icons.location_on_outlined, validator: requis,
            ),
            const SizedBox(height: 12),
            const Text('Position sur la carte *',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: UiInscription.texte)),
            const SizedBox(height: 8),
            SelecteurPositionBoutique(
              position: _positionBoutique,
              erreur: _positionManquante,
              onChange: (p) => setState(() {
                _positionBoutique = p;
                _positionManquante = false;
              }),
            ),
          ]),
        ),
        CarteSection(
          icone: Icons.photo_camera_outlined,
          titre: 'Photo de la boutique',
          sousTitre: 'Une belle façade inspire confiance',
          child: TuilePhoto(
            titre: 'Façade ou intérieur',
            fichier: _photoBoutique,
            icone: Icons.add_a_photo_outlined,
            optionnelle: true,
            onTap: _photoDeLaBoutique,
          ),
        ),
      ]),
    );
  }

  // ── Étape 3 : Pièce d'identité ──────────────────────────────────
  Widget _etapeIdentite() {
    final (TypePiece? typeRecto, TypePiece? typeVerso, String nomRecto, String nomVerso) = switch (_typePiece) {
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
            onTap: () => _capturer(typeRecto!, (p) => _recto = p),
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
            texte: 'Vos documents sont stockés dans un espace privé : seuls vous et '
                'l\'administration GoDeliver y avez accès.',
          ),
        ]),
      ),
    ]);
  }

  // ── Étape 4 : Validation ────────────────────────────────────────
  Widget _etapeValidation() {
    return Column(children: [
      CarteSection(
        icone: Icons.person_outline_rounded,
        titre: 'Gérant',
        child: Column(children: [
          LigneRecap(icone: Icons.badge_outlined, label: 'Nom', valeur: '${_prenomCtrl.text} ${_nomCtrl.text}'),
          LigneRecap(icone: Icons.cake_outlined, label: 'Naissance', valeur: _dateNaissCtrl.text),
          LigneRecap(icone: Icons.place_outlined, label: 'Ville', valeur: '${_villeCtrl.text}, $_pays'),
          LigneRecap(icone: Icons.mail_outline_rounded, label: 'E-mail', valeur: widget.email),
          LigneRecap(icone: Icons.phone_outlined, label: 'Téléphone', valeur: widget.phone),
        ]),
      ),
      CarteSection(
        icone: Icons.storefront_outlined,
        titre: 'Boutique',
        child: Column(children: [
          LigneRecap(icone: Icons.storefront_outlined, label: 'Nom', valeur: _nomBoutiqueCtrl.text),
          LigneRecap(icone: Icons.category_outlined, label: 'Catégorie', valeur: _categorie),
          LigneRecap(icone: Icons.location_on_outlined, label: 'Adresse', valeur: _adresseCtrl.text),
          LigneRecap(
            icone: Icons.map_outlined,
            label: 'Position',
            valeur: _positionBoutique != null ? 'Indiquée ✓' : 'Manquante',
            couleurValeur: _positionBoutique != null ? UiInscription.succes : Colors.red,
          ),
          LigneRecap(
            icone: Icons.photo_camera_outlined,
            label: 'Photo',
            valeur: _photoBoutique != null ? 'Ajoutée ✓' : 'Non ajoutée',
            couleurValeur: _photoBoutique != null ? UiInscription.succes : UiInscription.gris,
          ),
        ]),
      ),
      CarteSection(
        icone: Icons.verified_user_outlined,
        titre: 'Pièce d\'identité',
        child: Column(children: [
          LigneRecap(icone: Icons.badge_outlined, label: 'Type', valeur: _typePiece),
          LigneRecap(
            icone: Icons.photo_library_outlined,
            label: 'Photos',
            valeur: _pieceComplete ? 'Ajoutées ✓' : 'Manquantes',
            couleurValeur: _pieceComplete ? UiInscription.succes : Colors.red,
          ),
        ]),
      ),
      const BulleInfo(
        icone: Icons.schedule_rounded,
        couleur: UiInscription.succes,
        texte: 'Votre boutique est créée tout de suite. Notre équipe vérifie votre pièce '
            'd\'identité sous 24 à 48 h.',
      ),
    ]);
  }
}
