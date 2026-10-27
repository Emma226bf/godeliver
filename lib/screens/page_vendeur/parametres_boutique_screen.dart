import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import '../../services/supabase_service.dart';
import '../../widgets/selecteur_position_boutique.dart';

class ParametresBoutiqueScreen extends StatefulWidget {
  const ParametresBoutiqueScreen({super.key});

  @override
  State<ParametresBoutiqueScreen> createState() => _ParametresBoutiqueScreenState();
}

class _ParametresBoutiqueScreenState extends State<ParametresBoutiqueScreen> {
  static const Color _primaryColor    = Color(0xFF2196F3);
  static const Color _backgroundColor = Color(0xFFF4F7FB);
  static const Color _textDark        = Color(0xFF1A1A2E);
  
  final _formKey = GlobalKey<FormState>();
  final _nomController = TextEditingController();
  final _descController = TextEditingController();
  final _villeController = TextEditingController();
  final _adresseController = TextEditingController();
  
  bool _isLoading = true;
  bool _isSaving = false;
  String? _shopId;
  LatLng? _position;
  bool _positionManquante = false;

  void _lirePosition(Map<String, dynamic>? shop) {
    final lat = (shop?['latitude'] as num?)?.toDouble();
    final lng = (shop?['longitude'] as num?)?.toDouble();
    _position = (lat != null && lng != null) ? LatLng(lat, lng) : null;
  }

  @override
  void initState() {
    super.initState();
    _loadShopDetails();
  }

  Future<void> _loadShopDetails() async {
    try {
      final shop = await SupabaseService.getSellerShopDetails();
      if (shop != null) {
        _shopId = shop['id'];
        _nomController.text = shop['name'] ?? '';
        _villeController.text = shop['city'] ?? '';
        _descController.text = shop['description'] ?? '';
        _adresseController.text = shop['address'] ?? '';
        _lirePosition(shop);
      } else {
        // If no shop details found, maybe create a default one
        final newShopId = await SupabaseService.getOrCreateSellerShop();
        _shopId = newShopId;
        final newShop = await SupabaseService.getSellerShopDetails();
        if (newShop != null) {
          _nomController.text = newShop['name'] ?? '';
          _villeController.text = newShop['city'] ?? '';
          _descController.text = newShop['description'] ?? '';
          _adresseController.text = newShop['address'] ?? '';
          _lirePosition(newShop);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur: $e')));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _saveShopDetails() async {
    if (!_formKey.currentState!.validate() || _shopId == null) return;
    if (_position == null) {
      setState(() => _positionManquante = true);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Indiquez la position de votre boutique sur la carte.'),
        backgroundColor: Colors.orange,
      ));
      return;
    }

    setState(() => _isSaving = true);
    try {
      await SupabaseService.updateShop(_shopId!, {
        'name': _nomController.text.trim(),
        'city': _villeController.text.trim(),
        'description': _descController.text.trim(),
        'address': _adresseController.text.trim(),
        'latitude': _position!.latitude,
        'longitude': _position!.longitude,
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Paramètres enregistrés')));
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur: $e')));
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: _textDark, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Paramètres boutique', style: TextStyle(color: _textDark, fontWeight: FontWeight.bold, fontSize: 18)),
        centerTitle: true,
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator()) 
        : SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_position == null) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF8E1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFFFCC02)),
                      ),
                      child: const Row(children: [
                        Icon(Icons.location_off_rounded, color: Color(0xFF856404)),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Votre boutique n\'est pas encore localisée. Indiquez sa position plus bas : '
                            'les clients pourront s\'y rendre et les livreurs la trouver.',
                            style: TextStyle(fontSize: 12, color: Color(0xFF856404)),
                          ),
                        ),
                      ]),
                    ),
                  ],
                  const Text('Informations de la boutique', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: _textDark)),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _nomController,
                    decoration: InputDecoration(
                      labelText: 'Nom de la boutique',
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                      prefixIcon: const Icon(Icons.storefront, color: _primaryColor),
                    ),
                    validator: (v) => v!.isEmpty ? 'Veuillez entrer un nom' : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _villeController,
                    decoration: InputDecoration(
                      labelText: 'Ville',
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                      prefixIcon: const Icon(Icons.location_city, color: _primaryColor),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _adresseController,
                    decoration: InputDecoration(
                      labelText: 'Adresse physique exacte (ex: Secteur 15, face pharmacie)',
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                      prefixIcon: const Icon(Icons.pin_drop, color: _primaryColor),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _descController,
                    maxLines: 3,
                    decoration: InputDecoration(
                      labelText: 'Description',
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                      prefixIcon: const Icon(Icons.description, color: _primaryColor),
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text('Position de la boutique *', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: _textDark)),
                  const SizedBox(height: 12),
                  SelecteurPositionBoutique(
                    position: _position,
                    erreur: _positionManquante,
                    onChange: (p) => setState(() {
                      _position = p;
                      _positionManquante = false;
                    }),
                  ),
                  const SizedBox(height: 32),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _primaryColor,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: _isSaving ? null : _saveShopDetails,
                      child: _isSaving
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : const Text('Enregistrer', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                    ),
                  ),
                ],
              ),
            ),
          ),
    );
  }
}
