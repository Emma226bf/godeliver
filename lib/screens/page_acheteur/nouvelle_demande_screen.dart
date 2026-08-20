import 'package:flutter/material.dart';
import '../../models/demande_service.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../services/supabase_service.dart';
import '../chat_screen.dart';
import 'checkout_screen.dart';

// ─── Palette ─────────────────────────────────────────────────────────────────
const _blue = Color(0xFF1A56DB);
const _teal = Color(0xFF00BFA5);
const _dark = Color(0xFF0F172A);
const _grey = Color(0xFF64748B);
const _bg = Color(0xFFF0F4FF);
const _white = Color(0xFFFFFFFF);
const _green = Color(0xFF16A34A);
const _orange = Color(0xFFF59E0B);

// ─── Livreur ──────────────────────────────────────────────────────────────────
class _Livreur {
  final String id, nom, vehicule, zone;
  final double note, distanceKm;
  final int livraisons, tempsMin, prixLivraison;
  final bool disponible;
  final LatLng position;

  const _Livreur({
    required this.id,
    required this.nom,
    required this.vehicule,
    required this.zone,
    required this.note,
    required this.distanceKm,
    required this.livraisons,
    required this.tempsMin,
    required this.prixLivraison,
    required this.disponible,
    required this.position,
  });
}

final _mockLivreurs = [
  const _Livreur(
    id: 'L001',
    nom: 'Madi Konaté',
    note: 4.8,
    livraisons: 47,
    distanceKm: 1.2,
    tempsMin: 8,
    disponible: true,
    vehicule: 'Moto',
    zone: 'Secteur 15',
    prixLivraison: 500,
    position: LatLng(12.3780, -1.5120),
  ),
  const _Livreur(
    id: 'L002',
    nom: 'Adama Sawadogo',
    note: 4.6,
    livraisons: 63,
    distanceKm: 2.1,
    tempsMin: 14,
    disponible: true,
    vehicule: 'Moto',
    zone: 'Patte d\'Oie',
    prixLivraison: 750,
    position: LatLng(12.3650, -1.5350),
  ),
  const _Livreur(
    id: 'L003',
    nom: 'Issouf Compaoré',
    note: 4.3,
    livraisons: 21,
    distanceKm: 3.5,
    tempsMin: 22,
    disponible: true,
    vehicule: 'Vélo',
    zone: 'Wemtenga',
    prixLivraison: 400,
    position: LatLng(12.3820, -1.5050),
  ),
  const _Livreur(
    id: 'L004',
    nom: 'Fatou Traoré',
    note: 4.9,
    livraisons: 89,
    distanceKm: 0.8,
    tempsMin: 5,
    disponible: false,
    vehicule: 'Moto',
    zone: 'Gounghin',
    prixLivraison: 600,
    position: LatLng(12.3680, -1.5280),
  ),
];

// ═══════════════════════════════════════════════════════════════════════════════
// ÉCRAN DEMANDE DE LIVRAISON
// ═══════════════════════════════════════════════════════════════════════════════
class NouvelleDemandeLivraisonScreen extends StatefulWidget {
  final TypeService typeService;
  const NouvelleDemandeLivraisonScreen({super.key, this.typeService = TypeService.livraisonColis});
  @override
  State<NouvelleDemandeLivraisonScreen> createState() =>
      _NouvelleDemandeLivraisonScreenState();
}

class _NouvelleDemandeLivraisonScreenState
    extends State<NouvelleDemandeLivraisonScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  List<_Livreur> _livreurs = [];

  @override
  void initState() {
    super.initState();
    _livreurs = []; // Start with an empty list instead of mock data
    _chargerLivreursReal();
  }

  Future<void> _chargerLivreursReal() async {
    try {
      final list = await SupabaseService.fetchLivreurs();
      final List<_Livreur> loaded = [];
      if (list.isNotEmpty) {
        for (int i = 0; i < list.length; i++) {
          final profile = list[i];
          final profileId = profile['id'] as String? ?? 'L_real_$i';
          final first = profile['first_name'] as String? ?? '';
          final last = profile['last_name'] as String? ?? '';
          final fullName = '$first $last'.trim();
          final nom = fullName.isNotEmpty ? fullName : 'Livreur ${i + 1}';

          String vehicule = 'Moto';
          final vehicles = profile['vehicles'] as List?;
          if (vehicles != null && vehicles.isNotEmpty) {
            vehicule = vehicles[0]['type'] as String? ?? 'Moto';
          }

          final note = 4.5 + (i % 5) * 0.1;
          final distanceKm = 1.0 + (i % 4) * 0.5;
          final tempsMin = 5 + (i % 4) * 5;
          final prixLivraison = 400 + (i % 3) * 150;
          final disponible = profile['is_active'] as bool? ?? true;

          final latOffset = ((i + 1) * 0.007) * (i % 2 == 0 ? 1 : -1);
          final lngOffset = ((i + 1) * 0.009) * (i % 2 == 0 ? -1 : 1);
          final position = LatLng(12.3714 + latOffset, -1.5197 + lngOffset);

          loaded.add(
            _Livreur(
              id: profileId,
              nom: nom,
              vehicule: vehicule,
              zone: profile['city'] as String? ?? 'Ouagadougou',
              note: note,
              distanceKm: distanceKm,
              livraisons: 10 + i * 5,
              tempsMin: tempsMin,
              prixLivraison: prixLivraison,
              disponible: disponible,
              position: position,
            ),
          );
        }
      }
      if (mounted) {
        setState(() {
          _livreurs = loaded;
        });
      }
    } catch (e) {
       print('Erreur au chargement des vrais livreurs: $e');
    }
  }

  // ── Colis ──
  final _descCtrl = TextEditingController();
  bool _fragile = false;

  // ── Adresse départ ──
  String _modeDepart = 'gps';
  LatLng _pointDepart = const LatLng(12.3714, -1.5197);
  final _departCtrl = TextEditingController();
  final _departLatCtrl = TextEditingController();
  final _departLngCtrl = TextEditingController();
  final _mapDepart = MapController();

  // ── Livreur ──
  _Livreur? _livreur;
  final _mapLivreur = MapController();

  // ── Adresse arrivée ──
  String _modeArrivee = 'gps';
  LatLng _pointArrivee = const LatLng(12.3714, -1.5197);
  final _arriveeCtrl = TextEditingController();
  final _arriveeLatCtrl = TextEditingController();
  final _arriveeLngCtrl = TextEditingController();
  final _mapArrivee = MapController();

  // ── Expéditeur ──
  final _expNomCtrl = TextEditingController();
  final _expTelCtrl = TextEditingController();

  // ── Récepteur ──
  bool _recepteurEstMoi = true;
  final _nomCtrl = TextEditingController();
  final _telCtrl = TextEditingController();

  @override
  void dispose() {
    _descCtrl.dispose();
    _departCtrl.dispose();
    _departLatCtrl.dispose();
    _departLngCtrl.dispose();
    _arriveeCtrl.dispose();
    _arriveeLatCtrl.dispose();
    _arriveeLngCtrl.dispose();
    _expNomCtrl.dispose();
    _expTelCtrl.dispose();
    _nomCtrl.dispose();
    _telCtrl.dispose();
    super.dispose();
  }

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

  String _getAdresse(
    String mode,
    TextEditingController ctrl,
    LatLng point,
    TextEditingController lat,
    TextEditingController lng,
  ) {
    switch (mode) {
      case 'gps':
        return 'Position GPS — Secteur 15, Ouagadougou';
      case 'carte':
        return ctrl.text.isNotEmpty
            ? ctrl.text
            : '${point.latitude.toStringAsFixed(4)}, '
                  '${point.longitude.toStringAsFixed(4)}';
      default:
        return ctrl.text.isNotEmpty
            ? ctrl.text
            : lat.text.isNotEmpty
            ? '${lat.text}, ${lng.text}'
            : 'Adresse non précisée';
    }
  }

  void _valider() async {
    if (!_formKey.currentState!.validate()) return;
    if (_livreur == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Veuillez choisir un livreur'),
          backgroundColor: Colors.red.shade400,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
      return;
    }

    setState(() => _isLoading = true);
    await Future.delayed(const Duration(milliseconds: 800));
    setState(() => _isLoading = false);

    if (!mounted) return;

    // ⚠️ Ne pas appeler envoyerDemande() ici.
    // La demande est créée dans CheckoutScreen._placeOrder() au moment
    // de la confirmation réelle du paiement par l'acheteur.

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CheckoutScreen(
          items: [
            CheckoutItem(
              name: 'Livraison de colis',
              detail: _descCtrl.text,
              price: _livreur!.prixLivraison,
              quantity: 1,
              icon: Icons.inventory_2_outlined,
            ),
          ],
          subTotal: _livreur!.prixLivraison,
          discount: 0,
          total: _livreur!.prixLivraison,
          livreurId: _livreur!.id,
          livreurNom: _livreur!.nom,
          adresseLivraison: _getAdresse(
            _modeArrivee,
            _arriveeCtrl,
            _pointArrivee,
            _arriveeLatCtrl,
            _arriveeLngCtrl,
          ),
          nomRecepteur: _nomCtrl.text,
          telRecepteur: _telCtrl.text,
          acheteurNom: _expNomCtrl.text.isNotEmpty ? _expNomCtrl.text : _nomCtrl.text,
          acheteurTel: _expTelCtrl.text.isNotEmpty ? _expTelCtrl.text : _telCtrl.text,
          adresseDepart: _getAdresse(
            _modeDepart,
            _departCtrl,
            _pointDepart,
            _departLatCtrl,
            _departLngCtrl,
          ),
          distanceKm: _livreur!.distanceKm,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _white,
        elevation: 0,
        surfaceTintColor: _white,
        leading: Padding(
          padding: const EdgeInsets.only(left: 12),
          child: GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: _bg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.arrow_back_rounded,
                color: _dark,
                size: 18,
              ),
            ),
          ),
        ),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [_blue, _teal]),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.delivery_dining_rounded,
                color: _white,
                size: 16,
              ),
            ),
            const SizedBox(width: 8),
            const Text(
              'Demande de livraison',
              style: TextStyle(
                color: _dark,
                fontWeight: FontWeight.w800,
                fontSize: 16,
              ),
            ),
          ],
        ),
        centerTitle: true,
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          physics: const BouncingScrollPhysics(),
          child: Column(
            children: [
              // ── 1. Description du colis ──────────────────────────
              _card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sectionTitle('📦', 'Description du colis'),
                    const SizedBox(height: 12),
                    _champ(
                      ctrl: _descCtrl,
                      label: 'Type de colis',
                      hint: 'Ex: Documents, médicaments, vêtements...',
                      icon: Icons.inventory_2_outlined,
                      lines: 2,
                      validator: (v) => v!.isEmpty ? 'Requis' : null,
                    ),
                    const SizedBox(height: 12),
                    // Fragile toggle
                    GestureDetector(
                      onTap: () => setState(() => _fragile = !_fragile),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: _fragile
                              ? _orange.withValues(alpha: 0.08)
                              : _bg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: _fragile
                                ? _orange.withValues(alpha: 0.4)
                                : Colors.grey.shade200,
                            width: _fragile ? 1.5 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: _fragile
                                    ? _orange.withValues(alpha: 0.15)
                                    : Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                Icons.warning_amber_rounded,
                                color: _fragile ? _orange : Colors.grey,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Colis fragile',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: _fragile ? _orange : _dark,
                                    ),
                                  ),
                                  Text(
                                    'Manipulation avec précaution requise',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: _grey.withValues(alpha: 0.8),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(
                                color: _fragile ? _orange : _white,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: _fragile
                                      ? _orange
                                      : Colors.grey.shade300,
                                  width: 2,
                                ),
                              ),
                              child: _fragile
                                  ? const Icon(
                                      Icons.check_rounded,
                                      color: _white,
                                      size: 14,
                                    )
                                  : null,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // ── 2. Adresse de départ ──────────────────────────────
              _card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sectionTitle(
                      '📍',
                      'Adresse de départ',
                      sous: 'Où se trouve le colis ?',
                    ),
                    const SizedBox(height: 12),
                    _modeSelector(
                      _modeDepart,
                      (m) => setState(() {
                        _modeDepart = m;
                        _departCtrl.clear();
                      }),
                    ),
                    const SizedBox(height: 10),
                    if (_modeDepart == 'gps') _gpsCard(),
                    if (_modeDepart == 'carte') ...[
                      _infoBox('Appuyez sur la carte pour localiser le colis'),
                      const SizedBox(height: 10),
                      _carteInteractive(
                        point: _pointDepart,
                        mapCtrl: _mapDepart,
                        couleur: const Color(0xFF16A34A),
                        onTap: (p) => setState(() {
                          _pointDepart = p;
                          _departCtrl.text =
                              '${p.latitude.toStringAsFixed(5)}, '
                              '${p.longitude.toStringAsFixed(5)}';
                        }),
                      ),
                      if (_departCtrl.text.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        _coordCard(_departCtrl.text),
                      ],
                    ],
                    if (_modeDepart == 'coordonnees') ...[
                      _champ(
                        ctrl: _departCtrl,
                        label: 'Adresse',
                        hint: 'Ex: Secteur 10, Ouagadougou',
                        icon: Icons.location_on_outlined,
                        lines: 2,
                      ),
                      const SizedBox(height: 8),
                      _coordsRow(
                        _departLatCtrl,
                        _departLngCtrl,
                        (v) {
                          final d = double.tryParse(v);
                          if (d != null)
                            setState(
                              () => _pointDepart = LatLng(
                                d,
                                _pointDepart.longitude,
                              ),
                            );
                        },
                        (v) {
                          final d = double.tryParse(v);
                          if (d != null)
                            setState(
                              () => _pointDepart = LatLng(
                                _pointDepart.latitude,
                                d,
                              ),
                            );
                        },
                      ),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // ── 3. Livreurs disponibles ───────────────────────────
              _card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _sectionTitle('🛵', 'Choisir un livreur'),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [_green, Color(0xFF22C55E)],
                            ),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${_livreurs.where((l) => l.disponible).length} actifs',
                            style: const TextStyle(
                              fontSize: 10,
                              color: _white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // Mini carte livreurs
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: SizedBox(
                        height: 200,
                        child: FlutterMap(
                          mapController: _mapLivreur,
                          options: MapOptions(
                            initialCenter: _pointDepart,
                            initialZoom: 13,
                            interactionOptions: const InteractionOptions(
                              flags: InteractiveFlag.all,
                            ),
                          ),
                          children: [
                            TileLayer(
                              urlTemplate:
                                  'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                              userAgentPackageName:
                                  'com.example.godeliver_2026',
                            ),
                            CircleLayer(
                              circles: [
                                CircleMarker(
                                  point: _pointDepart,
                                  radius: 3000,
                                  color: _blue.withValues(alpha: 0.06),
                                  borderColor: _blue.withValues(alpha: 0.2),
                                  borderStrokeWidth: 1.5,
                                  useRadiusInMeter: true,
                                ),
                              ],
                            ),
                            MarkerLayer(
                              markers: [
                                // Point départ
                                Marker(
                                  point: _pointDepart,
                                  width: 36,
                                  height: 42,
                                  child: Column(
                                    children: [
                                      Container(
                                        width: 30,
                                        height: 30,
                                        decoration: BoxDecoration(
                                          color: _green,
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: _white,
                                            width: 2,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: _green.withValues(
                                                alpha: 0.3,
                                              ),
                                              blurRadius: 6,
                                            ),
                                          ],
                                        ),
                                        child: const Icon(
                                          Icons.inventory_2_outlined,
                                          color: _white,
                                          size: 14,
                                        ),
                                      ),
                                      Container(
                                        width: 2,
                                        height: 10,
                                        color: _green,
                                      ),
                                    ],
                                  ),
                                ),
                                // Livreurs
                                ..._livreurs.map((l) {
                                  final s = _livreur?.id == l.id;
                                  return Marker(
                                    point: l.position,
                                    width: 50,
                                    height: 56,
                                    child: GestureDetector(
                                      onTap: l.disponible
                                          ? () => setState(() => _livreur = l)
                                          : null,
                                      child: Column(
                                        children: [
                                          AnimatedContainer(
                                            duration: const Duration(
                                              milliseconds: 200,
                                            ),
                                            width: s ? 38 : 32,
                                            height: s ? 38 : 32,
                                            decoration: BoxDecoration(
                                              gradient: s
                                                  ? const LinearGradient(
                                                      colors: [_blue, _teal],
                                                    )
                                                  : null,
                                              color: s
                                                  ? null
                                                  : (l.disponible
                                                        ? _white
                                                        : Colors.grey.shade200),
                                              shape: BoxShape.circle,
                                              border: Border.all(
                                                color: s
                                                    ? _blue
                                                    : (l.disponible
                                                          ? _blue
                                                          : Colors.grey),
                                                width: s ? 0 : 2,
                                              ),
                                              boxShadow: s
                                                  ? [
                                                      BoxShadow(
                                                        color: _blue.withValues(
                                                          alpha: 0.4,
                                                        ),
                                                        blurRadius: 8,
                                                      ),
                                                    ]
                                                  : null,
                                            ),
                                            child: Icon(
                                              Icons.delivery_dining_rounded,
                                              size: s ? 20 : 16,
                                              color: s
                                                  ? _white
                                                  : (l.disponible
                                                        ? _blue
                                                        : Colors.grey),
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 4,
                                              vertical: 1,
                                            ),
                                            decoration: BoxDecoration(
                                              color: s ? _blue : _white,
                                              borderRadius:
                                                  BorderRadius.circular(4),
                                              border: Border.all(
                                                color: s
                                                    ? _blue
                                                    : Colors.grey.shade300,
                                              ),
                                            ),
                                            child: Text(
                                              l.nom.split(' ').first,
                                              style: TextStyle(
                                                fontSize: 8,
                                                fontWeight: FontWeight.w700,
                                                color: s ? _white : _dark,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                }),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Légende
                    Row(
                      children: [
                        _leg(_green, Icons.inventory_2_outlined, 'Colis'),
                        const SizedBox(width: 12),
                        _leg(_blue, Icons.delivery_dining_rounded, 'Dispo'),
                        const SizedBox(width: 12),
                        _leg(
                          Colors.grey,
                          Icons.delivery_dining_rounded,
                          'Occupé',
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // Liste livreurs
                    ..._livreurs.map((l) {
                      final s = _livreur?.id == l.id;
                      return GestureDetector(
                        onTap: l.disponible
                            ? () => setState(() => _livreur = l)
                            : null,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            gradient: s
                                ? LinearGradient(
                                    colors: [
                                      _blue.withValues(alpha: 0.06),
                                      _teal.withValues(alpha: 0.04),
                                    ],
                                  )
                                : null,
                            color: s ? null : (l.disponible ? _bg : _bg),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: s
                                  ? _blue.withValues(alpha: 0.3)
                                  : Colors.grey.shade200,
                              width: s ? 1.5 : 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  gradient: l.disponible
                                      ? LinearGradient(
                                          colors: [
                                            _blue.withValues(alpha: 0.12),
                                            _teal.withValues(alpha: 0.12),
                                          ],
                                        )
                                      : null,
                                  color: l.disponible
                                      ? null
                                      : Colors.grey.shade100,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.person_rounded,
                                  color: l.disponible ? _blue : Colors.grey,
                                  size: 22,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            l.nom,
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w700,
                                              color: l.disponible
                                                  ? _dark
                                                  : Colors.grey,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 7,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: l.disponible
                                                ? const Color(0xFFDCFCE7)
                                                : Colors.grey.shade100,
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                          ),
                                          child: Text(
                                            l.disponible
                                                ? 'Disponible'
                                                : 'Occupé',
                                            style: TextStyle(
                                              fontSize: 9,
                                              color: l.disponible
                                                  ? _green
                                                  : Colors.grey,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 3),
                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.star_rounded,
                                          size: 11,
                                          color: _orange,
                                        ),
                                        Text(
                                          ' ${l.note}  ·  ${l.vehicule}'
                                          '  ·  ${l.livraisons} livr.',
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: _grey.withValues(alpha: 0.8),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    '${l.distanceKm} km',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: _dark,
                                    ),
                                  ),
                                  Text(
                                    '~${l.tempsMin} min',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: _grey.withValues(alpha: 0.8),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        colors: [_blue, _teal],
                                      ),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      _fmt(l.prixLivraison),
                                      style: const TextStyle(
                                        fontSize: 10,
                                        color: _white,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  if (l.disponible) ...[
                                    const SizedBox(height: 4),
                                    GestureDetector(
                                      onTap: () => Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => ChatScreen(
                                            nomInterlocuteur: l.nom,
                                            interlocuteurDisponible: true,
                                          ),
                                        ),
                                      ),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          border: Border.all(
                                            color: _blue.withValues(alpha: 0.4),
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                        ),
                                        child: const Text(
                                          'Chat',
                                          style: TextStyle(
                                            fontSize: 10,
                                            color: _blue,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              if (s) ...[
                                const SizedBox(width: 8),
                                Container(
                                  width: 22,
                                  height: 22,
                                  decoration: const BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [_blue, _teal],
                                    ),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.check_rounded,
                                    color: _white,
                                    size: 13,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // ── 4. Adresse d'arrivée ──────────────────────────────
              _card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sectionTitle(
                      '🏁',
                      'Adresse d\'arrivée',
                      sous: 'Où livrer le colis ?',
                    ),
                    const SizedBox(height: 12),
                    _modeSelector(
                      _modeArrivee,
                      (m) => setState(() {
                        _modeArrivee = m;
                        _arriveeCtrl.clear();
                      }),
                    ),
                    const SizedBox(height: 10),
                    if (_modeArrivee == 'gps') _gpsCard(),
                    if (_modeArrivee == 'carte') ...[
                      _infoBox(
                        'Appuyez sur la carte pour le lieu de livraison',
                      ),
                      const SizedBox(height: 10),
                      _carteInteractive(
                        point: _pointArrivee,
                        mapCtrl: _mapArrivee,
                        couleur: _blue,
                        onTap: (p) => setState(() {
                          _pointArrivee = p;
                          _arriveeCtrl.text =
                              '${p.latitude.toStringAsFixed(5)}, '
                              '${p.longitude.toStringAsFixed(5)}';
                        }),
                      ),
                      if (_arriveeCtrl.text.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        _coordCard(_arriveeCtrl.text),
                      ],
                    ],
                    if (_modeArrivee == 'coordonnees') ...[
                      _champ(
                        ctrl: _arriveeCtrl,
                        label: 'Adresse',
                        hint: 'Ex: Secteur 30, Ouagadougou',
                        icon: Icons.location_on_outlined,
                        lines: 2,
                      ),
                      const SizedBox(height: 8),
                      _coordsRow(
                        _arriveeLatCtrl,
                        _arriveeLngCtrl,
                        (v) {
                          final d = double.tryParse(v);
                          if (d != null)
                            setState(
                              () => _pointArrivee = LatLng(
                                d,
                                _pointArrivee.longitude,
                              ),
                            );
                        },
                        (v) {
                          final d = double.tryParse(v);
                          if (d != null)
                            setState(
                              () => _pointArrivee = LatLng(
                                _pointArrivee.latitude,
                                d,
                              ),
                            );
                        },
                      ),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // ── 5. Expéditeur ─────────────────────────────────────
              _card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sectionTitle('🧑', 'Vos informations', sous: 'Expéditeur'),
                    const SizedBox(height: 12),
                    _champ(
                      ctrl: _expNomCtrl,
                      label: 'Votre nom',
                      hint: 'Ex: Ibrahim Konaté',
                      icon: Icons.person_outline_rounded,
                      validator: (v) => v!.isEmpty ? 'Requis' : null,
                    ),
                    const SizedBox(height: 10),
                    _champ(
                      ctrl: _expTelCtrl,
                      label: 'Votre téléphone',
                      hint: '+226 70 00 00 00',
                      icon: Icons.phone_outlined,
                      type: TextInputType.phone,
                      validator: (v) => v!.isEmpty ? 'Requis' : null,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // ── 6. Récepteur ──────────────────────────────────────
              _card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sectionTitle('👤', 'Qui reçoit le colis ?'),
                    const SizedBox(height: 12),
                    Container(
                      decoration: BoxDecoration(
                        color: _bg,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Column(
                        children: [
                          _recepteurBtn(
                            true,
                            Icons.person_rounded,
                            'Moi-même',
                            'J\u0027utilise mes infos expéditeur',
                          ),
                          Divider(height: 1, color: Colors.grey.shade200),
                          _recepteurBtn(
                            false,
                            Icons.group_rounded,
                            'Une autre personne',
                            'Renseigner nom et téléphone',
                          ),
                        ],
                      ),
                    ),
                    if (!_recepteurEstMoi) ...[
                      const SizedBox(height: 12),
                      _champ(
                        ctrl: _nomCtrl,
                        label: 'Nom du récepteur',
                        hint: 'Ex: Adama Sawadogo',
                        icon: Icons.person_outline_rounded,
                        validator: (v) => v!.isEmpty ? 'Requis' : null,
                      ),
                      const SizedBox(height: 10),
                      _champ(
                        ctrl: _telCtrl,
                        label: 'Téléphone du récepteur',
                        hint: '+226 70 00 00 00',
                        icon: Icons.phone_outlined,
                        type: TextInputType.phone,
                        validator: (v) => v!.isEmpty ? 'Requis' : null,
                      ),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // ── Bouton envoyer ─────────────────────────────────────
              GestureDetector(
                onTap: _isLoading ? null : _valider,
                child: Container(
                  height: 52,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [_blue, _teal],
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    ),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: _blue.withValues(alpha: 0.35),
                        blurRadius: 14,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Center(
                    child: _isLoading
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: _white,
                            ),
                          )
                        : const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.send_rounded, color: _white, size: 18),
                              SizedBox(width: 8),
                              Text(
                                'Confirmer et payer',
                                style: TextStyle(
                                  color: _white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              ),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  // ── Widgets helpers ───────────────────────────────────────────────────────
  Widget _card({required Widget child}) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: _white,
      borderRadius: BorderRadius.circular(18),
      boxShadow: [
        BoxShadow(
          color: _blue.withValues(alpha: 0.06),
          blurRadius: 14,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    child: child,
  );

  Widget _sectionTitle(String emoji, String titre, {String sous = ''}) => Row(
    children: [
      Text(emoji, style: const TextStyle(fontSize: 16)),
      const SizedBox(width: 6),
      Text(
        titre,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w800,
          color: _dark,
        ),
      ),
      if (sous.isNotEmpty) ...[
        const SizedBox(width: 6),
        Text(
          '— $sous',
          style: TextStyle(fontSize: 11, color: _grey.withValues(alpha: 0.7)),
        ),
      ],
    ],
  );

  Widget _modeSelector(String mode, void Function(String) onChange) =>
      Container(
        decoration: BoxDecoration(
          color: _bg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Column(
          children: [
            _modeBtn(
              mode,
              onChange,
              'gps',
              Icons.my_location_rounded,
              'Ma position GPS',
              'Localisation automatique',
              _green,
            ),
            Divider(height: 1, color: Colors.grey.shade200),
            _modeBtn(
              mode,
              onChange,
              'carte',
              Icons.map_outlined,
              'Choisir sur la carte',
              'Pointer l\'emplacement',
              _blue,
            ),
            Divider(height: 1, color: Colors.grey.shade200),
            _modeBtn(
              mode,
              onChange,
              'coordonnees',
              Icons.edit_location_alt_outlined,
              'Coordonnées GPS',
              'Lat / Lng ou adresse',
              const Color(0xFF7C3AED),
            ),
          ],
        ),
      );

  Widget _modeBtn(
    String current,
    void Function(String) onChange,
    String val,
    IconData icon,
    String titre,
    String sous,
    Color c,
  ) {
    final s = current == val;
    return GestureDetector(
      onTap: () => onChange(val),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: s ? c.withValues(alpha: 0.05) : Colors.transparent,
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: s ? c.withValues(alpha: 0.12) : Colors.grey.shade100,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: s ? c : Colors.grey, size: 18),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titre,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: s ? c : _dark,
                    ),
                  ),
                  Text(
                    sous,
                    style: TextStyle(
                      fontSize: 10,
                      color: _grey.withValues(alpha: 0.8),
                    ),
                  ),
                ],
              ),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                color: s ? c : _white,
                shape: BoxShape.circle,
                border: Border.all(
                  color: s ? c : Colors.grey.shade300,
                  width: 2,
                ),
              ),
              child: s
                  ? const Icon(Icons.check_rounded, color: _white, size: 10)
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  Widget _gpsCard() => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: const Color(0xFFDCFCE7),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: _green.withValues(alpha: 0.3)),
    ),
    child: Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: _green.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(Icons.my_location_rounded, color: _green, size: 17),
        ),
        const SizedBox(width: 10),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Position GPS détectée',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: _green,
                  fontSize: 12,
                ),
              ),
              Text(
                'Secteur 15, Ouagadougou  ·  12.3714, -1.5197',
                style: TextStyle(fontSize: 10, color: _grey),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _carteInteractive({
    required LatLng point,
    required MapController mapCtrl,
    required Color couleur,
    required void Function(LatLng) onTap,
  }) => ClipRRect(
    borderRadius: BorderRadius.circular(14),
    child: SizedBox(
      height: 220,
      child: FlutterMap(
        mapController: mapCtrl,
        options: MapOptions(
          initialCenter: point,
          initialZoom: 14,
          onTap: (_, p) => onTap(p),
        ),
        children: [
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'com.example.godeliver_2026',
          ),
          MarkerLayer(
            markers: [
              Marker(
                point: point,
                width: 36,
                height: 48,
                child: Column(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: couleur,
                        shape: BoxShape.circle,
                        border: Border.all(color: _white, width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: couleur.withValues(alpha: 0.4),
                            blurRadius: 8,
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.location_on_rounded,
                        color: _white,
                        size: 16,
                      ),
                    ),
                    Container(
                      width: 2,
                      height: 14,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [couleur, couleur.withValues(alpha: 0.1)],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );

  Widget _infoBox(String text) => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: _blue.withValues(alpha: 0.05),
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: _blue.withValues(alpha: 0.15)),
    ),
    child: Row(
      children: [
        const Icon(Icons.touch_app_outlined, color: _blue, size: 14),
        const SizedBox(width: 7),
        Expanded(
          child: Text(text, style: const TextStyle(fontSize: 11, color: _blue)),
        ),
      ],
    ),
  );

  Widget _coordCard(String text) => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: _bg,
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: Colors.grey.shade200),
    ),
    child: Row(
      children: [
        const Icon(Icons.location_on_rounded, color: _blue, size: 13),
        const SizedBox(width: 6),
        Expanded(
          child: Text(text, style: const TextStyle(fontSize: 11, color: _dark)),
        ),
      ],
    ),
  );

  Widget _coordsRow(
    TextEditingController latCtrl,
    TextEditingController lngCtrl,
    void Function(String) onLat,
    void Function(String) onLng,
  ) => Row(
    children: [
      Expanded(
        child: TextFormField(
          controller: latCtrl,
          keyboardType: TextInputType.number,
          onChanged: onLat,
          style: const TextStyle(fontSize: 12, color: _dark),
          decoration: _miniDeco('Latitude'),
        ),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: TextFormField(
          controller: lngCtrl,
          keyboardType: TextInputType.number,
          onChanged: onLng,
          style: const TextStyle(fontSize: 12, color: _dark),
          decoration: _miniDeco('Longitude'),
        ),
      ),
    ],
  );

  Widget _champ({
    required TextEditingController ctrl,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType type = TextInputType.text,
    int lines = 1,
    String? Function(String?)? validator,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: _dark,
        ),
      ),
      const SizedBox(height: 5),
      TextFormField(
        controller: ctrl,
        keyboardType: type,
        maxLines: lines,
        validator: validator,
        style: const TextStyle(fontSize: 13, color: _dark),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(
            color: _grey.withValues(alpha: 0.4),
            fontSize: 12,
          ),
          prefixIcon: Icon(icon, size: 17, color: _grey.withValues(alpha: 0.5)),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 12,
          ),
          filled: true,
          fillColor: _bg,
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.shade200),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: _blue, width: 1.5),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFEF4444)),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFEF4444), width: 1.5),
          ),
        ),
      ),
    ],
  );

  InputDecoration _miniDeco(String hint) => InputDecoration(
    hintText: hint,
    hintStyle: TextStyle(color: _grey.withValues(alpha: 0.4), fontSize: 11),
    contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
    filled: true,
    fillColor: _bg,
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: BorderSide(color: Colors.grey.shade200),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: _blue, width: 1.5),
    ),
  );

  Widget _recepteurBtn(bool estMoi, IconData icon, String titre, String sous) {
    final s = _recepteurEstMoi == estMoi;
    return GestureDetector(
      onTap: () => setState(() => _recepteurEstMoi = estMoi),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        decoration: BoxDecoration(
          color: s ? _blue.withValues(alpha: 0.05) : Colors.transparent,
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: s ? _blue.withValues(alpha: 0.12) : Colors.grey.shade100,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: s ? _blue : Colors.grey, size: 18),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titre,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: s ? _blue : _dark,
                    ),
                  ),
                  Text(
                    sous,
                    style: TextStyle(
                      fontSize: 11,
                      color: _grey.withValues(alpha: 0.8),
                    ),
                  ),
                ],
              ),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                color: s ? _blue : _white,
                shape: BoxShape.circle,
                border: Border.all(
                  color: s ? _blue : Colors.grey.shade300,
                  width: 2,
                ),
              ),
              child: s
                  ? const Icon(Icons.check_rounded, color: _white, size: 10)
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  Widget _leg(Color c, IconData icon, String label) => Row(
    children: [
      Container(
        width: 13,
        height: 13,
        decoration: BoxDecoration(color: c, shape: BoxShape.circle),
        child: Icon(icon, size: 7, color: _white),
      ),
      const SizedBox(width: 4),
      Text(label, style: TextStyle(fontSize: 10, color: _grey)),
    ],
  );
}
