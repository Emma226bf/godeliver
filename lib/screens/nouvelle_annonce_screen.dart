import 'package:flutter/material.dart';

class NouvelleAnnonceScreen extends StatefulWidget {
  const NouvelleAnnonceScreen({super.key});

  @override
  State<NouvelleAnnonceScreen> createState() => _NouvelleAnnonceScreenState();
}

class _NouvelleAnnonceScreenState extends State<NouvelleAnnonceScreen> {
  // Palettes (mêmes que home_vendeur_screen)
  static const _blue = Color(0xFF2196F3);
  static const _textDark = Color(0xFF1A1A2E);
  static const _textGrey = Color(0xFF6B7280);
  static const _border = Color(0xFFD1D5DB);

  String? _selectedCategory;
  String? _selectedState;

  final List<String> _categories = [
    'Vêtements',
    'Électro-ménager',
    'Textile',
    'Aliments',
    'Habitation',
    'Autre',
  ];

  final List<String> _states = [
    'Neuf',
    'Excellent état',
    'Bon état',
    'Occasion',
  ];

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
        title: const Text(
          'Nouvelle annonce',
          style: TextStyle(
            color: Colors.black,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        actions: [
          TextButton(
            onPressed: () {
              // Action publier
              Navigator.pop(context);
            },
            child: const Text(
              'Publier',
              style: TextStyle(
                color: _blue,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Section Ajouter des photos
            Center(
              child: Column(
                children: [
                  Container(
                    width: 70,
                    height: 70,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0F2F5),
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.add_a_photo_outlined, size: 30, color: _textDark),
                      onPressed: () {},
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Ajouter des photos',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: _textDark,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Photos: 0/4 · Choisissez d\'abord la photo principale\nde votre annonce.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      color: _textGrey,
                    ),
                  ),
                  const SizedBox(height: 12),
                  GestureDetector(
                    onTap: () {},
                    child: const Text(
                      'Comment prendre une superbe photo pour\nvotre annonce.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        color: _blue,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 32),

            // Formulaire
            _buildTextField(label: 'Titre'),
            const SizedBox(height: 16),
            _buildTextField(label: 'Prix', keyboardType: TextInputType.number),
            const SizedBox(height: 16),
            _buildDropdown(
              label: 'Catégorie',
              value: _selectedCategory,
              items: _categories,
              onChanged: (val) => setState(() => _selectedCategory = val),
            ),
            const SizedBox(height: 16),
            _buildDropdown(
              label: 'État',
              value: _selectedState,
              items: _states,
              onChanged: (val) => setState(() => _selectedState = val),
            ),
            const SizedBox(height: 16),
            _buildTextField(label: 'Description', maxLines: 5),
            const SizedBox(height: 4),
            const Text(
              'Facultatif',
              style: TextStyle(fontSize: 12, color: _textGrey),
            ),

            const SizedBox(height: 32),
            const Divider(),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField({
    required String label,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _border),
      ),
      child: TextField(
        keyboardType: keyboardType,
        maxLines: maxLines,
        decoration: InputDecoration(
          hintText: label,
          hintStyle: const TextStyle(
            color: _textGrey,
            fontSize: 15,
            fontWeight: FontWeight.bold,
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          border: InputBorder.none,
        ),
      ),
    );
  }

  Widget _buildDropdown({
    required String label,
    required String? value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButtonFormField<String>(
          value: value,
          hint: Text(
            label,
            style: const TextStyle(
              color: _textGrey,
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
          decoration: const InputDecoration(
            border: InputBorder.none,
          ),
          items: items.map((String item) {
            return DropdownMenuItem<String>(
              value: item,
              child: Text(item),
            );
          }).toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }
}
