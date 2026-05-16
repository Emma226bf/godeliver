import 'package:flutter/material.dart';

class KycVerificationScreen extends StatefulWidget {
  const KycVerificationScreen({super.key});

  @override
  State<KycVerificationScreen> createState() => _KycVerificationScreenState();
}

class _KycVerificationScreenState extends State<KycVerificationScreen> {
  final PageController _pageController = PageController();
  int _currentStep = 0;

  static const Color _blue = Color(0xFF2979FF);
  static const Color _darkBlue = Color(0xFF1A1A2E);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new, color: _blue, size: 16),
              onPressed: () {
                if (_currentStep > 0) {
                  _pageController.previousPage(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeInOut,
                  );
                } else {
                  Navigator.pop(context);
                }
              },
            ),
          ),
        ),
        title: const Text(
          'Vérification KYC',
          style: TextStyle(color: _blue, fontWeight: FontWeight.bold, fontSize: 18),
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          const SizedBox(height: 20),
          _buildStepIndicator(),
          const SizedBox(height: 30),
          Expanded(
            child: PageView(
              controller: _pageController,
              physics: const NeverScrollableScrollPhysics(),
              onPageChanged: (index) => setState(() => _currentStep = index),
              children: [
                _buildPersonalInfoStep(),
                _buildIdVerificationStep(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepIndicator() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40),
      child: Row(
        children: [
          _buildStepCircle(0, 'Informations personnelles', completed: _currentStep > 0, active: _currentStep == 0),
          _buildStepLine(active: _currentStep >= 1),
          _buildStepCircle(1, 'Pièce d\'identité', completed: _currentStep > 1, active: _currentStep == 1),
          _buildStepLine(active: _currentStep >= 2),
          _buildStepCircle(2, 'Coordonnées bancaires', completed: _currentStep > 2, active: _currentStep == 2),
        ],
      ),
    );
  }

  Widget _buildStepCircle(int step, String label, {required bool completed, required bool active}) {
    return Expanded(
      child: Column(
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: completed || active ? _blue : Colors.white,
              border: Border.all(color: completed || active ? _blue : Colors.grey.shade300, width: 2),
            ),
            child: completed
                ? const Icon(Icons.check, color: Colors.white, size: 14)
                : active
                    ? Center(child: Container(width: 8, height: 8, decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle)))
                    : null,
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: active ? FontWeight.bold : FontWeight.normal,
              color: active || completed ? _blue : Colors.grey.shade400,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildStepLine({required bool active}) {
    return Container(
      width: 40,
      height: 2,
      margin: const EdgeInsets.only(bottom: 20),
      color: active ? _blue : Colors.grey.shade200,
    );
  }

  Widget _buildPersonalInfoStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Informations personnelles',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: _darkBlue),
          ),
          const SizedBox(height: 25),
          _buildTextField(label: 'Nom complet', hint: 'Alli Afeez Adewale'),
          _buildTextField(label: 'Adresse', hint: '2715 Ash Dr. San Jose, South Dakota 83475'),
          _buildTextField(label: 'Numéro de téléphone', hint: '(505) 555-0125'),
          _buildTextField(label: 'Adresse e-mail', hint: 'willie.jennings@example.com'),
          const SizedBox(height: 40),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                _pageController.nextPage(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeInOut,
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: _blue,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('Continuer', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white)),
            ),
          ),
          const SizedBox(height: 15),
          Center(
            child: TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Je le ferai plus tard', style: TextStyle(color: _blue, fontWeight: FontWeight.w500)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIdVerificationStep() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Vérification d\'identité',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: _darkBlue),
          ),
          const SizedBox(height: 8),
          Text(
            'Sélectionnez un type de document ci-dessous pour confirmer votre identité',
            style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 30),
          _buildIdOption('Carte d\'identité nationale'),
          const Divider(height: 1, color: Color(0xFFF0F0F0)),
          _buildIdOption('Permis de conduire'),
          const Divider(height: 1, color: Color(0xFFF0F0F0)),
          _buildIdOption('Passeport international'),
          const Divider(height: 1, color: Color(0xFFF0F0F0)),
        ],
      ),
    );
  }

  Widget _buildTextField({required String label, required String hint}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: _darkBlue)),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: TextField(
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIdOption(String title) {
    return InkWell(
      onTap: () {
        // Logique de téléchargement de document
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: _darkBlue),
              ),
            ),
            const Icon(Icons.arrow_forward_ios_rounded, size: 16, color: Colors.grey),
          ],
        ),
      ),
    );
  }
}
