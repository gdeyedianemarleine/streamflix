import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Gère le thème actif de l'application (sombre / clair) avec persistance
/// locale dans [SharedPreferences] sous la clé `wf_theme_mode`.
class ThemeState extends ChangeNotifier {
  static const String _themeModeKey = 'wf_theme_mode';

  ThemeMode _themeMode = ThemeMode.dark;
  bool _initialized = false;

  ThemeMode get themeMode => _themeMode;
  bool get isDark => _themeMode == ThemeMode.dark;
  bool get initialized => _initialized;

  /// Charge la préférence de thème sauvegardée (`dark` par défaut).
  Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_themeModeKey);
      if (saved == 'light') {
        _themeMode = ThemeMode.light;
      } else {
        _themeMode = ThemeMode.dark;
      }
    } catch (_) {
      _themeMode = ThemeMode.dark;
    } finally {
      _initialized = true;
      notifyListeners();
    }
  }

  /// Bascule entre le mode sombre et le mode clair.
  Future<void> toggleTheme() async {
    await setThemeMode(isDark ? ThemeMode.light : ThemeMode.dark);
  }

  /// Définit explicitement le mode de thème (`dark` ou `light`) et le persiste.
  Future<void> setThemeMode(ThemeMode mode) async {
    final normalized =
        mode == ThemeMode.light ? ThemeMode.light : ThemeMode.dark;
    if (_themeMode == normalized && _initialized) {
      return;
    }

    _themeMode = normalized;
    _initialized = true;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _themeModeKey,
        normalized == ThemeMode.light ? 'light' : 'dark',
      );
    } catch (_) {
      // Garde l'interface réactive même si le stockage échoue.
    }
  }
}
