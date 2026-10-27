import 'package:flutter/material.dart';
import '../services/supabase_service.dart';
import '../services/godeliver_state.dart';
import '../Backend/notification_triggers.dart';
import 'page_acheteur/home_acheteur_screen.dart';
import 'page_connexion/verification_email_screen.dart';

/// Création du compte ACHETEUR (après le formulaire d'inscription).
///
/// 1. Crée le compte dans Supabase.
/// 2. Si la confirmation d'e-mail est activée, demande le code reçu par
///    e-mail (VerificationEmailScreen). Sinon, la session est déjà ouverte.
/// 3. Ouvre directement l'accueil acheteur.
///
/// Avant : affichait « cliquez sur le lien dans l'e-mail », mais le lien
/// n'ouvrait rien dans l'app et l'utilisateur devait se reconnecter.
class EmailConfirmationScreen extends StatefulWidget {
  final String email;
  final String password;
  final String firstName;
  final String lastName;
  final String phone;
  final String role;

  const EmailConfirmationScreen({
    super.key,
    required this.email,
    required this.password,
    required this.firstName,
    required this.lastName,
    required this.phone,
    required this.role,
  });

  @override
  State<EmailConfirmationScreen> createState() =>
      _EmailConfirmationScreenState();
}

class _EmailConfirmationScreenState extends State<EmailConfirmationScreen> {
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _createAccount();
  }

  Future<void> _createAccount() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final reponse = await SupabaseService.signUp(
        email:     widget.email,
        password:  widget.password,
        firstName: widget.firstName,
        lastName:  widget.lastName,
        phone:     widget.phone,
        role:      widget.role,
      );

      if (!mounted) return;
      await confirmerEmailSiNecessaire(context, reponse, widget.email);

      await goDeliverState.saveProfileToPrefs(
        name:  '${widget.firstName} ${widget.lastName}',
        email: widget.email,
        phone: widget.phone,
      );

      if (!mounted) return;
      // Notification de bienvenue (non bloquante)
      try {
        final userId = SupabaseService.client.auth.currentUser?.id;
        if (userId != null) {
          await NotificationTriggers.bienvenue(
            userId: userId,
            prenom: widget.firstName,
            role: 'acheteur',
            email: widget.email,
          );
        }
      } catch (e) {
        debugPrint('⚠️ Notif bienvenue acheteur : $e');
      }
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const HomeAcheteurScreen()),
        (route) => false,
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = messageErreurInscription(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: Color(0xFFF0F4FF),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(color: Color(0xFF2196F3)),
              SizedBox(height: 20),
              Text(
                'Création de votre compte...',
                style: TextStyle(fontSize: 16, color: Color(0xFF6B7280)),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF0F4FF),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 40.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.red.withValues(alpha: 0.2),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: const Icon(Icons.error_outline_rounded, size: 50, color: Colors.red),
              ),
              const SizedBox(height: 32),
              const Text(
                "Inscription non terminée",
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF1A1A2E)),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Text(
                _errorMessage ?? 'Une erreur est survenue.',
                style: const TextStyle(fontSize: 13, color: Color(0xFF6B7280), height: 1.5),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 40),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _createAccount,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2196F3),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    elevation: 4,
                  ),
                  child: const Text('Réessayer', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text('Retour', style: TextStyle(fontSize: 16)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
