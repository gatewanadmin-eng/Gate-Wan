// ignore_for_file: prefer_initializing_formals
import 'package:flutter/widgets.dart';
import 'package:gatewan/core/format/local_formatting.dart';
import 'package:gatewan/core/models/translation_data.dart';
import 'package:gatewan/core/translation/translation_engine.dart';

typedef CacheReader =
    String? Function(String sourceLang, String targetLang, String sourceText);
typedef CacheWriter =
    void Function(
      String sourceLang,
      String targetLang,
      String sourceText,
      String translatedText,
    );

/// Holds the selected UI language and translates UI strings on the device.
///
/// Persian and English texts come from the reviewed ARB files. Other languages
/// are translated from English by the installed on-device model and cached in
/// the encrypted database.
class AppTextController extends ChangeNotifier {
  AppTextController({
    required TranslationEngine engine,
    required CacheReader readCache,
    required CacheWriter writeCache,
    required bool Function(String languageCode) isSupportedByModel,
    bool Function(String languageCode)? isRtl,
    String initialLanguage = 'en',
  }) : _engine = engine,
       _readCache = readCache,
       _writeCache = writeCache,
       _isSupportedByModel = isSupportedByModel,
       _isRtl = isRtl ?? defaultIsRtl,
       _language = initialLanguage;

  final TranslationEngine _engine;
  final CacheReader _readCache;
  final CacheWriter _writeCache;
  final bool Function(String languageCode) _isSupportedByModel;
  final bool Function(String languageCode) _isRtl;

  String _language;
  final Map<String, String> _cache = {};
  final Set<String> _pending = {};
  final Set<String> _failed = {};
  Future<void> _queue = Future.value();

  String get language => _language;

  bool get isRtl => _isRtl(_language);

  bool get isBaseLanguage => _language == 'en' || _language == 'fa';

  bool supportsLanguage(String languageCode) =>
      languageCode == 'en' ||
      languageCode == 'fa' ||
      _isSupportedByModel(languageCode);

  static bool defaultIsRtl(String languageCode) {
    const rtlLanguages = {
      'ar',
      'arc',
      'ckb',
      'dv',
      'fa',
      'ha',
      'he',
      'iw',
      'khw',
      'ks',
      'ku',
      'ps',
      'sd',
      'ur',
      'yi',
    };
    return rtlLanguages.contains(languageCode.toLowerCase().split('-').first);
  }

  void setLanguage(String languageCode) {
    if (_language == languageCode) return;
    _language = languageCode;
    notifyListeners();
  }

  /// Clears transient state after a translation model is loaded or removed.
  void onModelChanged() {
    _pending.clear();
    _failed.clear();
    notifyListeners();
  }

  /// Returns [englishText] localized for the current UI language.
  ///
  /// When the target language is not reviewed (not fa/en), the text is
  /// translated on the device and cached. Until the translation is ready, or
  /// when no tested model supports the language, the English base is shown.
  String text(String englishText, {bool legal = false}) {
    final target = _language;
    if (target == 'en') return englishText;
    if (target == 'fa') return englishText;
    if (englishText.isEmpty || !_isSupportedByModel(target)) {
      return englishText;
    }
    final key = 'en|$target|$englishText';
    String? translated = _cache[key];
    if (translated == null) {
      translated = _readCache('en', target, englishText);
      if (translated != null) {
        _cache[key] = translated;
      }
    }
    if (translated == null) {
      _schedule(englishText, target, key);
      return englishText;
    }
    if (legal && translated != englishText) {
      return '$translated\nEnglish: $englishText';
    }
    return translated;
  }

  /// Translates a template with `{name}` placeholders and fills [values].
  ///
  /// Literal parts are translated separately so placeholders are never lost.
  String template(
    String englishTemplate,
    Map<String, String> values, {
    bool legal = false,
  }) {
    final target = _language;
    if (target == 'en' || target == 'fa') {
      return _fill(englishTemplate, values);
    }
    if (!_isSupportedByModel(target)) {
      return _fill(englishTemplate, values);
    }
    final pattern = RegExp(r'\{([a-zA-Z0-9_]+)\}');
    final buffer = StringBuffer();
    var index = 0;
    for (final match in pattern.allMatches(englishTemplate)) {
      final literal = englishTemplate.substring(index, match.start);
      if (literal.isNotEmpty) {
        buffer.write(text(literal));
      }
      final name = match.group(1)!;
      buffer.write(values[name] ?? match.group(0));
      index = match.end;
    }
    final tail = englishTemplate.substring(index);
    if (tail.isNotEmpty) {
      buffer.write(text(tail));
    }
    var result = buffer.toString();
    if (legal) {
      final english = _fill(englishTemplate, values);
      if (result != english) result = '$result\nEnglish: $english';
    }
    return result;
  }

  String _fill(String template, Map<String, String> values) {
    var result = template;
    for (final entry in values.entries) {
      result = result.replaceAll('{${entry.key}}', entry.value);
    }
    return result;
  }

  String digits(String input) => LocalFormatting.digits(input, _language);

  void _schedule(String source, String target, String key) {
    if (_pending.contains(key) || _failed.contains(key)) return;
    _pending.add(key);
    _queue = _queue.then((_) async {
      try {
        final translated = (await _engine.translate(
          text: source,
          sourceLang: 'en',
          targetLang: modelCodeFor(target),
        )).trim();
        if (translated.isNotEmpty) {
          _cache[key] = translated;
          _writeCache('en', target, source, translated);
          _failed.remove(key);
        } else {
          _failed.add(key);
        }
      } catch (_) {
        _failed.add(key);
      } finally {
        _pending.remove(key);
      }
      notifyListeners();
    });
  }
}

/// Makes [AppTextController] available to widgets and rebuilds on changes.
class AppTextScope extends InheritedNotifier<AppTextController> {
  const AppTextScope({
    super.key,
    required AppTextController controller,
    required super.child,
  }) : super(notifier: controller);

  static AppTextController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppTextScope>();
    assert(scope != null, 'AppTextScope is missing above this widget');
    return scope!.notifier!;
  }
}
