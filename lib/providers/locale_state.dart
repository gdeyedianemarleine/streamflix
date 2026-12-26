import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/l10n/app_strings.dart';

/// Gère la langue active de l'application (`'fr'` ou `'en'`) avec persistance
/// locale dans [SharedPreferences] sous la clé `wf_locale_code`.
class LocaleState extends ChangeNotifier {
  static const String _localeKey = 'wf_locale_code';

  String _langCode = 'fr';
  bool _initialized = false;

  String get langCode => _langCode;
  Locale get locale => Locale(_langCode);
  bool get isFrench => _langCode == 'fr';
  bool get initialized => _initialized;

  /// Charge le code langue persisté (`'fr'` par défaut).
  Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_localeKey);
      _langCode = _normalize(saved);
    } catch (_) {
      _langCode = 'fr';
    } finally {
      _initialized = true;
      notifyListeners();
    }
  }

  /// Définit la langue active (`'fr'` ou `'en'`) et la persiste localement.
  Future<void> setLanguage(String code) async {
    final normalized = _normalize(code);
    if (_langCode == normalized && _initialized) {
      return;
    }

    _langCode = normalized;
    _initialized = true;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_localeKey, normalized);
    } catch (_) {
      // Maintient la réactivité UI même si la persistance échoue.
    }
  }

  /// Bascule entre `'fr'` et `'en'`.
  Future<void> toggleLanguage() async {
    await setLanguage(isFrench ? 'en' : 'fr');
  }

  /// Traduit [key] selon la langue active via [AppStrings.t].
  String tr(String key) => AppStrings.t(key, _langCode);

  String _normalize(String? code) {
    if (code == null) return 'fr';
    return code.trim().toLowerCase().startsWith('en') ? 'en' : 'fr';
  }
}
