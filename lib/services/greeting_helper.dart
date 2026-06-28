import 'package:flutter/material.dart';

/// Calcule la salutation à afficher en fonction de l'heure actuelle,
/// avec une icône Material assortie (pas d'emoji, pour rester cohérent
/// avec le reste de l'interface).
///
/// Plages horaires :
///   - 05h-12h  → "Bonjour"        + soleil levant
///   - 12h-18h  → "Bon après-midi" + soleil
///   - 18h-05h  → "Bonsoir"        + lune
class GreetingHelper {
  static String getGreeting() {
    final hour = DateTime.now().hour;
    if (hour >= 5 && hour < 12) {
      return 'Bonjour';
    } else if (hour >= 12 && hour < 18) {
      return 'Bon après-midi';
    } else {
      return 'Bonsoir';
    }
  }

  static IconData getGreetingIcon() {
    final hour = DateTime.now().hour;
    if (hour >= 5 && hour < 12) {
      return Icons.wb_twilight_rounded; // Lever de soleil
    } else if (hour >= 12 && hour < 18) {
      return Icons.wb_sunny_rounded; // Soleil
    } else {
      return Icons.nights_stay_rounded; // Nuit
    }
  }

  static Color getGreetingIconColor() {
    final hour = DateTime.now().hour;
    if (hour >= 5 && hour < 12) {
      return const Color(0xFFFF9800); // Orange doux (lever de soleil)
    } else if (hour >= 12 && hour < 18) {
      return const Color(0xFFFFC107); // Jaune soleil
    } else {
      return const Color(0xFF5C6BC0); // Bleu nuit
    }
  }

  /// Construit directement le widget de salutation complet,
  /// prêt à insérer sous le logo dans les écrans d'accueil.
  /// [prenom] : prénom de l'utilisateur connecté (peut être vide/null
  /// si le profil n'est pas encore chargé — affiche alors juste la
  /// salutation sans nom).
  static Widget buildGreetingWidget(String? prenom) {
    final greeting = getGreeting();
    final icon = getGreetingIcon();
    final iconColor = getGreetingIconColor();
    final nomAffiche = (prenom != null && prenom.trim().isNotEmpty)
        ? ', ${prenom.trim()}'
        : '';

    return Row(
      children: [
        Icon(icon, size: 16, color: iconColor),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            '$greeting$nomAffiche',
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1A1A2E),
            ),
          ),
        ),
      ],
    );
  }

  // ── Avatar de profil (photo ou initiales) ──────────────────────
  //
  // Utilisé à la place de l'icône générique "personne" dans les
  // barres de navigation des 3 écrans d'accueil (acheteur, livreur,
  // vendeur). Affiche :
  //   - la photo de profil (avatar_url) si elle existe ;
  //   - sinon les initiales (prénom + nom) sur un fond coloré ;
  //   - sinon une icône générique en dernier recours (profil non
  //     chargé ou totalement vide).

  /// Calcule les initiales à afficher à partir du prénom et du nom.
  /// Retourne une chaîne vide si aucun des deux n'est disponible.
  static String getInitiales(String? prenom, String? nom) {
    final p = (prenom != null && prenom.trim().isNotEmpty)
        ? prenom.trim()[0].toUpperCase()
        : '';
    final n = (nom != null && nom.trim().isNotEmpty)
        ? nom.trim()[0].toUpperCase()
        : '';
    return '$p$n';
  }

  /// Construit l'avatar rond à utiliser comme bouton "Profil" dans les
  /// barres de navigation.
  ///
  /// [avatarUrl] : URL de la photo de profil (network ou signée),
  /// null/vide si aucune photo n'a été uploadée.
  /// [prenom] / [nom] : utilisés pour générer les initiales en
  /// fallback si pas de photo.
  /// [size] : diamètre du cercle (légèrement plus grand que l'icône
  /// générique qu'il remplace, ~26-28px, pour bien voir la photo).
  /// [selected] : applique la couleur d'accent GoDeliver à la bordure
  /// quand l'onglet Profil est actif, pour rester cohérent avec le
  /// style des autres icônes de la barre de navigation.
  static Widget buildProfileAvatar({
    String? avatarUrl,
    String? prenom,
    String? nom,
    double size = 27,
    bool selected = false,
  }) {
    const accentColor = Color(0xFF1A56DB);
    const inactiveColor = Color(0xFF64748B);
    final initiales = getInitiales(prenom, nom);
    final hasPhoto = avatarUrl != null && avatarUrl.trim().isNotEmpty;
    final borderColor = selected ? accentColor : Colors.transparent;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: borderColor, width: 1.6),
      ),
      child: ClipOval(
        child: hasPhoto
            ? Image.network(
                avatarUrl,
                width: size,
                height: size,
                fit: BoxFit.cover,
                // Si l'image réseau échoue à charger (lien expiré,
                // pas de connexion), on retombe sur les initiales
                // plutôt que de casser l'affichage.
                errorBuilder: (_, __, ___) => _avatarFallback(
                  initiales,
                  size,
                  selected ? accentColor : inactiveColor,
                ),
              )
            : _avatarFallback(
                initiales,
                size,
                selected ? accentColor : inactiveColor,
              ),
      ),
    );
  }

  /// Cercle de repli affiché quand il n'y a pas de photo de profil :
  /// initiales sur fond coloré, ou icône générique si même les
  /// initiales sont indisponibles (profil pas encore chargé).
  static Widget _avatarFallback(String initiales, double size, Color color) {
    if (initiales.isEmpty) {
      return Container(
        color: color.withValues(alpha: 0.1),
        child: Icon(Icons.person_rounded, size: size * 0.65, color: color),
      );
    }
    return Container(
      color: color.withValues(alpha: 0.12),
      alignment: Alignment.center,
      child: Text(
        initiales,
        style: TextStyle(
          fontSize: size * 0.4,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }
}
