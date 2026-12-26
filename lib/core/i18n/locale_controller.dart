import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// UI languages that have a complete, reviewed ARB translation.
const List<Locale> supportedUiLocales = [Locale('en'), Locale('fa')];

/// Fallback language when the system or stored locale is not supported.
const Locale fallbackLocale = Locale('en');

/// Holds the UI locale: system locale by default, user override if chosen.
/// The override is stored locally; English is the fallback.
class LocaleController extends ChangeNotifier {
  LocaleController({Locale? initialOverride, Future<void> Function(String?)? persist})
      : _override = initialOverride,
        _persist = persist;

  static const String storageKey = 'ui_locale_override';

  Locale? _override;
  final Future<void> Function(String?)? _persist;

  /// Null means "follow the system language".
  Locale? get override => _override;

  /// Loads a stored override. Invalid values are ignored.
  static Future<LocaleController> load() async {
    Locale? stored;
    try {
      final prefs = await SharedPreferences.getInstance();
      final tag = prefs.getString(storageKey);
      if (tag != null) stored = parseSupportedLocale(tag);
    } catch (_) {
      // Storage is optional; fall back to system language.
    }
    return LocaleController(
      initialOverride: stored,
      persist: (tag) async {
        final prefs = await SharedPreferences.getInstance();
        if (tag == null) {
          await prefs.remove(storageKey);
        } else {
          await prefs.setString(storageKey, tag);
        }
      },
    );
  }

  /// The locale to use for the app, or null to follow the system language.
  Locale? get appLocale => _override;

  /// Returns a supported UI locale for [preferred], or English.
  static Locale resolveSupported(Locale preferred) {
    final match = parseSupportedLocale(preferred.toLanguageTag());
    if (match != null) return match;
    final byLang = parseSupportedLocale(preferred.languageCode);
    return byLang ?? fallbackLocale;
  }

  /// Detects the locale from the operating system with English fallback.
  static Locale detectSystemLocale({PlatformDispatcher? dispatcher}) {
    final d = dispatcher ?? PlatformDispatcher.instance;
    final preferred = d.locales.isNotEmpty ? d.locales.first : d.locale;
    return resolveSupported(preferred);
  }

  /// Parses a BCP-47 tag into a supported locale, or returns null.
  static Locale? parseSupportedLocale(String tag) {
    final normalized = tag.replaceAll('_', '-').toLowerCase();
    for (final locale in supportedUiLocales) {
      final code = locale.languageCode.toLowerCase();
      if (normalized == code || normalized.startsWith('$code-')) {
        return locale;
      }
    }
    return null;
  }

  /// Sets the locale override; null means follow the system language.
  Future<void> setOverride(Locale? locale) async {
    if (locale != null && parseSupportedLocale(locale.languageCode) == null) {
      throw ArgumentError('Unsupported UI locale: $locale');
    }
    _override = locale;
    notifyListeners();
    await _persist?.call(locale?.toLanguageTag());
  }
}
