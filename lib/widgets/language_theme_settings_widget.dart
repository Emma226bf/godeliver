import 'package:flutter/material.dart';
import '../services/app_settings.dart';
import '../l10n/translations.dart';
import '../theme/app_theme.dart';

class LanguageThemeSettingsWidget extends StatefulWidget {
  const LanguageThemeSettingsWidget({super.key});
  @override
  State<LanguageThemeSettingsWidget> createState() =>
      _LanguageThemeSettingsWidgetState();
}

class _LanguageThemeSettingsWidgetState
    extends State<LanguageThemeSettingsWidget> {
  @override
  void initState() {
    super.initState();
    appSettings.addListener(_refresh);
  }

  @override
  void dispose() {
    appSettings.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() { if (mounted) setState(() {}); }

  @override
  Widget build(BuildContext context) {
    final isDark   = appSettings.isDark;
    final sectionBg = AppTheme.sectionBg(isDark);
    final textPrim  = AppTheme.textPrimary(isDark);
    final textSec   = AppTheme.textSecondary(isDark);
    final border    = AppTheme.borderColor(isDark);
    final cardColor = AppTheme.cardColor(isDark);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: sectionBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Text(
              T.preferences,
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: textPrim),
            ),
          ),

          // ── Langue ──
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                Icon(Icons.language_rounded, size: 20, color: textSec),
                const SizedBox(width: 12),
                Expanded(child: Text(T.language,
                    style: TextStyle(fontSize: 14, color: textPrim, fontWeight: FontWeight.w500))),
                // Boutons langue (pas de DropdownButton pour éviter les bugs de couleur)
                _LangBtn(label: 'FR', code: 'fr', isDark: isDark, currentLang: appSettings.languageCode),
                const SizedBox(width: 8),
                _LangBtn(label: 'EN', code: 'en', isDark: isDark, currentLang: appSettings.languageCode),
              ],
            ),
          ),

          Divider(color: border, height: 1, indent: 16, endIndent: 16),

          // ── Thème ──
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                Icon(isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                    size: 20, color: textSec),
                const SizedBox(width: 12),
                Expanded(child: Text(T.theme,
                    style: TextStyle(fontSize: 14, color: textPrim, fontWeight: FontWeight.w500))),
                _ThemeBtn(
                  icon: Icons.light_mode_rounded,
                  label: T.lightTheme,
                  isSelected: !isDark,
                  isDark: isDark,
                  onTap: () => appSettings.setTheme(ThemeMode.light),
                ),
                const SizedBox(width: 6),
                _ThemeBtn(
                  icon: Icons.dark_mode_rounded,
                  label: T.darkTheme,
                  isSelected: isDark,
                  isDark: isDark,
                  onTap: () => appSettings.setTheme(ThemeMode.dark),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Bouton langue ─────────────────────────────────────────
class _LangBtn extends StatelessWidget {
  final String label;
  final String code;
  final bool isDark;
  final String currentLang;
  const _LangBtn({required this.label, required this.code, required this.isDark, required this.currentLang});

  @override
  Widget build(BuildContext context) {
    final isSelected = currentLang == code;
    const primary = AppTheme.primaryBlue;
    return GestureDetector(
      onTap: () async {
        await appSettings.setLanguage(code);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(code == 'en'
                ? 'Language changed to English'
                : 'Langue changée en Français'),
            duration: const Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
          ));
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? primary : AppTheme.inputFill(isDark),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: isSelected ? primary : AppTheme.borderColor(isDark)),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: isSelected ? Colors.white : AppTheme.textSecondary(isDark),
          ),
        ),
      ),
    );
  }
}

// ── Bouton thème ──────────────────────────────────────────
class _ThemeBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final bool isDark;
  final VoidCallback onTap;
  const _ThemeBtn({required this.icon, required this.label,
      required this.isSelected, required this.isDark, required this.onTap});

  @override
  Widget build(BuildContext context) {
    const primary = AppTheme.primaryBlue;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? primary : AppTheme.inputFill(isDark),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: isSelected ? primary : AppTheme.borderColor(isDark)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: isSelected ? Colors.white : AppTheme.textSecondary(isDark)),
            const SizedBox(width: 4),
            Text(label, style: TextStyle(
              fontSize: 12,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              color: isSelected ? Colors.white : AppTheme.textSecondary(isDark),
            )),
          ],
        ),
      ),
    );
  }
}
