// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Gate Wan, digital services network';

  @override
  String get slogan => 'Gate Wan, digital services network';

  @override
  String get logIn => 'Log in';

  @override
  String get signUp => 'Sign up';

  @override
  String get language => 'Language';

  @override
  String get languageSystem => 'System language';

  @override
  String get languageEnglish => 'English';

  @override
  String get languagePersian => 'فارسی';

  @override
  String get translationTitle => 'Translation';

  @override
  String get translationTarget => 'Translate from English to:';

  @override
  String get translationInputLabel => 'Text to translate';

  @override
  String get translationInputHint => 'Type a sentence...';

  @override
  String get translateButton => 'Translate';

  @override
  String get translating => 'Translating...';

  @override
  String get cancel => 'Cancel';

  @override
  String get resultLabel => 'Translation';

  @override
  String get modelSectionTitle => 'Translation model';

  @override
  String get modelNotDownloaded => 'The model is not downloaded.';

  @override
  String get modelDownloaded => 'The model is ready.';

  @override
  String get modelCorrupted =>
      'Model files are incomplete. Delete and download again.';

  @override
  String get download => 'Download';

  @override
  String downloadingProgress(int percent) {
    return 'Downloading $percent%';
  }

  @override
  String get downloadPaused => 'Download stopped. You can resume it later.';

  @override
  String get deleteModel => 'Delete model';

  @override
  String get retry => 'Retry';

  @override
  String get errNoInternet =>
      'No internet connection. Check your connection and try again.';

  @override
  String errNoSpace(int needed, int available) {
    return 'Not enough free disk space. Needed: $needed MB, available: $available MB.';
  }

  @override
  String get errChecksum =>
      'The downloaded file is corrupted (checksum mismatch). Try again.';

  @override
  String get errModelMissing => 'The translation model is not downloaded yet.';

  @override
  String get errUnsupportedLanguage =>
      'This language is not supported by the available model.';

  @override
  String get errEngineUnavailable =>
      'The translation engine is not available on this device.';

  @override
  String get errRamLow => 'Not enough free memory to run translation.';

  @override
  String get errCancelled => 'Translation was cancelled.';

  @override
  String errTranslateFailed(String message) {
    return 'Translation failed: $message';
  }

  @override
  String errDownloadFailed(String message) {
    return 'Download failed: $message';
  }

  @override
  String get unsupportedLanguageNote =>
      'This language has no offline engine yet. English fallback is shown.';

  @override
  String get aboutTranslation =>
      'On-device translation. No text leaves this device.';
}
