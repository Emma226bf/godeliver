import 'package:flutter/material.dart';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:image_picker/image_picker.dart';
import '../../services/supabase_service.dart';
import '../../services/godeliver_state.dart';
import '../page_livreur/home_livreur_screen.dart';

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
  XFile? _photoVehicule;

  // ── Étape 2 : Documents ───────────────────────────────────────
  XFile? _photoCNIB;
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
      await SupabaseService.signUp(
        email: widget.email, password: widget.password,
        firstName: _prenomCtrl.text.trim(),
        lastName: _nomCtrl.text.trim(),
        phone: _telephoneCtrl.text.trim(),
        role: widget.role,
      );

      // 2. Mettre à jour le profil avec les infos livreur
      await SupabaseService.updateProfile({
        'city':            _adresseCtrl.text.trim(),
        'vehicle_type':    _typeVehicule,
        'vehicle_plate':   _immatriculationCtrl.text.trim(),
        'vehicle_brand':   _marqueCtrl.text.trim(),
      });

      // 3. Enregistrer les capacités dans la table capacites_acteurs
      final userId = SupabaseService.client.auth.currentUser?.id;
      if (userId != null) {
        await SupabaseService.client.from('capacites_acteurs').upsert({
          'acteur_id':          userId,
          'peut_livrer_colis':  _peutLivrerColis,
          'peut_conduire':      _peutConduire,
          'peut_coursier_pied': _peutCoursierPied,
          'permis_valide':      false, // toujours false à l'inscription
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

      // 4. Charger le profil dans goDeliverState
      await goDeliverState.loadProfileFromPrefs();

      if (!mounted) return;
      Navigator.pushAndRemoveUntil(context,
          MaterialPageRoute(builder: (_) => const HomeLivreurScreen()),
          (route) => false);
    } catch (e) {
      setState(() { _isLoading = false; _erreur = e.toString(); });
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
          _sectionTitre('Photo du véhicule'),
          _boutonPhoto(_photoVehicule, 'Prendre une photo du véhicule', () async {
            final f = await _pickImage(ImageSource.camera);
            if (f != null) setState(() => _photoVehicule = f);
          }),
        ],
        const SizedBox(height: 20),
      ]));
  }

  // ── Étape 2 : Documents ───────────────────────────────────────
  Widget _buildDocuments() {
    return SingleChildScrollView(padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _sectionTitre('Pièce d\'identité (CNIB)'),
        _infoBox(Icons.info_outline_rounded, _blue,
            'Votre CNIB sera vérifiée par notre équipe sous 24h. Assurez-vous que la photo est lisible.'),
        const SizedBox(height: 12),
        _boutonPhoto(_photoCNIB, 'Photographier votre CNIB', () async {
          final f = await _pickImage(ImageSource.camera);
          if (f != null) setState(() => _photoCNIB = f);
        }),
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
    final canContinue = _etape == 3
        ? (_peutLivrerColis || _peutConduire || _peutCoursierPied)
        : true;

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