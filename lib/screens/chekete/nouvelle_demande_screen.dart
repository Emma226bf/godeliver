import 'package:flutter/material.dart';

class NouvelleDemandScreen extends StatefulWidget {
  const NouvelleDemandScreen({super.key});

  @override
  State<NouvelleDemandScreen> createState() => _NouvelleDemandScreenState();
}

class _NouvelleDemandScreenState extends State<NouvelleDemandScreen> {
  final _formKey = GlobalKey<FormState>();
  final _departController = TextEditingController();
  final _arriveeController = TextEditingController();
  final _colisController = TextEditingController();
  final _descriptionController = TextEditingController();

  String _urgence = 'normal';
  String _paiement = 'orange_money';
  bool _localisationFournie = false;
  bool _isLoading = false;
  bool _carteVisible = false;
  String? _champActif;
  List<String> _suggestions = [];

  final List<String> _adressesSuggerees = [
    'Secteur 15, Ouagadougou',
    'SIAO, Ouagadougou',
    'Patte d\'Oie, Ouagadougou',
    'Pissy, Ouagadougou',
    'Gounghin, Ouagadougou',
    'Ouaga 2000, Ouagadougou',
    'Zone du Bois, Ouagadougou',
    'Wemtenga, Ouagadougou',
    'Dassasgho, Ouagadougou',
    'Tampouy, Ouagadougou',
    'Karpala, Ouagadougou',
    'Cissin, Ouagadougou',
    'Hamdalaye, Ouagadougou',
    'Zogona, Ouagadougou',
    'Bilbalogho, Ouagadougou',
  ];

  double get _distanceEstimee {
    if (_departController.text.isEmpty || _arriveeController.text.isEmpty)
      return 0;
    switch (_urgence) {
      case 'urgent':
        return 5.0;
      case 'normal':
        return 8.5;
      default:
        return 12.0;
    }
  }

  int get _tempsEstimeMin {
    if (_distanceEstimee == 0) return 0;
    return (_distanceEstimee * 3).round();
  }

  double get _prixEstime {
    if (_departController.text.isEmpty || _arriveeController.text.isEmpty)
      return 0;
    switch (_urgence) {
      case 'urgent':
        return 3500;
      case 'normal':
        return 2000;
      default:
        return 1500;
    }
  }

  @override
  void dispose() {
    _departController.dispose();
    _arriveeController.dispose();
    _colisController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _onAdresseChange(String value, String champ) {
    setState(() {
      _champActif = champ;
      if (value.length >= 2) {
        _suggestions = _adressesSuggerees
            .where((a) => a.toLowerCase().contains(value.toLowerCase()))
            .toList();
      } else {
        _suggestions = [];
      }
    });
  }

  void _selectionnerAdresse(String adresse) {
    setState(() {
      if (_champActif == 'depart') {
        _departController.text = adresse;
      } else {
        _arriveeController.text = adresse;
      }
      _suggestions = [];
      _champActif = null;
    });
  }

  void _validerDemande() async {
    if (!_localisationFournie) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            '⚠️ La localisation est obligatoire / Location is required',
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);
      await Future.delayed(const Duration(seconds: 2));
      setState(() => _isLoading = false);
      if (mounted) {
        showDialog(
          context: context,
          builder: (_) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: const Text(
              '✅ Demande envoyée !',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            content: const Text(
              'Votre demande a été envoyée aux livreurs disponibles.\nYour request has been sent to available drivers.',
              style: TextStyle(fontSize: 13, height: 1.5),
            ),
            actions: [
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.pop(context);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2979FF),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text('OK', style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2979FF),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Nouvelle demande / New request',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 17,
          ),
        ),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Localisation ──
              _buildSection(
                titre: 'Localisation / Location',
                icon: Icons.location_on,
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: _localisationFournie
                            ? const Color(0xFF43A047).withValues(alpha: 0.1)
                            : Colors.red.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: _localisationFournie
                              ? const Color(0xFF43A047).withValues(alpha: 0.3)
                              : Colors.red.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            _localisationFournie
                                ? Icons.check_circle_outline
                                : Icons.warning_amber_rounded,
                            color: _localisationFournie
                                ? const Color(0xFF43A047)
                                : Colors.red,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _localisationFournie
                                  ? '✅ Localisation activée / Location enabled'
                                  : '⚠️ Localisation obligatoire / Location required',
                              style: TextStyle(
                                fontSize: 12,
                                color: _localisationFournie
                                    ? const Color(0xFF43A047)
                                    : Colors.red,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () =>
                            setState(() => _localisationFournie = true),
                        icon: Icon(
                          Icons.my_location,
                          color: _localisationFournie
                              ? const Color(0xFF43A047)
                              : const Color(0xFF2979FF),
                        ),
                        label: Text(
                          _localisationFournie
                              ? 'Localisation activée / Location on'
                              : 'Activer ma localisation / Enable location',
                          style: TextStyle(
                            color: _localisationFournie
                                ? const Color(0xFF43A047)
                                : const Color(0xFF2979FF),
                            fontSize: 13,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(
                            color: _localisationFournie
                                ? const Color(0xFF43A047)
                                : const Color(0xFF2979FF),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // ── Trajet avec carte ──
              _buildSection(
                titre: 'Trajet / Route',
                icon: Icons.route,
                child: Column(
                  children: [
                    // Champ Départ
                    _buildChampAdresse(
                      controller: _departController,
                      label: 'Adresse de départ / Departure',
                      hint: 'Ex: Secteur 15, Ouagadougou',
                      icon: Icons.circle,
                      iconColor: const Color(0xFF43A047),
                      champ: 'depart',
                      validator: (v) => v == null || v.isEmpty
                          ? 'Adresse de départ requise'
                          : null,
                    ),
                    if (_champActif == 'depart' && _suggestions.isNotEmpty)
                      _buildSuggestions(),
                    const SizedBox(height: 12),

                    // Champ Arrivée
                    _buildChampAdresse(
                      controller: _arriveeController,
                      label: 'Adresse d\'arrivée / Destination',
                      hint: 'Ex: SIAO, Ouagadougou',
                      icon: Icons.location_on,
                      iconColor: const Color(0xFFE53935),
                      champ: 'arrivee',
                      validator: (v) => v == null || v.isEmpty
                          ? 'Adresse d\'arrivée requise'
                          : null,
                    ),
                    if (_champActif == 'arrivee' && _suggestions.isNotEmpty)
                      _buildSuggestions(),
                    const SizedBox(height: 12),

                    // Bouton carte
                    GestureDetector(
                      onTap: () =>
                          setState(() => _carteVisible = !_carteVisible),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(
                            0xFF2979FF,
                          ).withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: const Color(
                              0xFF2979FF,
                            ).withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.map_outlined,
                              color: Color(0xFF2979FF),
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              'Voir sur la carte / View on map',
                              style: TextStyle(
                                color: Color(0xFF2979FF),
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const Spacer(),
                            Icon(
                              _carteVisible
                                  ? Icons.keyboard_arrow_up
                                  : Icons.keyboard_arrow_down,
                              color: const Color(0xFF2979FF),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Carte simulée
                    if (_carteVisible) ...[
                      const SizedBox(height: 10),
                      Container(
                        height: 200,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          color: const Color(0xFFE3F2FD),
                        ),
                        child: Stack(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                decoration: const BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      Color(0xFFE3F2FD),
                                      Color(0xFFE8F5E9),
                                    ],
                                  ),
                                ),
                                child: CustomPaint(
                                  painter: _CartePainter(),
                                  child: Container(),
                                ),
                              ),
                            ),
                            // Point départ
                            Positioned(
                              left: 60,
                              top: 50,
                              child: Column(
                                children: [
                                  Container(
                                    width: 28,
                                    height: 28,
                                    decoration: const BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Color(0xFF43A047),
                                    ),
                                    child: const Icon(
                                      Icons.circle,
                                      color: Colors.white,
                                      size: 12,
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(4),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withValues(
                                            alpha: 0.1,
                                          ),
                                          blurRadius: 4,
                                        ),
                                      ],
                                    ),
                                    child: Text(
                                      _departController.text.isEmpty
                                          ? 'Départ'
                                          : _departController.text.split(
                                              ',',
                                            )[0],
                                      style: const TextStyle(
                                        fontSize: 9,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            // Point arrivée
                            Positioned(
                              right: 50,
                              bottom: 40,
                              child: Column(
                                children: [
                                  Container(
                                    width: 28,
                                    height: 28,
                                    decoration: const BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Color(0xFFE53935),
                                    ),
                                    child: const Icon(
                                      Icons.location_on,
                                      color: Colors.white,
                                      size: 16,
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(4),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withValues(
                                            alpha: 0.1,
                                          ),
                                          blurRadius: 4,
                                        ),
                                      ],
                                    ),
                                    child: Text(
                                      _arriveeController.text.isEmpty
                                          ? 'Arrivée'
                                          : _arriveeController.text.split(
                                              ',',
                                            )[0],
                                      style: const TextStyle(
                                        fontSize: 9,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Center(
                              child: Text(
                                '📍 Ouagadougou',
                                style: TextStyle(
                                  color: Color(0xFF1565C0),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    // Estimation distance + temps
                    if (_distanceEstimee > 0) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF5F7FA),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Row(
                                children: [
                                  Container(
                                    width: 32,
                                    height: 32,
                                    decoration: BoxDecoration(
                                      color: const Color(
                                        0xFF2979FF,
                                      ).withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Icon(
                                      Icons.route,
                                      color: Color(0xFF2979FF),
                                      size: 18,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Distance',
                                        style: TextStyle(
                                          fontSize: 10,
                                          color: Colors.grey,
                                        ),
                                      ),
                                      Text(
                                        '~$_distanceEstimee km',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13,
                                          color: Color(0xFF2979FF),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              width: 1,
                              height: 30,
                              color: Colors.grey.shade300,
                            ),
                            Expanded(
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  Container(
                                    width: 32,
                                    height: 32,
                                    decoration: BoxDecoration(
                                      color: Colors.orange.withValues(
                                        alpha: 0.1,
                                      ),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Icon(
                                      Icons.access_time,
                                      color: Colors.orange,
                                      size: 18,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Temps estimé',
                                        style: TextStyle(
                                          fontSize: 10,
                                          color: Colors.grey,
                                        ),
                                      ),
                                      Text(
                                        '~$_tempsEstimeMin min',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13,
                                          color: Colors.orange,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // ── Colis ──
              _buildSection(
                titre: 'Colis / Package',
                icon: Icons.inventory_2_outlined,
                child: Column(
                  children: [
                    _buildChamp(
                      controller: _colisController,
                      label: 'Nature du colis / Package type',
                      hint: 'Ex: Documents, Médicaments, Vêtements...',
                      icon: Icons.category_outlined,
                      iconColor: const Color(0xFF2979FF),
                      validator: (v) => v == null || v.isEmpty
                          ? 'Nature du colis requise'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    _buildChamp(
                      controller: _descriptionController,
                      label: 'Description / Description',
                      hint: 'Décrivez votre colis...',
                      icon: Icons.description_outlined,
                      iconColor: Colors.grey,
                      maxLines: 3,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // ── Urgence ──
              _buildSection(
                titre: 'Urgence / Priority',
                icon: Icons.flash_on_outlined,
                child: Column(
                  children: [
                    _buildOptionUrgence(
                      valeur: 'urgent',
                      label: '🔴 Urgent / Urgent',
                      description: 'Livraison immédiate • +1500 FCFA',
                      couleur: Colors.red,
                    ),
                    const SizedBox(height: 8),
                    _buildOptionUrgence(
                      valeur: 'normal',
                      label: '🟡 Normal / Normal',
                      description: 'Livraison dans la journée',
                      couleur: Colors.orange,
                    ),
                    const SizedBox(height: 8),
                    _buildOptionUrgence(
                      valeur: 'pas_presse',
                      label: '🟢 Pas pressé / Not urgent',
                      description: 'Livraison flexible • -500 FCFA',
                      couleur: Colors.green,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // ── Paiement ──
              _buildSection(
                titre: 'Paiement / Payment',
                icon: Icons.payments_outlined,
                child: Column(
                  children: [
                    _buildOptionPaiement(
                      valeur: 'orange_money',
                      label: 'Orange Money',
                      icon: Icons.phone_android,
                      couleur: Colors.orange,
                    ),
                    const SizedBox(height: 8),
                    _buildOptionPaiement(
                      valeur: 'moov_money',
                      label: 'Moov Money',
                      icon: Icons.phone_android,
                      couleur: Colors.blue,
                    ),
                    const SizedBox(height: 8),
                    _buildOptionPaiement(
                      valeur: 'carte',
                      label: 'Carte bancaire / Bank card',
                      icon: Icons.credit_card,
                      couleur: const Color(0xFF1A1A2E),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // ── Estimation prix + temps ──
              if (_prixEstime > 0)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF2979FF), Color(0xFF1565C0)],
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Prix estimé / Price',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 11,
                              ),
                            ),
                            Text(
                              '${_prixEstime.toInt()} FCFA',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 22,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(width: 1, height: 40, color: Colors.white30),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Temps estimé / Time',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 11,
                              ),
                            ),
                            Text(
                              '~$_tempsEstimeMin min',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 22,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 24),

              // ── Bouton valider ──
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _validerDemande,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2979FF),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 0,
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          '🚀 Envoyer la demande / Send request',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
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

  Widget _buildSuggestions() {
    return Container(
      margin: const EdgeInsets.only(top: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: _suggestions
            .take(5)
            .map(
              (adresse) => GestureDetector(
                onTap: () => _selectionnerAdresse(adresse),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: Colors.grey.shade100, width: 1),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        size: 16,
                        color: Color(0xFF2979FF),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          adresse,
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
            .toList(),
      ),
    );
  }

  Widget _buildChampAdresse({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    required Color iconColor,
    required String champ,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 14, color: iconColor),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: Colors.grey,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          validator: validator,
          onChanged: (v) => _onAdresseChange(v, champ),
          style: const TextStyle(fontSize: 14, color: Color(0xFF1A1A2E)),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: Color(0xFFD1D5DB), fontSize: 13),
            suffixIcon: const Icon(Icons.search, color: Colors.grey, size: 18),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
            filled: true,
            fillColor: const Color(0xFFF5F7FA),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: Color(0xFFE5E7EB), width: 1),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(
                color: Color(0xFF2979FF),
                width: 1.5,
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: Colors.red, width: 1),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: Colors.red, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSection({
    required String titre,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: const Color(0xFF2979FF), size: 18),
              const SizedBox(width: 8),
              Text(
                titre,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: Color(0xFF1A1A2E),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  Widget _buildChamp({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    required Color iconColor,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 14, color: iconColor),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: Colors.grey,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          validator: validator,
          onChanged: (_) => setState(() {}),
          style: const TextStyle(fontSize: 14, color: Color(0xFF1A1A2E)),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: Color(0xFFD1D5DB), fontSize: 13),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
            filled: true,
            fillColor: const Color(0xFFF5F7FA),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: Color(0xFFE5E7EB), width: 1),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(
                color: Color(0xFF2979FF),
                width: 1.5,
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: Colors.red, width: 1),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: Colors.red, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOptionUrgence({
    required String valeur,
    required String label,
    required String description,
    required Color couleur,
  }) {
    final bool selected = _urgence == valeur;
    return GestureDetector(
      onTap: () => setState(() => _urgence = valeur),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: selected
              ? couleur.withValues(alpha: 0.08)
              : const Color(0xFFF5F7FA),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? couleur : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                    color: selected ? couleur : const Color(0xFF1A1A2E),
                  ),
                ),
                Text(
                  description,
                  style: const TextStyle(fontSize: 11, color: Colors.grey),
                ),
              ],
            ),
            const Spacer(),
            if (selected) Icon(Icons.check_circle, color: couleur, size: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildOptionPaiement({
    required String valeur,
    required String label,
    required IconData icon,
    required Color couleur,
  }) {
    final bool selected = _paiement == valeur;
    return GestureDetector(
      onTap: () => setState(() => _paiement = valeur),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: selected
              ? const Color(0xFF2979FF).withValues(alpha: 0.08)
              : const Color(0xFFF5F7FA),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? const Color(0xFF2979FF) : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: couleur, size: 22),
            const SizedBox(width: 12),
            Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
                color: selected
                    ? const Color(0xFF2979FF)
                    : const Color(0xFF1A1A2E),
              ),
            ),
            const Spacer(),
            if (selected)
              const Icon(
                Icons.check_circle,
                color: Color(0xFF2979FF),
                size: 20,
              ),
          ],
        ),
      ),
    );
  }
}

class _CartePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paintRue = Paint()
      ..color = Colors.white.withValues(alpha: 0.6)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final paintRoute = Paint()
      ..color = const Color(0xFF2979FF).withValues(alpha: 0.6)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    for (double y = 30; y < size.height; y += 40) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paintRue);
    }
    for (double x = 30; x < size.width; x += 50) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paintRue);
    }

    final path = Path();
    path.moveTo(75, 65);
    path.cubicTo(
      size.width * 0.3,
      size.height * 0.3,
      size.width * 0.6,
      size.height * 0.5,
      size.width - 65,
      size.height - 55,
    );
    canvas.drawPath(path, paintRoute);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
