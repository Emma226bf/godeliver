import 'package:flutter/foundation.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';

/// Pièces contrôlées à l'inscription du livreur.
enum TypePiece { cnibRecto, cnibVerso, passeport, plaque }

extension TypePieceLibelle on TypePiece {
  String get libelle => switch (this) {
        TypePiece.cnibRecto => 'CNIB (recto)',
        TypePiece.cnibVerso => 'CNIB (verso)',
        TypePiece.passeport => 'Passeport (page photo)',
        TypePiece.plaque => 'Plaque d\'immatriculation',
      };

  /// Clé utilisée dans profiles.verif_auto
  String get cle => switch (this) {
        TypePiece.cnibRecto => 'cnib_recto',
        TypePiece.cnibVerso => 'cnib_verso',
        TypePiece.passeport => 'passeport',
        TypePiece.plaque => 'plaque',
      };
}

/// Résultat du contrôle automatique d'une photo.
class ResultatVerification {
  /// La photo peut être utilisée.
  final bool accepte;

  /// Un contrôle a réellement eu lieu (false sur le web, ou si ML Kit a échoué).
  final bool verifie;

  /// Message à afficher à l'utilisateur.
  final String message;

  /// Détails enregistrés dans profiles.verif_auto et affichés à l'admin.
  final Map<String, dynamic> details;

  const ResultatVerification({
    required this.accepte,
    required this.verifie,
    required this.message,
    this.details = const {},
  });
}

/// Contrôle automatique, sur le téléphone, qu'une photo ressemble bien à la
/// pièce demandée : lecture du texte (OCR) + détection de visage.
///
/// Ce contrôle écarte les photos sans rapport (selfie, paysage, photo floue).
/// Il ne prouve PAS que la pièce est authentique : la validation finale
/// reste celle de l'administrateur.
class VerificationDocument {
  static const _motsCnibRecto = [
    'BURKINA', 'FASO', 'CNIB', 'NATIONALE', 'IDENTITE', 'BURKINABE',
    'NOM', 'PRENOM', 'NE LE', 'NEE LE', 'SEXE', 'TAILLE',
  ];
  static const _motsCnibVerso = [
    'BURKINA', 'FASO', 'DELIVR', 'EXPIR', 'VALABLE', 'PROFESSION', 'ADRESSE',
    'DOMICILE', 'SIGNATURE', 'AUTORITE', 'PERE', 'MERE', 'LIEU', 'DATE',
  ];
  static const _motsPasseport = [
    'PASSEPORT', 'PASSPORT', 'BURKINA', 'FASO', 'NATIONALITE', 'NATIONALITY',
    'SURNAME', 'GIVEN', 'NOM', 'PRENOM', 'EXPIR', 'DELIVR',
  ];

  /// [nom] / [prenom] : comparés au texte lu (information pour l'admin).
  /// [plaqueSaisie] : numéro tapé par le livreur, comparé à la plaque lue.
  static Future<ResultatVerification> verifier(
    XFile photo,
    TypePiece type, {
    String? nom,
    String? prenom,
    String? plaqueSaisie,
  }) async {
    final base = <String, dynamic>{
      'type': type.cle,
      'date': DateTime.now().toIso8601String(),
    };

    // ML Kit n'existe que sur Android / iOS.
    if (kIsWeb) {
      return ResultatVerification(
        accepte: true,
        verifie: false,
        message: 'Vérification automatique indisponible sur le web : '
            'la photo sera contrôlée par notre équipe.',
        details: {...base, 'verifie': false, 'raison': 'web'},
      );
    }

    final textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);
    final faceDetector = FaceDetector(
      options: FaceDetectorOptions(performanceMode: FaceDetectorMode.accurate),
    );
    try {
      final input = InputImage.fromFilePath(photo.path);
      final texte = _normaliser((await textRecognizer.processImage(input)).text);

      if (texte.replaceAll(' ', '').length < 8) {
        return ResultatVerification(
          accepte: false,
          verifie: true,
          message: 'Aucun texte lisible. Photo floue, trop sombre ou trop loin : '
              'reprenez-la de près, à la lumière.',
          details: {...base, 'verifie': true, 'texte_lisible': false},
        );
      }

      final avecVisage = type != TypePiece.plaque && type != TypePiece.cnibVerso;
      final nbVisages =
          avecVisage ? (await faceDetector.processImage(input)).length : 0;

      final details = <String, dynamic>{
        ...base,
        'verifie': true,
        'texte_lisible': true,
        if (avecVisage) 'visage': nbVisages > 0,
      };

      final nomTrouve = _contientNom(texte, nom, prenom);
      if (nomTrouve != null) details['nom_correspond'] = nomTrouve;

      switch (type) {
        case TypePiece.cnibRecto:
          final n = _compter(texte, _motsCnibRecto);
          details['mots_cles'] = n;
          if (n < 2) {
            return _refus(details, 'Ce n\'est pas le recto d\'une CNIB. '
                'Photographiez la face avec votre photo et votre nom.');
          }
          if (nbVisages == 0) {
            return _refus(details, 'La photo d\'identité de la carte n\'est pas visible. '
                'Cadrez toute la carte, sans reflet.');
          }
          return _ok(details, 'Recto de la CNIB reconnu.');

        case TypePiece.cnibVerso:
          final n = _compter(texte, _motsCnibVerso);
          final mrz = texte.contains('<<');
          details['mots_cles'] = n;
          details['mrz'] = mrz;
          if (n < 2 && !mrz) {
            return _refus(details, 'Ce n\'est pas le verso d\'une CNIB. '
                'Retournez la carte et photographiez l\'autre face.');
          }
          return _ok(details, 'Verso de la CNIB reconnu.');

        case TypePiece.passeport:
          final n = _compter(texte, _motsPasseport);
          // Bande en bas de la page : « P<BFA… » (BFA = Burkina Faso)
          final mrz = RegExp(r'P[A-Z<][A-Z<]{3}[A-Z<]*<<').hasMatch(texte.replaceAll(' ', ''));
          details['mots_cles'] = n;
          details['mrz'] = mrz;
          if (!mrz && n < 2) {
            return _refus(details, 'Page de passeport non reconnue. Photographiez la page '
                'avec votre photo, y compris les 2 lignes du bas (P<BFA…).');
          }
          if (nbVisages == 0) {
            return _refus(details, 'La photo d\'identité du passeport n\'est pas visible.');
          }
          return _ok(details, 'Passeport reconnu.');

        case TypePiece.plaque:
          final lue = _lirePlaque(texte);
          details['plaque_lue'] = lue;
          if (lue == null) {
            return _refus(details, 'Aucune plaque d\'immatriculation lisible. '
                'Photographiez la plaque de face, de près, en entier.');
          }
          final saisie = _compact(plaqueSaisie ?? '');
          if (saisie.isNotEmpty) {
            final correspond = _compact(lue) == saisie ||
                _compact(texte).contains(saisie);
            details['plaque_correspond'] = correspond;
            if (!correspond) {
              return _refus(details, 'La plaque lue ($lue) ne correspond pas au numéro saisi '
                  '(${plaqueSaisie!.trim()}). Vérifiez le numéro ou reprenez la photo.');
            }
          }
          return _ok(details, 'Plaque $lue reconnue.');
      }
    } catch (e) {
      // ML Kit indisponible ou erreur : on ne bloque pas l'inscription,
      // l'admin verra que la photo n'a pas été contrôlée.
      debugPrint('VerificationDocument: $e');
      return ResultatVerification(
        accepte: true,
        verifie: false,
        message: 'Vérification automatique impossible : '
            'la photo sera contrôlée par notre équipe.',
        details: {...base, 'verifie': false, 'raison': 'erreur'},
      );
    } finally {
      textRecognizer.close();
      faceDetector.close();
    }
  }

  // ── Outils ────────────────────────────────────────────────────────────
  static ResultatVerification _ok(Map<String, dynamic> d, String m) =>
      ResultatVerification(accepte: true, verifie: true, message: m, details: {...d, 'accepte': true});

  static ResultatVerification _refus(Map<String, dynamic> d, String m) =>
      ResultatVerification(accepte: false, verifie: true, message: m, details: {...d, 'accepte': false});

  /// Majuscules, sans accents, espaces simples.
  static String _normaliser(String s) {
    const avec = 'ÀÂÄÁÃÉÈÊËÍÌÎÏÓÒÔÖÕÚÙÛÜÇÑ';
    const sans = 'AAAAAEEEEIIIIOOOOOUUUUCN';
    final up = s.toUpperCase();
    final b = StringBuffer();
    for (final ch in up.split('')) {
      final i = avec.indexOf(ch);
      b.write(i >= 0 ? sans[i] : ch);
    }
    return b.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  static String _compact(String s) => _normaliser(s).replaceAll(RegExp(r'[^A-Z0-9]'), '');

  static int _compter(String texte, List<String> mots) =>
      mots.where((m) => texte.contains(m)).length;

  /// null si aucun nom fourni ; sinon true si le nom (ou le prénom) est lu.
  static bool? _contientNom(String texte, String? nom, String? prenom) {
    final candidats = [nom, prenom]
        .whereType<String>()
        .map(_normaliser)
        .where((n) => n.length >= 3)
        .toList();
    if (candidats.isEmpty) return null;
    return candidats.any(texte.contains);
  }

  /// Plaque burkinabè : 2 chiffres, 1 à 3 lettres, 2 à 4 chiffres (ex. 11 GH 1234).
  static String? _lirePlaque(String texte) {
    final m = RegExp(r'\b(\d{2})\s?([A-Z]{1,3})\s?(\d{2,4})\b').firstMatch(texte);
    if (m == null) return null;
    return '${m.group(1)} ${m.group(2)} ${m.group(3)}';
  }
}
