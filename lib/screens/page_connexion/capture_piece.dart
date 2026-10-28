import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../services/verification_document.dart';

/// Photo prise + résultat du contrôle automatique.
class PieceCapturee {
  final XFile fichier;
  final ResultatVerification verification;

  /// true si le livreur a forcé l'envoi malgré un contrôle négatif.
  final bool forcee;

  const PieceCapturee(this.fichier, this.verification, {this.forcee = false});

  /// Ce qui est enregistré dans profiles.verif_auto pour l'admin.
  Map<String, dynamic> get details => {
        ...verification.details,
        if (forcee) 'forcee': true,
      };
}

/// Guide → appareil photo (pas de galerie) → contrôle automatique.
/// En cas de refus, l'utilisateur reprend la photo. Après 2 refus, il peut
/// l'envoyer quand même : elle sera signalée en rouge à l'admin.
/// Retourne null si l'utilisateur annule.
Future<PieceCapturee?> capturerPiece(
  BuildContext context,
  TypePiece type, {
  String? nom,
  String? prenom,
  String? plaqueSaisie,
}) async {
  if (!await _afficherGuide(context, type)) return null;

  var echecs = 0;
  while (context.mounted) {
    final photo = await ImagePicker().pickImage(
      source: ImageSource.camera,
      imageQuality: 85,
      maxWidth: 2000,
    );
    if (photo == null || !context.mounted) return null;

    // Analyse (quelques secondes)
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const PopScope(
        canPop: false,
        child: AlertDialog(
          content: Row(children: [
            SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5)),
            SizedBox(width: 16),
            Expanded(child: Text('Vérification de la photo…')),
          ]),
        ),
      ),
    );
    final resultat = await VerificationDocument.verifier(
      photo,
      type,
      nom: nom,
      prenom: prenom,
      plaqueSaisie: plaqueSaisie,
    );
    if (!context.mounted) return null;
    Navigator.of(context, rootNavigator: true).pop();

    if (resultat.accepte) {
      if (!resultat.verifie) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(resultat.message), backgroundColor: Colors.orange),
        );
      }
      return PieceCapturee(photo, resultat);
    }

    echecs++;
    final choix = await _afficherRefus(context, resultat.message, peutForcer: echecs >= 2);
    if (choix == _ChoixRefus.annuler) return null;
    if (choix == _ChoixRefus.forcer) {
      return PieceCapturee(photo, resultat, forcee: true);
    }
    // _ChoixRefus.reprendre → on boucle
  }
  return null;
}

enum _ChoixRefus { reprendre, forcer, annuler }

Future<_ChoixRefus> _afficherRefus(BuildContext context, String message,
    {required bool peutForcer}) async {
  final choix = await showDialog<_ChoixRefus>(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Row(children: [
        Icon(Icons.error_outline_rounded, color: Colors.red),
        SizedBox(width: 8),
        Expanded(child: Text('Photo refusée', style: TextStyle(fontSize: 17))),
      ]),
      content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(message, style: const TextStyle(height: 1.4)),
        if (peutForcer) ...[
          const SizedBox(height: 12),
          Text(
            'Si votre pièce est authentique mais n\'est pas reconnue, vous pouvez '
            'l\'envoyer quand même : notre équipe la vérifiera à la main.',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade700, height: 1.4),
          ),
        ],
      ]),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, _ChoixRefus.annuler),
          child: const Text('Annuler'),
        ),
        if (peutForcer)
          TextButton(
            onPressed: () => Navigator.pop(ctx, _ChoixRefus.forcer),
            child: const Text('Envoyer quand même'),
          ),
        ElevatedButton(
          onPressed: () => Navigator.pop(ctx, _ChoixRefus.reprendre),
          child: const Text('Reprendre la photo'),
        ),
      ],
    ),
  );
  return choix ?? _ChoixRefus.annuler;
}

/// Écran d'explication avant d'ouvrir l'appareil photo.
Future<bool> _afficherGuide(BuildContext context, TypePiece type) async {
  final (IconData icone, double ratio, List<String> conseils) = switch (type) {
    TypePiece.cnibRecto => (Icons.badge_outlined, 1.58, [
        'Face avec votre photo et votre nom',
        'Toute la carte dans le cadre, bords visibles',
        'Pas de reflet ni de doigt sur la carte',
      ]),
    TypePiece.cnibVerso => (Icons.flip_rounded, 1.58, [
        'Retournez la carte',
        'Toute la face arrière dans le cadre',
        'Texte bien net et lisible',
      ]),
    TypePiece.aesRecto => (Icons.badge_outlined, 1.58, [
        'Face avec votre photo et votre nom',
        'Toute la carte dans le cadre, bords visibles',
        'Pas de reflet ni de doigt sur la carte',
      ]),
    TypePiece.aesVerso => (Icons.flip_rounded, 1.58, [
        'Retournez la carte',
        'Toute la face arrière dans le cadre',
        'Texte et lignes du bas bien nets',
      ]),
    TypePiece.passeport => (Icons.menu_book_rounded, 1.42, [
        'Page avec votre photo',
        'Incluez les 2 lignes du bas (P<BFA…)',
        'Passeport à plat, sans reflet',
      ]),
    TypePiece.plaque => (Icons.pin_outlined, 1.5, [
        'Plaque de face, en entier',
        'Approchez-vous : les chiffres doivent être nets',
        'De jour ou bien éclairée',
      ]),
  };

  final ok = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(type.libelle, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          // Cadre de la pièce
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 300),
              child: AspectRatio(
              aspectRatio: ratio,
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFF0F4FF),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFF1A56DB), width: 2.5),
                ),
                child: Icon(icone, size: 54, color: const Color(0xFF1A56DB)),
              ),
            ),
            ),
          ),
          const SizedBox(height: 16),
          ...conseils.map((c) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(children: [
                  const Icon(Icons.check_circle_rounded, color: Color(0xFF16A34A), size: 18),
                  const SizedBox(width: 8),
                  Expanded(child: Text(c, style: const TextStyle(fontSize: 14))),
                ]),
              )),
          if (kIsWeb)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'Sur ordinateur, la vérification automatique n\'est pas disponible : '
                'notre équipe contrôlera la photo.',
                style: TextStyle(fontSize: 12, color: Colors.orange.shade800),
              ),
            ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              onPressed: () => Navigator.pop(ctx, true),
              icon: const Icon(Icons.photo_camera_rounded),
              label: const Text('Prendre la photo'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1A56DB),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ]),
      ),
    ),
  );
  return ok == true;
}
