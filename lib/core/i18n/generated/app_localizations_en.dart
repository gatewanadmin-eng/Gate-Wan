// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Gate Wan';

  @override
  String get appSubtitle => 'Digital services network';

  @override
  String get foundationError => 'The app could not prepare local storage.';

  @override
  String get loading => 'Preparing…';

  @override
  String get offlineTitle => 'No internet connection';

  @override
  String get offlineMessage => 'Turn on your internet connection to continue.';

  @override
  String get connectButton => 'Connect';

  @override
  String get connectOpening => 'Opening internet settings…';

  @override
  String get manualConnectHelp =>
      'Unfortunately, the app cannot connect to the internet automatically. Please turn on your internet manually and click the load button again.';

  @override
  String get checkingConnection => 'Checking connection…';

  @override
  String get languageAndTranslation => 'Language and translation';

  @override
  String get languageTitle => 'App language';

  @override
  String languageCurrent(String language) {
    return 'Current language: $language';
  }

  @override
  String get chooseLanguage => 'Choose language';

  @override
  String get languageSearchHint => 'Search language';

  @override
  String get languageNeedsModel =>
      'To show the app in this language, a translation model is needed. First choose a country and download the model.';

  @override
  String get languageUnsupportedByModel =>
      'This language is not supported by the installed model. Text is shown in English.';

  @override
  String get countryAndModel => 'Country and translation model';

  @override
  String get chooseCountry => 'Choose country';

  @override
  String get countrySearchHint => 'Search country';

  @override
  String officialLanguages(String languages) {
    return 'Official languages: $languages';
  }

  @override
  String recommendedModel(String model, String size) {
    return 'Suggested model: $model — $size MB';
  }

  @override
  String get countryNotSelected => 'No country selected.';

  @override
  String get downloadModel => 'Download model';

  @override
  String get modelInstalled => 'The model is installed and tested.';

  @override
  String get downloadTitle => 'Download translation model';

  @override
  String get downloadWarningTitle => 'Internet usage warning';

  @override
  String downloadWarningBody(String model, String size) {
    return 'Downloading “$model” needs $size MB of internet data. Make sure you are connected and agree to this usage.';
  }

  @override
  String diskSpaceLow(String needed) {
    return 'Not enough free space. At least $needed MB of free space is needed.';
  }

  @override
  String get startDownload => 'Start download';

  @override
  String get cancelButton => 'Cancel';

  @override
  String get pauseButton => 'Pause';

  @override
  String get resumeButton => 'Resume download';

  @override
  String downloadingFile(String index, String count, String name) {
    return 'File $index of $count: $name';
  }

  @override
  String downloadedOfTotal(String done, String total) {
    return '$done of $total MB';
  }

  @override
  String percentLabel(String percent) {
    return '$percent%';
  }

  @override
  String speedLabel(String speed) {
    return 'Speed: $speed MB/s';
  }

  @override
  String etaLabel(String eta) {
    return 'Estimated time left: $eta';
  }

  @override
  String etaSeconds(String seconds) {
    return '$seconds s';
  }

  @override
  String etaMinutes(String minutes) {
    return '$minutes min';
  }

  @override
  String get verifyingFiles => 'Checking size and SHA-256…';

  @override
  String get verifyingModel => 'Loading the model and testing translation…';

  @override
  String downloadFailed(String error) {
    return 'Download failed: $error';
  }

  @override
  String get hashMismatch =>
      'The downloaded file does not match SHA-256; it is deleted and downloaded again.';

  @override
  String get downloadComplete => 'Download complete.';

  @override
  String get downloadCancelled => 'Download cancelled.';

  @override
  String get testResultsTitle => 'Language test results';

  @override
  String get languageSupported => 'Supported';

  @override
  String get languageNotSupported => 'Not supported';

  @override
  String get fullCoverage => 'Full coverage';

  @override
  String partialCoverage(String languages) {
    return 'Coverage is not complete. Unsupported languages: $languages';
  }

  @override
  String get unsupportedFallbackNotice =>
      'Translation is not possible for unsupported languages; English text is shown.';

  @override
  String modelTestFailed(String error) {
    return 'Loading or testing the model failed: $error';
  }

  @override
  String get retryButton => 'Try again';

  @override
  String get downloadModelFile => 'Download model file';

  @override
  String get firstRunTitle => 'Registration';

  @override
  String get firstRunBody => 'The registration form is built in the next step.';

  @override
  String get loginButton => 'Login';

  @override
  String get loginHint => 'Tap “Login” to enter.';

  @override
  String get loginDeviceLockReason =>
      'Confirm your device lock to enter Gate Wan.';

  @override
  String get loginCancelled => 'Login was cancelled.';

  @override
  String get loginFailed => 'Login failed. Try again.';

  @override
  String get credentialsMissing =>
      'Login information was not found on this device. Register again.';

  @override
  String get dataDeletionNotice =>
      'Clearing app data or uninstalling the app deletes all information.';

  @override
  String get homeTitle => 'Home';

  @override
  String get welcome => 'Welcome';

  @override
  String get profile => 'Profile';

  @override
  String get userPanel => 'User panel';

  @override
  String get accountActive => 'Your account is active on this device.';

  @override
  String get logout => 'Log out';

  @override
  String get closeButton => 'Close';

  @override
  String get backButton => 'Back';

  @override
  String get licenseLegalNotePrefix => 'English:';
}
