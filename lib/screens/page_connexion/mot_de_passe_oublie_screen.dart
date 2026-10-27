import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../Backend/notification_triggers.dart';
import '../../services/supabase_service.dart';

/// Mot de passe oublié — par CODE reçu par e-mail (pas de lien).
///
///  1. L'utilisateur saisit son e-mail → Supabase envoie un code.
///  2. Il saisit le code + son nouveau mot de passe.
///
/// Avantage du code : fonctionne pareil sur Android, iOS et web, sans
/// configurer de liens profonds (deep links).
///
/// Prérequis Supabase : le modèle d'e-mail « Reset Password » doit contenir
/// {{ .Token }} (voir modele_email_mot_de_passe.html).
///
/// Retourne l'e-mail (String) via Navigator.pop si le mot de passe a été changé.
class MotDePasseOublieScreen extends StatefulWidget {
  final String emailInitial;
  const MotDePasseOublieScreen({super.key, this.emailInitial = ''});

  /// Mis à true pendant la vérification OTP pour empêcher main.dart de pousser
  /// UpdatePasswordScreen quand l'événement passwordRecovery est reçu.
  static bool codeFlowEnCours = false;

  @override
  State<MotDePasseOublieScreen> createState() => _MotDePasseOublieScreenState();
}

class _MotDePasseOublieScreenState extends State<MotDePasseOublieScreen> {
  static const _bleu = Color(0xFF2196F3);
  static const _vert = Color(0xFF00C48C);
  static const _dark = Color(0xFF1A1A2E);
  static const _gris = Color(0xFF6B7280);

  final _emailCtrl = TextEditingController();
  final _codeCtrl = TextEditingController();
  final _mdpCtrl = TextEditingController();
  final _mdp2Ctrl = TextEditingController();
  final _formCode = GlobalKey<FormState>();

  int _etape = 0; // 0 = e-mail, 1 = code + nouveau mot de passe
  bool _chargement = false;
  bool _masquer = true;
  String? _erreur;

  // Délai avant de pouvoir redemander un code (limite Supabase : 60 s)
  int _attente = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _emailCtrl.text = widget.emailInitial.trim();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _emailCtrl.dispose();
    _codeCtrl.dispose();
    _mdpCtrl.dispose();
    _mdp2Ctrl.dispose();
    super.dispose();
  }

  bool _emailValide(String e) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(e);

  void _demarrerAttente() {
    _timer?.cancel();
    setState(() => _attente = 60);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() => _attente--);
      if (_attente <= 0) t.cancel();
    });
  }

  /// Messages Supabase → français
  String _traduire(Object e) {
    final m = (e is AuthException ? e.message : e.toString()).toLowerCase();
    if (m.contains('expired') || (m.contains('invalid') && m.contains('token'))) {
      return 'Code incorrect ou expiré. Vérifiez le dernier e-mail reçu ou demandez un nouveau code.';
    }
    if (m.contains('only request this after') || m.contains('rate limit') || m.contains('too many')) {
      return 'Trop de demandes. Patientez une minute avant de redemander un code.';
    }
    if (m.contains('same') && m.contains('password')) {
      return 'Le nouveau mot de passe doit être différent de l\'ancien.';
    }
    if (m.contains('password') && (m.contains('short') || m.contains('at least') || m.contains('weak') || m.contains('should contain'))) {
      return 'Mot de passe trop faible : au moins 8 caractères, avec lettres et chiffres.';
    }
    if (m.contains('network') || m.contains('socket') || m.contains('failed host lookup')) {
      return 'Pas de connexion Internet.';
    }
    return 'Une erreur est survenue. Réessayez.';
  }

  // ── Étape 1 : envoyer le code ──────────────────────────────────────
  Future<void> _envoyerCode() async {
    final email = _emailCtrl.text.trim().toLowerCase();
    if (!_emailValide(email)) {
      setState(() => _erreur = 'Saisissez une adresse e-mail valide.');
      return;
    }
    setState(() {
      _chargement = true;
      _erreur = null;
    });
    try {
      await SupabaseService.client.auth.resetPasswordForEmail(email);
      if (!mounted) return;
      _demarrerAttente();
      setState(() {
        _etape = 1;
        _chargement = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _chargement = false;
        _erreur = _traduire(e);
      });
    }
  }

  // ── Étape 2 : vérifier le code puis changer le mot de passe ────────
  Future<void> _changerMotDePasse() async {
    if (!_formCode.currentState!.validate()) return;
    final email = _emailCtrl.text.trim().toLowerCase();
    setState(() {
      _chargement = true;
      _erreur = null;
    });
    // Chaque étape a un délai maximum : avant, une requête bloquée laissait
    // le bouton tourner indéfiniment sans aucun message.
    const delai = Duration(seconds: 20);
    var etape = 'verification du code';
    // Empêche main.dart de pousser UpdatePasswordScreen quand l'événement
    // passwordRecovery est reçu pendant le flow par code.
    MotDePasseOublieScreen.codeFlowEnCours = true;
    try {
      // Le code ouvre une session temporaire de récupération…
      await SupabaseService.client.auth
          .verifyOTP(
            email: email,
            token: _codeCtrl.text.trim(),
            type: OtpType.recovery,
          )
          .timeout(delai);
      // …qui permet de définir le nouveau mot de passe
      etape = 'changement du mot de passe';
      await SupabaseService.client.auth
          .updateUser(UserAttributes(password: _mdpCtrl.text))
          .timeout(delai);
      // Mot de passe changé : on envoie une notification de confirmation.
      etape = 'notification';
      try {
        final userId = SupabaseService.client.auth.currentUser?.id;
        if (userId != null) {
          await NotificationTriggers.motDePasseModifie(userId, email: email);
        }
      } catch (e) {
        debugPrint('⚠️ Notif motDePasseModifie : $e');
      }
      // Fermer la session (sans bloquer si le serveur tarde).
      etape = 'deconnexion';
      try {
        await SupabaseService.client.auth.signOut().timeout(const Duration(seconds: 8));
      } catch (e) {
        debugPrint('signOut après réinitialisation : $e');
      }
      MotDePasseOublieScreen.codeFlowEnCours = false;
      if (!mounted) return;
      // Retourner à la page de connexion avec l'e-mail pré-rempli.
      Navigator.pop(context, email);
    } on TimeoutException {
      MotDePasseOublieScreen.codeFlowEnCours = false;
      debugPrint('Réinitialisation bloquée à l\'étape : $etape');
      if (!mounted) return;
      setState(() {
        _chargement = false;
        _erreur = etape == 'verification du code'
            ? 'Le serveur ne répond pas pour vérifier le code. Vérifiez votre connexion puis réessayez.'
            : 'Le serveur ne répond pas pour enregistrer le mot de passe. Réessayez dans un instant.';
      });
    } catch (e) {
      MotDePasseOublieScreen.codeFlowEnCours = false;
      debugPrint('Réinitialisation, étape « $etape » : $e');
      if (!mounted) return;
      setState(() {
        _chargement = false;
        _erreur = _traduire(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F8FD),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: _dark, size: 20),
          onPressed: _chargement
              ? null
              : () => _etape == 1 ? setState(() => _etape = 0) : Navigator.pop(context),
        ),
        title: const Text('Mot de passe oublié',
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
                child: _etape == 0 ? _etapeEmail() : _etapeCode(),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _etapeEmail() {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _icone(Icons.lock_reset_rounded),
      const SizedBox(height: 16),
      const Text('Réinitialiser votre mot de passe',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: _dark)),
      const SizedBox(height: 6),
      const Text('Saisissez l\'adresse e-mail de votre compte. Nous vous enverrons un code de vérification.',
          style: TextStyle(fontSize: 13, color: _gris, height: 1.4)),
      const SizedBox(height: 20),
      _champ(
        controller: _emailCtrl,
        hint: 'chekete10@gmail.com',
        icon: Icons.email_outlined,
        clavier: TextInputType.emailAddress,
        onSubmitted: (_) => _envoyerCode(),
      ),
      _zoneErreur(),
      const SizedBox(height: 20),
      _bouton('Recevoir le code', _envoyerCode),
    ]);
  }

  Widget _etapeCode() {
    return Form(
      key: _formCode,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _icone(Icons.mark_email_read_outlined),
        const SizedBox(height: 16),
        const Text('Vérifiez vos e-mails',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: _dark)),
        const SizedBox(height: 6),
        Text.rich(
          TextSpan(style: const TextStyle(fontSize: 13, color: _gris, height: 1.4), children: [
            const TextSpan(text: 'Si un compte existe pour '),
            TextSpan(text: _emailCtrl.text.trim(), style: const TextStyle(fontWeight: FontWeight.bold, color: _dark)),
            const TextSpan(text: ', un code vient d\'être envoyé. Pensez à regarder dans les spams.'),
          ]),
        ),
        const SizedBox(height: 20),
        TextFormField(
          controller: _codeCtrl,
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          maxLength: 10,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, letterSpacing: 8, color: _dark),
          decoration: _deco('Code reçu', null).copyWith(counterText: ''),
          validator: (v) => (v == null || v.trim().length < 6) ? 'Saisissez le code reçu par e-mail' : null,
        ),
        const SizedBox(height: 14),
        TextFormField(
          controller: _mdpCtrl,
          obscureText: _masquer,
          decoration: _deco('Nouveau mot de passe', Icons.lock_outline).copyWith(
            suffixIcon: IconButton(
              icon: Icon(_masquer ? Icons.visibility_off : Icons.visibility, size: 20, color: _gris),
              onPressed: () => setState(() => _masquer = !_masquer),
            ),
          ),
          validator: (v) {
            if (v == null || v.length < 8) return 'Au moins 8 caractères';
            if (!RegExp(r'[A-Za-z]').hasMatch(v) || !RegExp(r'\d').hasMatch(v)) {
              return 'Mélangez lettres et chiffres';
            }
            return null;
          },
        ),
        const SizedBox(height: 14),
        TextFormField(
          controller: _mdp2Ctrl,
          obscureText: _masquer,
          decoration: _deco('Confirmer le mot de passe', Icons.lock_outline),
          validator: (v) => v != _mdpCtrl.text ? 'Les mots de passe ne correspondent pas' : null,
          onFieldSubmitted: (_) => _changerMotDePasse(),
        ),
        _zoneErreur(),
        const SizedBox(height: 20),
        _bouton('Changer le mot de passe', _changerMotDePasse),
        const SizedBox(height: 10),
        Center(
          child: TextButton(
            onPressed: (_attente > 0 || _chargement) ? null : _envoyerCode,
            child: Text(_attente > 0 ? 'Renvoyer le code dans $_attente s' : 'Renvoyer le code'),
          ),
        ),
      ]),
    );
  }

  // ── Petits éléments d'interface ────────────────────────────────────
  Widget _icone(IconData i) => Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [_bleu, _vert]),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Icon(i, color: Colors.white, size: 28),
      );

  Widget _zoneErreur() => _erreur == null
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Icon(Icons.error_outline, color: Color(0xFFEF4444), size: 16),
            const SizedBox(width: 6),
            Expanded(child: Text(_erreur!, style: const TextStyle(color: Color(0xFFEF4444), fontSize: 12.5))),
          ]),
        );

  Widget _bouton(String texte, VoidCallback action) => SizedBox(
        width: double.infinity,
        height: 48,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [_bleu, _vert]),
            borderRadius: BorderRadius.circular(10),
          ),
          child: ElevatedButton(
            onPressed: _chargement ? null : action,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.transparent,
              shadowColor: Colors.transparent,
              disabledBackgroundColor: Colors.transparent,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: _chargement
                ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                : Text(texte, style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600)),
          ),
        ),
      );

  Widget _champ({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    TextInputType clavier = TextInputType.text,
    ValueChanged<String>? onSubmitted,
  }) =>
      TextField(
        controller: controller,
        keyboardType: clavier,
        autocorrect: false,
        onSubmitted: onSubmitted,
        decoration: _deco(hint, icon),
      );

  InputDecoration _deco(String hint, IconData? icon) => InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Color(0xFFBEC3CB), fontSize: 14, letterSpacing: 0),
        prefixIcon: icon == null ? null : Icon(icon, color: _bleu, size: 20),
        filled: true,
        fillColor: const Color(0xFFF0F6FF),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFFCBDCF8), width: 1.2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: _bleu, width: 1.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFFEF4444)),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFFEF4444), width: 1.8),
        ),
      );
}