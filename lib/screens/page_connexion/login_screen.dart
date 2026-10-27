import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../services/supabase_service.dart';
import '../../services/notification_service.dart';
import 'register_screen.dart';
import 'mot_de_passe_oublie_screen.dart';
import 'verification_email_screen.dart';
import '../page_livreur/home_livreur_screen.dart';
import '../page_vendeur/home_vendeur_screen.dart';
import '../page_acheteur/home_acheteur_screen.dart';
import '../admin_dashboard_screen.dart';
import '../page_admin/super_admin_dashboard_screen.dart';
import '../../utils/responsive_utils.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isLoading = false;
  bool _isOAuthLoading = false;
  // Évite une double navigation : la connexion e-mail navigue elle-même, et
  // la réinitialisation du mot de passe ouvre une session temporaire.
  bool _connexionEmailEnCours = false;
  bool _reinitialisationEnCours = false;

  /// Listener pour détecter la connexion OAuth réussie via deep link
  late final subscription = SupabaseService.client.auth.onAuthStateChange
      .listen(_onAuthStateChange);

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

  /// Appelé à chaque changement d'état auth (y compris après callback OAuth)
  Future<void> _onAuthStateChange(AuthState data) async {
    if (data.event == AuthChangeEvent.signedIn && data.session != null) {
      if (!mounted || _connexionEmailEnCours || _reinitialisationEnCours) return;
      await _navigateAfterLogin();
    }
  }

  @override
  void dispose() {
    subscription.cancel();
    _animController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Widget _adminScreenFor(String adminLevel) {
    if (adminLevel == 'super_admin') {
      return const SuperAdminDashboardScreen();
    }
    return AdminDashboardScreen(adminLevel: adminLevel);
  }

  // ─── Navigation après connexion (email ou OAuth) ──────────────
  Future<void> _navigateAfterLogin() async {
    await SupabaseService.updateLastSeen();
    final email =
        SupabaseService.client.auth.currentUser?.email?.toLowerCase() ?? '';
    String? adminLevel;
    try {
      final adminRow = await SupabaseService.client
          .from('admins')
          .select('admin_level')
          .eq('email', email)
          .maybeSingle();
      adminLevel = adminRow?['admin_level'] as String?;
    } catch (e) {
      debugPrint('Vérification admin échouée: $e');
    }
    if (!mounted) return;
    if (adminLevel != null) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => _adminScreenFor(adminLevel!)),
      );
      return;
    }
    final profile = await SupabaseService.getProfile();
    if (!mounted) return;
    final role = profile?['role'] as String? ?? '';
    switch (role) {
      case 'livreur':
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const HomeLivreurScreen()),
        );
        break;
      case 'client_vendeur':
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const HomeVendeurScreen()),
        );
        break;
      default:
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const HomeAcheteurScreen()),
        );
    }
  }

  // ─── Connexion Google ─────────────────────────────────────────
  Future<void> _handleGoogleSignIn() async {
    setState(() => _isOAuthLoading = true);
    try {
      await SupabaseService.client.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: 'godeliver://login-callback',
        authScreenLaunchMode: LaunchMode.externalApplication,
      );
      // La navigation se fera via _onAuthStateChange
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur Google: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _isOAuthLoading = false);
    }
  }

  // ─── Connexion Facebook ───────────────────────────────────────
  Future<void> _handleFacebookSignIn() async {
    setState(() => _isOAuthLoading = true);
    try {
      await SupabaseService.client.auth.signInWithOAuth(
        OAuthProvider.facebook,
        redirectTo: 'godeliver://login-callback',
        authScreenLaunchMode: LaunchMode.externalApplication,
      );
      // La navigation se fera via _onAuthStateChange
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur Facebook: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _isOAuthLoading = false);
    }
  }

  // ─── Connexion ────────────────────────────────────────────────
  void _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    _connexionEmailEnCours = true;
    var relancerConnexion = false;

    try {
      await SupabaseService.signIn(
        _emailController.text.trim(),
        _passwordController.text.trim(),
      );

      await SupabaseService.updateLastSeen();

      final email = _emailController.text.trim().toLowerCase();
      String? adminLevel;

      try {
        final adminRow = await SupabaseService.client
            .from('admins')
            .select('admin_level')
            .eq('email', email)
            .maybeSingle();
        adminLevel = adminRow?['admin_level'] as String?;
      } catch (e) {
        debugPrint('Vérification admin échouée: $e');
      }

      if (!mounted) return;

      if (adminLevel != null) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => _adminScreenFor(adminLevel!)),
        );
        return;
      }

      final profile = await SupabaseService.getProfile();
      if (!mounted) return;

      // Enregistrer le token de notifications push si en attente
      try {
        await NotificationService.registerPendingToken();
      } catch (_) {}

      final role = profile?['role'] as String? ?? '';

      switch (role) {
        case 'livreur':
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const HomeLivreurScreen()),
          );
          break;
        case 'client_vendeur':
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const HomeVendeurScreen()),
          );
          break;
        default:
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const HomeAcheteurScreen()),
          );
      }
    } catch (e) {
      if (!mounted) return;
      if (_emailNonConfirme(e)) {
        // Compte créé mais jamais confirmé : on propose tout de suite de
        // saisir le code (avant : simple message, sans champ pour le code).
        relancerConnexion = await _confirmerEmail(_emailController.text.trim().toLowerCase());
      }
      // (pas de « return » ici : il sauterait la reconnexion après le finally)
      if (!relancerConnexion && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_messageErreurConnexion(e)),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      _connexionEmailEnCours = false;
      if (mounted) setState(() => _isLoading = false);
    }
    // E-mail confirmé : on termine la connexion automatiquement
    if (relancerConnexion && mounted) _handleLogin();
  }

  bool _emailNonConfirme(Object e) {
    final m = (e is AuthException ? e.message : e.toString()).toLowerCase();
    return m.contains('email not confirmed');
  }

  /// Envoie un nouveau code puis ouvre l'écran de saisie.
  /// Retourne true si l'adresse est maintenant confirmée.
  Future<bool> _confirmerEmail(String email) async {
    try {
      await SupabaseService.client.auth.resend(type: OtpType.signup, email: email);
    } catch (e) {
      // Trop rapproché d'un envoi précédent : le dernier code reçu reste valable
      debugPrint('Renvoi du code de confirmation : $e');
    }
    if (!mounted) return false;
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => VerificationEmailScreen(email: email)),
    );
    if (ok == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Adresse e-mail confirmée ✅ Connexion en cours…'),
        backgroundColor: Color(0xFF43A047),
      ));
    }
    return ok == true;
  }

  String _messageErreurConnexion(Object e) {
    final m = (e is AuthException ? e.message : e.toString()).toLowerCase();
    if (m.contains('invalid login credentials')) return 'E-mail ou mot de passe incorrect.';
    if (m.contains('email not confirmed')) {
      return 'Adresse e-mail non confirmée : saisissez le code reçu par e-mail pour activer votre compte.';
    }
    if (m.contains('network') || m.contains('socket') || m.contains('failed host lookup')) {
      return 'Pas de connexion Internet.';
    }
    return 'Connexion impossible. Réessayez.';
  }

  // ─── Mot de passe oublié ──────────────────────────────────────
  // Ouvre l'écran « code par e-mail ». Avant : un lien était envoyé, mais
  // aucun écran de l'app ne permettait de saisir le nouveau mot de passe.
  Future<void> _handleForgotPassword() async {
    _reinitialisationEnCours = true;
    final email = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => MotDePasseOublieScreen(emailInitial: _emailController.text),
      ),
    );
    _reinitialisationEnCours = false;
    if (email == null || !mounted) return;
    _emailController.text = email;
    _passwordController.clear();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Mot de passe modifié ✅ Connectez-vous avec le nouveau.'),
        backgroundColor: Color(0xFF43A047),
        duration: Duration(seconds: 5),
      ),
    );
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
              Positioned(
                top: -60,
                left: -80,
                child: _decorCircle(220, const Color(0xFFB2E8D5).withValues(alpha: 0.35)),
              ),
              Positioned(
                bottom: -40,
                right: -60,
                child: _decorCircle(180, const Color(0xFFB3D9F5).withValues(alpha: 0.3)),
              ),
              Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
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
                              final logoSize = (screenHeight * 0.27).clamp(110.0, 230.0);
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
                          const SizedBox(height: 28),
                          _buildFormCard(),
                          // Accès sans mot de passe : uniquement en développement
                          // (avant : visible dans l'app publiée, y compris « Admin »)
                          if (kDebugMode) ...[
                            const SizedBox(height: 16),
                            _buildAccesRapide(),
                          ],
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
        color: Colors.white.withValues(alpha: 0.97),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2196F3).withValues(alpha: 0.08),
            blurRadius: 32,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      padding: EdgeInsets.symmetric(
        horizontal: R.px(context, 28, min: 16, max: 36),
        vertical: R.py(context, 32, min: 20, max: 40),
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Titre ──────────────────────────────────────────
            const Center(
              child: Text(
                'Connexion',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A1A2E),
                ),
              ),
            ),
            const SizedBox(height: 6),
            const Center(
              child: Text(
                'Bienvenue ! Connectez-vous à votre compte.',
                style: TextStyle(fontSize: 12.5, color: Color(0xFF9CA3AF)),
              ),
            ),
            const SizedBox(height: 28),

            // ── Email ──────────────────────────────────────────
            _buildLabel('Adresse email'),
            const SizedBox(height: 6),
            _buildTextField(
              controller: _emailController,
              hint: 'exemple@email.com',
              prefixIcon: const Icon(Icons.email_outlined, color: Color(0xFF2196F3), size: 20),
              keyboardType: TextInputType.emailAddress,
              validator: (v) =>
                  (v == null || v.isEmpty) ? 'Veuillez saisir votre email' : null,
            ),
            const SizedBox(height: 16),

            // ── Mot de passe ───────────────────────────────────
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildLabel('Mot de passe'),
                TextButton(
                  onPressed: _handleForgotPassword,
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(0, 0),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text(
                    'Mot de passe oublié ?',
                    style: TextStyle(
                      color: Color(0xFF2196F3),
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            _buildTextField(
              controller: _passwordController,
              hint: '••••••••',
              prefixIcon: const Icon(Icons.lock_outline, color: Color(0xFF2196F3), size: 20),
              obscureText: _obscurePassword,
              suffixIcon: IconButton(
                icon: Icon(
                  _obscurePassword ? Icons.visibility_off : Icons.visibility,
                  color: const Color(0xFF9CA3AF),
                  size: 20,
                ),
                onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
              ),
              validator: (v) =>
                  (v == null || v.isEmpty) ? 'Veuillez saisir votre mot de passe' : null,
            ),
            const SizedBox(height: 24),

            // ── Bouton Se connecter ────────────────────────────
            SizedBox(
              width: double.infinity,
              height: 48,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF2196F3), Color(0xFF00C48C)],
                  ),
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF00C48C).withValues(alpha: 0.3),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _handleLogin,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Se connecter',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 15.5,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.3,
                          ),
                        ),
                ),
              ),
            ),

            const SizedBox(height: 20),

            // ── Séparateur ─────────────────────────────────────
            Row(
              children: [
                Expanded(child: Divider(color: Colors.grey.shade300)),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    'ou continuer avec',
                    style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
                  ),
                ),
                Expanded(child: Divider(color: Colors.grey.shade300)),
              ],
            ),

            const SizedBox(height: 16),

            // ── Boutons sociaux ─────────────────────────────────
            if (_isOAuthLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Center(
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              )
            else
              Row(
                children: [
                  Expanded(
                    child: _buildSocialButton(
                      icon: _googleIcon(),
                      label: 'Google',
                      onTap: _handleGoogleSignIn,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildSocialButton(
                      icon: _facebookIcon(),
                      label: 'Facebook',
                      onTap: _handleFacebookSignIn,
                    ),
                  ),
                ],
              ),

            const SizedBox(height: 20),

            // ── Lien inscription ───────────────────────────────
            Center(
              child: TextButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const RegisterScreen()),
                  );
                },
                child: const Text(
                  "Pas encore de compte ? S'inscrire",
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

  Widget _buildSocialButton({
    required Widget icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 12),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFF),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFE5E7EB), width: 1.2),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            icon,
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFF374151),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _googleIcon() {
    return Container(
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: Colors.grey.shade300),
        color: Colors.white,
      ),
      child: const Center(
        child: Text(
          'G',
          style: TextStyle(
            color: Color(0xFF4285F4),
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _facebookIcon() {
    return Container(
      width: 20,
      height: 20,
      decoration: const BoxDecoration(
        color: Color(0xFF1877F2),
        shape: BoxShape.circle,
      ),
      child: const Center(
        child: Text(
          'f',
          style: TextStyle(
            color: Colors.white,
            fontSize: 13,
            fontWeight: FontWeight.bold,
            height: 1.3,
          ),
        ),
      ),
    );
  }

  // ─── Accès rapide (mode démo) ─────────────────────────────────
  Widget _buildAccesRapide() {
    return Container(
      constraints: const BoxConstraints(maxWidth: 480),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFFCC02)),
      ),
      child: Column(
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.info_outline, size: 14, color: Color(0xFF856404)),
              SizedBox(width: 6),
              Text(
                'Mode démo — Accès rapide',
                style: TextStyle(
                  fontSize: 12,
                  color: Color(0xFF856404),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _boutonAcces('Acheteur', Icons.shopping_bag_outlined, () {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => const HomeAcheteurScreen()),
                );
              }),
              const SizedBox(width: 8),
              _boutonAcces('Livreur', Icons.delivery_dining, () {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => const HomeLivreurScreen()),
                );
              }),
              const SizedBox(width: 8),
              _boutonAcces('Vendeur', Icons.store_outlined, () {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => const HomeVendeurScreen()),
                );
              }),
              const SizedBox(width: 8),
              _boutonAcces('Admin', Icons.admin_panel_settings_outlined, () {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const SuperAdminDashboardScreen(),
                  ),
                );
              }),
            ],
          ),
        ],
      ),
    );
  }

  Widget _boutonAcces(String label, IconData icon, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: Column(
            children: [
              Icon(icon, size: 20, color: const Color(0xFF2196F3)),
              const SizedBox(height: 4),
              Text(
                label,
                style: const TextStyle(fontSize: 11, color: Color(0xFF374151)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 13.5,
        fontWeight: FontWeight.w600,
        color: Color(0xFF374151),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    Widget? prefixIcon,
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
        hintStyle: const TextStyle(color: Color(0xFFBEC3CB), fontSize: 14),
        prefixIcon: prefixIcon,
        suffixIcon: suffixIcon,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        filled: true,
        fillColor: const Color(0xFFF0F6FF),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFFCBDCF8), width: 1.2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFF2196F3), width: 1.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFFEF4444), width: 1),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFFEF4444), width: 1.8),
        ),
      ),
    );
  }
}