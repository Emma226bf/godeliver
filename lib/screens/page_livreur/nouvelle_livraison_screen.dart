import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
<<<<<<< HEAD
import '../../services/facturation_livraison_service.dart';
=======
import '../../services/supabase_service.dart';
import '../../Backend/notification_triggers.dart';
>>>>>>> 2c26e12fa3b824f2165e1f6fc8d1ec2b80cfceb4
import 'liste_livreurs_screen.dart';

class NouvelleLivraisonScreen extends StatefulWidget {
  const NouvelleLivraisonScreen({super.key});

  @override
  State<NouvelleLivraisonScreen> createState() =>
      _NouvelleLivraisonScreenState();
}

class _NouvelleLivraisonScreenState extends State<NouvelleLivraisonScreen> {
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();

  LatLng? _departCoords;
  LatLng? _arriveeCoords;
  String _departAddress = '';
  String _arriveeAddress = '';
  String _typeLivraison = 'standard';

  bool _isSelectingDepart = false;
  bool _isSelectingArrivee = false;

  static const Color _primaryColor = Color(0xFF2196F3);
  static const Color _accentColor = Color(0xFF00BFA5);
  static const Color _bgLight = Color(0xFFF4F7FB);
  static const Color _textDark = Color(0xFF1A1A2E);
  static const Color _textGrey = Color(0xFF6B7280);

  double? _distanceKm;
  List<LatLng> _routePoints = [];

  Future<String> _getAddressFromCoords(LatLng coords) async {
    try {
      final url = Uri.parse(
        'https://nominatim.openstreetmap.org/reverse?format=json&lat=${coords.latitude}&lon=${coords.longitude}&zoom=18&addressdetails=1',
      );
      final resp = await http.get(
        url,
        headers: {'User-Agent': 'GoDeliver/1.0'},
      );
      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        return data['display_name'] ?? 'Position sélectionnée';
      }
    } catch (e) {
      debugPrint('Error reverse geocoding: $e');
    }
    return '${coords.latitude.toStringAsFixed(4)}, ${coords.longitude.toStringAsFixed(4)}';
  }

  Future<void> _calculateDistance() async {
    if (_departCoords == null || _arriveeCoords == null) return;

    final km = await FacturationLivraisonService.calculerDistanceOSRM(_departCoords!, _arriveeCoords!);
    setState(() {
      _distanceKm = km;
      _routePoints = [_departCoords!, _arriveeCoords!];
    });
  }

  void _onMapTap(LatLng point) async {
    if (_isSelectingDepart) {
      final address = await _getAddressFromCoords(point);
      setState(() {
        _departCoords = point;
        _departAddress = address;
        _isSelectingDepart = false;
      });
      _calculateDistance();
    } else if (_isSelectingArrivee) {
      final address = await _getAddressFromCoords(point);
      setState(() {
        _arriveeCoords = point;
        _arriveeAddress = address;
        _isSelectingArrivee = false;
      });
      _calculateDistance();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isSelectingDepart || _isSelectingArrivee) {
      return _buildMapPicker();
    }

    return Scaffold(
      backgroundColor: _bgLight,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: _textDark,
            size: 20,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Nouvelle demande',
          style: TextStyle(
            color: _textDark,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionHeader(
              'Description du colis',
              Icons.description_outlined,
            ),
            const SizedBox(height: 12),
            _buildTextField(
              controller: _descriptionController,
              hint: 'Que voulez-vous livrer ? (ex: Repas, documents...)',
              maxLines: 3,
            ),
            const SizedBox(height: 24),

            _buildSectionHeader('Adresses', Icons.map_outlined),
            const SizedBox(height: 12),
            _buildLocationField(
              label: 'Adresse de départ',
              value: _departAddress,
              icon: Icons.my_location_rounded,
              color: _primaryColor,
              onTap: () => setState(() => _isSelectingDepart = true),
            ),
            const SizedBox(height: 16),
            _buildLocationField(
              label: 'Adresse d\'arrivée',
              value: _arriveeAddress,
              icon: Icons.location_on_rounded,
              color: Colors.redAccent,
              onTap: () => setState(() => _isSelectingArrivee = true),
            ),
            if (_distanceKm != null) ...[
              const SizedBox(height: 16),
              Builder(
                builder: (context) {
                  final facture = FacturationLivraisonService.calculerFacture(
                    distanceKm: _distanceKm!,
                    typeLivraison: _typeLivraison,
                  );
                  return Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: _accentColor.withValues(alpha: 0.3),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: _accentColor.withValues(alpha: 0.08),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.route_rounded,
                                  color: _accentColor,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                const Text(
                                  'Calcul Itinéraire & Facturation',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: _textDark,
                                  ),
                                ),
                              ],
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: _accentColor.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '~${facture.dureeEstimeeMinutes} min',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: _accentColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const Divider(height: 20),
                        _buildLigneFacture('Distance calculée', facture.distanceFormatted),
                        _buildLigneFacture('Prise en charge de base', '${facture.tarifBase.toStringAsFixed(0)} FCFA'),
                        _buildLigneFacture('Tarif kilométrique (${facture.distanceFormatted})', '${facture.tarifDistance.toStringAsFixed(0)} FCFA'),
                        if (facture.supplementType > 0)
                          _buildLigneFacture('Supplément (${_typeLivraison})', '+${facture.supplementType.toStringAsFixed(0)} FCFA'),
                        const Divider(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Total estimé client',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: _textDark,
                              ),
                            ),
                            Text(
                              facture.totalClientFormatted,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: _primaryColor,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Gain estimé livreur (85%)',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.green.shade700,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            Text(
                              facture.gainLivreurFormatted,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Colors.green.shade700,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
            const SizedBox(height: 24),

            _buildSectionHeader('Type de livraison', Icons.bolt_outlined),
            const SizedBox(height: 12),
            _buildTypeLivraisonSection(),
            const SizedBox(height: 24),

            _buildSectionHeader(
              'Contact du destinataire',
              Icons.phone_android_rounded,
            ),
            const SizedBox(height: 12),
            _buildTextField(
              controller: _phoneController,
              hint: 'Numéro de téléphone du receveur',
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 40),

            _buildSubmitButton(),
          ],
        ),
      ),
    );
  }

  Widget _buildLigneFacture(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, color: _textGrey)),
          Text(value, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _textDark)),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 20, color: _primaryColor),
        const SizedBox(width: 10),
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: _textDark,
          ),
        ),
      ],
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: TextField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: keyboardType,
        style: const TextStyle(fontSize: 14),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(color: _textGrey, fontSize: 13),
          contentPadding: const EdgeInsets.all(16),
          border: InputBorder.none,
        ),
      ),
    );
  }

  Widget _buildLocationField({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(fontSize: 12, color: _textGrey),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    value.isEmpty ? 'Sélectionner sur la carte' : value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: value.isEmpty
                          ? _textGrey.withValues(alpha: 0.5)
                          : _textDark,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: _textGrey, size: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildTypeLivraisonSection() {
    return Column(
      children: [
        _buildTypeLivraisonOption(
          value: 'urgent',
          icon: Icons.flash_on_rounded,
          title: 'Urgente',
          subtitle: 'Choisir directement un livreur sur la carte',
          color: Colors.redAccent,
        ),
        const SizedBox(height: 12),
        _buildTypeLivraisonOption(
          value: 'standard',
          icon: Icons.schedule_rounded,
          title: 'Standard',
          subtitle: 'Placer la demande dans les livraisons en attente',
          color: _accentColor,
        ),
      ],
    );
  }

  Widget _buildTypeLivraisonOption({
    required String value,
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
  }) {
    final selected = _typeLivraison == value;
    return GestureDetector(
      onTap: () => setState(() => _typeLivraison = value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.08) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? color : Colors.grey.shade200,
            width: selected ? 1.5 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: selected ? color : _textDark,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: const TextStyle(fontSize: 12, color: _textGrey),
                  ),
                ],
              ),
            ),
            Icon(
              selected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
              color: selected ? color : Colors.grey.shade400,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubmitButton() {
    return Container(
      width: double.infinity,
      height: 56,
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [_primaryColor, _accentColor]),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: _primaryColor.withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: _validateAndSubmit,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: const Text(
          'Valider la demande',
          style: TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  void _validateAndSubmit() async {
    if (_descriptionController.text.isEmpty ||
        _departCoords == null ||
        _arriveeCoords == null ||
        _phoneController.text.isEmpty ||
        _distanceKm == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Veuillez remplir tous les champs et sélectionner les positions.',
          ),
        ),
      );
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(color: _primaryColor),
            const SizedBox(height: 20),
            Text(
              _typeLivraison == 'urgent'
                  ? 'Recherche des livreurs disponibles...'
                  : 'Placement de la demande en livraison...',
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 8),
            Text(
              'Distance: ${_distanceKm!.toStringAsFixed(2)} km',
              style: const TextStyle(fontSize: 12, color: _textGrey),
            ),
          ],
        ),
      ),
    );

    final montantEstime = (1000 + (_distanceKm! * 200)).toInt();
    try {
      final result = await SupabaseService.createOrder({
        'nature_colis': _descriptionController.text,
        'montant': montantEstime,
        'frais_livraison': montantEstime,
        'adresse_depart': _departAddress,
        'adresse_arrivee': _arriveeAddress,
        'acheteur_tel': _phoneController.text,
        'distance_km': _distanceKm,
        'statut': 'en_attente',
        'urgence': _typeLivraison,
      });

      final orderId = result['id'] as String? ?? '';
      if (orderId.isNotEmpty) {
        await NotificationTriggers.nouvelleDemande(
          orderId: orderId,
          adresse: _arriveeAddress,
          montant: montantEstime.toString(),
        );
      }
    } catch (e) {
      debugPrint('Erreur création commande dans NouvelleLivraisonScreen: $e');
    }

    if (!mounted) return;
    Navigator.pop(context); // Fermer le dialog de chargement

    if (_typeLivraison != 'urgent') {
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text(
            'Demande placée en livraison ! 📦',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          content: const Text(
            'Votre demande a été enregistrée. Elle apparaîtra dans les demandes en attente des livreurs.',
            style: TextStyle(fontSize: 13, height: 1.4),
          ),
          actions: [
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.pop(context);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: _primaryColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      return;
    }

    // Urgente -> Naviguer vers la liste des livreurs disponibles
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const ListeLivreursScreen()),
    );

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Demande envoyée ! Voici les livreurs disponibles près de chez vous.',
        ),
        backgroundColor: _accentColor,
      ),
    );
  }

  Widget _buildMapPicker() {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isSelectingDepart ? 'Point de départ' : 'Point d\'arrivée',
        ),
        backgroundColor: _primaryColor,
        foregroundColor: Colors.white,
      ),
      body: Stack(
        children: [
          FlutterMap(
            options: MapOptions(
              initialCenter: const LatLng(12.3714, -1.5197), // Ouagadougou
              initialZoom: 13,
              onTap: (tapPosition, point) => _onMapTap(point),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.godeliver',
              ),
              if (_routePoints.isNotEmpty)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: _routePoints,
                      strokeWidth: 4,
                      color: _primaryColor.withValues(alpha: 0.7),
                    ),
                  ],
                ),
              if (_departCoords != null)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: _departCoords!,
                      width: 40,
                      height: 40,
                      child: const Icon(
                        Icons.my_location_rounded,
                        color: _primaryColor,
                        size: 30,
                      ),
                    ),
                  ],
                ),
              if (_arriveeCoords != null)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: _arriveeCoords!,
                      width: 40,
                      height: 40,
                      child: const Icon(
                        Icons.location_on_rounded,
                        color: Colors.redAccent,
                        size: 30,
                      ),
                    ),
                  ],
                ),
            ],
          ),
          const Positioned(
            top: 20,
            left: 20,
            right: 20,
            child: Card(
              child: Padding(
                padding: EdgeInsets.all(12),
                child: Text(
                  'Touchez la carte pour sélectionner la position exacte.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontWeight: FontWeight.w500),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
