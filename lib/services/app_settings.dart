import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Gère les paramètres globaux de l'application :
/// - Langue (français / anglais)
/// - Thème (clair / sombre)
///
/// Persisté via SharedPreferences. Notifie les widgets
/// qui l'écoutent via ChangeNotifier (Provider).
class AppSettings extends ChangeNotifier {
  static final AppSettings _instance = AppSettings._internal();
  factory AppSettings() => _instance;
  AppSettings._internal();

  // ── État interne ──────────────────────────────────────────
  ThemeMode _themeMode = ThemeMode.light;
  String _languageCode = 'fr'; // 'fr' ou 'en'

  ThemeMode get themeMode => _themeMode;
  String get languageCode => _languageCode;
  bool get isDark => _themeMode == ThemeMode.dark;
  bool get isFrench => _languageCode == 'fr';

  // ── Chargement depuis SharedPreferences ──────────────────
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final theme = prefs.getString('app_theme') ?? 'light';
    final lang = prefs.getString('app_language') ?? 'fr';
    _themeMode = theme == 'dark' ? ThemeMode.dark : ThemeMode.light;
    _languageCode = lang;
    notifyListeners();
  }

  // ── Changement de thème ──────────────────────────────────
  Future<void> setTheme(ThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('app_theme', mode == ThemeMode.dark ? 'dark' : 'light');
  }

  Future<void> toggleTheme() async {
    await setTheme(_themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark);
  }

  // ── Changement de langue ─────────────────────────────────
  Future<void> setLanguage(String code) async {
    _languageCode = code;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('app_language', code);
  }
}

/// Instance globale accessible partout dans l'app
final appSettings = AppSettings();
