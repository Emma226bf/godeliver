import 'package:flutter/material.dart';
import 'login_screen.dart';
import 'inscription_livreur_screen.dart';
import 'inscription_vendeur_screen.dart';
import '../email_confirmation_screen.dart';
import '../../widgets/Politique _de_confidentialité.dart';
import '../../utils/responsive_utils.dart';

enum UserRole { acheteur, clientVendeur, livreur }

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _acceptTerms = false;
  UserRole _selectedRole = UserRole.acheteur;

  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fadeAnim = CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.15),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _animController, curve: Curves.easeOut));
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _handleRegister() {
    if (!_acceptTerms) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.privacy_tip_outlined, color: Colors.white, size: 20),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Veuillez accepter la politique de confidentialité pour continuer.',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          margin: const EdgeInsets.all(16),
        ),
      );
      return;
    }

    if (_formKey.currentState!.validate()) {
      // ──────────────────────────────────────────────────────────────
      // IMPORTANT : on NE crée PAS encore le compte dans Supabase ici.
      // Les données sont transmises à l'écran suivant qui appellera
      // signUp() uniquement lorsque TOUTES les étapes seront terminées.
      // ──────────────────────────────────────────────────────────────
      final email     = _emailController.text.trim();
      final password  = _passwordController.text.trim();
      final firstName = _firstNameController.text.trim();
      final lastName  = _lastNameController.text.trim();
      final phone     = _phoneController.text.trim();

      String role;
      if (_selectedRole == UserRole.livreur) {
        role = 'livreur';
      } else if (_selectedRole == UserRole.clientVendeur) {
        role = 'client_vendeur';
      } else {
        role = 'acheteur';
      }

      if (_selectedRole == UserRole.livreur) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => InscriptionLivreurScreen(
              firstName: firstName,
              lastName:  lastName,
              email:     email,
              password:  password,
              phone:     phone,
              role:      role,
            ),
          ),
        );
      } else if (_selectedRole == UserRole.clientVendeur) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => InscriptionVendeurScreen(
              firstName: firstName,
              lastName:  lastName,
              email:     email,
              password:  password,
              phone:     phone,
              role:      role,
            ),
          ),
        );
      } else {
        // Acheteur — passer les credentials à EmailConfirmationScreen
        // qui appellera signUp() avant d'afficher la page de confirmation.
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => EmailConfirmationScreen(
              email:     email,
              password:  password,
              firstName: firstName,
              lastName:  lastName,
              phone:     phone,
              role:      role,
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFEDF6FB),
              Color(0xFFE8F5F0),
              Color(0xFFF7FBFF),
              Color(0xFFEAF7F0),
            ],
            stops: [0.0, 0.35, 0.65, 1.0],
          ),
        ),
        child: SafeArea(
          child: Stack(
            children: [
              // Cercles décoratifs
              Positioned(
                top: -60,
                left: -80,
                child: _decorCircle(
                  220,
                  const Color(0xFFB2E8D5).withValues(alpha: 0.35),
                ),
              ),
              Positioned(
                bottom: -40,
                right: -60,
                child: _decorCircle(
                  180,
                  const Color(0xFFB3D9F5).withValues(alpha: 0.3),
                ),
              ),
              Positioned(
                top: 100,
                right: -50,
                child: _decorCircle(
                  130,
                  const Color(0xFFC8F0E0).withValues(alpha: 0.25),
                ),
              ),

              // Contenu principal
              Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 32,
                  ),
                  child: FadeTransition(
                    opacity: _fadeAnim,
                    child: SlideTransition(
                      position: _slideAnim,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Builder(
                            builder: (context) {
                              final screenHeight = MediaQuery.of(context).size.height;
                              final logoSize = (screenHeight * 0.17).clamp(90.0, 140.0);
                              return Image.asset(
                                'assets/logo_transparent.png',
                                width: logoSize,
                                height: logoSize,
                                fit: BoxFit.contain,
                              );
                            },
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'La livraison rapide à portée de main',
                            style: TextStyle(
                              fontSize: 13.5,
                              color: Color(0xFF6B7280),
                              letterSpacing: 0.1,
                            ),
                          ),
                          const SizedBox(height: 22),

                          // Carte formulaire
                          _buildFormCard(),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _decorCircle(double size, Color color) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(shape: BoxShape.circle, color: color),
    );
  }



  Widget _buildFormCard() {
    return Container(
      constraints: const BoxConstraints(maxWidth: 480),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.07),
            blurRadius: 30,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      padding: EdgeInsets.symmetric(
        horizontal: R.px(context, 32, min: 16, max: 40),
        vertical: R.py(context, 36, min: 20, max: 44),
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Titre
            const Center(
              child: Text(
                'Créer un compte',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF1A1A2E),
                ),
              ),
            ),
            const SizedBox(height: 4),
            const Center(
              child: Text(
                'Rejoignez GoDeliver en moins d\'une minute',
                style: TextStyle(fontSize: 13, color: Color(0xFF6B7280)),
              ),
            ),
            const SizedBox(height: 22),

            // 1. Profil d'abord : la suite de l'inscription en dépend
            _buildLabel('Vous êtes…'),
            const SizedBox(height: 10),
            _buildRoleSelector(),
            const SizedBox(height: 20),

            // Prénom & Nom côte à côte
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildLabel('Prénom'),
                      const SizedBox(height: 6),
                      _buildTextField(
                        controller: _firstNameController,
                        hint: 'Ibrahim',
                        icon: Icons.person_outline_rounded,
                        validator: (v) =>
                            v == null || v.isEmpty ? 'Requis' : null,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildLabel('Nom'),
                      const SizedBox(height: 6),
                      _buildTextField(
                        controller: _lastNameController,
                        hint: 'KOURAOGO',
                        icon: Icons.person_outline_rounded,
                        validator: (v) =>
                            v == null || v.isEmpty ? 'Requis' : null,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),

            // Téléphone
            _buildLabel('Téléphone'),
            const SizedBox(height: 6),
            _buildTextField(
              controller: _phoneController,
              hint: '+226 67 56 71 84',
              icon: Icons.phone_outlined,
              keyboardType: TextInputType.phone,
              validator: (v) => v == null || v.isEmpty ? 'Requis' : null,
            ),
            const SizedBox(height: 18),

            // Email
            _buildLabel('Email'),
            const SizedBox(height: 6),
            _buildTextField(
              controller: _emailController,
              hint: 'chekete10@gmail.com',
              icon: Icons.mail_outline_rounded,
              keyboardType: TextInputType.emailAddress,
              validator: (v) {
                if (v == null || v.isEmpty) return 'Requis';
                // Avant : extensions limitées à 4 lettres (.online, .agency refusés)
                if (!RegExp(r'^[^@\s]+@[^@\s]+\.[A-Za-z]{2,}$').hasMatch(v.trim())) {
                  return 'Email invalide';
                }
                return null;
              },
            ),
            const SizedBox(height: 18),

            // Mot de passe
            _buildLabel('Mot de passe'),
            const SizedBox(height: 6),
            _buildTextField(
              controller: _passwordController,
              hint: '8 caractères, lettres et chiffres',
              icon: Icons.lock_outline_rounded,
              obscureText: _obscurePassword,
              suffixIcon: IconButton(
                icon: Icon(
                  _obscurePassword ? Icons.visibility_off : Icons.visibility,
                  color: const Color(0xFF9CA3AF),
                  size: 20,
                ),
                onPressed: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
              ),
              validator: (v) {
                if (v == null || v.isEmpty) return 'Requis';
                // Même règle que pour « Mot de passe oublié »
                if (v.length < 8) return 'Minimum 8 caractères';
                if (!RegExp(r'[A-Za-z]').hasMatch(v) || !RegExp(r'\d').hasMatch(v)) {
                  return 'Mélangez lettres et chiffres';
                }
                return null;
              },
            ),
            const SizedBox(height: 18),

            // Carte d'acceptation de la Politique de Confidentialité
            TermsAndPrivacyTile(
              accepted: _acceptTerms,
              onChanged: (v) => setState(() => _acceptTerms = v),
            ),
            const SizedBox(height: 22),

            // Bouton S'inscrire
            SizedBox(
              width: double.infinity,
              height: 50,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF2196F3), Color(0xFF00C48C)],
                  ),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF00C48C).withValues(alpha: 0.3),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ElevatedButton(
                  onPressed: _handleRegister,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    "Créer mon compte",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),

            // Lien vers connexion
            Center(
              child: TextButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          const LoginScreen(), //const HomeAcheteurScreen() ,
                    ),
                  );
                },
                child: const Text(
                  'Déjà un compte ? Se connecter',
                  style: TextStyle(
                    color: Color(0xFF2196F3),
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRoleSelector() {
    final roles = [
      (UserRole.acheteur, Icons.shopping_bag_rounded, 'Acheteur', 'Je commande'),
      (UserRole.clientVendeur, Icons.store_rounded, 'Vendeur', 'J\'ouvre ma boutique'),
      (UserRole.livreur, Icons.delivery_dining_rounded, 'Livreur', 'Je livre et je gagne'),
    ];

    return Row(
      children: roles.map((role) {
        final isSelected = _selectedRole == role.$1;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: role.$1 == UserRole.livreur ? 0 : 8),
            child: GestureDetector(
              onTap: () => setState(() => _selectedRole = role.$1),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeInOut,
                padding: const EdgeInsets.symmetric(
                  horizontal: 6,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  gradient: isSelected
                      ? const LinearGradient(
                          colors: [Color(0xFF2196F3), Color(0xFF00C48C)],
                        )
                      : null,
                  color: isSelected ? null : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isSelected
                        ? Colors.transparent
                        : const Color(0xFFD1D5DB),
                    width: 1.2,
                  ),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: const Color(
                              0xFF2196F3,
                            ).withValues(alpha: 0.25),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ]
                      : [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.04),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      role.$2,
                      size: 24,
                      color: isSelected
                          ? Colors.white
                          : const Color(0xFF6B7280),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      role.$3,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isSelected
                            ? Colors.white
                            : const Color(0xFF374151),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      role.$4,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      style: TextStyle(
                        fontSize: 9.5,
                        height: 1.2,
                        color: isSelected
                            ? Colors.white.withValues(alpha: 0.9)
                            : const Color(0xFF9CA3AF),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 13.5,
        fontWeight: FontWeight.w500,
        color: Color(0xFF374151),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    IconData? icon,
    TextInputType keyboardType = TextInputType.text,
    bool obscureText = false,
    Widget? suffixIcon,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      obscureText: obscureText,
      validator: validator,
      style: const TextStyle(fontSize: 14, color: Color(0xFF1A1A2E)),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Color(0xFFB0B8C4), fontSize: 13),
        prefixIcon: icon == null ? null : Icon(icon, size: 19, color: const Color(0xFF9CA3AF)),
        suffixIcon: suffixIcon,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        filled: true,
        fillColor: const Color(0xFFF8FAFC),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFD1D5DB), width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF2196F3), width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFEF4444), width: 1),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFEF4444), width: 1.6),
        ),
      ),
    );
  }

}
