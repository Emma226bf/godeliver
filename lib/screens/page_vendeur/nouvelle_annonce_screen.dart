import 'package:flutter/material.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../../services/supabase_service.dart';

class NouvelleAnnonceScreen extends StatefulWidget {
  const NouvelleAnnonceScreen({super.key});

  @override
  State<NouvelleAnnonceScreen> createState() => _NouvelleAnnonceScreenState();
}

class _NouvelleAnnonceScreenState extends State<NouvelleAnnonceScreen> {
  static const _blue = Color(0xFF2196F3);
  static const _textDark = Color(0xFF1A1A2E);
  static const _textGrey = Color(0xFF6B7280);
  static const _border = Color(0xFFD1D5DB);

  final TextEditingController _titreController = TextEditingController();
  final TextEditingController _prixController = TextEditingController();
  final TextEditingController _descController = TextEditingController();
  final TextEditingController _stockController = TextEditingController(text: '1');
  final TextEditingController _discountController = TextEditingController(); // % de réduction (optionnel)

  String? _selectedCategory;
  String? _selectedState;
  bool _isPublishing = false;
  final List<XFile> _selectedImages = [];

  final List<String> _categories = ['Vêtements', 'Électro-ménager', 'Textile', 'Aliments', 'Habitation', 'Autre'];
  final List<String> _states = ['Neuf', 'Excellent état', 'Bon état', 'Occasion'];

  @override
  void dispose() {
    _titreController.dispose();
    _prixController.dispose();
    _descController.dispose();
    _stockController.dispose();
    _discountController.dispose();
    super.dispose();
  }

  Future<void> _pickImages() async {
    final ImagePicker picker = ImagePicker();
    final List<XFile> images = await picker.pickMultiImage();
    if (images.isNotEmpty) {
      setState(() {
        _selectedImages.addAll(images);
        if (_selectedImages.length > 4) {
          _selectedImages.removeRange(4, _selectedImages.length);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Vous ne pouvez ajouter que 4 photos maximum.')),
          );
        }
      });
    }
  }

  void _removeImage(int index) {
    setState(() {
      _selectedImages.removeAt(index);
    });
  }

  void _showRecapitulatif() {
    if (_titreController.text.isEmpty || _prixController.text.isEmpty || _selectedCategory == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Veuillez remplir les champs obligatoires (Titre, Prix, Catégorie)')),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Récapitulatif de l\'annonce', style: TextStyle(fontWeight: FontWeight.bold)),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_selectedImages.isNotEmpty)
                  SizedBox(
                    height: 80,
                    width: double.maxFinite,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: _selectedImages.length,
                      itemBuilder: (context, index) {
                        return Container(
                          width: 80,
                          margin: const EdgeInsets.only(right: 8),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8),
                            image: DecorationImage(
                              image: kIsWeb
                                  ? NetworkImage(_selectedImages[index].path) as ImageProvider
                                  : FileImage(File(_selectedImages[index].path)),
                              fit: BoxFit.cover,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                const SizedBox(height: 16),
                Text('Titre : ${_titreController.text}', style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Text('Prix : ${_prixController.text} FCFA'),
                const SizedBox(height: 8),
                Text('Stock : ${_stockController.text}'),
                const SizedBox(height: 8),
                Text('Catégorie : ${_selectedCategory ?? ""}'),
                const SizedBox(height: 8),
                Text('État : ${_selectedState ?? ""}'),
                const SizedBox(height: 8),
                const Text('Description :'),
                Text(_descController.text.isEmpty ? "Aucune description" : _descController.text),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Modifier', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                _publierAnnonce();
              },
              style: ElevatedButton.styleFrom(backgroundColor: _blue),
              child: const Text('Confirmer', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  Future<void> _publierAnnonce() async {

    setState(() => _isPublishing = true);

    try {
      // 1. Récupérer ou créer la boutique du vendeur
      final shopId = await SupabaseService.getOrCreateSellerShop();

      // 1.5. Upload des images
      String? imageUrl;
      List<String> additionalImages = [];

      for (int i = 0; i < _selectedImages.length; i++) {
        try {
          final fileName = 'produit_${DateTime.now().millisecondsSinceEpoch}_$i.jpg';
          final url = await SupabaseService.uploadImage(
            _selectedImages[i],
            'documents',
            fileName,
            subfolder: 'produits',
          );
          if (i == 0) {
            imageUrl = url;
          } else {
            additionalImages.add(url);
          }
        } catch (e) {
          print('Erreur upload image produit $i: $e');
        }
      }

      // 2. Insérer le produit
      final stockVal = int.tryParse(_stockController.text) ?? 1;
      final prixVal = int.tryParse(_prixController.text) ?? 0;
      final discountVal = int.tryParse(_discountController.text);
      await SupabaseService.addAnnonce({
        'name': _titreController.text.trim(),
        'price': prixVal,
        'stock': stockVal,
        'initial_stock': stockVal,
        'category': _selectedCategory,
        'state': _selectedState,
        'description': _descController.text.trim(),
        'shop_id': shopId,
        if (imageUrl != null) 'image_url': imageUrl,
        if (additionalImages.isNotEmpty) 'images_supplementaires': additionalImages,
        // Promo : stocker uniquement si un % valide est saisi
        if (discountVal != null && discountVal > 0 && discountVal <= 100)
          'discount_percent': discountVal,
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Produit publié avec succès !')));
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur: $e')));
      }
    } finally {
      if (mounted) setState(() => _isPublishing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Nouvelle annonce', style: TextStyle(color: Colors.black, fontSize: 18, fontWeight: FontWeight.bold)),
        centerTitle: true,
        actions: [
          _isPublishing 
            ? const Center(child: Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))))
            : TextButton(
                onPressed: _showRecapitulatif,
                child: const Text('Publier', style: TextStyle(color: _blue, fontSize: 16, fontWeight: FontWeight.bold)),
              ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Section Photos
            Center(
              child: Column(
                children: [
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        GestureDetector(
                          onTap: _pickImages,
                          child: Container(
                            width: 70, height: 70,
                            margin: EdgeInsets.only(right: _selectedImages.isEmpty ? 0 : 12),
                            decoration: const BoxDecoration(
                              color: Color(0xFFF0F2F5),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.add_a_photo_outlined, size: 30, color: _textDark),
                          ),
                        ),
                        ...List.generate(_selectedImages.length, (index) {
                          return Stack(
                            children: [
                              Container(
                                width: 70, height: 70,
                                margin: const EdgeInsets.only(right: 12),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  image: DecorationImage(
                                    image: kIsWeb
                                        ? NetworkImage(_selectedImages[index].path) as ImageProvider
                                        : FileImage(File(_selectedImages[index].path)),
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              ),
                              Positioned(
                                top: -5,
                                right: 5,
                                child: IconButton(
                                  icon: const Icon(Icons.cancel, color: Colors.red),
                                  onPressed: () => _removeImage(index),
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                ),
                              ),
                            ],
                          );
                        }),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text('Ajouter des photos', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: _textDark)),
                ],
              ),
            ),
            const SizedBox(height: 32),
            _buildTextField(label: 'Titre de l\'article', controller: _titreController),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: _buildTextField(label: 'Prix (FCFA)', controller: _prixController, keyboardType: TextInputType.number)),
                const SizedBox(width: 12),
                Expanded(child: _buildTextField(label: 'Stock', controller: _stockController, keyboardType: TextInputType.number)),
              ],
            ),
            const SizedBox(height: 12),
            // Champ optionnel promo
            Row(
              children: [
                const Icon(Icons.local_fire_department, color: Color(0xFFDC2626), size: 18),
                const SizedBox(width: 6),
                const Text(
                  'Réduction promo (optionnel)',
                  style: TextStyle(fontSize: 13, color: Color(0xFF6B7280)),
                ),
              ],
            ),
            const SizedBox(height: 6),
            _buildTextField(
              label: 'Réduction en % (ex: 10 pour -10%)',
              controller: _discountController,
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 16),
            _buildDropdown(label: 'Catégorie', value: _selectedCategory, items: _categories, onChanged: (val) => setState(() => _selectedCategory = val)),
            const SizedBox(height: 16),
            _buildDropdown(label: 'État', value: _selectedState, items: _states, onChanged: (val) => setState(() => _selectedState = val)),
            const SizedBox(height: 16),
            _buildTextField(label: 'Description détaillée', controller: _descController, maxLines: 5),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField({required String label, required TextEditingController controller, TextInputType keyboardType = TextInputType.text, int maxLines = 1}) {
    return Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: _border)),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        maxLines: maxLines,
        decoration: InputDecoration(
          hintText: label,
          hintStyle: const TextStyle(color: _textGrey, fontSize: 14),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          border: InputBorder.none,
        ),
      ),
    );
  }

  Widget _buildDropdown({required String label, required String? value, required List<String> items, required ValueChanged<String?> onChanged}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: _border)),
      child: DropdownButtonHideUnderline(
        child: DropdownButtonFormField<String>(
          value: value,
          hint: Text(label, style: const TextStyle(color: _textGrey, fontSize: 14)),
          decoration: const InputDecoration(border: InputBorder.none),
          items: items.map((String item) => DropdownMenuItem<String>(value: item, child: Text(item))).toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }
}
