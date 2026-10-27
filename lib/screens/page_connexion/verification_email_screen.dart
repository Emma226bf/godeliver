import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../services/supabase_service.dart';

/// À appeler juste après SupabaseService.signUp().
///
/// - Si Supabase n'exige pas de confirmation (réglage « Confirm email »
///   désactivé), une session est déjà ouverte : on continue directement.
/// - Sinon, on affiche l'écran de saisie du code reçu par e-mail. Une fois
///   le code validé, la session est ouverte et l'inscription peut continuer
///   (envoi des documents, création de la boutique…).
///
/// Lève une Exception avec un message lisible si l'e-mail est déjà utilisé
/// ou si l'utilisateur abandonne.
Future<void> confirmerEmailSiNecessaire(
  BuildContext context,
  AuthResponse reponse,
  String email,
) async {
  // Confirmation désactivée : signUp a déjà ouvert la session du NOUVEAU compte
  if (reponse.session != null) return;

  // Un AUTRE compte peut être resté connecté dans ce navigateur / cet appareil
  // (tests avec plusieurs comptes). Avant, on croyait alors l'e-mail déjà
  // confirmé : l'écran du code était sauté et les documents pouvaient être
  // enregistrés sur le mauvais compte. On ferme cette session.
  final actuel = SupabaseService.client.auth.currentUser;
  if (actuel != null) {
    if (actuel.id == reponse.user?.id) return; // c'est bien le nouveau compte
    await SupabaseService.client.auth.signOut();
  }
  // Supabase renvoie un utilisateur « vide » (sans identité) quand l'e-mail
  // appartient déjà à un compte confirmé : il n'enverra aucun code.
  final identites = reponse.user?.identities;
  if (identites != null && identites.isEmpty) {
    throw Exception('Un compte existe déjà avec cet e-mail. Connectez-vous, '
        'ou utilisez « Mot de passe oublié ».');
  }
  if (!context.mounted) throw Exception('Inscription interrompue.');
  final ok = await Navigator.push<bool>(
    context,
    MaterialPageRoute(builder: (_) => VerificationEmailScreen(email: email)),
  );
  if (ok != true) {
    throw Exception('Inscription non terminée : confirmez votre e-mail avec le code reçu.');
  }
}

/// Traduit les erreurs d'inscription Supabase.
String messageErreurInscription(Object e) {
  final m = (e is AuthException ? e.message : e.toString());
  final b = m.toLowerCase();
  if (b.contains('already registered') || b.contains('already been registered')) {
    return 'Un compte existe déjà avec cet e-mail. Connectez-vous, ou utilisez « Mot de passe oublié ».';
  }
  if (b.contains('password') && (b.contains('at least') || b.contains('weak') || b.contains('short'))) {
    return 'Mot de passe trop faible : au moins 8 caractères, avec lettres et chiffres.';
  }
  if (b.contains('rate limit') || b.contains('too many') || b.contains('only request this after')) {
    return 'Trop de tentatives. Patientez une minute puis réessayez.';
  }
  if (b.contains('invalid') && b.contains('email')) return 'Adresse e-mail invalide.';
  if (b.contains('network') || b.contains('socket') || b.contains('failed host lookup')) {
    return 'Pas de connexion Internet.';
  }
  return m.replaceFirst('Exception: ', '');
}

/// Saisie du code de confirmation d'e-mail (inscription).
/// Prérequis Supabase : le modèle « Confirm signup » contient {{ .Token }}.
/// Retourne true via Navigator.pop quand l'e-mail est confirmé.
class VerificationEmailScreen extends StatefulWidget {
  final String email;
  const VerificationEmailScreen({super.key, required this.email});

  @override
  State<VerificationEmailScreen> createState() => _VerificationEmailScreenState();
}

class _VerificationEmailScreenState extends State<VerificationEmailScreen> {
  static const _bleu = Color(0xFF2196F3);
  static const _vert = Color(0xFF00C48C);
  static const _dark = Color(0xFF1A1A2E);
  static const _gris = Color(0xFF6B7280);

  final _codeCtrl = TextEditingController();
  bool _chargement = false;
  String? _erreur;
  int _attente = 60; // un code vient d'être envoyé par signUp()
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _demarrerAttente();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _codeCtrl.dispose();
    super.dispose();
  }

  void _demarrerAttente() {
    _timer?.cancel();
    _attente = 60; // appelé depuis initState : pas de setState ici
    if (mounted) setState(() {});
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() => _attente--);
      if (_attente <= 0) t.cancel();
    });
  }

  Future<void> _valider() async {
    final code = _codeCtrl.text.trim();
    if (code.length < 6) {
      setState(() => _erreur = 'Saisissez le code reçu par e-mail.');
      return;
    }
    setState(() {
      _chargement = true;
      _erreur = null;
    });
    try {
      try {
        await SupabaseService.client.auth.verifyOTP(
          email: widget.email,
          token: code,
          type: OtpType.email,
        );
      } on AuthException {
        // Anciennes versions du serveur : type « signup »
        await SupabaseService.client.auth.verifyOTP(
          email: widget.email,
          token: code,
          type: OtpType.signup,
        );
      }
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _chargement = false;
        _erreur = 'Code incorrect ou expiré. Vérifiez le dernier e-mail reçu, ou renvoyez un code.';
      });
    }
  }

  Future<void> _renvoyer() async {
    setState(() => _erreur = null);
    try {
      await SupabaseService.client.auth.resend(type: OtpType.signup, email: widget.email);
      _demarrerAttente();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nouveau code envoyé.')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _erreur = messageErreurInscription(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_chargement,
      child: Scaffold(
        backgroundColor: const Color(0xFFF4F8FD),
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.close_rounded, color: _dark),
            onPressed: _chargement ? null : () => Navigator.pop(context, false),
          ),
          title: const Text('Confirmez votre e-mail',
              style: TextStyle(color: _dark, fontWeight: FontWeight.bold, fontSize: 17)),
          centerTitle: true,
        ),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(color: _bleu.withValues(alpha: 0.08), blurRadius: 30, offset: const Offset(0, 10)),
                    ],
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [_bleu, _vert]),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(Icons.mark_email_unread_outlined, color: Colors.white, size: 28),
                    ),
                    const SizedBox(height: 16),
                    const Text('Dernière étape !',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: _dark)),
                    const SizedBox(height: 6),
                    Text.rich(TextSpan(style: const TextStyle(fontSize: 13, color: _gris, height: 1.4), children: [
                      const TextSpan(text: 'Nous avons envoyé un code à '),
                      TextSpan(text: widget.email, style: const TextStyle(fontWeight: FontWeight.bold, color: _dark)),
                      const TextSpan(text: '. Saisissez-le pour activer votre compte. Pensez à regarder dans les spams.'),
                    ])),
                    const SizedBox(height: 20),
                    TextField(
                      controller: _codeCtrl,
                      autofocus: true,
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      maxLength: 10,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      onSubmitted: (_) => _valider(),
                      style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, letterSpacing: 8, color: _dark),
                      decoration: InputDecoration(
                        counterText: '',
                        hintText: 'Code',
                        hintStyle: const TextStyle(color: Color(0xFFBEC3CB), fontSize: 16, letterSpacing: 0),
                        filled: true,
                        fillColor: const Color(0xFFF0F6FF),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: Color(0xFFCBDCF8), width: 1.2),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: _bleu, width: 1.8),
                        ),
                      ),
                    ),
                    if (_erreur != null) ...[
                      const SizedBox(height: 12),
                      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Icon(Icons.error_outline, color: Color(0xFFEF4444), size: 16),
                        const SizedBox(width: 6),
                        Expanded(child: Text(_erreur!, style: const TextStyle(color: Color(0xFFEF4444), fontSize: 12.5))),
                      ]),
                    ],
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [_bleu, _vert]),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: ElevatedButton(
                          onPressed: _chargement ? null : _valider,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            shadowColor: Colors.transparent,
                            disabledBackgroundColor: Colors.transparent,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          child: _chargement
                              ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                              : const Text('Confirmer',
                                  style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Center(
                      child: TextButton(
                        onPressed: (_attente > 0 || _chargement) ? null : _renvoyer,
                        child: Text(_attente > 0 ? 'Renvoyer le code dans $_attente s' : 'Renvoyer le code'),
                      ),
                    ),
                  ]),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
