import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../services/supabase_service.dart';

/// Boîte de dialogue de contrôle du code par la boutique.
///
/// - [retrait] = true  : le CLIENT présente son code de retrait
///   → la commande passe en « terminée » et le vendeur est crédité.
/// - [retrait] = false : le LIVREUR présente le code de collecte
///   → la collecte est validée, le livreur peut partir livrer.
///
/// La vérification est faite par le serveur (fonction verifier_code_boutique) :
/// le code n'est jamais téléchargé sur le téléphone du vendeur, et il y a
/// 5 essais maximum. Retourne true si le code a été accepté.
Future<bool> showControleCodeBoutique(
  BuildContext context, {
  required String livraisonId,
  required String numeroCommande,
  required bool retrait,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _ControleCodeDialog(
      livraisonId: livraisonId,
      numeroCommande: numeroCommande,
      retrait: retrait,
    ),
  );
  if (ok == true && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white, size: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Text(retrait
                  ? 'Commande $numeroCommande remise au client ✅'
                  : 'Colis remis au livreur ! En cours d\'acheminement 🚴'),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF16A34A),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
  return ok == true;
}

class _ControleCodeDialog extends StatefulWidget {
  final String livraisonId;
  final String numeroCommande;
  final bool retrait;

  const _ControleCodeDialog({
    required this.livraisonId,
    required this.numeroCommande,
    required this.retrait,
  });

  @override
  State<_ControleCodeDialog> createState() => _ControleCodeDialogState();
}

class _ControleCodeDialogState extends State<_ControleCodeDialog> {
  static const _violet = Color(0xFF6366F1);
  static const _teal = Color(0xFF00BFA5);
  static const _textDark = Color(0xFF1A1A2E);
  static const _textGris = Color(0xFF6B7280);

  final _codeCtrl = TextEditingController();
  bool _enCours = false;
  String? _erreur;

  Color get _couleur => widget.retrait ? _teal : _violet;

  @override
  void dispose() {
    _codeCtrl.dispose();
    super.dispose();
  }

  Future<void> _valider() async {
    final code = _codeCtrl.text.trim().toUpperCase();
    if (code.length < 4) {
      setState(() => _erreur = 'Saisissez le code complet.');
      return;
    }
    setState(() {
      _enCours = true;
      _erreur = null;
    });
    String? erreur;
    try {
      erreur = await SupabaseService.verifierCodeBoutique(widget.livraisonId, code);
    } catch (e) {
      erreur = 'Vérification impossible. Vérifiez votre connexion.';
      debugPrint('verifierCodeBoutique: $e');
    }
    if (!mounted) return;
    if (erreur == null) {
      Navigator.pop(context, true);
      return;
    }
    HapticFeedback.vibrate();
    setState(() {
      _enCours = false;
      _erreur = erreur;
    });
  }

  @override
  Widget build(BuildContext context) {
    final titre = widget.retrait ? 'Le client est là !' : 'Le livreur est là !';
    final consigne = widget.retrait
        ? 'Demandez au client le code de retrait affiché dans son application '
            'pour la commande ${widget.numeroCommande}.'
        : 'Demandez au livreur le code de collecte de la commande '
            '${widget.numeroCommande} pour valider la remise du colis.';

    final bordure = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(
        color: _erreur != null ? Colors.red : const Color(0xFFE2E8F0),
        width: _erreur != null ? 2 : 1,
      ),
    );

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: _couleur,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(
                widget.retrait ? Icons.storefront_rounded : Icons.delivery_dining_rounded,
                color: Colors.white,
                size: 32,
              ),
            ),
            const SizedBox(height: 16),
            Text(titre,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: _textDark)),
            const SizedBox(height: 6),
            Text(consigne,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: _textGris, height: 1.5)),
            const SizedBox(height: 20),
            TextField(
              controller: _codeCtrl,
              autofocus: true,
              enabled: !_enCours,
              maxLength: 7,
              textAlign: TextAlign.center,
              textCapitalization: TextCapitalization.characters,
              keyboardType: TextInputType.visiblePassword,
              autocorrect: false,
              enableSuggestions: false,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp('[a-zA-Z0-9]')),
                TextInputFormatter.withFunction(
                  (oldV, newV) => newV.copyWith(text: newV.text.toUpperCase()),
                ),
              ],
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                letterSpacing: 6,
                color: _textDark,
              ),
              decoration: InputDecoration(
                counterText: '',
                hintText: '•••••••',
                hintStyle: const TextStyle(letterSpacing: 6, color: Color(0xFFCBD5E1), fontSize: 22),
                filled: true,
                fillColor: _erreur != null ? const Color(0xFFFEF2F2) : const Color(0xFFF8FAFF),
                border: bordure,
                enabledBorder: bordure,
                focusedBorder: bordure.copyWith(
                  borderSide: BorderSide(color: _erreur != null ? Colors.red : _couleur, width: 2),
                ),
              ),
              onChanged: (_) {
                if (_erreur != null) setState(() => _erreur = null);
              },
              onSubmitted: (_) => _valider(),
            ),
            if (_erreur != null) ...[
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, color: Colors.red, size: 14),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(_erreur!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            color: Colors.red, fontSize: 12, fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _enCours ? null : () => Navigator.pop(context, false),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Color(0xFFE2E8F0)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                    child: const Text('Annuler',
                        style: TextStyle(color: _textGris, fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _enCours ? null : _valider,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _couleur,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                    child: _enCours
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Text('Valider',
                            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
