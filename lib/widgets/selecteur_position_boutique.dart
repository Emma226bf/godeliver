import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../services/carte_config.dart';

/// Choix de l'emplacement exact d'une boutique :
///  • « Ma position actuelle » (GPS), si le vendeur est sur place ;
///  • sinon, il touche la carte à l'endroit de sa boutique.
/// La position choisie est renvoyée par [onChange].
class SelecteurPositionBoutique extends StatefulWidget {
  final LatLng? position;
  final ValueChanged<LatLng> onChange;
  final double hauteur;
  /// Affiche le cadre en rouge (position obligatoire manquante).
  final bool erreur;

  const SelecteurPositionBoutique({
    super.key,
    required this.position,
    required this.onChange,
    this.hauteur = 230,
    this.erreur = false,
  });

  @override
  State<SelecteurPositionBoutique> createState() => _SelecteurPositionBoutiqueState();
}

class _SelecteurPositionBoutiqueState extends State<SelecteurPositionBoutique> {
  static const _bleu = Color(0xFF2196F3);
  static const _vert = Color(0xFF2E7D32);
  static const _rouge = Color(0xFFEF4444);

  final _carte = MapController();
  bool _localisation = false;
  String? _message;

  Future<void> _maPosition() async {
    setState(() {
      _localisation = true;
      _message = null;
    });
    final p = await Localisation.positionActuelle();
    if (!mounted) return;
    setState(() => _localisation = false);
    if (p == null) {
      setState(() => _message = 'Position indisponible : activez la localisation et autorisez-la, '
          'ou touchez la carte à l\'emplacement de votre boutique.');
      return;
    }
    widget.onChange(p);
    _carte.move(p, 17);
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.position;
    final bordure = widget.erreur && p == null ? _rouge : (p != null ? const Color(0xFF81C784) : const Color(0xFFD1D5DB));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SizedBox(
        height: 46,
        child: ElevatedButton.icon(
          onPressed: _localisation ? null : _maPosition,
          icon: _localisation
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : const Icon(Icons.my_location_rounded, color: Colors.white, size: 20),
          label: Text(_localisation ? 'Localisation en cours…' : 'Je suis à la boutique : ma position actuelle',
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
          style: ElevatedButton.styleFrom(
            backgroundColor: _bleu,
            disabledBackgroundColor: _bleu.withValues(alpha: 0.6),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            elevation: 0,
          ),
        ),
      ),
      const SizedBox(height: 8),
      const Text('Pas sur place ? Touchez la carte à l\'emplacement exact de votre boutique.',
          style: TextStyle(fontSize: 11.5, color: Color(0xFF6B7280))),
      const SizedBox(height: 8),
      Container(
        height: widget.hauteur,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: bordure, width: p != null || widget.erreur ? 2 : 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: FlutterMap(
          mapController: _carte,
          options: MapOptions(
            initialCenter: p ?? CarteConfig.centreParDefaut,
            initialZoom: p != null ? 16 : 12,
            onTap: (_, point) => widget.onChange(point),
          ),
          children: [
            TileLayer(urlTemplate: CarteConfig.urlTuiles, userAgentPackageName: CarteConfig.userAgent),
            if (p != null)
              MarkerLayer(markers: [
                Marker(
                  point: p,
                  width: 44,
                  height: 44,
                  alignment: Alignment.topCenter,
                  child: const Icon(Icons.location_on_rounded, color: _rouge, size: 44),
                ),
              ]),
            const RichAttributionWidget(attributions: [TextSourceAttribution(CarteConfig.attribution)]),
          ],
        ),
      ),
      const SizedBox(height: 6),
      Row(children: [
        Icon(p != null ? Icons.check_circle : Icons.info_outline,
            size: 16, color: p != null ? _vert : (widget.erreur ? _rouge : const Color(0xFF6B7280))),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            p != null
                ? 'Position enregistrée (${p.latitude.toStringAsFixed(5)}, ${p.longitude.toStringAsFixed(5)})'
                : 'Position obligatoire : les clients et les livreurs en ont besoin pour vous trouver.',
            style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: p != null ? _vert : (widget.erreur ? _rouge : const Color(0xFF6B7280))),
          ),
        ),
      ]),
      if (_message != null) ...[
        const SizedBox(height: 4),
        Text(_message!, style: const TextStyle(fontSize: 11, color: _rouge)),
      ],
    ]);
  }
}
