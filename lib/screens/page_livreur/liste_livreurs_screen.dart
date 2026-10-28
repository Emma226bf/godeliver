import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../services/carte_config.dart';
import '../../services/supabase_service.dart';
import '../../models/demande_service.dart';
import '../page_acheteur/nouvelle_demande_screen.dart';

// ─── Modèle acteur sur la carte ──────────────────────────────────────────────
class _ActeurCarte {
  final String id;
  final String nom;
  final double note;
  final int missions;
  /// Position GPS réelle, envoyée par l'application du livreur en ligne.
  final LatLng position;
  /// En ligne et libre (false = en course : affiché « Occupé »).
  final bool disponible;
  final List<TypeService> capacites;
  final String vehicule;

  const _ActeurCarte({
    required this.id, required this.nom, required this.note,
    required this.missions, required this.position, required this.disponible,
    required this.capacites, required this.vehicule,
  });

  _ActeurCarte avecPosition(LatLng p, {required bool disponible}) => _ActeurCarte(
        id: id, nom: nom, note: note, missions: missions, position: p,
        disponible: disponible, capacites: capacites, vehicule: vehicule);

  bool supporte(TypeService? type) {
    if (type == null) return true;
    if (type == TypeService.livraisonColis) {
      return capacites.contains(TypeService.livraisonColis) ||
             capacites.contains(TypeService.envoiColis) ||
             capacites.contains(TypeService.coursierPied);
    }
    return capacites.contains(type);
  }

  static _ActeurCarte fromSupabase(Map<String, dynamic> row) {
    final caps = row['capacites_acteurs'] as Map<String, dynamic>? ?? {};

    final List<TypeService> capacites = [];
    if (caps['peut_livrer_colis'] == true) capacites.add(TypeService.livraisonColis);
    if (caps['peut_coursier_pied'] == true) capacites.add(TypeService.coursierPied);
    // Chauffeur uniquement si permis validé par admin
    if (caps['peut_conduire'] == true && caps['permis_valide'] == true) {
      capacites.add(TypeService.chauffeur);
    }


    String vehicule = 'Non renseigné';
    final vehicles = row['vehicles'] as List?;
    if (vehicles != null && vehicles.isNotEmpty) {
      vehicule = vehicles.first['vehicle_type'] as String? ?? 'Véhicule';
    } else if (row['vehicle_type'] != null) {
      vehicule = row['vehicle_type'] as String;
    }

    final prenom = row['first_name'] as String? ?? '';
    final nom = row['last_name'] as String? ?? '';

    return _ActeurCarte(
      id: row['id'] as String,
      nom: '$prenom $nom'.trim(),
      note: (row['note_moyenne'] as num?)?.toDouble() ?? 0.0,
      missions: (row['nombre_missions'] as num?)?.toInt() ??
          (row['total_missions'] as num?)?.toInt() ?? 0,
      // Remplacée par la position GPS réelle dès qu'elle arrive
      position: CarteConfig.centreParDefaut,
      disponible: true,
      capacites: capacites,
      vehicule: vehicule,
    );
  }
}

class ListeLivreursScreen extends StatefulWidget {
  const ListeLivreursScreen({super.key});
  @override
  State<ListeLivreursScreen> createState() => _ListeLivreursScreenState();
}

class _ListeLivreursScreenState extends State<ListeLivreursScreen> {
  static const Color _blue   = Color(0xFF1A56DB);
  static const Color _green  = Color(0xFF16A34A);
  static const Color _orange = Color(0xFFF59E0B);

  TypeService? _typeFiltre;
  final _mapController = MapController();
  LatLng _positionClient = CarteConfig.centreParDefaut;
  bool _clientLocalise = false;
  String? _acteurSelectionneId;

  // Livreurs validés (profils) et leurs positions GPS en temps réel
  final Map<String, _ActeurCarte> _profils = {};
  final Map<String, Map<String, dynamic>> _positions = {};
  bool _loading = true;
  String? _erreur;

  StreamSubscription<List<Map<String, dynamic>>>? _fluxPositions;
  Timer? _rafraichissement;
  Timer? _rechargementProfils;

  // Cadrage automatique (comme dans le panier) : la carte englobe le client
  // et les livreurs en ligne, tant que le client ne l'a pas déplacée.
  bool _carteprete = false;
  bool _cadrageManuel = false;
  String _cleCadrage = '';
  double _zoom = 13;

  @override
  void initState() {
    super.initState();
    _chargerLivreurs();
    _ecouterPositions();
    _localiserClient();
    // Une position qui n'est plus mise à jour (livreur parti, réseau coupé)
    // doit disparaître de la carte : on réévalue régulièrement.
    _rafraichissement = Timer.periodic(const Duration(seconds: 15), (_) {
      if (!mounted) return;
      setState(() {});
      _cadrerSiNouveaux();
    });
  }

  @override
  void dispose() {
    _fluxPositions?.cancel();
    _rafraichissement?.cancel();
    _rechargementProfils?.cancel();
    super.dispose();
  }

  Future<void> _chargerLivreurs() async {
    try {
      setState(() { _loading = true; _erreur = null; });
      // Livreurs validés par l'administration uniquement
      final rows = await SupabaseService.fetchLivreursAvecCapacites();
      if (!mounted) return;
      setState(() {
        _profils
          ..clear()
          ..addEntries(rows.map((r) {
            final a = _ActeurCarte.fromSupabase(r);
            return MapEntry(a.id, a);
          }));
        _loading = false;
      });
      _cadrerSiNouveaux();
    } catch (e) {
      if (mounted) setState(() { _erreur = e.toString(); _loading = false; });
    }
  }

  /// Positions en temps réel (le serveur ne renvoie que les livreurs en
  /// ligne dont la position a moins de 2 minutes).
  void _ecouterPositions() {
    _fluxPositions = SupabaseService.client
        .from('positions_livreurs')
        .stream(primaryKey: ['livreur_id'])
        .listen((rows) {
          if (!mounted) return;
          setState(() {
            _positions
              ..clear()
              ..addEntries(rows.map((r) => MapEntry(r['livreur_id'].toString(), r)));
          });
          _cadrerSiNouveaux();
          // Un livreur en ligne absent de la liste (validé depuis) : on recharge
          final inconnus = rows.any((r) => !_profils.containsKey(r['livreur_id'].toString()));
          if (inconnus && !_loading) {
            _rechargementProfils?.cancel();
            _rechargementProfils = Timer(const Duration(seconds: 3), _chargerLivreurs);
          }
        }, onError: (e) => debugPrint('Positions livreurs : $e'));
  }

  Future<void> _localiserClient() async {
    final p = await Localisation.positionActuelle();
    if (p == null || !mounted) return;
    setState(() {
      _positionClient = p;
      _clientLocalise = true;
    });
    _cleCadrage = ''; // nouveau point à montrer
    _cadrerSiNouveaux();
  }

  /// Recadre quand un livreur se connecte / se déconnecte ou que le filtre
  /// change (pas à chaque déplacement : les marqueurs bougent seuls).
  void _cadrerSiNouveaux() {
    if (!_carteprete || _cadrageManuel) return;
    final ids = (_acteursFiltres.map((a) => a.id).toList()..sort()).join(',');
    final cle = '$ids|$_clientLocalise|$_typeFiltre';
    if (cle == _cleCadrage) return;
    _cleCadrage = cle;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _cadrer();
    });
  }

  void _cadrer() {
    final points = <LatLng>[
      if (_clientLocalise) _positionClient,
      ..._acteursFiltres.map((a) => a.position),
    ];
    if (points.isEmpty) return;
    if (points.length == 1) {
      _mapController.move(points.first, 14);
      return;
    }
    _mapController.fitCamera(CameraFit.coordinates(
      coordinates: points,
      padding: const EdgeInsets.fromLTRB(60, 140, 60, 160),
      maxZoom: 16,
    ));
  }

  /// Livreurs au même endroit (ex. deux comptes sur le même téléphone) :
  /// on les écarte un peu à l'écran pour qu'ils restent tous visibles.
  Map<String, LatLng> _positionsAffichees(List<_ActeurCarte> acteurs) {
    final groupes = <String, List<_ActeurCarte>>{};
    for (final a in acteurs) {
      final cle = '${a.position.latitude.toStringAsFixed(4)},'
          '${a.position.longitude.toStringAsFixed(4)}';
      groupes.putIfAbsent(cle, () => []).add(a);
    }
    // ~46 px à l'écran, quel que soit le zoom
    final degresParPixel = 360 / (256 * math.pow(2, _zoom));
    final resultat = <String, LatLng>{};
    for (final groupe in groupes.values) {
      for (var i = 0; i < groupe.length; i++) {
        final decalage = (i - (groupe.length - 1) / 2) * 46 * degresParPixel;
        final p = groupe[i].position;
        resultat[groupe[i].id] = LatLng(p.latitude, p.longitude + decalage);
      }
    }
    return resultat;
  }

  bool _positionFraiche(Map<String, dynamic> pos) {
    if (pos['en_ligne'] != true) return false;
    final maj = DateTime.tryParse(pos['maj_le']?.toString() ?? '');
    if (maj == null) return false;
    return DateTime.now().toUtc().difference(maj.toUtc()) < CarteConfig.fraicheurPosition;
  }

  /// Livreurs validés ET en ligne, placés à leur vraie position.
  List<_ActeurCarte> get _acteurs {
    final liste = <_ActeurCarte>[];
    _positions.forEach((id, pos) {
      final profil = _profils[id];
      if (profil == null || !_positionFraiche(pos)) return;
      final lat = (pos['latitude'] as num?)?.toDouble();
      final lng = (pos['longitude'] as num?)?.toDouble();
      if (lat == null || lng == null) return;
      liste.add(profil.avecPosition(LatLng(lat, lng), disponible: pos['occupe'] != true));
    });
    // Les plus proches du client d'abord
    liste.sort((a, b) => Localisation.distanceKm(_positionClient, a.position)
        .compareTo(Localisation.distanceKm(_positionClient, b.position)));
    return liste;
  }

  _ActeurCarte? get _acteurSelectionne {
    if (_acteurSelectionneId == null) return null;
    for (final a in _acteurs) {
      if (a.id == _acteurSelectionneId) return a;
    }
    return null; // parti hors ligne entre-temps
  }

  List<_ActeurCarte> get _acteursFiltres =>
      _acteurs.where((a) => a.supporte(_typeFiltre)).toList();

  List<_ActeurCarte> get _acteursDisponibles =>
      _acteursFiltres.where((a) => a.disponible).toList();

  Color _couleurType(TypeService? type) {
    switch (type) {
      case TypeService.livraisonColis: return _blue;
      case TypeService.envoiColis:     return const Color(0xFF7C3AED);
      case TypeService.chauffeur:      return const Color(0xFF00897B);
      case TypeService.coursierPied:   return _orange;
      case null:                       return _blue;
    }
  }

  IconData _iconeType(TypeService? type) {
    switch (type) {
      case TypeService.livraisonColis: return Icons.shopping_bag_rounded;
      case TypeService.envoiColis:     return Icons.send_rounded;
      case TypeService.chauffeur:      return Icons.drive_eta_rounded;
      case TypeService.coursierPied:   return Icons.directions_bus_rounded;
      case null:                       return Icons.delivery_dining_rounded;
    }
  }

  Color _couleurActeur(_ActeurCarte a) {
    if (!a.disponible) return Colors.grey;
    if (_typeFiltre != null) return _couleurType(_typeFiltre);
    if (a.capacites.contains(TypeService.chauffeur)) return const Color(0xFF00897B);
    if (a.capacites.contains(TypeService.coursierPied)) return _orange;
    return _blue;
  }

  @override
  Widget build(BuildContext context) {
    final acteursFiltres = _acteursFiltres;
    final couleur = _couleurType(_typeFiltre);

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(children: [

        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: _positionClient,
            initialZoom: 13,
            onTap: (_, __) => setState(() => _acteurSelectionneId = null),
            onMapReady: () {
              _carteprete = true;
              _cadrerSiNouveaux();
            },
            onPositionChanged: (position, aGeste) {
              // Le client déplace la carte : on arrête de recadrer
              if (aGeste) _cadrageManuel = true;
              final z = position.zoom;
              if (z != null && (z - _zoom).abs() > 0.25) setState(() => _zoom = z);
            },
          ),
          children: [
            TileLayer(
              urlTemplate: CarteConfig.urlTuiles,
              userAgentPackageName: CarteConfig.userAgent),
            MarkerLayer(markers: [
              // Livreurs en ligne, à leur vraie position (suivent leurs déplacements)
              ...() {
                final affichees = _positionsAffichees(acteursFiltres);
                return acteursFiltres.map((a) {
                  final couleurA = _couleurActeur(a);
                  final isSelected = _acteurSelectionneId == a.id;
                  return Marker(
                    key: ValueKey('livreur_${a.id}'),
                    point: affichees[a.id] ?? a.position,
                    width: 80,
                    height: 70,
                    child: GestureDetector(
                      onTap: () => setState(() =>
                          _acteurSelectionneId = isSelected ? null : a.id),
                      child: _marqueurLivreur(a, couleurA, isSelected),
                    ),
                  );
                });
              }(),
              // « Vous » en dernier : toujours visible au-dessus des livreurs
              if (_clientLocalise)
                Marker(point: _positionClient, width: 46, height: 46,
                  child: Container(
                    decoration: BoxDecoration(color: const Color(0xFF2196F3), shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 3),
                        boxShadow: [BoxShadow(color: const Color(0xFF2196F3).withValues(alpha: 0.45), blurRadius: 10)]),
                    child: const Icon(Icons.person, color: Colors.white, size: 22))),
            ]),
            const RichAttributionWidget(
              attributions: [TextSourceAttribution(CarteConfig.attribution)],
            ),
          ]),

        // ── Nombre de livreurs en ligne + recentrer ───────────
        Positioned(left: 16, bottom: 90,
          child: _buildCompteur(acteursFiltres.length)),
        Positioned(right: 16, bottom: 90,
          child: FloatingActionButton.small(
            heroTag: 'recentrer_livreurs',
            backgroundColor: Colors.white,
            onPressed: () {
              _cadrageManuel = false;
              if (!_clientLocalise) _localiserClient();
              _cadrer();
            },
            child: Icon(_clientLocalise ? Icons.my_location_rounded : Icons.location_searching_rounded,
                color: _blue))),

        // ── AppBar flottante avec filtres ─────────────────────
        Positioned(top: 0, left: 0, right: 0,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(children: [
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(width: 40, height: 40,
                    decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle,
                        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 8)]),
                    child: const Icon(Icons.arrow_back_ios_new_rounded, size: 18))),
                const SizedBox(width: 10),
                Expanded(child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 8)]),
                  child: Row(children: [
                    Expanded(child: _filtreChip(null, 'Tous', Icons.apps_rounded)),
                    const SizedBox(width: 4),
                    Expanded(child: _filtreChip(TypeService.livraisonColis, 'Livraison', Icons.delivery_dining_rounded)),
                    const SizedBox(width: 4),
                    Expanded(child: _filtreChip(TypeService.chauffeur, 'Chauffeur', Icons.drive_eta_rounded)),
                  ]))),
              ]))),
        ),

        if (_acteurSelectionne != null)
          Positioned(top: 70, left: 16, right: 16,
            child: _buildFicheActeur(_acteurSelectionne!)),

        // ── Légende ───────────────────────────────────────────
        Positioned(right: 16, top: 70,
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 8)]),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _legendeItem(Colors.blue, 'Vous'),
              const SizedBox(height: 6),
              _legendeItem(_blue, 'Livreur colis'),
              const SizedBox(height: 6),
              _legendeItem(const Color(0xFF00897B), 'Chauffeur'),
              const SizedBox(height: 6),
              _legendeItem(_orange, 'Expédition gare'),
              const SizedBox(height: 6),
              _legendeItem(Colors.grey, 'Occupé'),
            ]))),

        // ── Bouton bas flottant ───────────────────────────────
        Positioned(bottom: 24, left: 16, right: 16,
          child: ElevatedButton.icon(
            onPressed: _typeFiltre == null
                ? () => _afficherChoixType()
                : () => _faireUneDemande(_typeFiltre!),
            icon: Icon(_iconeType(_typeFiltre), color: Colors.white, size: 20),
            label: Text(
              _typeFiltre == null ? 'Faire une demande de service'
                  : _typeFiltre == TypeService.livraisonColis ? 'Demander une livraison'
                  : 'Rechercher un chauffeur',
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
            style: ElevatedButton.styleFrom(
                backgroundColor: couleur,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                padding: const EdgeInsets.symmetric(vertical: 14), elevation: 4))),
      ]),
    );
  }

  /// Même marqueur que dans le panier : rond + prénom en dessous.
  Widget _marqueurLivreur(_ActeurCarte a, Color couleur, bool selectionne) {
    final taille = selectionne ? 44.0 : 38.0;
    final icone = _typeFiltre == TypeService.chauffeur
        ? Icons.drive_eta_rounded
        : Icons.delivery_dining_rounded;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        width: taille,
        height: taille,
        decoration: BoxDecoration(
          color: selectionne ? couleur : Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: selectionne ? Colors.white : couleur, width: 2.5),
          boxShadow: [BoxShadow(color: couleur.withValues(alpha: 0.4), blurRadius: selectionne ? 14 : 8)],
        ),
        child: Icon(icone, size: selectionne ? 22 : 19, color: selectionne ? Colors.white : couleur),
      ),
      const SizedBox(height: 2),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: selectionne ? couleur : Colors.white,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: selectionne ? couleur : Colors.grey.shade300),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 4)],
        ),
        child: Text(
          a.nom.split(' ').first,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 9,
            fontWeight: FontWeight.w700,
            color: selectionne ? Colors.white : const Color(0xFF0F172A),
          ),
        ),
      ),
    ]);
  }

  Widget _filtreChip(TypeService? type, String label, IconData icon) {
    final selected = _typeFiltre == type;
    final couleur = _couleurType(type);
    return GestureDetector(
      onTap: () {
        setState(() { _typeFiltre = type; _acteurSelectionneId = null; });
        _cadrageManuel = false;
        _cadrerSiNouveaux();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? couleur.withOpacity(0.12) : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: selected ? couleur : Colors.grey.shade300, width: selected ? 2 : 1)),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: selected ? couleur : Colors.grey),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                  color: selected ? couleur : Colors.grey.shade600,
                ),
              ),
            ),
          ],
        )));
  }

  Widget _buildFicheActeur(_ActeurCarte a) {
    final couleurA = _couleurActeur(a);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.12), blurRadius: 16)]),
      child: Row(children: [
        CircleAvatar(radius: 28, backgroundColor: couleurA.withOpacity(0.1),
            child: Icon(_iconeType(a.capacites.isNotEmpty ? a.capacites.first : null),
                color: couleurA, size: 28)),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(a.nom, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
          GestureDetector(
            onTap: () => _ouvrirNotationLivreur(a),
            child: Row(children: [
              const Icon(Icons.star_rounded, color: _orange, size: 14),
              Text(
                ' ${a.note > 0 ? a.note.toStringAsFixed(1) : 'Nouveau'} • ${a.missions} missions',
                style: const TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.w500),
              ),
              const SizedBox(width: 4),
              const Icon(Icons.edit_note_rounded, size: 14, color: _orange),
            ]),
          ),
          Text(a.vehicule, style: TextStyle(fontSize: 11, color: couleurA, fontWeight: FontWeight.w500)),
          Text(
            _clientLocalise
                ? 'À ${Localisation.distanceKm(_positionClient, a.position).toStringAsFixed(1)} km de vous'
                : 'Activez votre position pour voir la distance',
            style: const TextStyle(fontSize: 11, color: Colors.black54)),
          Wrap(spacing: 4, children: a.capacites.map((c) =>
            Container(margin: const EdgeInsets.only(top: 4),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(color: _couleurType(c).withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
              child: Text(_labelType(c), style: TextStyle(fontSize: 10, color: _couleurType(c), fontWeight: FontWeight.w600)))
          ).toList()),
        ])),
        Column(children: [
          Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
                color: a.disponible ? _green.withOpacity(0.1) : Colors.grey.shade100,
                borderRadius: BorderRadius.circular(10)),
            child: Text(a.disponible ? 'Dispo' : 'Occupé',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold,
                    color: a.disponible ? _green : Colors.grey))),
          const SizedBox(height: 6),
          if (a.disponible)
            ElevatedButton(
              onPressed: () => _faireUneDemande(
                  _typeFiltre ?? (a.capacites.isNotEmpty ? a.capacites.first : TypeService.livraisonColis)),
              style: ElevatedButton.styleFrom(
                  backgroundColor: couleurA, minimumSize: const Size(70, 30),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)), elevation: 0),
              child: const Text('Choisir', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold))),
          const SizedBox(height: 6),
          OutlinedButton.icon(
            onPressed: () => _ouvrirNotationLivreur(a),
            icon: const Icon(Icons.star_rounded, size: 14, color: _orange),
            label: const Text('Noter', style: TextStyle(color: _orange, fontSize: 11, fontWeight: FontWeight.bold)),
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: _orange.withOpacity(0.5)),
              minimumSize: const Size(70, 28),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
          ),
        ]),
      ]));
  }

  Widget _buildCompteur(int nb) {
    final String texte;
    if (_loading) {
      texte = 'Recherche des livreurs…';
    } else if (_erreur != null) {
      texte = 'Livreurs indisponibles';
    } else if (nb == 0) {
      texte = 'Aucun livreur en ligne pour le moment';
    } else {
      texte = '$nb livreur${nb > 1 ? 's' : ''} en ligne';
    }
    return GestureDetector(
      onTap: _erreur != null ? _chargerLivreurs : null,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 8)]),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (_loading)
            const SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 2))
          else
            Container(width: 8, height: 8, decoration: BoxDecoration(
                color: nb > 0 ? _green : Colors.grey, shape: BoxShape.circle)),
          const SizedBox(width: 6),
          Text(texte, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          if (_erreur != null) ...[
            const SizedBox(width: 6),
            const Icon(Icons.refresh_rounded, size: 16),
          ],
        ]),
      ),
    );
  }

  Widget _legendeItem(Color couleur, String label) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Container(width: 10, height: 10, decoration: BoxDecoration(color: couleur, shape: BoxShape.circle)),
      const SizedBox(width: 4),
      Text(label, style: const TextStyle(fontSize: 10, color: Colors.black87)),
    ]);
  }

  void _afficherChoixType() {
    showModalBottomSheet(context: context, backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 40, height: 4,
              decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 16),
          const Text('Quel type de service ?', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 16),
          ...TypeService.values.map((t) => ListTile(
            leading: Container(padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: _couleurType(t).withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
              child: Icon(_iconeType(t), color: _couleurType(t), size: 22)),
            title: Text(_labelType(t), style: const TextStyle(fontWeight: FontWeight.w600)),
            trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14),
            onTap: () { Navigator.pop(ctx); _faireUneDemande(t); })),
        ])));
  }

  void _faireUneDemande(TypeService type) {
    if (type == TypeService.livraisonColis) {
      _afficherSousTypes();
    } else {
      Navigator.push(context, MaterialPageRoute(
          builder: (_) => NouvelleDemandeLivraisonScreen(typeService: type)));
    }
  }

  void _afficherSousTypes() {
    showModalBottomSheet(
      context: context, backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 16),
          const Text('Quel type de livraison ?', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 16),
          _sousTypeItem(ctx, TypeService.livraisonColis, 'Me faire livrer un colis', Icons.shopping_bag_rounded, _blue),
          const SizedBox(height: 10),
          _sousTypeItem(ctx, TypeService.envoiColis, 'Envoyer un colis', Icons.send_rounded, const Color(0xFF7C3AED)),
          const SizedBox(height: 10),
          _sousTypeItem(ctx, TypeService.coursierPied, 'Expédition à la gare', Icons.directions_bus_rounded, _orange),
          const SizedBox(height: 16),
        ])));
  }

  Widget _sousTypeItem(BuildContext ctx, TypeService type, String label, IconData icon, Color couleur) {
    return GestureDetector(
      onTap: () { Navigator.pop(ctx); Navigator.push(context, MaterialPageRoute(builder: (_) => NouvelleDemandeLivraisonScreen(typeService: type))); },
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: couleur.withOpacity(0.06), borderRadius: BorderRadius.circular(12), border: Border.all(color: couleur.withOpacity(0.2))),
        child: Row(children: [
          Icon(icon, color: couleur, size: 22),
          const SizedBox(width: 12),
          Text(label, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: couleur)),
          const Spacer(),
          Icon(Icons.arrow_forward_ios_rounded, size: 14, color: couleur),
        ])));
  }

  String _labelType(TypeService type) {
    switch (type) {
      case TypeService.livraisonColis: return 'Livraison colis';
      case TypeService.envoiColis:     return 'Envoi de colis';
      case TypeService.chauffeur:      return 'Chauffeur';
      case TypeService.coursierPied:   return 'Expédition à la gare';
    }
  }

  Future<void> _ouvrirNotationLivreur(_ActeurCarte a) async {
    final noteResult = await showDialog<double>(
      context: context,
      builder: (ctx) => _DialogNotationLivreur(
        nomLivreur: a.nom,
        livreurId: a.id,
      ),
    );
    if (noteResult != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Merci ! Note de ${noteResult.toInt()} ★ attribuée à ${a.nom}.'),
          backgroundColor: _green,
          duration: const Duration(seconds: 3),
        ),
      );
      _chargerLivreurs();
    }
  }
}

class _DialogNotationLivreur extends StatefulWidget {
  final String nomLivreur;
  final String livreurId;

  const _DialogNotationLivreur({
    required this.nomLivreur,
    required this.livreurId,
  });

  @override
  State<_DialogNotationLivreur> createState() => _DialogNotationLivreurState();
}

class _DialogNotationLivreurState extends State<_DialogNotationLivreur> {
  int _etoiles = 5;
  final _commentaireCtrl = TextEditingController();
  bool _envoi = false;
  String? _erreur;

  @override
  void dispose() {
    _commentaireCtrl.dispose();
    super.dispose();
  }

  String get _labelEtoiles {
    switch (_etoiles) {
      case 1: return 'Très mauvais 😞';
      case 2: return 'Mauvais 😕';
      case 3: return 'Correct 😐';
      case 4: return 'Bien 😊';
      case 5: return 'Excellent ! 🌟';
      default: return 'Appuyez sur une étoile';
    }
  }

  Future<void> _envoyer() async {
    if (_etoiles == 0) {
      setState(() => _erreur = 'Sélectionnez au moins une étoile.');
      return;
    }
    setState(() { _envoi = true; _erreur = null; });
    final err = await SupabaseService.noterLivreurDirect(
      livreurId: widget.livreurId,
      note: _etoiles.toDouble(),
      commentaire: _commentaireCtrl.text.trim(),
    );
    if (!mounted) return;
    if (err != null) {
      setState(() { _envoi = false; _erreur = err; });
    } else {
      Navigator.of(context).pop(_etoiles.toDouble());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 60, height: 60,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [Color(0xFFF59E0B), Color(0xFFEF4444)],
                begin: Alignment.topLeft, end: Alignment.bottomRight,
              ),
            ),
            child: const Icon(Icons.star_rounded, color: Colors.white, size: 34),
          ),
          const SizedBox(height: 16),
          const Text('Noter le livreur',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1A1A2E))),
          const SizedBox(height: 4),
          Text(widget.nomLivreur,
              style: const TextStyle(fontSize: 14, color: Color(0xFF6B7280))),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(5, (i) {
              final filled = i < _etoiles;
              return GestureDetector(
                onTap: () => setState(() => _etoiles = i + 1),
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(
                    filled ? Icons.star_rounded : Icons.star_border_rounded,
                    size: 38,
                    color: filled ? const Color(0xFFF59E0B) : const Color(0xFFD1D5DB),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 6),
          Text(_labelEtoiles,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF1A1A2E))),
          const SizedBox(height: 16),
          TextField(
            controller: _commentaireCtrl,
            maxLines: 2,
            maxLength: 200,
            decoration: InputDecoration(
              hintText: 'Commentaire ou avis (facultatif)…',
              hintStyle: const TextStyle(fontSize: 12, color: Colors.grey),
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFF59E0B), width: 1.5)),
            ),
          ),
          if (_erreur != null) ...[
            const SizedBox(height: 8),
            Text(_erreur!, style: const TextStyle(color: Colors.red, fontSize: 12), textAlign: TextAlign.center),
          ],
          const SizedBox(height: 16),
          Row(children: [
            Expanded(
              child: TextButton(
                onPressed: _envoi ? null : () => Navigator.of(context).pop(),
                child: const Text('Annuler', style: TextStyle(color: Colors.grey)),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ElevatedButton(
                onPressed: _envoi ? null : _envoyer,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFF59E0B),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                child: _envoi
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Text('Envoyer', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ]),
        ]),
      ),
    );
  }
}