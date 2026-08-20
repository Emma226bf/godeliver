import 'package:flutter/material.dart';
import '../services/app_settings.dart';
import '../l10n/translations.dart';
import '../theme/app_theme.dart';

/// Helper partagé pour :
/// 1. La salutation selon l'heure (Bonjour / Bon après-midi / Bonsoir)
/// 2. L'avatar de profil (photo, initiales ou icône générique)
class GreetingHelper {
  // ── Salutation ─────────────────────────────────────────────
  static String getGreeting() {
    final hour = DateTime.now().hour;
    if (hour >= 5 && hour < 12) return T.goodMorning;
    if (hour >= 12 && hour < 18) return T.goodAfternoon;
    return T.goodEvening;
  }

  static IconData getGreetingIcon() {
    final hour = DateTime.now().hour;
    if (hour >= 5 && hour < 12) return Icons.wb_twilight_rounded;
    if (hour >= 12 && hour < 18) return Icons.wb_sunny_rounded;
    return Icons.nights_stay_rounded;
  }

  static Color getGreetingIconColor() {
    final hour = DateTime.now().hour;
    if (hour >= 5 && hour < 12) return const Color(0xFFFF9800);
    if (hour >= 12 && hour < 18) return const Color(0xFFFFC107);
    return const Color(0xFF5C6BC0);
  }

  /// Widget de salutation à insérer sous le logo dans les accueils
  static Widget buildGreetingWidget(String? prenom) {
    final greeting  = getGreeting();
    final icon      = getGreetingIcon();
    final iconColor = getGreetingIconColor();
    final isDark    = appSettings.isDark;
    final textColor = AppTheme.textPrimary(isDark);
    final nomAffiche = (prenom != null && prenom.trim().isNotEmpty)
        ? ', ${prenom.trim()}' : '';

    return Row(
      children: [
        Icon(icon, size: 16, color: iconColor),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            '$greeting$nomAffiche',
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
          ),
        ),
      ],
    );
  }

  // ── Avatar de profil ────────────────────────────────────────
  static String getInitiales(String? prenom, String? nom) {
    final p = (prenom != null && prenom.trim().isNotEmpty)
        ? prenom.trim()[0].toUpperCase() : '';
    final n = (nom != null && nom.trim().isNotEmpty)
        ? nom.trim()[0].toUpperCase() : '';
    return '$p$n';
  }

  /// Avatar rond : photo → initiales → icône générique
  static Widget buildProfileAvatar({
    String? avatarUrl,
    String? prenom,
    String? nom,
    double size = 27,
    bool selected = false,
  }) {
    const accentColor   = AppTheme.primaryBlue;
    const inactiveColor = Color(0xFF64748B);
    final initiales  = getInitiales(prenom, nom);
    final hasPhoto   = avatarUrl != null && avatarUrl.trim().isNotEmpty;
    final borderColor = selected ? accentColor : Colors.transparent;

    return Container(
      width: size, height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: borderColor, width: 1.6),
      ),
      child: ClipOval(
        child: hasPhoto
            ? Image.network(
                avatarUrl,
                width: size, height: size, fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => _avatarFallback(
                  initiales, size,
                  selected ? accentColor : inactiveColor,
                ),
              )
            : _avatarFallback(
                initiales, size,
                selected ? accentColor : inactiveColor,
              ),
      ),
    );
  }

  static Widget _avatarFallback(String initiales, double size, Color color) {
    if (initiales.isEmpty) {
      return Container(
        color: color.withOpacity(0.1),
        child: Icon(Icons.person_rounded, size: size * 0.65, color: color),
      );
    }
    return Container(
      color: color.withOpacity(0.12),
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
