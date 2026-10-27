import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../services/supabase_service.dart';
import '../../models/demande_service.dart';
import '../page_acheteur/nouvelle_demande_screen.dart';

// ─── Modèle acteur sur la carte ──────────────────────────────────────────────
class _ActeurCarte {
  final String id;
  final String nom;
  final double note;
  final int missions;
  final LatLng position;
  final bool disponible;
  final List<TypeService> capacites;
  final String vehicule;

  const _ActeurCarte({
    required this.id, required this.nom, required this.note,
    required this.missions, required this.position, required this.disponible,
    required this.capacites, required this.vehicule,
  });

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

    final double lat = (row['latitude'] as num?)?.toDouble() ?? 12.3714;
    final double lng = (row['longitude'] as num?)?.toDouble() ?? -1.5197;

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
      missions: (row['nombre_missions'] as int?) ?? 0,
      position: LatLng(lat, lng),
      disponible: row['is_active'] as bool? ?? false,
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
  final LatLng _positionClient = const LatLng(12.3714, -1.5197);
  _ActeurCarte? _acteurSelectionne;

  // Données depuis Supabase
  List<_ActeurCarte> _acteurs = [];
  bool _loading = true;
  String? _erreur;

  @override
  void initState() {
    super.initState();
    _chargerLivreurs();
  }

  Future<void> _chargerLivreurs() async {
    try {
      setState(() { _loading = true; _erreur = null; });
      final rows = await SupabaseService.fetchLivreursAvecCapacites();
      final acteurs = rows.map((r) => _ActeurCarte.fromSupabase(r)).toList();
      if (mounted) setState(() { _acteurs = acteurs; _loading = false; });
    } catch (e) {
      if (mounted) setState(() { _erreur = e.toString(); _loading = false; });
    }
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
      case TypeService.coursierPied:   return Icons.directions_walk_rounded;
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
            onTap: (_, __) => setState(() => _acteurSelectionne = null),
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.example.godeliver_2026'),
            MarkerLayer(markers: [
              Marker(point: _positionClient, width: 44, height: 44,
                child: Container(
                  decoration: BoxDecoration(color: _blue, shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 3),
                      boxShadow: [BoxShadow(color: _blue.withOpacity(0.4), blurRadius: 10)]),
                  child: const Icon(Icons.person, color: Colors.white, size: 22))),

              ...acteursFiltres.map((a) {
                final couleurA = _couleurActeur(a);
                final isSelected = _acteurSelectionne?.id == a.id;
                return Marker(
                  point: a.position, width: 50, height: 50,
                  child: GestureDetector(
                    onTap: () => setState(() =>
                        _acteurSelectionne = isSelected ? null : a),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      decoration: BoxDecoration(
                        color: couleurA, shape: BoxShape.circle,
                        border: Border.all(
                            color: isSelected ? Colors.yellow : Colors.white,
                            width: isSelected ? 3 : 2),
                        boxShadow: [BoxShadow(
                            color: couleurA.withOpacity(isSelected ? 0.6 : 0.3),
                            blurRadius: isSelected ? 16 : 8)]),
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Icon(_iconeType(a.capacites.isNotEmpty ? a.capacites.first : null),
                            color: Colors.white, size: 18),
                        if (!a.disponible)
                          Container(width: 6, height: 6,
                              decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle)),
                      ])),
                  ));
              }),
            ]),
          ]),

        // Indicateur de chargement
        if (_loading)
          const Center(child: CircularProgressIndicator()),

        // Message d'erreur
        if (_erreur != null && !_loading)
          Positioned(bottom: 100, left: 16, right: 16,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.red.shade200)),
              child: Row(children: [
                Icon(Icons.error_outline, color: Colors.red.shade700, size: 16),
                const SizedBox(width: 8),
                Expanded(child: Text('Erreur de chargement', style: TextStyle(color: Colors.red.shade700, fontSize: 12))),
                GestureDetector(onTap: _chargerLivreurs,
                  child: Text('Réessayer', style: TextStyle(color: Colors.red.shade700, fontWeight: FontWeight.bold, fontSize: 12))),
              ]))),

        // AppBar flottante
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
                const SizedBox(width: 12),
                Expanded(child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12),
                      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 8)]),
                  child: Row(children: [
                    Icon(Icons.location_searching_rounded, color: couleur, size: 16),
                    const SizedBox(width: 8),
                    _loading
                      ? Text('Chargement...', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: couleur))
                      : Text('${_acteursDisponibles.length} acteur(s) disponible(s)',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: couleur)),
                    const Spacer(),
                    GestureDetector(
                      onTap: _chargerLivreurs,
                      child: Icon(Icons.refresh_rounded, size: 16, color: couleur)),
                  ]))),
              ]))),
        ),

        if (_acteurSelectionne != null)
          Positioned(top: 80, left: 16, right: 16,
            child: _buildFicheActeur(_acteurSelectionne!)),

        // Légende
        Positioned(right: 16, top: 100,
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
              _legendeItem(_orange, 'Coursier pied'),
              const SizedBox(height: 6),
              _legendeItem(Colors.grey, 'Occupé'),
            ]))),

        // Filtres
        Positioned(top: 70, left: 16, right: 16,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.88),
              borderRadius: BorderRadius.circular(14),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 10)]),
            child: Row(children: [
              Expanded(child: _filtreChip(null, 'Tous', Icons.apps_rounded)),
              const SizedBox(width: 8),
              Expanded(child: _filtreChip(TypeService.livraisonColis, 'Livraison', Icons.delivery_dining_rounded)),
              const SizedBox(width: 8),
              Expanded(child: _filtreChip(TypeService.chauffeur, 'Chauffeur', Icons.drive_eta_rounded)),
            ]))),

        // Bouton bas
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

  Widget _filtreChip(TypeService? type, String label, IconData icon) {
    final selected = _typeFiltre == type;
    final couleur = _couleurType(type);
    return GestureDetector(
      onTap: () => setState(() { _typeFiltre = type; _acteurSelectionne = null; }),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? couleur.withOpacity(0.12) : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: selected ? couleur : Colors.grey.shade300, width: selected ? 2 : 1)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 16, color: selected ? couleur : Colors.grey),
          const SizedBox(width: 6),
          Text(label, style: TextStyle(fontSize: 12, fontWeight: selected ? FontWeight.bold : FontWeight.normal,
              color: selected ? couleur : Colors.grey.shade600)),
        ])));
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
          Row(children: [
            const Icon(Icons.star_rounded, color: _orange, size: 14),
            Text(' ${a.note} • ${a.missions} missions', style: const TextStyle(fontSize: 12, color: Colors.grey)),
          ]),
          Text(a.vehicule, style: TextStyle(fontSize: 11, color: couleurA, fontWeight: FontWeight.w500)),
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
          const SizedBox(height: 8),
          if (a.disponible)
            ElevatedButton(
              onPressed: () => _faireUneDemande(
                  _typeFiltre ?? (a.capacites.isNotEmpty ? a.capacites.first : TypeService.livraisonColis)),
              style: ElevatedButton.styleFrom(
                  backgroundColor: couleurA, minimumSize: const Size(70, 32),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)), elevation: 0),
              child: const Text('Choisir', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold))),
        ]),
      ]));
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
          _sousTypeItem(ctx, TypeService.coursierPied, 'Coursier a pied', Icons.directions_walk_rounded, _orange),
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
      case TypeService.coursierPied:   return 'Coursier a pied';
    }
  }
}