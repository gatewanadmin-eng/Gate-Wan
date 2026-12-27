// ignore_for_file: prefer_initializing_formals
import 'package:flutter/foundation.dart';
import 'package:gatewan/core/data/app_database.dart';
import 'package:gatewan/core/device/hardware.dart';
import 'package:gatewan/core/i18n/app_text.dart';
import 'package:gatewan/core/models/translation_data.dart';
import 'package:gatewan/core/network/connectivity.dart';
import 'package:gatewan/core/security/auth_service.dart';
import 'package:gatewan/core/translation/model_download.dart';
import 'package:gatewan/core/translation/model_manager.dart';
import 'package:gatewan/core/translation/translation_engine.dart';

/// Wires the services of step 2 together and keeps small UI states.
class AppController extends ChangeNotifier {
  AppController({
    required this.db,
    required this.catalog,
    required this.manifest,
    required this.hardware,
    required this.graphics,
    required this.auth,
    required this.connectivity,
    required this.engine,
    required this.modelManager,
    required this.download,
    required this.supportDirectoryPath,
    String? initialLanguage,
  }) : _initialLanguage = initialLanguage {
    final language = _initialLanguage ?? _storedOrSystemLanguage();
    text = AppTextController(
      engine: engine,
      readCache: (sourceLang, targetLang, sourceText) =>
          db.readCachedTranslation(sourceLang, targetLang, sourceText),
      writeCache: (sourceLang, targetLang, sourceText, translatedText) =>
          db.writeCachedTranslation(
            sourceLang: sourceLang,
            targetLang: targetLang,
            sourceText: sourceText,
            translatedText: translatedText,
          ),
      isSupportedByModel: modelManager.supportsLanguageByEngine,
      isRtl: (code) {
        final info = catalog.language(code);
        return info?.rtl ?? AppTextController.defaultIsRtl(code);
      },
      initialLanguage: language,
    );
    download.addListener(_onDownloadChanged);
  }

  static const uiLanguageKey = 'ui.language.v1';
  static const selectedCountryKey = 'ui.country.v1';
  static const welcomeShownKey = 'home.welcome_shown.v1';

  final AppDatabase db;
  final LanguageCatalog catalog;
  final ModelManifest manifest;
  final HardwareInfo hardware;
  final GraphicsQualityController graphics;
  final AuthService auth;
  final ConnectivityController connectivity;
  final TranslationEngine engine;
  final ModelManager modelManager;
  final ModelDownloadController download;
  final String supportDirectoryPath;
  final String? _initialLanguage;
  late final AppTextController text;

  bool _booted = false;
  bool _disposed = false;
  DownloadStatus _lastDownloadStatus = DownloadStatus.idle;

  bool get booted => _booted;

  String _storedOrSystemLanguage() {
    final stored = db.readMeta(uiLanguageKey);
    if (stored != null && stored.isNotEmpty) return stored;
    final system = PlatformDispatcher.instance.locale.languageCode;
    return system == 'fa' ? 'fa' : 'en';
  }

  Future<void> initialize() async {
    await modelManager.initializeEngine();
    text.onModelChanged();
    connectivity.start();
    _booted = true;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void _onDownloadChanged() {
    final status = download.status;
    if (status == DownloadStatus.installed &&
        _lastDownloadStatus != DownloadStatus.installed) {
      text.onModelChanged();
    }
    _lastDownloadStatus = status;
    _notify();
  }

  void setLanguage(String code) {
    db.writeMeta(uiLanguageKey, code);
    text.setLanguage(code);
    _notify();
  }

  String? get selectedCountryCode => db.readMeta(selectedCountryKey);

  CountryInfo? get selectedCountry {
    final code = selectedCountryCode;
    if (code == null) return null;
    return catalog.country(code);
  }

  ModelRecommendation? get recommendation {
    final country = selectedCountry;
    if (country == null) return null;
    return modelManager.recommendFor(country, graphics.tier);
  }

  void selectCountry(String iso2) {
    final country = catalog.country(iso2);
    if (country == null) return;
    db.writeMeta(selectedCountryKey, country.iso2);
    _notify();
  }

  Future<void> prepareDownload() async {
    final rec = recommendation;
    if (rec == null) return;
    await download.prepare(rec);
  }

  bool get welcomePending => db.readMeta(welcomeShownKey) != '1';

  void markWelcomeShown() {
    db.writeMeta(welcomeShownKey, '1');
  }

  Future<void> signIn(String reason) async {
    await auth.signIn(reason: reason);
    _notify();
  }

  void signOut() {
    auth.signOut();
    _notify();
  }

  @override
  void dispose() {
    _disposed = true;
    download.removeListener(_onDownloadChanged);
    connectivity.dispose();
    graphics.dispose();
    text.dispose();
    super.dispose();
  }
}
