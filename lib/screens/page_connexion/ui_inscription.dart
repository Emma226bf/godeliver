import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'capture_piece.dart';

/// Éléments visuels communs à toute l'inscription (acheteur, vendeur,
/// livreur) : un seul style, compact et soigné.
class UiInscription {
  UiInscription._();

  static const bleu = Color(0xFF1A56DB);
  static const bleuClair = Color(0xFF2196F3);
  static const vert = Color(0xFF00C48C);
  static const succes = Color(0xFF16A34A);
  static const fond = Color(0xFFF4F7FB);
  static const texte = Color(0xFF0F172A);
  static const gris = Color(0xFF64748B);
  static const bord = Color(0xFFE2E8F0);

  static const degrade = LinearGradient(
    colors: [bleuClair, vert],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static InputDecoration decoration(String hint, IconData icone) => InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Color(0xFFB0B8C4), fontSize: 13),
        prefixIcon: Icon(icone, size: 19, color: gris),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
        filled: true,
        fillColor: const Color(0xFFF8FAFC),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: bord),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: bleuClair, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFEF4444)),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFEF4444), width: 1.6),
        ),
      );
}

// ─── En-tête dégradé avec les étapes ─────────────────────────────────────────
class EnTeteInscription extends StatelessWidget {
  final String titre;
  final String sousTitre;
  final List<String> etapes;
  final int etapeActuelle;
  final VoidCallback onRetour;
  final IconData icone;

  const EnTeteInscription({
    super.key,
    required this.titre,
    required this.sousTitre,
    required this.etapes,
    required this.etapeActuelle,
    required this.onRetour,
    this.icone = Icons.person_add_alt_1_rounded,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: UiInscription.degrade,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(26)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 16, 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              IconButton(
                onPressed: onRetour,
                icon: Icon(
                  etapeActuelle == 0 ? Icons.close_rounded : Icons.arrow_back_ios_new_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Étape ${etapeActuelle + 1} / ${etapes.length}',
                  style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
                ),
              ),
            ]),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 0, 0),
              child: Row(children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icone, color: Colors.white, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(titre,
                        style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 2),
                    Text(sousTitre,
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 12.5)),
                  ]),
                ),
              ]),
            ),
            const SizedBox(height: 16),
            // Étapes
            Padding(
              padding: const EdgeInsets.only(left: 12),
              child: Row(
                children: List.generate(etapes.length, (i) {
                  final fait = i < etapeActuelle;
                  final actuelle = i == etapeActuelle;
                  return Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        height: 4,
                        margin: const EdgeInsets.only(right: 4),
                        decoration: BoxDecoration(
                          color: fait || actuelle ? Colors.white : Colors.white.withValues(alpha: 0.3),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        etapes[i],
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: actuelle ? 1 : 0.75),
                          fontSize: 10,
                          fontWeight: actuelle ? FontWeight.w800 : FontWeight.w500,
                        ),
                      ),
                    ]),
                  );
                }),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

// ─── Carte de section ────────────────────────────────────────────────────────
class CarteSection extends StatelessWidget {
  final IconData icone;
  final String titre;
  final String? sousTitre;
  final Widget child;
  final Color couleur;

  const CarteSection({
    super.key,
    required this.icone,
    required this.titre,
    this.sousTitre,
    required this.child,
    this.couleur = UiInscription.bleu,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: UiInscription.bord),
        boxShadow: [
          BoxShadow(color: UiInscription.bleu.withValues(alpha: 0.05), blurRadius: 14, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: couleur.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icone, color: couleur, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(titre,
                  style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: UiInscription.texte)),
              if (sousTitre != null)
                Text(sousTitre!, style: const TextStyle(fontSize: 11.5, color: UiInscription.gris)),
            ]),
          ),
        ]),
        const SizedBox(height: 14),
        child,
      ]),
    );
  }
}

// ─── Champ de saisie ─────────────────────────────────────────────────────────
class ChampInscription extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData icone;
  final TextInputType clavier;
  final String? Function(String?)? validator;
  final VoidCallback? onTap;
  final int lignes;

  const ChampInscription({
    super.key,
    required this.controller,
    required this.label,
    required this.hint,
    required this.icone,
    this.clavier = TextInputType.text,
    this.validator,
    this.onTap,
    this.lignes = 1,
  });

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: UiInscription.texte)),
      const SizedBox(height: 6),
      TextFormField(
        controller: controller,
        keyboardType: clavier,
        validator: validator,
        readOnly: onTap != null,
        onTap: onTap,
        maxLines: lignes,
        style: const TextStyle(fontSize: 14, color: UiInscription.texte),
        decoration: UiInscription.decoration(hint, icone),
      ),
    ]);
  }
}

// ─── Bulle d'information ─────────────────────────────────────────────────────
class BulleInfo extends StatelessWidget {
  final IconData icone;
  final String texte;
  final Color couleur;

  const BulleInfo({super.key, required this.texte, this.icone = Icons.info_outline_rounded, this.couleur = UiInscription.bleu});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: couleur.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icone, size: 16, color: couleur),
        const SizedBox(width: 8),
        Expanded(child: Text(texte, style: TextStyle(fontSize: 11.5, color: couleur, height: 1.4))),
      ]),
    );
  }
}

// ─── Choix de la pièce d'identité (CNIB / Passeport / Carte AES) ────────────
class ChoixPieceIdentite extends StatelessWidget {
  final String valeur;
  final ValueChanged<String> onChange;

  const ChoixPieceIdentite({super.key, required this.valeur, required this.onChange});

  static const options = [
    ('CNIB', Icons.badge_outlined, 'Recto + verso'),
    ('Passeport', Icons.menu_book_rounded, 'Page photo'),
    ('Carte AES', Icons.credit_card_rounded, 'Recto + verso'),
  ];

  @override
  Widget build(BuildContext context) {
    return Row(
      children: options.map((o) {
        final sel = valeur == o.$1;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: o.$1 == 'Carte AES' ? 0 : 8),
            child: GestureDetector(
              onTap: () => onChange(o.$1),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
                decoration: BoxDecoration(
                  gradient: sel ? UiInscription.degrade : null,
                  color: sel ? null : const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: sel ? Colors.transparent : UiInscription.bord),
                ),
                child: Column(children: [
                  Icon(o.$2, size: 20, color: sel ? Colors.white : UiInscription.gris),
                  const SizedBox(height: 4),
                  Text(o.$1,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: sel ? Colors.white : UiInscription.texte,
                      )),
                  Text(o.$3,
                      style: TextStyle(
                        fontSize: 9.5,
                        color: sel ? Colors.white.withValues(alpha: 0.85) : UiInscription.gris,
                      )),
                ]),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

// ─── Tuile photo compacte (≈ 64 px) ──────────────────────────────────────────
/// Remplace les grands cadres photo : miniature + titre + état + bouton.
class TuilePhoto extends StatelessWidget {
  final String titre;
  final String? sousTitre;
  final XFile? fichier;
  final PieceCapturee? piece;
  final VoidCallback onTap;
  final IconData icone;
  final bool optionnelle;

  const TuilePhoto({
    super.key,
    required this.titre,
    required this.onTap,
    this.sousTitre,
    this.fichier,
    this.piece,
    this.icone = Icons.photo_camera_outlined,
    this.optionnelle = false,
  });

  @override
  Widget build(BuildContext context) {
    final photo = piece?.fichier ?? fichier;
    final fait = photo != null;

    // État du contrôle automatique
    String etat;
    Color couleurEtat;
    IconData iconeEtat;
    if (!fait) {
      etat = sousTitre ?? (optionnelle ? 'Optionnel' : 'À photographier');
      couleurEtat = UiInscription.gris;
      iconeEtat = Icons.radio_button_unchecked_rounded;
    } else if (piece == null) {
      etat = 'Photo ajoutée';
      couleurEtat = UiInscription.succes;
      iconeEtat = Icons.check_circle_rounded;
    } else if (piece!.forcee) {
      etat = 'Non reconnue — vérification manuelle';
      couleurEtat = Colors.red;
      iconeEtat = Icons.report_gmailerrorred_rounded;
    } else if (piece!.verification.verifie) {
      etat = piece!.verification.message;
      couleurEtat = UiInscription.succes;
      iconeEtat = Icons.verified_rounded;
    } else {
      etat = 'Sera vérifiée par notre équipe';
      couleurEtat = Colors.orange.shade700;
      iconeEtat = Icons.hourglass_top_rounded;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: fait ? couleurEtat.withValues(alpha: 0.05) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: fait ? couleurEtat.withValues(alpha: 0.35) : UiInscription.bord),
            ),
            child: Row(children: [
              // Miniature ou icône
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 52,
                  height: 52,
                  child: fait
                      ? _Miniature(photo, key: ValueKey(photo.path))
                      : Container(
                          color: UiInscription.bleu.withValues(alpha: 0.08),
                          child: Icon(icone, color: UiInscription.bleu, size: 24),
                        ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(titre,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: UiInscription.texte)),
                  const SizedBox(height: 3),
                  Row(children: [
                    Icon(iconeEtat, size: 13, color: couleurEtat),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(etat,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 11, color: couleurEtat, fontWeight: FontWeight.w600)),
                    ),
                  ]),
                ]),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  gradient: fait ? null : UiInscription.degrade,
                  color: fait ? Colors.white : null,
                  borderRadius: BorderRadius.circular(10),
                  border: fait ? Border.all(color: UiInscription.bord) : null,
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(fait ? Icons.refresh_rounded : Icons.photo_camera_rounded,
                      size: 15, color: fait ? UiInscription.texte : Colors.white),
                  const SizedBox(width: 4),
                  Text(fait ? 'Reprendre' : 'Prendre',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: fait ? UiInscription.texte : Colors.white,
                      )),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Miniature d'une photo, compatible web et mobile (lue une seule fois).
class _Miniature extends StatefulWidget {
  final XFile fichier;
  const _Miniature(this.fichier, {super.key});

  @override
  State<_Miniature> createState() => _MiniatureState();
}

class _MiniatureState extends State<_Miniature> {
  late Future<Uint8List> _octets = widget.fichier.readAsBytes();

  @override
  void didUpdateWidget(covariant _Miniature ancien) {
    super.didUpdateWidget(ancien);
    if (ancien.fichier.path != widget.fichier.path) {
      _octets = widget.fichier.readAsBytes();
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Uint8List>(
      future: _octets,
      builder: (_, snap) => snap.hasData
          ? Image.memory(snap.data!, fit: BoxFit.cover)
          : Container(color: const Color(0xFFE2E8F0)),
    );
  }
}

// ─── Barre d'actions en bas ──────────────────────────────────────────────────
class BarreActionsInscription extends StatelessWidget {
  final bool afficherRetour;
  final VoidCallback? onRetour;
  final VoidCallback? onContinuer;
  final String libelle;
  final bool chargement;
  final String? aide;

  const BarreActionsInscription({
    super.key,
    required this.afficherRetour,
    required this.onRetour,
    required this.onContinuer,
    required this.libelle,
    this.chargement = false,
    this.aide,
  });

  @override
  Widget build(BuildContext context) {
    final actif = onContinuer != null && !chargement;
    return Container(
      padding: EdgeInsets.fromLTRB(16, 10, 16, MediaQuery.of(context).padding.bottom + 12),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 12, offset: const Offset(0, -3))],
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        if (aide != null) ...[
          Text(aide!, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11.5, color: UiInscription.gris)),
          const SizedBox(height: 8),
        ],
        Row(children: [
          if (afficherRetour) ...[
            SizedBox(
              height: 50,
              width: 50,
              child: OutlinedButton(
                onPressed: chargement ? null : onRetour,
                style: OutlinedButton.styleFrom(
                  padding: EdgeInsets.zero,
                  side: const BorderSide(color: UiInscription.bord),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: const Icon(Icons.arrow_back_rounded, color: UiInscription.texte),
              ),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: GestureDetector(
              onTap: actif ? onContinuer : null,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                height: 50,
                decoration: BoxDecoration(
                  gradient: actif ? UiInscription.degrade : null,
                  color: actif ? null : const Color(0xFFE2E8F0),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: actif
                      ? [BoxShadow(color: UiInscription.vert.withValues(alpha: 0.3), blurRadius: 12, offset: const Offset(0, 4))]
                      : null,
                ),
                child: Center(
                  child: chargement
                      ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                      : Row(mainAxisSize: MainAxisSize.min, children: [
                          Text(libelle,
                              style: TextStyle(
                                color: actif ? Colors.white : UiInscription.gris,
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                              )),
                          const SizedBox(width: 6),
                          Icon(Icons.arrow_forward_rounded, size: 18, color: actif ? Colors.white : UiInscription.gris),
                        ]),
                ),
              ),
            ),
          ),
        ]),
      ]),
    );
  }
}

// ─── Ligne de récapitulatif ─────────────────────────────────────────────────
class LigneRecap extends StatelessWidget {
  final IconData icone;
  final String label;
  final String valeur;
  final Color? couleurValeur;

  const LigneRecap({super.key, required this.icone, required this.label, required this.valeur, this.couleurValeur});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icone, size: 16, color: UiInscription.gris),
        const SizedBox(width: 10),
        SizedBox(width: 110, child: Text(label, style: const TextStyle(fontSize: 12.5, color: UiInscription.gris))),
        Expanded(
          child: Text(
            valeur.trim().isEmpty ? '—' : valeur,
            textAlign: TextAlign.right,
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: couleurValeur ?? UiInscription.texte),
          ),
        ),
      ]),
    );
  }
}
