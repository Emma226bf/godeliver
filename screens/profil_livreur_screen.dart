import 'package:flutter/material.dart';
import 'login_screen.dart';
import 'home_acheteur_screen.dart';
import 'home_vendeur_screen.dart';
import 'chekete/stats_livreur_screen.dart';

class ProfilLivreurScreen extends StatefulWidget {
  const ProfilLivreurScreen({super.key});

  @override
  State<ProfilLivreurScreen> createState() => _ProfilLivreurScreenState();
}

class _ProfilLivreurScreenState extends State<ProfilLivreurScreen> {
  bool _notificationsEnabled = true;
  String _selectedLanguage = 'Français';
  String _selectedTheme = 'Clair';
  bool _isAvailable = true;
  String _periodeGains = 'Semaine';

  // ── Informations du livreur ──
  late TextEditingController _nomController;
  late TextEditingController _telephoneController;
  late TextEditingController _emailController;
  late TextEditingController _quartierController;
  String _methodePaiement = 'Orange Money';

  // ── Vérification des documents ──
  int _etapeVerification = 1; // 1: Infos perso, 2: Pièce d'identité, 3: Coordonnées bancaires
  bool _infoPersoVerifiee = true;
  bool _pieceIdentiteVerifiee = false;
  bool _coordBancairesVerifiees = false;
  
  late TextEditingController _numeroIdentiteController;
  late TextEditingController _dateExpirationController;
  late TextEditingController _nomBanqueController;
  late TextEditingController _numeroCTPController;
  late TextEditingController _nomTitulairesController;

  String _nomLivreur = 'Sawadogo Oumar';
  String _telephoneLivreur = '+226 76 45 23 10';
  String _emailLivreur = 'sawadogo.oumar@mail.com';
  String _quartierLivreur = 'Pissy, Ouagadougou';

  static const Color _blue = Color(0xFF2979FF);

  @override
  void initState() {
    super.initState();
    _nomController = TextEditingController(text: _nomLivreur);
    _telephoneController = TextEditingController(text: _telephoneLivreur);
    _emailController = TextEditingController(text: _emailLivreur);
    _quartierController = TextEditingController(text: _quartierLivreur);
    
    _numeroIdentiteController = TextEditingController();
    _dateExpirationController = TextEditingController();
    _nomBanqueController = TextEditingController();
    _numeroCTPController = TextEditingController();
    _nomTitulairesController = TextEditingController();
  }

  @override
  void dispose() {
    _nomController.dispose();
    _telephoneController.dispose();
    _emailController.dispose();
    _quartierController.dispose();
    
    _numeroIdentiteController.dispose();
    _dateExpirationController.dispose();
    _nomBanqueController.dispose();
    _numeroCTPController.dispose();
    _nomTitulairesController.dispose();
    super.dispose();
  }

  final Map<String, List<Map<String, dynamic>>> _donneesGains = {
    'Semaine': [
      {'label': 'Lun', 'valeur': 2500},
      {'label': 'Mar', 'valeur': 4000},
      {'label': 'Mer', 'valeur': 1500},
      {'label': 'Jeu', 'valeur': 5000},
      {'label': 'Ven', 'valeur': 3500},
      {'label': 'Sam', 'valeur': 6000},
      {'label': 'Dim', 'valeur': 2000},
    ],
    'Mois': [
      {'label': 'S1', 'valeur': 18000},
      {'label': 'S2', 'valeur': 22000},
      {'label': 'S3', 'valeur': 15000},
      {'label': 'S4', 'valeur': 28000},
    ],
    'Année': [
      {'label': 'Jan', 'valeur': 55000},
      {'label': 'Fév', 'valeur': 48000},
      {'label': 'Mar', 'valeur': 72000},
      {'label': 'Avr', 'valeur': 63000},
      {'label': 'Mai', 'valeur': 85000},
      {'label': 'Jun', 'valeur': 70000},
    ],
  };

  Map<String, dynamic> get _badgeNiveau {
    const int livraisons = 47;
    if (livraisons >= 100) {
      return {
        'label': 'Expert',
        'icon': Icons.military_tech,
        'couleur': const Color(0xFFFFD700),
        'description': '100+ livraisons',
        'progression': 1.0,
        'prochainNiveau': null,
        'restant': 0,
      };
    } else if (livraisons >= 50) {
      return {
        'label': 'Confirmé',
        'icon': Icons.verified,
        'couleur': const Color(0xFF2979FF),
        'description': '50+ livraisons',
        'progression': livraisons / 100.0,
        'prochainNiveau': 'Expert',
        'restant': 100 - livraisons,
      };
    } else {
      return {
        'label': 'Débutant',
        'icon': Icons.star_outline,
        'couleur': const Color(0xFF43A047),
        'description': 'Moins de 50 livraisons',
        'progression': livraisons / 50.0,
        'prochainNiveau': 'Confirmé',
        'restant': 50 - livraisons,
      };
    }
  }

  // ─── Bottom sheet : changer de compte ─────────────────────────
  void _ouvrirModifierProfil() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.75,
        maxChildSize: 0.95,
        minChildSize: 0.6,
        builder: (_, scrollController) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: ListView(
            controller: scrollController,
            children: [
              // ── Header ──
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Modifier vos informations',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A1A2E),
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Mettez à jour vos données personnelles',
                style: TextStyle(fontSize: 13, color: Colors.grey),
              ),
              const SizedBox(height: 24),

              // ── Champ Nom ──
              _buildTextField(
                label: 'Nom complet',
                controller: _nomController,
                icon: Icons.person_outline,
                hint: 'Votre nom complet',
              ),
              const SizedBox(height: 16),

              // ── Champ Téléphone ──
              _buildTextField(
                label: 'Téléphone',
                controller: _telephoneController,
                icon: Icons.phone_outlined,
                hint: '+226 XX XX XX XX',
              ),
              const SizedBox(height: 16),

              // ── Champ Email ──
              _buildTextField(
                label: 'Email',
                controller: _emailController,
                icon: Icons.email_outlined,
                hint: 'votre@email.com',
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 16),

              // ── Champ Quartier ──
              _buildTextField(
                label: 'Quartier / Adresse',
                controller: _quartierController,
                icon: Icons.location_on_outlined,
                hint: 'Votre quartier',
              ),
              const SizedBox(height: 16),

              // ── Méthode de paiement ──
              const Text(
                'Méthode de paiement',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1A1A2E),
                ),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade300),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: DropdownButton<String>(
                  value: _methodePaiement,
                  isExpanded: true,
                  underline: const SizedBox(),
                  items: [
                    'Orange Money',
                    'Moov Money',
                    'Carte bancaire',
                    'Compte bancaire'
                  ]
                      .map((e) =>
                          DropdownMenuItem(value: e, child: Text(e)))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setState(() => _methodePaiement = val);
                    }
                  },
                ),
              ),
              const SizedBox(height: 24),

              // ── Boutons d'action ──
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.grey),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      child: const Text(
                        'Annuler',
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        setState(() {
                          _nomLivreur = _nomController.text;
                          _telephoneLivreur = _telephoneController.text;
                          _emailLivreur = _emailController.text;
                          _quartierLivreur = _quartierController.text;
                        });
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              '✓ Informations mises à jour avec succès',
                            ),
                            backgroundColor: Color(0xFF43A047),
                            duration: Duration(seconds: 2),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _blue,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      child: const Text(
                        'Enregistrer',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    required String hint,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Color(0xFF1A1A2E),
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          decoration: InputDecoration(
            prefixIcon: Icon(icon, color: _blue, size: 20),
            hintText: hint,
            hintStyle: const TextStyle(color: Colors.grey),
            filled: true,
            fillColor: const Color(0xFFF5F7FA),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide.none,
            ),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          ),
        ),
      ],
    );
  }

  // ─── Bottom sheet : changer de compte ─────────────────────────
  void _ouvrirChangerCompte() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text('Changer de compte',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1A1A2E))),
            const SizedBox(height: 6),
            const Text('Sélectionnez le type de compte',
                style: TextStyle(fontSize: 13, color: Colors.grey)),
            const SizedBox(height: 20),

            // ── Acheteur ──
            _ligneCompte(
              icone: Icons.shopping_bag_outlined,
              label: 'Acheteur',
              description: 'Parcourir et acheter des produits',
              actif: false,
              onTap: () {
                Navigator.pop(context);
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const HomeAcheteurScreen()),
                );
              },
            ),
            const SizedBox(height: 10),

            // ── Livreur (actif) ──
            _ligneCompte(
              icone: Icons.delivery_dining,
              label: 'Livreur',
              description: 'Effectuer des livraisons',
              actif: true,
              onTap: () => Navigator.pop(context),
            ),
            const SizedBox(height: 10),

            // ── Vendeur ──
            _ligneCompte(
              icone: Icons.store_outlined,
              label: 'Vendeur',
              description: 'Gérer votre boutique',
              actif: false,
              onTap: () {
                Navigator.pop(context);
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const HomeVendeurScreen()),
                );
              },
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _ligneCompte({
    required IconData icone,
    required String label,
    required String description,
    required bool actif,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: actif ? _blue.withOpacity(0.08) : Colors.grey.shade50,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: actif ? _blue : Colors.grey.shade200,
            width: actif ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: actif
                    ? _blue.withOpacity(0.15)
                    : Colors.grey.shade100,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icone,
                  color: actif ? _blue : Colors.grey, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: actif ? _blue : const Color(0xFF1A1A2E))),
                  Text(description,
                      style: const TextStyle(
                          fontSize: 12, color: Colors.grey)),
                ],
              ),
            ),
            if (actif)
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: _blue,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text('Actif',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold)),
              )
            else
              const Icon(Icons.arrow_forward_ios_rounded,
                  size: 14, color: Colors.grey),
          ],
        ),
      ),
    );
  }

  // ─── Vérification des documents ─────────────────────────
  void _ouvrirVerificationDocuments() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.8,
        maxChildSize: 0.95,
        minChildSize: 0.6,
        builder: (_, scrollController) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: ListView(
            controller: scrollController,
            children: [
              // ── Header ──
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Vérification d\'identité',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A1A2E),
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Complétez votre vérification en 3 étapes',
                style: TextStyle(fontSize: 13, color: Colors.grey),
              ),
              const SizedBox(height: 24),

              // ── Indicateur de progression ──
              _buildIndicateurEtapes(),
              const SizedBox(height: 24),

              // ── Contenu selon l'étape ──
              if (_etapeVerification == 1) 
                _buildEtapeInformationsPersonnelles()
              else if (_etapeVerification == 2)
                _buildEtapePieceIdentite()
              else
                _buildEtapeCoordonneesBancaires(),

              const SizedBox(height: 24),

              // ── Boutons de navigation ──
              Row(
                children: [
                  if (_etapeVerification > 1)
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          setState(() => _etapeVerification--);
                        },
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Colors.grey),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        child: const Text(
                          'Précédent',
                          style: TextStyle(color: Colors.grey),
                        ),
                      ),
                    ),
                  if (_etapeVerification > 1) const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        if (_etapeVerification < 3) {
                          setState(() => _etapeVerification++);
                        } else {
                          // Finaliser la vérification
                          setState(() {
                            _infoPersoVerifiee = true;
                            _pieceIdentiteVerifiee = true;
                            _coordBancairesVerifiees = true;
                          });
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                '✓ Vérification complète avec succès',
                              ),
                              backgroundColor: Color(0xFF43A047),
                              duration: Duration(seconds: 2),
                            ),
                          );
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _blue,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      child: Text(
                        _etapeVerification < 3 ? 'Suivant' : 'Finaliser',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildIndicateurEtapes() {
    return Column(
      children: [
        Row(
          children: [
            // Étape 1
            _buildEtapeIndicateur(
              numero: 1,
              titre: 'Infos perso',
              completee: _infoPersoVerifiee,
              active: _etapeVerification == 1,
            ),
            Expanded(
              child: Container(
                height: 2,
                color: _infoPersoVerifiee ? _blue : Colors.grey.shade200,
              ),
            ),
            // Étape 2
            _buildEtapeIndicateur(
              numero: 2,
              titre: 'Pièce ID',
              completee: _pieceIdentiteVerifiee,
              active: _etapeVerification == 2,
            ),
            Expanded(
              child: Container(
                height: 2,
                color: _pieceIdentiteVerifiee ? _blue : Colors.grey.shade200,
              ),
            ),
            // Étape 3
            _buildEtapeIndicateur(
              numero: 3,
              titre: 'Coord. bancaires',
              completee: _coordBancairesVerifiees,
              active: _etapeVerification == 3,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildEtapeIndicateur({
    required int numero,
    required String titre,
    required bool completee,
    required bool active,
  }) {
    return Column(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: completee ? _blue : (active ? _blue : Colors.grey.shade200),
            border: Border.all(
              color: active ? _blue : Colors.transparent,
              width: 2,
            ),
          ),
          child: Center(
            child: completee
                ? const Icon(Icons.check, color: Colors.white, size: 20)
                : Text(
                    '$numero',
                    style: TextStyle(
                      color: (completee || active) ? Colors.white : Colors.grey,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          titre,
          style: TextStyle(
            fontSize: 10,
            color: active ? _blue : Colors.grey,
            fontWeight: active ? FontWeight.bold : FontWeight.normal,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildEtapeInformationsPersonnelles() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Vérification de vos informations personnelles',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1A1A2E),
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFF43A047).withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFF43A047).withOpacity(0.3)),
          ),
          child: Row(
            children: [
              Icon(Icons.check_circle, color: const Color(0xFF43A047), size: 20),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Vos informations personnelles sont vérifiées',
                  style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFF43A047),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _buildInformationDetailRow(
          label: 'Nom complet',
          value: _nomLivreur,
        ),
        const SizedBox(height: 12),
        _buildInformationDetailRow(
          label: 'Téléphone',
          value: _telephoneLivreur,
        ),
        const SizedBox(height: 12),
        _buildInformationDetailRow(
          label: 'Email',
          value: _emailLivreur,
        ),
        const SizedBox(height: 12),
        _buildInformationDetailRow(
          label: 'Adresse',
          value: _quartierLivreur,
        ),
      ],
    );
  }

  Widget _buildEtapePieceIdentite() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Uploadez votre pièce d\'identité',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1A1A2E),
          ),
        ),
        const SizedBox(height: 16),
        _buildTextField(
          label: 'Type de document',
          controller: TextEditingController(text: 'Carte nationale d\'identité'),
          icon: Icons.badge_outlined,
          hint: 'Sélectionnez un type',
        ),
        const SizedBox(height: 14),
        _buildTextField(
          label: 'Numéro du document',
          controller: _numeroIdentiteController,
          icon: Icons.numbers,
          hint: 'Ex: 12345678',
        ),
        const SizedBox(height: 14),
        _buildTextField(
          label: 'Date d\'expiration',
          controller: _dateExpirationController,
          icon: Icons.calendar_today,
          hint: 'JJ/MM/AAAA',
        ),
        const SizedBox(height: 16),
        const Text(
          'Photos du document',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1A1A2E),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: GestureDetector(
                onTap: () {},
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade300, width: 2),
                    borderRadius: BorderRadius.circular(12),
                    color: Colors.grey.shade50,
                  ),
                  child: Column(
                    children: [
                      Icon(Icons.add_photo_alternate_outlined,
                          color: Colors.grey.shade400, size: 32),
                      const SizedBox(height: 8),
                      const Text(
                        'Recto',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: GestureDetector(
                onTap: () {},
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade300, width: 2),
                    borderRadius: BorderRadius.circular(12),
                    color: Colors.grey.shade50,
                  ),
                  child: Column(
                    children: [
                      Icon(Icons.add_photo_alternate_outlined,
                          color: Colors.grey.shade400, size: 32),
                      const SizedBox(height: 8),
                      const Text(
                        'Verso',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildEtapeCoordonneesBancaires() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Vos coordonnées bancaires',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1A1A2E),
          ),
        ),
        const SizedBox(height: 16),
        _buildTextField(
          label: 'Nom de la banque',
          controller: _nomBanqueController,
          icon: Icons.account_balance_outlined,
          hint: 'Ex: Banque A',
        ),
        const SizedBox(height: 14),
        _buildTextField(
          label: 'Numéro de compte (CTP)',
          controller: _numeroCTPController,
          icon: Icons.credit_card_outlined,
          hint: 'Ex: 12345678901234',
        ),
        const SizedBox(height: 14),
        _buildTextField(
          label: 'Nom du titulaire',
          controller: _nomTitulairesController,
          icon: Icons.person_outline,
          hint: 'Nom du propriétaire du compte',
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.blue.shade50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.blue.shade100),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.info_outlined, color: _blue, size: 18),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Assurez-vous que vos informations bancaires sont correctes. Elles seront utilisées pour vos virements de gains.',
                  style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFF1A1A2E),
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildInformationDetailRow({
    required String label,
    required String value,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            color: Colors.grey,
            fontWeight: FontWeight.w500,
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1A1A2E),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final badge = _badgeNiveau;
    final donnees = _donneesGains[_periodeGains]!;
    final maxVal = donnees
        .map((d) => d['valeur'] as int)
        .reduce((a, b) => a > b ? a : b);
    final totalGains = donnees
        .map((d) => d['valeur'] as int)
        .reduce((a, b) => a + b);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        child: Column(
          children: [
            // ── Photo de couverture + profil ──
            Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.bottomCenter,
              children: [
                Container(
                  height: 180,
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF2979FF), Color(0xFF1565C0)],
                    ),
                  ),
                  child: Stack(
                    children: [
                      Positioned(
                        top: -20, right: -20,
                        child: Container(
                          width: 120, height: 120,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withOpacity(0.1),
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: -10, left: 20,
                        child: Container(
                          width: 80, height: 80,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withOpacity(0.08),
                          ),
                        ),
                      ),
                      // ── Bouton Changer de compte ──
                      Positioned(
                        top: 12, right: 12,
                        child: GestureDetector(
                          onTap: _ouvrirChangerCompte,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                  color: Colors.white.withOpacity(0.4)),
                            ),
                            child: const Row(
                              children: [
                                Icon(Icons.swap_horiz_rounded,
                                    color: Colors.white, size: 14),
                                SizedBox(width: 4),
                                Text('Changer',
                                    style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600)),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  bottom: -45,
                  child: Stack(
                    children: [
                      Container(
                        width: 90, height: 90,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 3),
                          color: const Color(0xFFE0E0E0),
                        ),
                        child: const CircleAvatar(
                          backgroundColor: Color(0xFFE0E0E0),
                          child: Icon(Icons.person,
                              size: 50, color: Colors.grey),
                        ),
                      ),
                      Positioned(
                        bottom: 0, right: 0,
                        child: Container(
                          width: 28, height: 28,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: Color(0xFF2979FF),
                          ),
                          child: const Icon(Icons.camera_alt,
                              color: Colors.white, size: 16),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 55),

            // ── Nom + email ──
            Text(_nomLivreur,
                style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1A1A2E))),
            const SizedBox(height: 4),
            Text(_emailLivreur,
                style: const TextStyle(fontSize: 13, color: Colors.grey)),
            const SizedBox(height: 12),

            OutlinedButton(
              onPressed: _ouvrirModifierProfil,
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Color(0xFF2979FF)),
                foregroundColor: const Color(0xFF2979FF),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20)),
                padding: const EdgeInsets.symmetric(
                    horizontal: 24, vertical: 8),
              ),
              child: const Text('Modifier profil',
                  style: TextStyle(fontWeight: FontWeight.w600)),
            ),

            const SizedBox(height: 20),

            // ── Badge de niveau ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [
                    (badge['couleur'] as Color).withOpacity(0.15),
                    (badge['couleur'] as Color).withOpacity(0.05),
                  ]),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                      color: (badge['couleur'] as Color).withOpacity(0.3)),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 50, height: 50,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: badge['couleur'] as Color,
                          ),
                          child: Icon(badge['icon'] as IconData,
                              color: Colors.white, size: 26),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Niveau : ${badge['label']}',
                                  style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                      color: badge['couleur'] as Color)),
                              Text(badge['description'] as String,
                                  style: const TextStyle(
                                      fontSize: 12, color: Colors.grey)),
                              if (badge['prochainNiveau'] != null)
                                Text(
                                  'Encore ${badge['restant']} livraisons pour ${badge['prochainNiveau']}',
                                  style: TextStyle(
                                      fontSize: 11,
                                      color: badge['couleur'] as Color,
                                      fontWeight: FontWeight.w500),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Débutant',
                                style: TextStyle(
                                    fontSize: 10, color: Colors.grey)),
                            if (badge['prochainNiveau'] != null)
                              Text(badge['prochainNiveau'] as String,
                                  style: const TextStyle(
                                      fontSize: 10, color: Colors.grey)),
                          ],
                        ),
                        const SizedBox(height: 4),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: LinearProgressIndicator(
                            value: badge['progression'] as double,
                            backgroundColor: Colors.grey.shade200,
                            color: badge['couleur'] as Color,
                            minHeight: 8,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // ── Informations personnelles ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF5F7FA),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'INFORMATIONS PERSONNELLES',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildInformationRow(
                      icon: Icons.person_outline,
                      label: 'Nom complet',
                      value: _nomLivreur,
                    ),
                    const SizedBox(height: 14),
                    _buildInformationRow(
                      icon: Icons.phone_outlined,
                      label: 'Téléphone',
                      value: _telephoneLivreur,
                    ),
                    const SizedBox(height: 14),
                    _buildInformationRow(
                      icon: Icons.email_outlined,
                      label: 'Email',
                      value: _emailLivreur,
                    ),
                    const SizedBox(height: 14),
                    _buildInformationRow(
                      icon: Icons.location_on_outlined,
                      label: 'Quartier',
                      value: _quartierLivreur,
                    ),
                    const SizedBox(height: 14),
                    _buildInformationRow(
                      icon: Icons.payment_outlined,
                      label: 'Paiement',
                      value: _methodePaiement,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // ── Stats livreur ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF5F7FA),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildStat('47', 'Livraisons', Icons.delivery_dining),
                    _buildDivider(),
                    _buildStat('4.8 ⭐', 'Note', Icons.star_rounded),
                    _buildDivider(),
                    _buildStat('320 km', 'Distance', Icons.route),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // ── Graphique gains ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF5F7FA),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.bar_chart, color: _blue, size: 20),
                        const SizedBox(width: 8),
                        const Text('Gains / Earnings',
                            style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                                color: Color(0xFF1A1A2E))),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: _blue.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            'Total: ${(totalGains / 1000).toStringAsFixed(0)}K F',
                            style: const TextStyle(
                                color: _blue,
                                fontSize: 11,
                                fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: ['Semaine', 'Mois', 'Année']
                          .map((p) => GestureDetector(
                                onTap: () =>
                                    setState(() => _periodeGains = p),
                                child: Container(
                                  margin: const EdgeInsets.only(right: 8),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: _periodeGains == p
                                        ? _blue
                                        : Colors.white,
                                    borderRadius:
                                        BorderRadius.circular(20),
                                  ),
                                  child: Text(p,
                                      style: TextStyle(
                                          color: _periodeGains == p
                                              ? Colors.white
                                              : Colors.grey,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600)),
                                ),
                              ))
                          .toList(),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 120,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: donnees.map((d) {
                          final hauteur =
                              (d['valeur'] as int) / maxVal * 100;
                          return Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Text(
                                  '${((d['valeur'] as int) / 1000).toStringAsFixed(0)}K',
                                  style: const TextStyle(
                                      fontSize: 8,
                                      color: _blue,
                                      fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 2),
                                Container(
                                  height: hauteur,
                                  margin: const EdgeInsets.symmetric(
                                      horizontal: 3),
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Color(0xFF2979FF),
                                        Color(0xFF90CAF9),
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(d['label'],
                                    style: const TextStyle(
                                        fontSize: 9, color: Colors.grey)),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // ── Disponibilité ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF5F7FA),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 10, height: 10,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _isAvailable
                            ? const Color(0xFF43A047)
                            : Colors.red,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _isAvailable ? 'Disponible' : 'Occupé',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: _isAvailable
                              ? const Color(0xFF43A047)
                              : Colors.red,
                        ),
                      ),
                    ),
                    Switch(
                      value: _isAvailable,
                      onChanged: (val) =>
                          setState(() => _isAvailable = val),
                      activeColor: const Color(0xFF43A047),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            _buildSection(title: 'Paiement', items: [
              _buildMenuItem(
                icon: Icons.account_balance_wallet_outlined,
                label: 'Solde',
                trailing: const Text('7 500 FCFA',
                    style: TextStyle(
                        color: _blue, fontWeight: FontWeight.bold)),
              ),
              _buildMenuItem(
                icon: Icons.history,
                label: 'Historique paiements',
                onTap: () => Navigator.push(context,
                    MaterialPageRoute(
                        builder: (_) => const StatsLivreurScreen())),
              ),
              _buildMenuItem(
                  icon: Icons.credit_card,
                  label: 'Méthodes de paiement'),
            ]),

            const SizedBox(height: 12),

            _buildSection(title: 'Paramètres', items: [
              _buildMenuItem(
                icon: Icons.language,
                label: 'Langue',
                trailing: DropdownButton<String>(
                  value: _selectedLanguage,
                  underline: const SizedBox(),
                  style: const TextStyle(color: Colors.grey, fontSize: 13),
                  items: ['Français', 'English']
                      .map((e) =>
                          DropdownMenuItem(value: e, child: Text(e)))
                      .toList(),
                  onChanged: (val) =>
                      setState(() => _selectedLanguage = val!),
                ),
              ),
              _buildMenuItem(
                icon: Icons.palette_outlined,
                label: 'Thème',
                trailing: DropdownButton<String>(
                  value: _selectedTheme,
                  underline: const SizedBox(),
                  style: const TextStyle(color: Colors.grey, fontSize: 13),
                  items: ['Clair', 'Sombre']
                      .map((e) =>
                          DropdownMenuItem(value: e, child: Text(e)))
                      .toList(),
                  onChanged: (val) =>
                      setState(() => _selectedTheme = val!),
                ),
              ),
              _buildMenuItem(
                icon: Icons.notifications_outlined,
                label: 'Notifications',
                trailing: Switch(
                  value: _notificationsEnabled,
                  onChanged: (val) =>
                      setState(() => _notificationsEnabled = val),
                  activeColor: _blue,
                ),
              ),
              _buildMenuItem(
                  icon: Icons.headset_mic_outlined,
                  label: 'Contact support'),
            ]),

            const SizedBox(height: 12),

            _buildSection(title: 'Gestion livreur', items: [
              _buildMenuItem(
                  icon: Icons.map_outlined, label: 'Zone de livraison'),
              _buildMenuItem(
                  icon: Icons.directions_bike_outlined, label: 'Mon engin'),
              _buildMenuItem(
                  icon: Icons.badge_outlined, 
                  label: 'Mes documents',
                  onTap: _ouvrirVerificationDocuments),
              _buildMenuItem(
                icon: Icons.query_stats_rounded,
                label: 'Mes statistiques',
                onTap: () => Navigator.push(context,
                    MaterialPageRoute(
                        builder: (_) => const StatsLivreurScreen())),
              ),
            ]),

            const SizedBox(height: 12),

            // ── Déconnexion ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(
                          builder: (_) => const LoginScreen()),
                      (route) => false,
                    );
                  },
                  icon: const Icon(Icons.logout, color: Colors.red),
                  label: const Text('Déconnexion',
                      style: TextStyle(color: Colors.red)),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Colors.red),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildStat(String value, String label, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: _blue, size: 22),
        const SizedBox(height: 6),
        Text(value,
            style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
                color: Color(0xFF1A1A2E))),
        const SizedBox(height: 2),
        Text(label,
            style: const TextStyle(fontSize: 11, color: Colors.grey)),
      ],
    );
  }

  Widget _buildDivider() {
    return Container(width: 1, height: 40, color: Colors.grey.shade300);
  }

  Widget _buildSection(
      {required String title, required List<Widget> items}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFFF5F7FA),
          borderRadius: BorderRadius.circular(16),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: Color(0xFF1A1A2E))),
            const SizedBox(height: 12),
            ...items,
          ],
        ),
      ),
    );
  }

  Widget _buildMenuItem({
    required IconData icon,
    required String label,
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Row(
          children: [
            Icon(icon, size: 20, color: const Color(0xFF555555)),
            const SizedBox(width: 12),
            Expanded(
              child: Text(label,
                  style: const TextStyle(
                      fontSize: 14, color: Color(0xFF1A1A2E))),
            ),
            trailing ??
                const Icon(Icons.chevron_right,
                    color: Colors.grey, size: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildInformationRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: _blue.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: _blue, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  color: Colors.grey,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A1A2E),
                ),
              ),
            ],
          ),
        ),
        GestureDetector(
          onTap: _ouvrirModifierProfil,
          child: OutlinedButton.icon(
            onPressed: _ouvrirModifierProfil,
            icon: const Icon(Icons.edit_outlined, size: 16),
            label: const Text('Modifier'),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: Color(0xFF2979FF), width: 1.5),
              foregroundColor: const Color(0xFF2979FF),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
