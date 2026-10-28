import 'package:flutter/foundation.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';

/// Pièces contrôlées à l'inscription (livreur et vendeur).
/// Pièces d'identité acceptées : CNIB, passeport, carte d'identité AES.
enum TypePiece { cnibRecto, cnibVerso, passeport, aesRecto, aesVerso, plaque }

extension TypePieceLibelle on TypePiece {
  String get libelle => switch (this) {
        TypePiece.cnibRecto => 'CNIB (recto)',
        TypePiece.cnibVerso => 'CNIB (verso)',
        TypePiece.passeport => 'Passeport (page photo)',
        TypePiece.aesRecto => 'Carte AES (recto)',
        TypePiece.aesVerso => 'Carte AES (verso)',
        TypePiece.plaque => 'Plaque d\'immatriculation',
      };

  /// Clé utilisée dans profiles.verif_auto
  String get cle => switch (this) {
        TypePiece.cnibRecto => 'cnib_recto',
        TypePiece.cnibVerso => 'cnib_verso',
        TypePiece.passeport => 'passeport',
        TypePiece.aesRecto => 'aes_recto',
        TypePiece.aesVerso => 'aes_verso',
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
  // Carte d'identité de la Confédération des États du Sahel (AES)
  static const _motsAesRecto = [
    'AES', 'ALLIANCE', 'CONFEDERATION', 'SAHEL', 'ETATS', 'IDENTITE',
    'BURKINA', 'MALI', 'NIGER', 'NOM', 'PRENOM', 'NE LE', 'NEE LE', 'SEXE', 'NATIONALITE',
  ];
  static const _motsAesVerso = [
    'AES', 'SAHEL', 'CONFEDERATION', 'DELIVR', 'EXPIR', 'VALABLE', 'ADRESSE',
    'DOMICILE', 'SIGNATURE', 'AUTORITE', 'LIEU', 'DATE', 'PROFESSION',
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

      final avecVisage = type != TypePiece.plaque &&
          type != TypePiece.cnibVerso &&
          type != TypePiece.aesVerso;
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

        case TypePiece.aesRecto:
          final n = _compter(texte, _motsAesRecto);
          details['mots_cles'] = n;
          if (n < 2) {
            return _refus(details, 'Ce n\'est pas le recto d\'une carte AES. '
                'Photographiez la face avec votre photo et votre nom.');
          }
          if (nbVisages == 0) {
            return _refus(details, 'La photo d\'identité de la carte n\'est pas visible. '
                'Cadrez toute la carte, sans reflet.');
          }
          return _ok(details, 'Recto de la carte AES reconnu.');

        case TypePiece.aesVerso:
          final n = _compter(texte, _motsAesVerso);
          final mrz = texte.contains('<<');
          details['mots_cles'] = n;
          details['mrz'] = mrz;
          if (n < 2 && !mrz) {
            return _refus(details, 'Ce n\'est pas le verso d\'une carte AES. '
                'Retournez la carte et photographiez l\'autre face.');
          }
          return _ok(details, 'Verso de la carte AES reconnu.');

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
          final saisie = _clePlaque(plaqueSaisie ?? '');
          final texteCle = _clePlaque(texte);
          // Numéro tapé retrouvé tel quel, DANS L'ORDRE de la plaque
          final dansLOrdre = saisie.length >= 5 &&
              (texteCle.contains(saisie) || (lue != null && _clePlaque(lue) == saisie));
          // Chiffres en indice (petits caractères) mal lus ou non lus par
          // l'OCR : on tolère 1 ou 2 chiffres tapés absents de la photo.
          final texteEspaces = _normaliser(texte)
              .replaceAll(RegExp(r'[^A-Z0-9 ]'), '')
              .replaceAll('O', '0')
              .replaceAll('I', '1');
          final avecIndice = !dansLOrdre && saisie.length >= 7 &&
              _variantesSansIndice(saisie).any((r) => r.hasMatch(texteEspaces));
          if (lue == null && !dansLOrdre && !avecIndice) {
            return _refus(details, 'Aucune plaque d\'immatriculation lisible. '
                'Photographiez la plaque de face, de près, en entier.');
          }
          if (saisie.isNotEmpty) {
            final correspond = dansLOrdre || avecIndice;
            details['plaque_correspond'] = correspond;
            if (avecIndice) details['plaque_indice_tolere'] = true;
            if (!correspond) {
              if (lue != null && _memesMorceaux(lue, saisie)) {
                details['plaque_ordre'] = false;
                return _refus(details, 'Le numéro saisi (${plaqueSaisie!.trim()}) n\'est pas dans '
                    'le même ordre que sur la plaque. Saisissez-le comme sur la photo : $lue');
              }
              return _refus(details, 'La plaque lue (${lue ?? '?'}) ne correspond pas au numéro saisi '
                  '(${plaqueSaisie!.trim()}). Vérifiez le numéro ou reprenez la photo.');
            }
          }
          return _ok(details, 'Plaque ${lue ?? plaqueSaisie!.trim()} reconnue.');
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

  /// Confusions fréquentes de l'OCR dans une zone qui doit être en chiffres.
  static String _enChiffres(String s) {
    const map = {'O': '0', 'Q': '0', 'D': '0', 'I': '1', 'L': '1', 'Z': '2', 'S': '5', 'B': '8', 'G': '6'};
    return s.split('').map((c) => map[c] ?? c).join();
  }

  /// Plaque burkinabè actuelle (moto et voiture) sur 2 lignes :
  ///   0920        → numéro (4 chiffres)
  ///   1DQ 03      → série (1 chiffre + 2 lettres) + code (2 chiffres)
  /// soit « 0920 1DQ 03 ». L'ancien format (11 GH 1234) reste accepté.
  static String? _lirePlaque(String texte) {
    final t = _normaliser(texte);
    final nouveau = RegExp(
        r'(?<![A-Z0-9])([0-9OQDILZSBG]{4}) ?([0-9IL][A-Z0-9]{2}) ?([0-9OQDILZSBG]{2})(?![A-Z0-9])');
    for (final m in nouveau.allMatches(t)) {
      final numero = _enChiffres(m.group(1)!);
      final serie = _enChiffres(m.group(2)![0]) + m.group(2)!.substring(1);
      final code = _enChiffres(m.group(3)!);
      if (RegExp(r'^\d{4}$').hasMatch(numero) &&
          RegExp(r'^\d[A-Z0-9]{2}$').hasMatch(serie) &&
          RegExp(r'[A-Z]').hasMatch(serie.substring(1)) &&
          RegExp(r'^\d{2}$').hasMatch(code)) {
        return '$numero $serie $code';
      }
    }
    final ancien = RegExp(r'\b(\d{2})\s?([A-Z]{1,3})\s?(\d{2,4})\b').firstMatch(t);
    if (ancien == null) return null;
    return '${ancien.group(1)} ${ancien.group(2)} ${ancien.group(3)}';
  }

  /// Forme compacte pour comparer : sans espaces ni tirets, O→0 et I→1
  /// (appliqué des deux côtés, l'OCR confond souvent ces caractères).
  static String _clePlaque(String s) =>
      _compact(s).replaceAll('O', '0').replaceAll('I', '1');

  /// Mêmes morceaux que la plaque lue, mais dans un autre ordre
  /// (ex. « 1DQ 03 0920 » au lieu de « 0920 1DQ 03 ») → message dédié.
  static bool _memesMorceaux(String lue, String saisieCle) {
    final p = lue.split(' ').map(_clePlaque).toList();
    if (p.length != 3) return false;
    const ordres = [
      [0, 2, 1], [1, 0, 2], [1, 2, 0], [2, 0, 1], [2, 1, 0],
    ];
    return ordres.any((o) => o.map((i) => p[i]).join() == saisieCle);
  }

  /// Numéro saisi privé d'1 ou 2 chiffres consécutifs : ce sont les chiffres
  /// en indice que l'OCR peut manquer. Les autres caractères doivent être lus
  /// dans le même ordre, et à l'endroit du chiffre manquant la photo ne doit
  /// montrer AUCUN autre chiffre (sinon c'est une erreur de saisie, pas un
  /// indice non lu).
  static Iterable<RegExp> _variantesSansIndice(String saisieCle) sync* {
    String motif(String s) => s.split('').map(RegExp.escape).join(' ?');
    for (var n = 1; n <= 2; n++) {
      for (var i = 0; i + n <= saisieCle.length; i++) {
        final morceau = saisieCle.substring(i, i + n);
        if (!RegExp(r'^\d+$').hasMatch(morceau)) continue;
        final avant = saisieCle.substring(0, i);
        final apres = saisieCle.substring(i + n);
        if (avant.length + apres.length < 6) continue;
        if (avant.isEmpty) {
          yield RegExp('(?<![0-9])(?<![0-9] )${motif(apres)}');
        } else if (apres.isEmpty) {
          // Suivi d'un petit groupe de chiffres = un vrai chiffre lu, donc
          // une erreur de saisie. Un long numéro (autocollant QR) est ignoré.
          yield RegExp('${motif(avant)}(?! ?[0-9]{1,5}(?![0-9]))');
        } else {
          yield RegExp('${motif(avant)} ?${motif(apres)}');
        }
      }
    }
  }
}