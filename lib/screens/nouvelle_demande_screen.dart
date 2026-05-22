import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../services/godeliver_state.dart';
import 'chat_screen.dart';

// ─── Livreurs disponibles (partagés avec panier_screen) ───────────────────────
// On réutilise les mêmes données simulées
class _LivreurDispo {
  final String id, nom, vehicule, zone;
  final double note, distanceKm;
  final int livraisons, tempsMin, prixLivraison;
  final bool disponible;
  final LatLng position;

  const _LivreurDispo({
    required this.id, required this.nom, required this.vehicule,
    required this.zone, required this.note, required this.distanceKm,
    required this.livraisons, required this.tempsMin,
    required this.prixLivraison, required this.disponible,
    required this.position,
  });
}

// ═══════════════════════════════════════════════════════════════════════════════
// ÉCRAN PRINCIPALE — Nouvelle demande de livraison externe
// ═══════════════════════════════════════════════════════════════════════════════
class NouvelleDemandeLivraisonScreen extends StatefulWidget {
  const NouvelleDemandeLivraisonScreen({super.key});
  @override
  State<NouvelleDemandeLivraisonScreen> createState() =>
      _NouvelleDemandeLivraisonScreenState();
}

class _NouvelleDemandeLivraisonScreenState
    extends State<NouvelleDemandeLivraisonScreen> {
  static const _blue   = Color(0xFF2979FF);
  static const _teal   = Color(0xFF00BFA5);
  static const _dark   = Color(0xFF1A1A2E);
  static const _grey   = Color(0xFF6B7280);
  static const _bg     = Color(0xFFF5F7FA);

  // Étape active
  int _etape = 0; // 0=collecte 1=livreur 2=livraison 3=recap

  // ── Étape 0 : Adresse de collecte (où se trouve le colis)
  String _modeCollecte = 'gps'; // gps | carte | manuelle
  LatLng _pointCollecte = const LatLng(12.3714, -1.5197);
  final _collecteCtrl = TextEditingController();
  final _collecteLatCtrl = TextEditingController();
  final _collecteLngCtrl = TextEditingController();
  final _mapCollecte = MapController();

  // ── Étape 1 : Livreur
  _LivreurDispo? _livreur;

  // ── Étape 2 : Infos livraison
  String _modeRemise = 'gps'; // gps | carte | manuelle
  LatLng _pointRemise = const LatLng(12.3714, -1.5197);
  final _remiseCtrl = TextEditingController();
  final _remiseLatCtrl = TextEditingController();
  final _remiseLngCtrl = TextEditingController();
  final _mapRemise = MapController();

  final _descCtrl  = TextEditingController();
  final _nomCtrl   = TextEditingController();
  final _telCtrl   = TextEditingController();
  bool _fragile    = false;
  bool _isLoading  = false;

  final _formKey = GlobalKey<FormState>();

  // Livreurs simulés autour du point de collecte
  List<_LivreurDispo> get _livreursProches => [
    const _LivreurDispo(id: 'L001', nom: 'Madi Konaté', note: 4.8,
        livraisons: 47, distanceKm: 1.2, tempsMin: 8, disponible: true,
        vehicule: 'Moto', zone: 'Secteur 15', prixLivraison: 500,
        position: LatLng(12.3780, -1.5120)),
    const _LivreurDispo(id: 'L002', nom: 'Adama Sawadogo', note: 4.6,
        livraisons: 63, distanceKm: 2.1, tempsMin: 14, disponible: true,
        vehicule: 'Moto', zone: 'Patte d\'Oie', prixLivraison: 750,
        position: LatLng(12.3650, -1.5350)),
    const _LivreurDispo(id: 'L003', nom: 'Issouf Compaoré', note: 4.3,
        livraisons: 21, distanceKm: 3.5, tempsMin: 22, disponible: true,
        vehicule: 'Vélo', zone: 'Wemtenga', prixLivraison: 400,
        position: LatLng(12.3820, -1.5050)),
    const _LivreurDispo(id: 'L004', nom: 'Fatou Traoré', note: 4.9,
        livraisons: 89, distanceKm: 0.8, tempsMin: 5, disponible: false,
        vehicule: 'Moto', zone: 'Gounghin', prixLivraison: 600,
        position: LatLng(12.3680, -1.5280)),
  ];

  String _fmt(num n) {
    final s = n.toInt().toString();
    final b = StringBuffer();
    final m = s.length % 3;
    for (int i = 0; i < s.length; i++) {
      if (i != 0 && (i - m) % 3 == 0) b.write('\u202F');
      b.write(s[i]);
    }
    return '${b.toString()} FCFA';
  }

  @override
  void dispose() {
    _collecteCtrl.dispose(); _collecteLatCtrl.dispose();
    _collecteLngCtrl.dispose(); _remiseCtrl.dispose();
    _remiseLatCtrl.dispose(); _remiseLngCtrl.dispose();
    _descCtrl.dispose(); _nomCtrl.dispose(); _telCtrl.dispose();
    super.dispose();
  }

  void _valider() async {
    if (!_formKey.currentState!.validate()) return;
    if (_livreur == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Veuillez choisir un livreur'),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
      ));
      return;
    }

    setState(() => _isLoading = true);
    await Future.delayed(const Duration(seconds: 1));
    setState(() => _isLoading = false);

    goDeliverState.envoyerDemande(
      livreurId: _livreur!.id,
      livreurNom: _livreur!.nom,
      articles: ['Colis : ${_descCtrl.text}'],
      montantTotal: _livreur!.prixLivraison,
      fraisLivraison: _livreur!.prixLivraison,
      adresseLivraison: _getAdresseRemise(),
      acheteurNom: _nomCtrl.text,
    );

    if (!mounted) return;
    _showConfirmation();
  }

  String _getAdresseCollecte() {
    switch (_modeCollecte) {
      case 'gps': return 'Position GPS — Secteur 15, Ouagadougou';
      case 'carte': return _collecteCtrl.text.isNotEmpty
          ? _collecteCtrl.text
          : '${_pointCollecte.latitude.toStringAsFixed(4)}, '
              '${_pointCollecte.longitude.toStringAsFixed(4)}';
      default: return _collecteCtrl.text.isNotEmpty ? _collecteCtrl.text
          : '${_collecteLatCtrl.text}, ${_collecteLngCtrl.text}';
    }
  }

  String _getAdresseRemise() {
    switch (_modeRemise) {
      case 'gps': return 'Position GPS — Secteur 15, Ouagadougou';
      case 'carte': return _remiseCtrl.text.isNotEmpty
          ? _remiseCtrl.text
          : '${_pointRemise.latitude.toStringAsFixed(4)}, '
              '${_pointRemise.longitude.toStringAsFixed(4)}';
      default: return _remiseCtrl.text.isNotEmpty ? _remiseCtrl.text
          : '${_remiseLatCtrl.text}, ${_remiseLngCtrl.text}';
    }
  }

  void _showConfirmation() {
    showDialog(
      context: context, barrierDismissible: false,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 64, height: 64,
            decoration: BoxDecoration(color: const Color(0xFFEAF3DE),
                borderRadius: BorderRadius.circular(32)),
            child: const Icon(Icons.check_circle_outline,
                color: Color(0xFF16A34A), size: 36)),
          const SizedBox(height: 14),
          const Text('Demande envoyée !',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          _recap('📦 Collecte', _getAdresseCollecte()),
          const SizedBox(height: 6),
          _recap('📍 Livraison', _getAdresseRemise()),
          const SizedBox(height: 6),
          _recap('🛵 Livreur', '${_livreur!.nom} · ~${_livreur!.tempsMin} min'),
          const SizedBox(height: 6),
          _recap('👤 Récepteur', _nomCtrl.text),
          if (_fragile) ...[
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8)),
              child: const Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.warning_amber_rounded,
                    color: Colors.orange, size: 14),
                SizedBox(width: 4),
                Text('Colis fragile — manipulation délicate',
                    style: TextStyle(fontSize: 11, color: Colors.orange,
                        fontWeight: FontWeight.w600)),
              ]),
            ),
          ],
          const SizedBox(height: 14),
          SizedBox(width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.pop(context);
              },
              style: ElevatedButton.styleFrom(backgroundColor: _blue,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10))),
              child: const Text('Retour à l\'accueil',
                  style: TextStyle(color: Colors.white,
                      fontWeight: FontWeight.bold)),
            )),
        ]),
      ),
    );
  }

  Widget _recap(String label, String val) => Row(children: [
    Text('$label : ', style: const TextStyle(
        fontSize: 11, color: _grey, fontWeight: FontWeight.w500)),
    Expanded(child: Text(val, style: const TextStyle(
        fontSize: 11, color: _dark, fontWeight: FontWeight.w600),
        overflow: TextOverflow.ellipsis)),
  ]);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: Colors.white, elevation: 0,
        leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded, color: _dark),
            onPressed: () => Navigator.pop(context)),
        title: const Text('Demande de livraison',
            style: TextStyle(color: _dark, fontWeight: FontWeight.bold,
                fontSize: 17)),
        centerTitle: true,
      ),
      body: Form(
        key: _formKey,
        child: Column(children: [
          // Barre de progression
          _progressBar(),
          Expanded(child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            physics: const BouncingScrollPhysics(),
            child: Column(children: [
              // Étape 0 : Adresse collecte
              _section(
                index: 0,
                titre: '📦 Où se trouve le colis ?',
                sous: 'Adresse de collecte (point de départ)',
                child: _etapeCollecte(),
              ),
              const SizedBox(height: 14),

              // Étape 1 : Choisir livreur
              _section(
                index: 1,
                titre: '🛵 Choisir un livreur',
                sous: 'Livreurs disponibles près du colis',
                child: _etapeLivreur(),
              ),
              const SizedBox(height: 14),

              // Étape 2 : Infos livraison
              _section(
                index: 2,
                titre: '📍 Infos de livraison',
                sous: 'Où livrer + description + récepteur',
                child: _etapeInfosLivraison(),
              ),
              const SizedBox(height: 24),

              // Bouton valider
              GestureDetector(
                onTap: _isLoading ? null : _valider,
                child: Container(
                  height: 56, width: double.infinity,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                        colors: [_blue, _teal]),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [BoxShadow(
                        color: _blue.withOpacity(0.3), blurRadius: 12,
                        offset: const Offset(0, 6))],
                  ),
                  child: Center(child: _isLoading
                      ? const SizedBox(width: 22, height: 22,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                      : const Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(Icons.send_rounded,
                              color: Colors.white, size: 20),
                          SizedBox(width: 8),
                          Text('Envoyer la demande',
                              style: TextStyle(color: Colors.white,
                                  fontWeight: FontWeight.bold, fontSize: 16)),
                        ])),
                ),
              ),
              const SizedBox(height: 30),
            ]),
          )),
        ]),
      ),
    );
  }

  // ── Barre de progression 3 étapes ─────────────────────────────────────────
  Widget _progressBar() {
    final steps = ['Collecte', 'Livreur', 'Livraison'];
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(children: List.generate(steps.length, (i) {
        final done = _etape > i;
        final actif = _etape == i;
        return Expanded(child: Row(children: [
          if (i > 0) Expanded(child: Container(height: 2,
              color: done ? _blue : Colors.grey.shade200)),
          GestureDetector(
            onTap: () => setState(() => _etape = i),
            child: Column(children: [
              Container(width: 28, height: 28,
                decoration: BoxDecoration(
                  color: done || actif ? _blue : Colors.grey.shade200,
                  shape: BoxShape.circle,
                ),
                child: Center(child: done
                    ? const Icon(Icons.check, color: Colors.white, size: 14)
                    : Text('${i + 1}', style: TextStyle(
                        fontSize: 12, fontWeight: FontWeight.bold,
                        color: actif ? Colors.white : Colors.grey))),
              ),
              const SizedBox(height: 3),
              Text(steps[i], style: TextStyle(
                  fontSize: 9,
                  color: done || actif ? _blue : Colors.grey,
                  fontWeight: done || actif
                      ? FontWeight.bold : FontWeight.normal)),
            ]),
          ),
          if (i < steps.length - 1)
            Expanded(child: Container(height: 2,
                color: done ? _blue : Colors.grey.shade200)),
        ]));
      })),
    );
  }

  Widget _section({
    required int index,
    required String titre, required String sous,
    required Widget child,
  }) {
    final ouvert = _etape == index;
    return GestureDetector(
      onTap: () => setState(() => _etape = index),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
              color: ouvert ? _blue.withOpacity(0.3) : Colors.grey.shade200,
              width: ouvert ? 1.5 : 1),
        ),
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              Container(width: 36, height: 36,
                decoration: BoxDecoration(
                    color: ouvert
                        ? _blue.withOpacity(0.1) : Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(10)),
                child: Center(child: Text('${index + 1}',
                    style: TextStyle(fontWeight: FontWeight.bold,
                        color: ouvert ? _blue : Colors.grey)))),
              const SizedBox(width: 12),
              Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(titre, style: TextStyle(
                    fontSize: 14, fontWeight: FontWeight.bold,
                    color: ouvert ? _dark : Colors.grey)),
                Text(sous, style: const TextStyle(
                    fontSize: 11, color: _grey)),
              ])),
              Icon(ouvert
                  ? Icons.keyboard_arrow_up_rounded
                  : Icons.keyboard_arrow_down_rounded,
                  color: ouvert ? _blue : Colors.grey),
            ]),
          ),
          if (ouvert) ...[
            Divider(height: 1, color: Colors.grey.shade100),
            Padding(padding: const EdgeInsets.all(14), child: child),
          ],
        ]),
      ),
    );
  }

  // ── ÉTAPE 0 : Localisation collecte ───────────────────────────────────────
  Widget _etapeCollecte() {
    return Column(children: [
      _modeSelector(_modeCollecte, (m) => setState(() {
        _modeCollecte = m; _collecteCtrl.clear();
      })),
      const SizedBox(height: 12),
      if (_modeCollecte == 'gps') _gpsCard('Position GPS — Secteur 15, Ouagadougou'),
      if (_modeCollecte == 'carte') ...[
        _infoBox(Icons.touch_app_outlined,
            'Appuyez sur la carte pour localiser votre colis', _blue),
        const SizedBox(height: 10),
        _carteInteractive(
          ctrl: _collecteCtrl, point: _pointCollecte,
          mapCtrl: _mapCollecte,
          onTap: (p) => setState(() {
            _pointCollecte = p;
            _collecteCtrl.text = '${p.latitude.toStringAsFixed(5)}, '
                '${p.longitude.toStringAsFixed(5)}';
          }),
        ),
        if (_collecteCtrl.text.isNotEmpty) ...[
          const SizedBox(height: 8),
          _coordCard(_collecteCtrl.text),
        ],
      ],
      if (_modeCollecte == 'manuelle') ...[
        _champForm(ctrl: _collecteCtrl, label: 'Adresse du colis',
            hint: 'Ex: Secteur 10, Ouagadougou',
            icon: Icons.location_on_outlined, lines: 2,
            validator: (v) => v!.isEmpty ? 'Requis' : null),
        const SizedBox(height: 8),
        _coordsRow(_collecteLatCtrl, _collecteLngCtrl,
            (lat) => _pointCollecte = LatLng(lat, _pointCollecte.longitude),
            (lng) => _pointCollecte = LatLng(_pointCollecte.latitude, lng)),
      ],
      const SizedBox(height: 12),
      // Bouton suivant
      _btnSuivant('Confirmer l\'adresse de collecte →', () {
        setState(() => _etape = 1);
      }),
    ]);
  }

  // ── ÉTAPE 1 : Livreurs ────────────────────────────────────────────────────
  Widget _etapeLivreur() {
    return Column(children: [
      // Mini carte avec livreurs
      Container(
        height: 220,
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade200)),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: FlutterMap(
            options: MapOptions(
                initialCenter: _pointCollecte, initialZoom: 13.5,
                interactionOptions:
                    const InteractionOptions(flags: InteractiveFlag.all)),
            children: [
              TileLayer(
                urlTemplate:
                    'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.godeliver_2026',
              ),
              // Cercle rayon autour du point collecte
              CircleLayer(circles: [CircleMarker(
                point: _pointCollecte, radius: 2000,
                color: _blue.withOpacity(0.07),
                borderColor: _blue.withOpacity(0.3),
                borderStrokeWidth: 1.5, useRadiusInMeter: true,
              )]),
              MarkerLayer(markers: [
                // Point collecte
                Marker(point: _pointCollecte, width: 40, height: 46,
                  child: Column(children: [
                    Container(width: 32, height: 32,
                      decoration: BoxDecoration(
                          color: const Color(0xFF16A34A),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2)),
                      child: const Icon(Icons.inventory_2_outlined,
                          color: Colors.white, size: 16)),
                    Container(width: 2, height: 10,
                        color: const Color(0xFF16A34A)),
                  ])),
                // Livreurs
                ..._livreursProches.map((l) {
                  final s = _livreur?.id == l.id;
                  return Marker(point: l.position, width: 50, height: 56,
                    child: GestureDetector(
                      onTap: l.disponible
                          ? () => setState(() => _livreur = l) : null,
                      child: Column(children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: 36, height: 36,
                          decoration: BoxDecoration(
                            color: s ? _blue
                                : (l.disponible ? Colors.white
                                    : Colors.grey.shade200),
                            shape: BoxShape.circle,
                            border: Border.all(
                                color: s ? _blue
                                    : (l.disponible ? _blue : Colors.grey),
                                width: s ? 2.5 : 1.5),
                          ),
                          child: Icon(Icons.delivery_dining_rounded, size: 18,
                              color: s ? Colors.white
                                  : (l.disponible ? _blue : Colors.grey)),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 4, vertical: 1),
                          decoration: BoxDecoration(
                            color: s ? _blue : Colors.white,
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(
                                color: s ? _blue : Colors.grey.shade300),
                          ),
                          child: Text(l.nom.split(' ').first,
                              style: TextStyle(fontSize: 8,
                                  fontWeight: FontWeight.bold,
                                  color: s ? Colors.white : _dark)),
                        ),
                      ]),
                    ),
                  );
                }),
              ]),
            ],
          ),
        ),
      ),
      const SizedBox(height: 10),

      // Légende
      Row(children: [
        _leg(const Color(0xFF16A34A), Icons.inventory_2_outlined, 'Colis'),
        const SizedBox(width: 14),
        _leg(_blue, Icons.delivery_dining_rounded, 'Dispo'),
        const SizedBox(width: 14),
        _leg(Colors.grey, Icons.delivery_dining_rounded, 'Occupé'),
      ]),
      const SizedBox(height: 10),

      // Liste livreurs
      ..._livreursProches.map((l) {
        final s = _livreur?.id == l.id;
        return GestureDetector(
          onTap: l.disponible ? () => setState(() => _livreur = l) : null,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: s ? _blue.withOpacity(0.06) : const Color(0xFFF5F7FA),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                  color: s ? _blue : Colors.grey.shade200,
                  width: s ? 1.5 : 1),
            ),
            child: Row(children: [
              Container(width: 42, height: 42,
                decoration: BoxDecoration(
                    color: l.disponible
                        ? _blue.withOpacity(0.1) : Colors.grey.shade100,
                    shape: BoxShape.circle),
                child: Icon(Icons.person_rounded,
                    color: l.disponible ? _blue : Colors.grey, size: 22)),
              const SizedBox(width: 10),
              Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: Text(l.nom, style: TextStyle(
                      fontSize: 13, fontWeight: FontWeight.bold,
                      color: l.disponible ? _dark : Colors.grey),
                      overflow: TextOverflow.ellipsis)),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                        color: l.disponible
                            ? const Color(0xFFEAF3DE) : Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(6)),
                    child: Text(l.disponible ? 'Disponible' : 'Occupé',
                        style: TextStyle(fontSize: 9,
                            color: l.disponible
                                ? const Color(0xFF16A34A) : Colors.grey,
                            fontWeight: FontWeight.w600)),
                  ),
                ]),
                const SizedBox(height: 3),
                Row(children: [
                  const Icon(Icons.star_rounded, size: 12,
                      color: Color(0xFFF59E0B)),
                  Text(' ${l.note}  ·  ${l.vehicule}'
                      '  ·  ${l.livraisons} livraisons',
                      style: const TextStyle(fontSize: 11, color: _grey)),
                ]),
              ])),
              const SizedBox(width: 8),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text('${l.distanceKm} km',
                    style: const TextStyle(fontSize: 12,
                        fontWeight: FontWeight.w600, color: _dark)),
                Text('~${l.tempsMin} min',
                    style: const TextStyle(fontSize: 11, color: _grey)),
                Text(_fmt(l.prixLivraison),
                    style: const TextStyle(fontSize: 11,
                        fontWeight: FontWeight.bold, color: _blue)),
                if (l.disponible)
                  GestureDetector(
                    onTap: () => Navigator.push(context, MaterialPageRoute(
                        builder: (_) => ChatScreen(
                            nomInterlocuteur: l.nom,
                            interlocuteurDisponible: true))),
                    child: Container(
                      margin: const EdgeInsets.only(top: 3),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                          border: Border.all(color: _blue),
                          borderRadius: BorderRadius.circular(6)),
                      child: const Text('Chat', style: TextStyle(
                          fontSize: 10, color: _blue,
                          fontWeight: FontWeight.w600)),
                    ),
                  ),
              ]),
              if (s) Padding(padding: const EdgeInsets.only(left: 6),
                  child: const Icon(Icons.check_circle_rounded,
                      color: _blue, size: 20)),
            ]),
          ),
        );
      }),

      if (_livreur != null) ...[
        const SizedBox(height: 8),
        _btnSuivant('Confirmer ${_livreur!.nom} →',
                () => setState(() => _etape = 2)),
      ],
    ]);
  }

  // ── ÉTAPE 2 : Infos livraison ─────────────────────────────────────────────
  Widget _etapeInfosLivraison() {
    return Column(children: [
      // Point de remise
      _sousSection('📍 Point de remise du colis'),
      const SizedBox(height: 8),
      _modeSelector(_modeRemise, (m) => setState(() {
        _modeRemise = m; _remiseCtrl.clear();
      })),
      const SizedBox(height: 10),

      if (_modeRemise == 'gps')
        _gpsCard('Position GPS — Secteur 15, Ouagadougou'),
      if (_modeRemise == 'carte') ...[
        _infoBox(Icons.touch_app_outlined,
            'Appuyez sur la carte pour le lieu de remise', _blue),
        const SizedBox(height: 10),
        _carteInteractive(
          ctrl: _remiseCtrl, point: _pointRemise,
          mapCtrl: _mapRemise,
          onTap: (p) => setState(() {
            _pointRemise = p;
            _remiseCtrl.text = '${p.latitude.toStringAsFixed(5)}, '
                '${p.longitude.toStringAsFixed(5)}';
          }),
        ),
        if (_remiseCtrl.text.isNotEmpty) ...[
          const SizedBox(height: 8),
          _coordCard(_remiseCtrl.text),
        ],
      ],
      if (_modeRemise == 'manuelle') ...[
        _champForm(ctrl: _remiseCtrl, label: 'Adresse de remise',
            hint: 'Ex: Secteur 30, Ouagadougou',
            icon: Icons.location_on_outlined, lines: 2,
            validator: (v) => v!.isEmpty ? 'Requis' : null),
        const SizedBox(height: 8),
        _coordsRow(_remiseLatCtrl, _remiseLngCtrl,
            (lat) => _pointRemise = LatLng(lat, _pointRemise.longitude),
            (lng) => _pointRemise = LatLng(_pointRemise.latitude, lng)),
      ],

      const SizedBox(height: 20),

      // Description colis
      _sousSection('📦 Description du colis'),
      const SizedBox(height: 8),
      _champForm(ctrl: _descCtrl, label: 'Description',
          hint: 'Ex: Documents, médicaments, vêtements...',
          icon: Icons.inventory_2_outlined, lines: 2,
          validator: (v) => v!.isEmpty ? 'Requis' : null),
      const SizedBox(height: 10),

      // Fragile
      GestureDetector(
        onTap: () => setState(() => _fragile = !_fragile),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: _fragile
                ? Colors.orange.withOpacity(0.08) : const Color(0xFFF5F7FA),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
                color: _fragile ? Colors.orange : Colors.grey.shade200,
                width: _fragile ? 1.5 : 1),
          ),
          child: Row(children: [
            Icon(_fragile
                ? Icons.warning_amber_rounded : Icons.warning_amber_outlined,
                color: _fragile ? Colors.orange : Colors.grey, size: 20),
            const SizedBox(width: 12),
            Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Colis fragile',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold,
                      color: _fragile ? Colors.orange : _dark)),
              const Text('Manipulation avec précaution requise',
                  style: TextStyle(fontSize: 11, color: _grey)),
            ])),
            Icon(_fragile ? Icons.check_box_rounded
                : Icons.check_box_outline_blank_rounded,
                color: _fragile ? Colors.orange : Colors.grey, size: 22),
          ]),
        ),
      ),

      const SizedBox(height: 20),

      // Récepteur
      _sousSection('👤 Récepteur du colis'),
      const SizedBox(height: 8),
      _champForm(ctrl: _nomCtrl, label: 'Nom du récepteur',
          hint: 'Ex: Ibrahim Konaté',
          icon: Icons.person_outline_rounded,
          validator: (v) => v!.isEmpty ? 'Requis' : null),
      const SizedBox(height: 10),
      _champForm(ctrl: _telCtrl, label: 'Téléphone du récepteur',
          hint: '+226 70 00 00 00',
          icon: Icons.phone_outlined,
          type: TextInputType.phone,
          validator: (v) => v!.isEmpty ? 'Requis' : null),
    ]);
  }

  // ── WIDGETS HELPERS ───────────────────────────────────────────────────────
  Widget _modeSelector(String mode, void Function(String) onChange) =>
      Container(
        decoration: BoxDecoration(color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade200)),
        child: Column(children: [
          _modeItem(mode, onChange, 'gps', Icons.my_location_rounded,
              'Ma position GPS actuelle', 'Localisation automatique',
              const Color(0xFF16A34A)),
          Divider(height: 1, color: Colors.grey.shade100),
          _modeItem(mode, onChange, 'carte', Icons.map_outlined,
              'Choisir sur la carte', 'Pointer l\'emplacement exact', _blue),
          Divider(height: 1, color: Colors.grey.shade100),
          _modeItem(mode, onChange, 'coordonnees',
              Icons.edit_location_alt_outlined,
              'Entrer les coordonnées', 'Adresse ou lat/lng',
              const Color(0xFF7C3AED)),
        ]),
      );

  Widget _modeItem(String current, void Function(String) onChange,
      String val, IconData icon, String titre, String sous, Color c) {
    final s = current == val;
    return GestureDetector(
      onTap: () => onChange(val),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
            color: s ? c.withOpacity(0.06) : Colors.white),
        child: Row(children: [
          Container(width: 36, height: 36,
            decoration: BoxDecoration(
                color: s ? c.withOpacity(0.15) : Colors.grey.shade100,
                borderRadius: BorderRadius.circular(9)),
            child: Icon(icon, color: s ? c : Colors.grey, size: 18)),
          const SizedBox(width: 12),
          Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(titre, style: TextStyle(fontSize: 13,
                fontWeight: FontWeight.bold, color: s ? c : _dark)),
            Text(sous, style: const TextStyle(fontSize: 11, color: _grey)),
          ])),
          if (s) Icon(Icons.check_circle_rounded, color: c, size: 20)
          else const Icon(Icons.radio_button_unchecked,
              color: Colors.grey, size: 20),
        ]),
      ),
    );
  }

  Widget _carteInteractive({
    required TextEditingController ctrl,
    required LatLng point,
    required MapController mapCtrl,
    required void Function(LatLng) onTap,
  }) =>
      ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: SizedBox(height: 250,
          child: FlutterMap(
            mapController: mapCtrl,
            options: MapOptions(
                initialCenter: point, initialZoom: 14, onTap: (_, p) => onTap(p)),
            children: [
              TileLayer(
                urlTemplate:
                    'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.godeliver_2026',
              ),
              MarkerLayer(markers: [
                Marker(point: point, width: 40, height: 50,
                  child: Column(children: [
                    Container(width: 34, height: 34,
                      decoration: BoxDecoration(color: _blue,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2)),
                      child: const Icon(Icons.location_on_rounded,
                          color: Colors.white, size: 18)),
                    Container(width: 2, height: 12, color: _blue),
                  ])),
              ]),
            ],
          ),
        ),
      );

  Widget _gpsCard(String text) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: const Color(0xFFEAF3DE),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: const Color(0xFF16A34A).withOpacity(0.3)),
    ),
    child: Row(children: [
      const Icon(Icons.check_circle_outline,
          color: Color(0xFF16A34A), size: 20),
      const SizedBox(width: 10),
      Expanded(child: Text(text, style: const TextStyle(
          fontSize: 12, fontWeight: FontWeight.w600,
          color: Color(0xFF16A34A)))),
    ]),
  );

  Widget _coordCard(String text) => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade200)),
    child: Row(children: [
      const Icon(Icons.location_on_rounded, color: _blue, size: 14),
      const SizedBox(width: 6),
      Expanded(child: Text(text, style: const TextStyle(
          fontSize: 12, color: _dark))),
    ]),
  );

  Widget _infoBox(IconData icon, String text, Color c) => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(color: c.withOpacity(0.06),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: c.withOpacity(0.2))),
    child: Row(children: [
      Icon(icon, color: c, size: 16), const SizedBox(width: 8),
      Expanded(child: Text(text, style: TextStyle(fontSize: 12, color: c))),
    ]),
  );

  Widget _coordsRow(
    TextEditingController latCtrl, TextEditingController lngCtrl,
    void Function(double) onLat, void Function(double) onLng,
  ) =>
      Row(children: [
        const Icon(Icons.gps_fixed, size: 13, color: _grey),
        const SizedBox(width: 6),
        const Text('Ou coordonnées GPS :',
            style: TextStyle(fontSize: 11, color: _grey)),
        const Spacer(),
      ].followedBy([
        Expanded(child: TextFormField(
          controller: latCtrl, keyboardType: TextInputType.number,
          decoration: _deco('Latitude'),
          style: const TextStyle(fontSize: 12),
          onChanged: (v) {
            final d = double.tryParse(v);
            if (d != null) setState(() => onLat(d));
          },
        )),
        const SizedBox(width: 8),
        Expanded(child: TextFormField(
          controller: lngCtrl, keyboardType: TextInputType.number,
          decoration: _deco('Longitude'),
          style: const TextStyle(fontSize: 12),
          onChanged: (v) {
            final d = double.tryParse(v);
            if (d != null) setState(() => onLng(d));
          },
        )),
      ]).toList());

  Widget _champForm({
    required TextEditingController ctrl,
    required String label, required String hint, required IconData icon,
    TextInputType type = TextInputType.text,
    int lines = 1, String? Function(String?)? validator,
  }) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: const TextStyle(fontSize: 12,
            fontWeight: FontWeight.w500, color: _dark)),
        const SizedBox(height: 5),
        TextFormField(
          controller: ctrl, keyboardType: type,
          maxLines: lines, validator: validator,
          style: const TextStyle(fontSize: 13, color: _dark),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(
                color: Color(0xFFD1D5DB), fontSize: 12),
            prefixIcon: Icon(icon, size: 18, color: Colors.grey),
            contentPadding: const EdgeInsets.symmetric(
                horizontal: 14, vertical: 12),
            filled: true, fillColor: Colors.white,
            enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: Color(0xFFE5E7EB))),
            focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: _blue, width: 1.5)),
            errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: Color(0xFFEF4444))),
            focusedErrorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(
                    color: Color(0xFFEF4444), width: 1.5)),
          ),
        ),
      ]);

  InputDecoration _deco(String hint) => InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: Color(0xFFD1D5DB), fontSize: 11),
    contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
    filled: true, fillColor: Colors.white,
    enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFFE5E7EB))),
    focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: _blue, width: 1.5)),
  );

  Widget _sousSection(String t) => Align(
    alignment: Alignment.centerLeft,
    child: Text(t, style: const TextStyle(fontSize: 13,
        fontWeight: FontWeight.bold, color: _dark)));

  Widget _btnSuivant(String label, VoidCallback onTap) => GestureDetector(
    onTap: onTap,
    child: Container(
      height: 46, width: double.infinity,
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [_blue, _teal]),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Center(child: Text(label, style: const TextStyle(
          color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13))),
    ),
  );

  Widget _leg(Color c, IconData icon, String label) => Row(children: [
    Container(width: 13, height: 13,
        decoration: BoxDecoration(color: c, shape: BoxShape.circle),
        child: Icon(icon, size: 7, color: Colors.white)),
    const SizedBox(width: 4),
    Text(label, style: const TextStyle(fontSize: 10, color: _grey)),
  ]);
}
