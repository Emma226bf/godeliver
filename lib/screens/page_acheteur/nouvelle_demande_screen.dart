import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:http/http.dart' as http;
import 'package:geolocator/geolocator.dart';
import '../../models/demande_service.dart';
import '../../services/supabase_service.dart';
import 'suivi_demande_screen.dart';

const _dark   = Color(0xFF0F172A);
const _grey   = Color(0xFF64748B);
const _bg     = Color(0xFFF0F4FF);
const _white  = Color(0xFFFFFFFF);
const _green  = Color(0xFF16A34A);
const _orange = Color(0xFFF59E0B);

class _Acteur {
  final String id, nom;
  final double note;
  final int missions;
  final LatLng position;
  final bool disponible;
  final TypeService typeCapacite;
  const _Acteur({required this.id, required this.nom, required this.note,
      required this.missions, required this.position, required this.disponible,
      required this.typeCapacite});
}

class _Suggestion {
  final String displayName;
  final double lat, lon;
  const _Suggestion({required this.displayName, required this.lat, required this.lon});
}

class NouvelleDemandeLivraisonScreen extends StatefulWidget {
  final TypeService typeService;
  const NouvelleDemandeLivraisonScreen({super.key, this.typeService = TypeService.livraisonColis});
  @override
  State<NouvelleDemandeLivraisonScreen> createState() => _NouvelleDemandeLivraisonScreenState();
}

class _NouvelleDemandeLivraisonScreenState extends State<NouvelleDemandeLivraisonScreen> {
  int _etape = 0; // 0=form, 1=assurance, 2=carte, 3=recap

  final _formKey          = GlobalKey<FormState>();
  final _departCtrl       = TextEditingController();
  final _destinationCtrl  = TextEditingController();
  final _descriptionCtrl  = TextEditingController();
  final _instructionsCtrl = TextEditingController();
  final _valeurCtrl       = TextEditingController();
  final _natureAutreCtrl  = TextEditingController();
  final _nomDestCtrl      = TextEditingController();
  final _telDestCtrl      = TextEditingController();
  // ── Champs expéditeur (point de collecte) — livraisonColis ────
  final _nomExpCtrl       = TextEditingController();
  final _telExpCtrl       = TextEditingController();
  final _adresseCollecteCtrl = TextEditingController();

  bool _estReservation = false;
  DateTime? _dateRes;
  TimeOfDay? _heureRes;
  String? _natureChauffeurCode;
  bool _retraitEnPersonne = false;

  LatLng? _posDepart, _posDestination;
  LatLng? _posCollecte; // coordonnées du point de collecte (B)
  LatLng _positionClient = const LatLng(12.3714, -1.5197);
  bool _chargementGPS = false;
  bool _chargementGPSCollecte = false;
  double? _distanceKm;

  List<_Suggestion> _suggestionsDepart = [], _suggestionsDestination = [], _suggestionsCollecte = [];
  Timer? _debounceDepart, _debounceDestination, _debounceCollecte;
  bool _showSuggestionsDepart = false, _showSuggestionsDestination = false, _showSuggestionsCollecte = false;

  bool? _assuranceAcceptee;
  int _valeurDeclaree = 0, _montantAssurance = 0;

  _Acteur? _acteurChoisi;
  final _mapController = MapController();

  List<_Acteur> _acteurs = [];
  bool _chargementActeurs = false;

  List<_Acteur> get _acteursFiltres =>
      _acteurs.where((a) => a.typeCapacite == widget.typeService).toList();

  Color get _couleurType {
    switch (widget.typeService) {
      case TypeService.livraisonColis: return const Color(0xFF1A56DB);
      case TypeService.envoiColis:     return const Color(0xFF7C3AED);
      case TypeService.chauffeur:      return const Color(0xFF00897B);
      case TypeService.coursierPied:   return const Color(0xFFF59E0B);
    }
  }

  IconData get _iconeType {
    switch (widget.typeService) {
      case TypeService.livraisonColis: return Icons.shopping_bag_rounded;
      case TypeService.envoiColis:     return Icons.send_rounded;
      case TypeService.chauffeur:      return Icons.drive_eta_rounded;
      case TypeService.coursierPied:   return Icons.directions_bus_rounded;
    }
  }

  String get _titreType {
    switch (widget.typeService) {
      case TypeService.livraisonColis: return 'Me faire livrer un colis';
      case TypeService.envoiColis:     return 'Envoyer un colis';
      case TypeService.chauffeur:      return 'Rechercher un chauffeur';
      case TypeService.coursierPied:   return 'Expédition à la gare';
    }
  }

  bool get _necessiteAssurance =>
      widget.typeService == TypeService.livraisonColis ||
      widget.typeService == TypeService.envoiColis;

  bool get _estColis =>
      widget.typeService == TypeService.livraisonColis ||
      widget.typeService == TypeService.envoiColis;

  @override
  void initState() {
    super.initState();
    _obtenirPosition();
    _chargerActeurs();
  }

  @override
  void dispose() {
    for (final c in [_departCtrl, _destinationCtrl, _descriptionCtrl,
        _instructionsCtrl, _valeurCtrl, _natureAutreCtrl,
        _nomDestCtrl, _telDestCtrl,
        _nomExpCtrl, _telExpCtrl, _adresseCollecteCtrl]) {
      c.dispose();
    }
    _debounceDepart?.cancel();
    _debounceDestination?.cancel();
    _debounceCollecte?.cancel();
    super.dispose();
  }

  Future<void> _chargerActeurs() async {
    if (mounted) setState(() => _chargementActeurs = true);
    try {
      final list = await SupabaseService.fetchLivreursAvecCapacites();
      final List<_Acteur> loaded = [];
      for (int i = 0; i < list.length; i++) {
        final profile = list[i];
        final profileId = profile['id'] as String? ?? 'acteur_$i';
        final first = profile['first_name'] as String? ?? '';
        final last = profile['last_name'] as String? ?? '';
        final fullName = '$first $last'.trim();
        final nom = fullName.isNotEmpty ? fullName : 'Acteur ${i + 1}';
        final disponible = profile['is_active'] as bool? ?? true;
        final double latitude  = (profile['latitude']  as num?)?.toDouble() ?? 12.3714;
        final double longitude = (profile['longitude'] as num?)?.toDouble() ?? -1.5197;
        final double note      = (profile['note_moyenne'] as num?)?.toDouble() ?? 0.0;
        final int missions     = (profile['total_missions'] as num?)?.toInt() ?? 0;
        final cap = profile['capacites_acteurs'] as Map<String, dynamic>?;
        // Ancien compte sans ligne de capacités : livreur de colis par défaut
        final bool peutLivrerColis  = cap == null || (cap['peut_livrer_colis'] as bool? ?? false);
        final bool peutConduire     = cap?['peut_conduire']      as bool? ?? false;
        final bool peutCoursierPied = cap?['peut_coursier_pied'] as bool? ?? false;

        if (peutLivrerColis) {
          loaded.add(_Acteur(id: profileId, nom: nom, note: note, missions: missions,
              position: LatLng(latitude, longitude), disponible: disponible,
              typeCapacite: TypeService.livraisonColis));
          loaded.add(_Acteur(id: '${profileId}_envoi', nom: nom, note: note, missions: missions,
              position: LatLng(latitude, longitude), disponible: disponible,
              typeCapacite: TypeService.envoiColis));
        }
        if (peutConduire) {
          loaded.add(_Acteur(id: '${profileId}_chauffeur', nom: nom, note: note, missions: missions,
              position: LatLng(latitude, longitude), disponible: disponible,
              typeCapacite: TypeService.chauffeur));
        }
        if (peutCoursierPied) {
          loaded.add(_Acteur(id: '${profileId}_coursier', nom: nom, note: note, missions: missions,
              position: LatLng(latitude, longitude), disponible: disponible,
              typeCapacite: TypeService.coursierPied));
        }
      }
      if (mounted) setState(() { _acteurs = loaded; _chargementActeurs = false; });
    } catch (e) {
      if (mounted) setState(() => _chargementActeurs = false);
    }
  }

  Future<void> _obtenirPosition() async {
    try {
      final perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) await Geolocator.requestPermission();
      final pos = await Geolocator.getCurrentPosition();
      if (mounted) setState(() => _positionClient = LatLng(pos.latitude, pos.longitude));
    } catch (_) {}
  }

  Future<void> _utiliserMaPosition() async {
    setState(() => _chargementGPS = true);
    try {
      final pos = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
      final adresse = await _reverseGeocode(pos.latitude, pos.longitude);
      if (!mounted) return;
      setState(() {
        _posDepart = LatLng(pos.latitude, pos.longitude);
        _positionClient = LatLng(pos.latitude, pos.longitude);
        _departCtrl.text = adresse;
        _showSuggestionsDepart = false;
        _chargementGPS = false;
      });
      _calculerDistance();
    } catch (_) {
      if (mounted) setState(() => _chargementGPS = false);
    }
  }

  Future<void> _utiliserMaPositionCollecte() async {
    setState(() => _chargementGPSCollecte = true);
    try {
      final pos = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
      final adresse = await _reverseGeocode(pos.latitude, pos.longitude);
      if (!mounted) return;
      setState(() {
        _posCollecte = LatLng(pos.latitude, pos.longitude);
        _adresseCollecteCtrl.text = adresse;
        _showSuggestionsCollecte = false;
        _chargementGPSCollecte = false;
      });
      _calculerDistance();
    } catch (_) {
      if (mounted) setState(() => _chargementGPSCollecte = false);
    }
  }

  Future<String> _reverseGeocode(double lat, double lon) async {
    try {
      final resp = await http.get(
          Uri.parse('https://nominatim.openstreetmap.org/reverse?format=json&lat=$lat&lon=$lon&accept-language=fr'),
          headers: {'User-Agent': 'GoDeliver/1.0'});
      if (resp.statusCode == 200) return json.decode(resp.body)['display_name'] ?? 'Ma position';
    } catch (_) {}
    return 'Ma position actuelle';
  }

  Future<List<_Suggestion>> _rechercherAdresse(String query) async {
    if (query.length < 3) return [];
    try {
      final resp = await http.get(
          Uri.parse('https://nominatim.openstreetmap.org/search?format=json&q=${Uri.encodeComponent(query)}&countrycodes=bf&limit=5&accept-language=fr'),
          headers: {'User-Agent': 'GoDeliver/1.0'});
      if (resp.statusCode == 200) {
        return (json.decode(resp.body) as List).map((e) => _Suggestion(
          displayName: e['display_name'] as String,
          lat: double.parse(e['lat'] as String),
          lon: double.parse(e['lon'] as String),
        )).toList();
      }
    } catch (_) {}
    return [];
  }

  void _onDepartChanged(String val) {
    _debounceDepart?.cancel();
    _debounceDepart = Timer(const Duration(milliseconds: 500), () async {
      final s = await _rechercherAdresse(val);
      if (mounted) setState(() { _suggestionsDepart = s; _showSuggestionsDepart = s.isNotEmpty; });
    });
  }

  void _onDestinationChanged(String val) {
    _debounceDestination?.cancel();
    _debounceDestination = Timer(const Duration(milliseconds: 500), () async {
      final s = await _rechercherAdresse(val);
      if (mounted) setState(() { _suggestionsDestination = s; _showSuggestionsDestination = s.isNotEmpty; });
    });
  }

  void _onCollecteChanged(String val) {
    _debounceCollecte?.cancel();
    _debounceCollecte = Timer(const Duration(milliseconds: 500), () async {
      final s = await _rechercherAdresse(val);
      if (mounted) setState(() { _suggestionsCollecte = s; _showSuggestionsCollecte = s.isNotEmpty; });
    });
  }

  void _selDepart(_Suggestion s) {
    setState(() {
      _departCtrl.text = s.displayName;
      _posDepart = LatLng(s.lat, s.lon);
      _showSuggestionsDepart = false;
      _suggestionsDepart = [];
    });
    _calculerDistance();
  }

  void _selDestination(_Suggestion s) {
    setState(() {
      _destinationCtrl.text = s.displayName;
      _posDestination = LatLng(s.lat, s.lon);
      _showSuggestionsDestination = false;
      _suggestionsDestination = [];
    });
    _calculerDistance();
  }

  void _selCollecte(_Suggestion s) {
    setState(() {
      _adresseCollecteCtrl.text = s.displayName;
      _posCollecte = LatLng(s.lat, s.lon);
      _showSuggestionsCollecte = false;
      _suggestionsCollecte = [];
    });
    _calculerDistance();
  }

  /// Point d'origine du trajet : pour livraisonColis, le départ est masqué,
  /// le livreur part du point de collecte (B) vers l'adresse du client (A).
  LatLng? get _posOrigine =>
      widget.typeService == TypeService.livraisonColis ? _posCollecte : _posDepart;

  void _calculerDistance() {
    final origine = _posOrigine;
    if (origine != null && _posDestination != null) {
      final dist = const Distance().as(LengthUnit.Kilometer, origine, _posDestination!);
      setState(() => _distanceKm = dist);
    }
  }

  Future<void> _choisirSurCarte(bool estDepart) async {
    final centre = estDepart ? (_posDepart ?? _positionClient) : (_posDestination ?? _positionClient);
    final resultat = await Navigator.push<LatLng>(context,
        MaterialPageRoute(builder: (_) => _CarteSelectionScreen(
            titre: estDepart ? 'Choisir le départ' : 'Choisir la destination',
            centre: centre, couleur: _couleurType)));
    if (resultat != null && mounted) {
      final adresse = await _reverseGeocode(resultat.latitude, resultat.longitude);
      setState(() {
        if (estDepart) { _posDepart = resultat; _departCtrl.text = adresse; }
        else { _posDestination = resultat; _destinationCtrl.text = adresse; }
      });
      _calculerDistance();
    }
  }

  Future<void> _choisirSurCarteCollecte() async {
    final centre = _posCollecte ?? _positionClient;
    final resultat = await Navigator.push<LatLng>(context,
        MaterialPageRoute(builder: (_) => _CarteSelectionScreen(
            titre: 'Choisir le point de collecte', centre: centre, couleur: _couleurType)));
    if (resultat != null && mounted) {
      final adresse = await _reverseGeocode(resultat.latitude, resultat.longitude);
      setState(() {
        _posCollecte = resultat;
        _adresseCollecteCtrl.text = adresse;
      });
      _calculerDistance();
    }
  }

  void _etapeSuivante() {
    if (_etape == 0) {
      if (!(_formKey.currentState?.validate() ?? false)) return;
      if (_necessiteAssurance && !_retraitEnPersonne) {
        setState(() => _etape = 1);
      } else {
        setState(() => _etape = 2);
      }
    } else if (_etape == 1) {
      if (_assuranceAcceptee == null) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Veuillez choisir une option d\'assurance')));
        return;
      }
      setState(() => _etape = 2);
    } else if (_etape == 2) {
      if (_acteurChoisi == null) {
        final auto = _acteurLePlusProche();
        if (auto == null) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text('Aucun acteur disponible pour le moment')));
          return;
        }
        setState(() => _acteurChoisi = auto);
      }
      setState(() => _etape = 3);
    }
  }

  /// Acteur disponible le plus proche du point d'origine (ou du client).
  _Acteur? _acteurLePlusProche() {
    final dispo = _acteursFiltres.where((a) => a.disponible).toList();
    if (dispo.isEmpty) return null;
    final ref = _posOrigine ?? _positionClient;
    const d = Distance();
    dispo.sort((a, b) => d.as(LengthUnit.Meter, ref, a.position)
        .compareTo(d.as(LengthUnit.Meter, ref, b.position)));
    return dispo.first;
  }

  void _etapePrecedente() {
    if (_etape > 0) setState(() => _etape--);
  }

  Future<void> _confirmerDemande() async {
    if (_acteurChoisi == null && !_retraitEnPersonne) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Veuillez choisir un acteur')));
      return;
    }

    if (_retraitEnPersonne) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Retrait en boutique confirmé !'), backgroundColor: _green));
      Navigator.pop(context);
      return;
    }

    // Extraire l'ID réel du livreur (enlever le suffixe _envoi, _chauffeur, _coursier)
    final livreurId = _acteurChoisi!.id.split('_').first;

    String livraisonId = '';
    // Prix : même formule que le récapitulatif
    final int fraisLivraison = _distanceKm != null ? (_distanceKm! * 200).round() + 300 : 500;
    final int montantTotal = fraisLivraison + (_assuranceAcceptee == true ? _montantAssurance : 0);

    try {
      final orderData = {
        'livreur_id': livreurId,
        'nature_colis': _descriptionCtrl.text.isNotEmpty ? _descriptionCtrl.text : 'Colis',
        'adresse_depart': widget.typeService == TypeService.livraisonColis
            ? _adresseCollecteCtrl.text
            : _departCtrl.text,
        'adresse_arrivee': _destinationCtrl.text,
        'montant': montantTotal,
        'frais_livraison': fraisLivraison,
        'statut': 'en_attente',
        // Le paiement intervient après acceptation de l'acteur (10 min max)
        'paiement_statut': 'en_attente',
        if (_distanceKm != null) 'distance_km': double.parse(_distanceKm!.toStringAsFixed(2)),
        if (_nomDestCtrl.text.trim().isNotEmpty) 'nom_destinataire': _nomDestCtrl.text.trim(),
        if (_telDestCtrl.text.trim().isNotEmpty) 'tel_destinataire': _telDestCtrl.text.trim(),
        // Champs expéditeur (point B) — uniquement pour livraisonColis
        if (widget.typeService == TypeService.livraisonColis && !_retraitEnPersonne) ...{
          if (_nomExpCtrl.text.isNotEmpty)     'nom_expediteur':  _nomExpCtrl.text,
          if (_telExpCtrl.text.isNotEmpty)     'tel_expediteur':  _telExpCtrl.text,
          if (_adresseCollecteCtrl.text.isNotEmpty) 'adresse_collecte': _adresseCollecteCtrl.text,
          if (_posCollecte != null)            'lat_collecte':    _posCollecte!.latitude,
          if (_posCollecte != null)            'lng_collecte':    _posCollecte!.longitude,
        },
      };

      final result = await SupabaseService.createOrder(orderData);
      livraisonId = result['id'].toString();
      // Les codes de sécurité ne sont PAS générés ici : ils le sont après
      // le paiement (voir PaiementServiceScreen), conformément au flow.
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur envoi demande : $e'), backgroundColor: Colors.red));
      return;
    }

    final demande = DemandeService(
      acheteurId: SupabaseService.client.auth.currentUser?.id ?? '',
      typeService: widget.typeService,
      lieuDepartAdresse: widget.typeService == TypeService.livraisonColis
          ? _adresseCollecteCtrl.text
          : _departCtrl.text,
      lieuDepartLat: _posOrigine?.latitude,
      lieuDepartLng: _posOrigine?.longitude,
      lieuDestinationAdresse: _destinationCtrl.text,
      lieuDestinationLat: _posDestination?.latitude,
      lieuDestinationLng: _posDestination?.longitude,
      distanceKm: _distanceKm,
      descriptionColis: _descriptionCtrl.text.isNotEmpty ? _descriptionCtrl.text : null,
      valeurDeclaree: _valeurDeclaree > 0 ? _valeurDeclaree : null,
      assuranceAcceptee: _assuranceAcceptee ?? false,
      montantAssurance: _montantAssurance,
      estReservation: _estReservation,
      dateReservation: _estReservation && _dateRes != null && _heureRes != null
          ? DateTime(_dateRes!.year, _dateRes!.month, _dateRes!.day, _heureRes!.hour, _heureRes!.minute)
          : null,
      instructions: _instructionsCtrl.text.isNotEmpty ? _instructionsCtrl.text : null,
      retraitEnPersonne: false,
    );

    if (!mounted) return;
    Navigator.pushReplacement(context, MaterialPageRoute(
      builder: (_) => SuiviDemandeScreen(
        demande: demande,
        nomActeur: _acteurChoisi!.nom,
        noteActeur: _acteurChoisi!.note,
        livraisonId: livraisonId,
      )));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _couleurType, elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
          onPressed: _etape > 0 ? _etapePrecedente : () => Navigator.pop(context)),
        title: Text(_titreType,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
        centerTitle: true,
        bottom: PreferredSize(preferredSize: const Size.fromHeight(4), child: _buildProgressBar()),
      ),
      body: _buildBody(),
      bottomNavigationBar: _buildBottomBar(),
    );
  }

  Widget _buildProgressBar() {
    final total = _necessiteAssurance ? 4 : 3;
    return Container(height: 4, color: Colors.white.withOpacity(0.3),
      child: FractionallySizedBox(alignment: Alignment.centerLeft,
          widthFactor: (_etape + 1) / total, child: Container(color: Colors.white)));
  }

  Widget _buildBody() {
    switch (_etape) {
      case 0: return _buildFormulaire();
      case 1: return _buildAssurance();
      case 2: return _buildCarteActeurs();
      case 3: return _buildRecap();
      default: return const SizedBox();
    }
  }

  // ── ÉTAPE 0 : Formulaire ──────────────────────────────────────
  Widget _buildFormulaire() {
    final bool estLivraisonColis = widget.typeService == TypeService.livraisonColis;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Form(key: _formKey, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

        if (estLivraisonColis) ...[
          _sectionTitre('Mode de réception'),
          Row(children: [
            Expanded(child: _modeBtn(label: 'Se faire livrer', icon: Icons.delivery_dining_rounded,
                selected: !_retraitEnPersonne, onTap: () => setState(() => _retraitEnPersonne = false), color: _couleurType)),
            const SizedBox(width: 12),
            Expanded(child: _modeBtn(label: 'Retrait en boutique', icon: Icons.store_rounded,
                selected: _retraitEnPersonne, onTap: () => setState(() => _retraitEnPersonne = true), color: _grey)),
          ]),
          const SizedBox(height: 20),
          if (_retraitEnPersonne)
            _infoBox(Icons.info_outline_rounded, _couleurType, 'Vous recupererez votre colis directement a la boutique.'),
        ],

        if (!_retraitEnPersonne) ...[
          // ── Lieu de départ : masqué pour livraisonColis (redondant) ──
          if (!estLivraisonColis) ...[
            _sectionTitre('Lieu de départ'),
            _champAdresse(controller: _departCtrl, hint: 'Ex: Secteur 15, Ouagadougou',
                icon: Icons.radio_button_on, iconColor: _couleurType, estDepart: true,
                suggestions: _suggestionsDepart, showSuggestions: _showSuggestionsDepart,
                onChanged: _onDepartChanged, onSelectSuggestion: _selDepart,
                validator: (v) => (v == null || v.isEmpty) ? 'Champ requis' : null),
            const SizedBox(height: 16),
          ],

          // ── Lieu de destination ──────────────────────────────────────
          _sectionTitre(estLivraisonColis
              ? 'Votre adresse (où vous faire livrer)'
              : 'Lieu de destination'),
          _champAdresse(
              controller: _destinationCtrl,
              hint: estLivraisonColis
                  ? 'Ex: Pissy, Ouagadougou'
                  : 'Ex: Pissy, Ouagadougou',
              icon: Icons.location_on_rounded, iconColor: Colors.red, estDepart: false,
              suggestions: _suggestionsDestination, showSuggestions: _showSuggestionsDestination,
              onChanged: _onDestinationChanged, onSelectSuggestion: _selDestination,
              validator: (v) => (v == null || v.isEmpty) ? 'Champ requis' : null),
          const SizedBox(height: 8),

          if (_distanceKm != null)
            Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(color: _couleurType.withOpacity(0.08), borderRadius: BorderRadius.circular(8)),
              child: Row(children: [
                Icon(Icons.route_rounded, size: 16, color: _couleurType),
                const SizedBox(width: 6),
                Text('Distance estimée : ${_distanceKm!.toStringAsFixed(1)} km',
                    style: TextStyle(color: _couleurType, fontSize: 12, fontWeight: FontWeight.w600)),
              ])),
          const SizedBox(height: 20),
        ],

        if (_estColis && !_retraitEnPersonne) ...[
          _sectionTitre('Description du colis'),
          _champSimple(controller: _descriptionCtrl, hint: 'Nature, poids, fragilite...', icon: Icons.inventory_2_outlined, maxLines: 2),
          const SizedBox(height: 20),
        ],

        // ── Point de collecte — uniquement pour livraisonColis (Se faire livrer) ──
        if (estLivraisonColis && !_retraitEnPersonne) ...[
          _sectionTitre('Où le livreur récupère le colis'),
          _infoBox(Icons.info_outline_rounded, _couleurType,
              'Indiquez où se trouve le colis : boutique, expéditeur, vendeur...'),
          const SizedBox(height: 12),
          _champSimple(
              controller: _nomExpCtrl,
              hint: 'Nom boutique ou expéditeur',
              icon: Icons.store_outlined),
          const SizedBox(height: 10),
          _champSimple(
              controller: _telExpCtrl,
              hint: 'Téléphone de l\'expéditeur',
              icon: Icons.phone_outlined),
          const SizedBox(height: 10),
          _champAdresseCollecte(),
          const SizedBox(height: 20),
        ],

        if (widget.typeService == TypeService.envoiColis) ...[
          _sectionTitre('Informations du destinataire'),
          _champSimple(controller: _nomDestCtrl, hint: 'Nom complet du destinataire', icon: Icons.person_outline_rounded),
          const SizedBox(height: 10),
          _champSimple(controller: _telDestCtrl, hint: '+226 XX XX XX XX', icon: Icons.phone_outlined),
          const SizedBox(height: 20),
        ],

        if (widget.typeService == TypeService.chauffeur) ...[
          _sectionTitre('Nature du service'),
          _buildNature([
            {'code': 'transport_personnel', 'label': 'Transport personnel', 'icon': Icons.person},
            {'code': 'transport_tiers', 'label': 'Transport d\'un tiers', 'icon': Icons.people},
            {'code': 'livraison_volumineux', 'label': 'Objet volumineux', 'icon': Icons.inventory},
            {'code': 'autre', 'label': 'Autre', 'icon': Icons.more_horiz},
          ]),
          const SizedBox(height: 20),
        ],

        if (widget.typeService == TypeService.coursierPied) ...[
          _sectionTitre('Nature du service'),
          _buildNature([
            {'code': 'depot_gare', 'label': 'Dépôt à la gare', 'icon': Icons.directions_bus_rounded},
            {'code': 'recuperation_gare', 'label': 'Récupération en gare', 'icon': Icons.inventory_2_outlined},
            {'code': 'achat_billet', 'label': 'Achat de ticket / billet', 'icon': Icons.confirmation_number_outlined},
            {'code': 'autre', 'label': 'Autre', 'icon': Icons.more_horiz},
          ]),
          const SizedBox(height: 20),
        ],

        if (!_retraitEnPersonne) ...[
          _sectionTitre('Quand ?'),
          Row(children: [
            Expanded(child: _modeBtn(label: 'Maintenant', icon: Icons.flash_on_rounded,
                selected: !_estReservation, onTap: () => setState(() => _estReservation = false), color: _couleurType)),
            const SizedBox(width: 12),
            Expanded(child: _modeBtn(label: 'Reservation', icon: Icons.calendar_today_rounded,
                selected: _estReservation, onTap: () => setState(() => _estReservation = true), color: _couleurType)),
          ]),
          if (_estReservation) ...[const SizedBox(height: 12), _buildDateHeure()],
          const SizedBox(height: 20),
          _sectionTitre('Instructions (optionnel)'),
          _champSimple(controller: _instructionsCtrl, hint: 'Indications pour l\'acteur...', icon: Icons.notes_rounded, maxLines: 3),
        ],
        const SizedBox(height: 20),
      ])),
    );
  }

  // ── Champ adresse collecte avec suggestions + boutons carte/GPS ──
  Widget _champAdresseCollecte() {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(child: TextFormField(
          controller: _adresseCollecteCtrl,
          onChanged: _onCollecteChanged,
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.place_outlined, color: Color(0xFF7C3AED), size: 20),
            hintText: 'Où le livreur récupère le colis',
            hintStyle: const TextStyle(color: _grey, fontSize: 13),
            filled: true, fillColor: _white,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.grey.shade300)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.grey.shade300)),
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12)))),
        const SizedBox(width: 8),
        GestureDetector(onTap: _choisirSurCarteCollecte,
          child: Container(width: 44, height: 44,
            decoration: BoxDecoration(color: _couleurType.withOpacity(0.1), borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _couleurType.withOpacity(0.3))),
            child: Icon(Icons.map_rounded, color: _couleurType, size: 20))),
        const SizedBox(width: 8),
        GestureDetector(onTap: _chargementGPSCollecte ? null : _utiliserMaPositionCollecte,
          child: Container(width: 44, height: 44,
            decoration: BoxDecoration(color: _green.withOpacity(0.1), borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _green.withOpacity(0.3))),
            child: _chargementGPSCollecte
                ? const Padding(padding: EdgeInsets.all(10), child: CircularProgressIndicator(strokeWidth: 2, color: _green))
                : const Icon(Icons.my_location_rounded, color: _green, size: 20))),
      ]),
      if (_posCollecte != null)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(children: [
            const Icon(Icons.check_circle_outline, color: _green, size: 14),
            const SizedBox(width: 4),
            Text('GPS : ${_posCollecte!.latitude.toStringAsFixed(4)}, ${_posCollecte!.longitude.toStringAsFixed(4)}',
                style: const TextStyle(color: _green, fontSize: 11)),
          ])),
      if (_showSuggestionsCollecte && _suggestionsCollecte.isNotEmpty)
        Container(margin: const EdgeInsets.only(top: 4),
          decoration: BoxDecoration(color: _white, borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.grey.shade200),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 8)]),
          child: Column(children: _suggestionsCollecte.map((s) => InkWell(
            onTap: () => _selCollecte(s),
            child: Padding(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(children: [
                const Icon(Icons.location_on_outlined, size: 16, color: Color(0xFF7C3AED)),
                const SizedBox(width: 8),
                Expanded(child: Text(s.displayName, style: const TextStyle(fontSize: 12),
                    maxLines: 2, overflow: TextOverflow.ellipsis)),
              ])))).toList())),
    ]);
  }

  Widget _champAdresse({
    required TextEditingController controller, required String hint,
    required IconData icon, required Color iconColor, required bool estDepart,
    required List<_Suggestion> suggestions, required bool showSuggestions,
    required Function(String) onChanged, required Function(_Suggestion) onSelectSuggestion,
    String? Function(String?)? validator,
  }) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(child: TextFormField(
          controller: controller, validator: validator, onChanged: onChanged,
          decoration: InputDecoration(
            prefixIcon: Icon(icon, color: iconColor, size: 20),
            hintText: hint, hintStyle: const TextStyle(color: _grey, fontSize: 13),
            filled: true, fillColor: _white,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.grey.shade300)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.grey.shade300)),
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12)))),
        const SizedBox(width: 8),
        GestureDetector(onTap: () => _choisirSurCarte(estDepart),
          child: Container(width: 44, height: 44,
            decoration: BoxDecoration(color: _couleurType.withOpacity(0.1), borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _couleurType.withOpacity(0.3))),
            child: Icon(Icons.map_rounded, color: _couleurType, size: 20))),
        if (estDepart) ...[
          const SizedBox(width: 8),
          GestureDetector(onTap: _chargementGPS ? null : _utiliserMaPosition,
            child: Container(width: 44, height: 44,
              decoration: BoxDecoration(color: _green.withOpacity(0.1), borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: _green.withOpacity(0.3))),
              child: _chargementGPS
                  ? const Padding(padding: EdgeInsets.all(10), child: CircularProgressIndicator(strokeWidth: 2, color: _green))
                  : const Icon(Icons.my_location_rounded, color: _green, size: 20))),
        ],
      ]),
      if (showSuggestions && suggestions.isNotEmpty)
        Container(margin: const EdgeInsets.only(top: 4),
          decoration: BoxDecoration(color: _white, borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.grey.shade200),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 8)]),
          child: Column(children: suggestions.map((s) => InkWell(
            onTap: () => onSelectSuggestion(s),
            child: Padding(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(children: [
                Icon(Icons.location_on_outlined, size: 16, color: iconColor),
                const SizedBox(width: 8),
                Expanded(child: Text(s.displayName, style: const TextStyle(fontSize: 12),
                    maxLines: 2, overflow: TextOverflow.ellipsis)),
              ])))).toList())),
    ]);
  }

  Widget _buildNature(List<Map<String, dynamic>> options) {
    return Column(children: [
      Wrap(spacing: 10, runSpacing: 10,
        children: options.map((o) {
          final selected = _natureChauffeurCode == o['code'];
          return GestureDetector(
            onTap: () => setState(() => _natureChauffeurCode = o['code'] as String),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: selected ? _couleurType.withOpacity(0.1) : _white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: selected ? _couleurType : Colors.grey.shade300, width: selected ? 1.5 : 1)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(o['icon'] as IconData, size: 16, color: selected ? _couleurType : _grey),
                const SizedBox(width: 6),
                Text(o['label'] as String, style: TextStyle(fontSize: 13,
                    color: selected ? _couleurType : _dark,
                    fontWeight: selected ? FontWeight.bold : FontWeight.normal)),
              ])));
        }).toList()),
      if (_natureChauffeurCode == 'autre') ...[
        const SizedBox(height: 10),
        _champSimple(controller: _natureAutreCtrl, hint: 'Precisez...', icon: Icons.edit_note_rounded),
      ],
    ]);
  }

  Widget _buildDateHeure() {
    return Row(children: [
      Expanded(child: GestureDetector(
        onTap: () async {
          final d = await showDatePicker(context: context,
              initialDate: DateTime.now().add(const Duration(hours: 1)),
              firstDate: DateTime.now(), lastDate: DateTime.now().add(const Duration(days: 30)));
          if (d != null) setState(() => _dateRes = d);
        },
        child: Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(color: _white, borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.grey.shade300)),
          child: Row(children: [
            Icon(Icons.calendar_today_rounded, size: 16, color: _couleurType),
            const SizedBox(width: 8),
            Text(_dateRes != null ? '${_dateRes!.day}/${_dateRes!.month}/${_dateRes!.year}' : 'Date',
                style: TextStyle(color: _dateRes != null ? _dark : _grey, fontSize: 13)),
          ])))),
      const SizedBox(width: 10),
      Expanded(child: GestureDetector(
        onTap: () async {
          final h = await showTimePicker(context: context, initialTime: TimeOfDay.now());
          if (h != null) setState(() => _heureRes = h);
        },
        child: Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(color: _white, borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.grey.shade300)),
          child: Row(children: [
            Icon(Icons.access_time_rounded, size: 16, color: _couleurType),
            const SizedBox(width: 8),
            Text(_heureRes != null ? _heureRes!.format(context) : 'Heure',
                style: TextStyle(color: _heureRes != null ? _dark : _grey, fontSize: 13)),
          ])))),
    ]);
  }

  // ── ÉTAPE 1 : Assurance ───────────────────────────────────────
  Widget _buildAssurance() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
              gradient: LinearGradient(colors: [_couleurType, _couleurType.withOpacity(0.7)]),
              borderRadius: BorderRadius.circular(16)),
          child: Row(children: [
            const Icon(Icons.shield_rounded, color: Colors.white, size: 32),
            const SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Assurance colis', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
              const Text('Protegez votre envoi en cas de dommage ou de perte', style: TextStyle(color: Colors.white70, fontSize: 12)),
            ])),
          ])),
        const SizedBox(height: 20),
        _sectionTitre('Valeur estimée du colis (FCFA)'),
        TextFormField(
          controller: _valeurCtrl, keyboardType: TextInputType.number,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          decoration: InputDecoration(
            prefixIcon: Icon(Icons.monetization_on_outlined, color: _couleurType),
            hintText: 'Ex: 25000', filled: true, fillColor: _white,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.grey.shade300)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.grey.shade300)),
            suffix: const Text('FCFA')),
          onChanged: (v) {
            final val = int.tryParse(v.replaceAll(' ', '')) ?? 0;
            setState(() { _valeurDeclaree = val; _montantAssurance = DemandeService.calculerMontantAssurance(val); });
          }),
        if (_valeurDeclaree > 0) ...[
          const SizedBox(height: 12),
          Container(padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: _couleurType.withOpacity(0.08), borderRadius: BorderRadius.circular(12), border: Border.all(color: _couleurType.withOpacity(0.2))),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text('Montant assurance :', style: TextStyle(color: _grey, fontSize: 13)),
              Text('$_montantAssurance FCFA', style: TextStyle(color: _couleurType, fontWeight: FontWeight.bold, fontSize: 15)),
            ])),
        ],
        const SizedBox(height: 24),
        _sectionTitre('Votre choix'),
        _carteAssurance(selected: _assuranceAcceptee == true, icon: Icons.check_circle_rounded, color: _green,
            titre: 'Accepter l\'assurance',
            description: 'En cas de dommage ou perte, vous serez rembourse jusqu\'a la valeur declaree.',
            onTap: () => setState(() => _assuranceAcceptee = true)),
        const SizedBox(height: 12),
        _carteAssurance(selected: _assuranceAcceptee == false, icon: Icons.cancel_rounded, color: Colors.red,
            titre: 'Refuser l\'assurance',
            description: 'En cas de dommage ou perte, GoDeliver ne pourra pas vous rembourser.',
            onTap: () => setState(() => _assuranceAcceptee = false)),
        if (_assuranceAcceptee == false) ...[
          const SizedBox(height: 12),
          _infoBox(Icons.warning_amber_rounded, Colors.red,
              'En refusant, vous acceptez que GoDeliver ne soit pas responsable en cas de perte ou dommage.'),
        ],
        const SizedBox(height: 20),
      ]));
  }

  Widget _carteAssurance({required bool selected, required IconData icon, required Color color,
      required String titre, required String description, required VoidCallback onTap}) {
    return GestureDetector(onTap: onTap,
      child: Container(padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: selected ? color.withOpacity(0.08) : _white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: selected ? color : Colors.grey.shade200, width: selected ? 2 : 1)),
        child: Row(children: [
          Icon(icon, color: selected ? color : Colors.grey, size: 28),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(titre, style: TextStyle(fontWeight: FontWeight.bold, color: selected ? color : _dark, fontSize: 14)),
            const SizedBox(height: 4),
            Text(description, style: const TextStyle(color: _grey, fontSize: 12, height: 1.3)),
          ])),
          if (selected) Icon(Icons.radio_button_checked, color: color)
          else const Icon(Icons.radio_button_unchecked, color: Colors.grey),
        ])));
  }

  // ── ÉTAPE 2 : Carte acteurs ───────────────────────────────────
  Widget _buildCarteActeurs() {
    final acteurs = _acteursFiltres;
    if (_chargementActeurs) return const Center(child: CircularProgressIndicator());
    return Column(children: [
      Container(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        color: _couleurType.withOpacity(0.08),
        child: Row(children: [
          Icon(Icons.location_searching_rounded, color: _couleurType, size: 16),
          const SizedBox(width: 8),
          Text('${acteurs.where((a) => a.disponible).length} acteur(s) disponible(s)',
              style: TextStyle(color: _couleurType, fontSize: 13, fontWeight: FontWeight.w500)),
          const Spacer(),
          Text('Bleu=vous  Vert=dispo  Gris=occupé', style: TextStyle(color: _grey, fontSize: 10)),
        ])),
      Expanded(flex: 3, child: FlutterMap(
        mapController: _mapController,
        options: MapOptions(initialCenter: _positionClient, initialZoom: 13),
        children: [
          TileLayer(urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.example.godeliver_2026'),
          if (_posOrigine != null && _posDestination != null)
            PolylineLayer(polylines: [
              Polyline(points: [_posOrigine!, _posDestination!], color: _couleurType.withOpacity(0.6), strokeWidth: 3)]),
          MarkerLayer(markers: [
            Marker(point: _positionClient, width: 40, height: 40,
              child: Container(decoration: BoxDecoration(color: const Color(0xFF1A56DB), shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 3),
                  boxShadow: [BoxShadow(color: const Color(0xFF1A56DB).withOpacity(0.4), blurRadius: 8)]),
                child: const Icon(Icons.person, color: Colors.white, size: 20))),
            if (_posDepart != null)
              Marker(point: _posDepart!, width: 30, height: 30,
                child: Container(decoration: BoxDecoration(color: _couleurType, shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2)),
                  child: const Icon(Icons.radio_button_on, color: Colors.white, size: 14))),
            if (_posDestination != null)
              Marker(point: _posDestination!, width: 30, height: 30,
                child: Container(decoration: BoxDecoration(color: Colors.red, shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2)),
                  child: const Icon(Icons.location_on, color: Colors.white, size: 14))),
            if (_posCollecte != null)
              Marker(point: _posCollecte!, width: 30, height: 30,
                child: Container(decoration: BoxDecoration(color: const Color(0xFF7C3AED), shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2)),
                  child: const Icon(Icons.store, color: Colors.white, size: 14))),
            ...acteurs.map((a) => Marker(
              point: a.position, width: 44, height: 44,
              child: GestureDetector(onTap: () => _ficheActeur(a),
                child: Container(decoration: BoxDecoration(
                  color: a.disponible ? _couleurType : Colors.grey, shape: BoxShape.circle,
                  border: Border.all(color: _acteurChoisi?.id == a.id ? Colors.yellow : Colors.white,
                      width: _acteurChoisi?.id == a.id ? 3 : 2),
                  boxShadow: [BoxShadow(color: (a.disponible ? _couleurType : Colors.grey).withOpacity(0.3), blurRadius: 6)]),
                  child: Icon(_iconeType, color: Colors.white, size: 20))))),
          ]),
        ])),
      if (acteurs.isEmpty)
        const Padding(padding: EdgeInsets.symmetric(vertical: 16),
          child: Text('Aucun acteur disponible pour ce service.', style: TextStyle(color: _grey, fontSize: 13)))
      else
        Expanded(flex: 2, child: ListView.builder(
          padding: const EdgeInsets.all(12), itemCount: acteurs.length,
          itemBuilder: (_, i) => _carteActeur(acteurs[i]))),
    ]);
  }

  void _ficheActeur(_Acteur a) {
    showModalBottomSheet(context: context, backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => Padding(padding: const EdgeInsets.all(20),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 40, height: 4,
              decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 16),
          Row(children: [
            CircleAvatar(radius: 30, backgroundColor: _couleurType.withOpacity(0.1),
                child: Icon(_iconeType, color: _couleurType, size: 30)),
            const SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(a.nom, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              Row(children: [
                const Icon(Icons.star_rounded, color: _orange, size: 16),
                Text(' ${a.note}', style: const TextStyle(fontWeight: FontWeight.w600)),
                Text(' • ${a.missions} missions', style: const TextStyle(color: _grey, fontSize: 12)),
              ]),
              Container(margin: const EdgeInsets.only(top: 4),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(color: a.disponible ? _green.withOpacity(0.1) : Colors.grey.shade100, borderRadius: BorderRadius.circular(10)),
                child: Text(a.disponible ? 'Disponible' : 'Occupe',
                    style: TextStyle(fontSize: 11, color: a.disponible ? _green : Colors.grey, fontWeight: FontWeight.w600))),
            ])),
          ]),
          const SizedBox(height: 20),
          if (a.disponible)
            SizedBox(width: double.infinity,
              child: ElevatedButton(
                onPressed: () { setState(() => _acteurChoisi = a); Navigator.pop(context); },
                style: ElevatedButton.styleFrom(backgroundColor: _couleurType,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(vertical: 14)),
                child: const Text('Choisir cet acteur', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)))),
          const SizedBox(height: 8),
        ])));
  }

  Widget _carteActeur(_Acteur a) {
    final selected = _acteurChoisi?.id == a.id;
    return GestureDetector(onTap: a.disponible ? () => setState(() => _acteurChoisi = a) : null,
      child: Container(margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected ? _couleurType.withOpacity(0.08) : _white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: selected ? _couleurType : Colors.grey.shade200, width: selected ? 1.5 : 1)),
        child: Row(children: [
          CircleAvatar(radius: 20, backgroundColor: _couleurType.withOpacity(0.1),
              child: Icon(_iconeType, color: _couleurType, size: 18)),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(a.nom, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            Row(children: [
              const Icon(Icons.star_rounded, color: _orange, size: 12),
              Text(' ${a.note} • ${a.missions} missions', style: const TextStyle(color: _grey, fontSize: 11)),
            ]),
          ])),
          if (!a.disponible)
            Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(8)),
                child: const Text('Occupe', style: TextStyle(color: Colors.grey, fontSize: 11)))
          else if (selected)
            Icon(Icons.check_circle_rounded, color: _couleurType)
          else
            Icon(Icons.radio_button_unchecked, color: Colors.grey.shade400),
        ])));
  }

  // ── ÉTAPE 3 : Récapitulatif ───────────────────────────────────
  Widget _buildRecap() {
    final bool estLivraisonColis = widget.typeService == TypeService.livraisonColis;
    final prixBase = _distanceKm != null ? (_distanceKm! * 200).round() + 300 : 500;
    final total = prixBase + (_assuranceAcceptee == true ? _montantAssurance : 0);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _sectionTitre('Recapitulatif de votre demande'),
        Container(decoration: BoxDecoration(color: _white, borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.shade200)),
          child: Column(children: [
            _recapLigne('Type', _titreType, _iconeType),
            _div(),
            if (!estLivraisonColis && _departCtrl.text.isNotEmpty)
              _recapLigne('Depart', _departCtrl.text, Icons.radio_button_on),
            if (_destinationCtrl.text.isNotEmpty)
              _recapLigne(
                estLivraisonColis ? 'Votre adresse' : 'Destination',
                _destinationCtrl.text,
                Icons.location_on_rounded),
            if (estLivraisonColis && !_retraitEnPersonne) ...[
              if (_nomExpCtrl.text.isNotEmpty) ...[_div(), _recapLigne('Expéditeur', _nomExpCtrl.text, Icons.store_outlined)],
              if (_adresseCollecteCtrl.text.isNotEmpty) ...[_div(), _recapLigne('Point de collecte', _adresseCollecteCtrl.text, Icons.place_outlined)],
            ],
            if (widget.typeService == TypeService.envoiColis && _nomDestCtrl.text.isNotEmpty) ...[
              _div(),
              _recapLigne('Destinataire', _nomDestCtrl.text, Icons.person_outline_rounded),
              if (_telDestCtrl.text.isNotEmpty) _recapLigne('Tel. destinataire', _telDestCtrl.text, Icons.phone_outlined),
            ],
            if (_distanceKm != null) ...[_div(), _recapLigne('Distance', '${_distanceKm!.toStringAsFixed(1)} km', Icons.route_rounded)],
            _div(),
            _recapLigne('Mode', _estReservation ? 'Reservation' : 'Maintenant',
                _estReservation ? Icons.calendar_today_rounded : Icons.flash_on_rounded),
            if (_acteurChoisi != null) ...[_div(), _recapLigne('Acteur', _acteurChoisi!.nom, _iconeType)],
            if (_necessiteAssurance && !_retraitEnPersonne) ...[
              _div(),
              _recapLigne('Assurance',
                  _assuranceAcceptee == true ? 'Acceptee (+$_montantAssurance FCFA)' : 'Refusee',
                  Icons.shield_rounded, valueColor: _assuranceAcceptee == true ? _green : Colors.red),
            ],
            _div(),
            Padding(padding: const EdgeInsets.all(16),
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                const Text('Total estimé', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                Text('$total FCFA', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: _couleurType)),
              ])),
          ])),
        const SizedBox(height: 12),
        _infoBox(Icons.info_outline_rounded, _grey, 'Le prix final sera confirme apres acceptation de l\'acteur.'),
      ]));
  }

  Widget _recapLigne(String label, String value, IconData icon, {Color? valueColor}) {
    return Padding(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(children: [
        Icon(icon, size: 18, color: _couleurType), const SizedBox(width: 10),
        Expanded(child: Text(label, style: const TextStyle(color: _grey, fontSize: 13))),
        Expanded(flex: 2, child: Text(value, style: TextStyle(fontWeight: FontWeight.w600,
            fontSize: 12, color: valueColor ?? _dark), maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.end)),
      ]));
  }

  Widget _div() => Divider(height: 1, color: Colors.grey.shade100, indent: 16, endIndent: 16);

  // ── Bottom bar ────────────────────────────────────────────────
  Widget _buildBottomBar() {
    String btnLabel = _etape == 0 && _retraitEnPersonne ? 'Confirmer le retrait en boutique'
        : _etape == 2 ? (_acteurChoisi != null ? 'Continuer' : 'Trouver automatiquement')
        : _etape == 3 ? 'Envoyer la demande' : 'Continuer';
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      decoration: BoxDecoration(color: _white,
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 10, offset: const Offset(0, -3))]),
      child: SizedBox(width: double.infinity, height: 50,
        child: ElevatedButton(
          onPressed: _etape == 3 ? _confirmerDemande : _etapeSuivante,
          style: ElevatedButton.styleFrom(backgroundColor: _couleurType,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), elevation: 0),
          child: Text(btnLabel, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)))));
  }

  // ── Helpers UI ────────────────────────────────────────────────
  Widget _sectionTitre(String t) => Padding(padding: const EdgeInsets.only(bottom: 10),
      child: Text(t, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: _dark)));

  Widget _champSimple({required TextEditingController controller, required String hint,
      required IconData icon, int maxLines = 1}) {
    return TextFormField(controller: controller, maxLines: maxLines,
      decoration: InputDecoration(prefixIcon: Icon(icon, color: _grey, size: 20),
        hintText: hint, hintStyle: const TextStyle(color: _grey, fontSize: 13),
        filled: true, fillColor: _white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.grey.shade300)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.grey.shade300)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12)));
  }

  Widget _modeBtn({required String label, required IconData icon, required bool selected,
      required VoidCallback onTap, required Color color}) {
    return GestureDetector(onTap: onTap,
      child: Container(padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: selected ? color.withOpacity(0.1) : _white, borderRadius: BorderRadius.circular(12),
          border: Border.all(color: selected ? color : Colors.grey.shade300, width: selected ? 1.5 : 1)),
        child: Column(children: [
          Icon(icon, color: selected ? color : _grey, size: 22), const SizedBox(height: 4),
          Text(label, style: TextStyle(fontSize: 12, color: selected ? color : _grey,
              fontWeight: selected ? FontWeight.bold : FontWeight.normal)),
        ])));
  }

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

// ── Écran sélection sur carte ─────────────────────────────────
class _CarteSelectionScreen extends StatefulWidget {
  final String titre;
  final LatLng centre;
  final Color couleur;
  const _CarteSelectionScreen({required this.titre, required this.centre, required this.couleur});
  @override
  State<_CarteSelectionScreen> createState() => _CarteSelectionScreenState();
}

class _CarteSelectionScreenState extends State<_CarteSelectionScreen> {
  LatLng? _pos;
  final _ctrl = MapController();
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: widget.couleur,
        title: Text(widget.titre, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
            onPressed: () => Navigator.pop(context)),
        actions: [
          if (_pos != null)
            TextButton(onPressed: () => Navigator.pop(context, _pos),
                child: const Text('Confirmer', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
        ]),
      body: Stack(children: [
        FlutterMap(mapController: _ctrl,
          options: MapOptions(initialCenter: widget.centre, initialZoom: 14,
              onTap: (_, pos) => setState(() => _pos = pos)),
          children: [
            TileLayer(urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.godeliver_2026'),
            if (_pos != null)
              MarkerLayer(markers: [
                Marker(point: _pos!, width: 48, height: 48,
                  child: Container(decoration: BoxDecoration(color: widget.couleur, shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 3),
                      boxShadow: [BoxShadow(color: widget.couleur.withOpacity(0.4), blurRadius: 10)]),
                    child: const Icon(Icons.location_on, color: Colors.white, size: 24))),
              ]),
          ]),
        Positioned(top: 16, left: 16, right: 16,
          child: Container(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 8)]),
            child: Row(children: [
              Icon(Icons.touch_app_rounded, color: widget.couleur, size: 18),
              const SizedBox(width: 8),
              const Text('Appuyez sur la carte pour selectionner un point', style: TextStyle(fontSize: 13, color: _dark)),
            ]))),
        if (_pos != null)
          Positioned(bottom: 24, left: 20, right: 20,
            child: ElevatedButton(
              onPressed: () => Navigator.pop(context, _pos),
              style: ElevatedButton.styleFrom(backgroundColor: widget.couleur,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  padding: const EdgeInsets.symmetric(vertical: 14), elevation: 0),
              child: const Text('Confirmer ce point', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)))),
      ]),
    );
  }
}