import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_fa.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('fa'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Gate Wan'**
  String get appTitle;

  /// No description provided for @appSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Digital services network'**
  String get appSubtitle;

  /// No description provided for @foundationError.
  ///
  /// In en, this message translates to:
  /// **'The app could not prepare local storage.'**
  String get foundationError;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Preparing…'**
  String get loading;

  /// No description provided for @offlineTitle.
  ///
  /// In en, this message translates to:
  /// **'No internet connection'**
  String get offlineTitle;

  /// No description provided for @offlineMessage.
  ///
  /// In en, this message translates to:
  /// **'Turn on your internet connection to continue.'**
  String get offlineMessage;

  /// No description provided for @connectButton.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get connectButton;

  /// No description provided for @connectOpening.
  ///
  /// In en, this message translates to:
  /// **'Opening internet settings…'**
  String get connectOpening;

  /// No description provided for @manualConnectHelp.
  ///
  /// In en, this message translates to:
  /// **'Unfortunately, the app cannot connect to the internet automatically. Please turn on your internet manually and click the load button again.'**
  String get manualConnectHelp;

  /// No description provided for @checkingConnection.
  ///
  /// In en, this message translates to:
  /// **'Checking connection…'**
  String get checkingConnection;

  /// No description provided for @languageAndTranslation.
  ///
  /// In en, this message translates to:
  /// **'Language and translation'**
  String get languageAndTranslation;

  /// No description provided for @languageTitle.
  ///
  /// In en, this message translates to:
  /// **'App language'**
  String get languageTitle;

  /// No description provided for @languageCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current language: {language}'**
  String languageCurrent(String language);

  /// No description provided for @chooseLanguage.
  ///
  /// In en, this message translates to:
  /// **'Choose language'**
  String get chooseLanguage;

  /// No description provided for @languageSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search language'**
  String get languageSearchHint;

  /// No description provided for @languageNeedsModel.
  ///
  /// In en, this message translates to:
  /// **'To show the app in this language, a translation model is needed. First choose a country and download the model.'**
  String get languageNeedsModel;

  /// No description provided for @languageUnsupportedByModel.
  ///
  /// In en, this message translates to:
  /// **'This language is not supported by the installed model. Text is shown in English.'**
  String get languageUnsupportedByModel;

  /// No description provided for @countryAndModel.
  ///
  /// In en, this message translates to:
  /// **'Country and translation model'**
  String get countryAndModel;

  /// No description provided for @chooseCountry.
  ///
  /// In en, this message translates to:
  /// **'Choose country'**
  String get chooseCountry;

  /// No description provided for @countrySearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search country'**
  String get countrySearchHint;

  /// No description provided for @officialLanguages.
  ///
  /// In en, this message translates to:
  /// **'Official languages: {languages}'**
  String officialLanguages(String languages);

  /// No description provided for @recommendedModel.
  ///
  /// In en, this message translates to:
  /// **'Suggested model: {model} — {size} MB'**
  String recommendedModel(String model, String size);

  /// No description provided for @countryNotSelected.
  ///
  /// In en, this message translates to:
  /// **'No country selected.'**
  String get countryNotSelected;

  /// No description provided for @downloadModel.
  ///
  /// In en, this message translates to:
  /// **'Download model'**
  String get downloadModel;

  /// No description provided for @modelInstalled.
  ///
  /// In en, this message translates to:
  /// **'The model is installed and tested.'**
  String get modelInstalled;

  /// No description provided for @downloadTitle.
  ///
  /// In en, this message translates to:
  /// **'Download translation model'**
  String get downloadTitle;

  /// No description provided for @downloadWarningTitle.
  ///
  /// In en, this message translates to:
  /// **'Internet usage warning'**
  String get downloadWarningTitle;

  /// No description provided for @downloadWarningBody.
  ///
  /// In en, this message translates to:
  /// **'Downloading “{model}” needs {size} MB of internet data. Make sure you are connected and agree to this usage.'**
  String downloadWarningBody(String model, String size);

  /// No description provided for @diskSpaceLow.
  ///
  /// In en, this message translates to:
  /// **'Not enough free space. At least {needed} MB of free space is needed.'**
  String diskSpaceLow(String needed);

  /// No description provided for @startDownload.
  ///
  /// In en, this message translates to:
  /// **'Start download'**
  String get startDownload;

  /// No description provided for @cancelButton.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancelButton;

  /// No description provided for @pauseButton.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get pauseButton;

  /// No description provided for @resumeButton.
  ///
  /// In en, this message translates to:
  /// **'Resume download'**
  String get resumeButton;

  /// No description provided for @downloadingFile.
  ///
  /// In en, this message translates to:
  /// **'File {index} of {count}: {name}'**
  String downloadingFile(String index, String count, String name);

  /// No description provided for @downloadedOfTotal.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} MB'**
  String downloadedOfTotal(String done, String total);

  /// No description provided for @percentLabel.
  ///
  /// In en, this message translates to:
  /// **'{percent}%'**
  String percentLabel(String percent);

  /// No description provided for @speedLabel.
  ///
  /// In en, this message translates to:
  /// **'Speed: {speed} MB/s'**
  String speedLabel(String speed);

  /// No description provided for @etaLabel.
  ///
  /// In en, this message translates to:
  /// **'Estimated time left: {eta}'**
  String etaLabel(String eta);

  /// No description provided for @etaSeconds.
  ///
  /// In en, this message translates to:
  /// **'{seconds} s'**
  String etaSeconds(String seconds);

  /// No description provided for @etaMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String etaMinutes(String minutes);

  /// No description provided for @verifyingFiles.
  ///
  /// In en, this message translates to:
  /// **'Checking size and SHA-256…'**
  String get verifyingFiles;

  /// No description provided for @verifyingModel.
  ///
  /// In en, this message translates to:
  /// **'Loading the model and testing translation…'**
  String get verifyingModel;

  /// No description provided for @downloadFailed.
  ///
  /// In en, this message translates to:
  /// **'Download failed: {error}'**
  String downloadFailed(String error);

  /// No description provided for @hashMismatch.
  ///
  /// In en, this message translates to:
  /// **'The downloaded file does not match SHA-256; it is deleted and downloaded again.'**
  String get hashMismatch;

  /// No description provided for @downloadComplete.
  ///
  /// In en, this message translates to:
  /// **'Download complete.'**
  String get downloadComplete;

  /// No description provided for @downloadCancelled.
  ///
  /// In en, this message translates to:
  /// **'Download cancelled.'**
  String get downloadCancelled;

  /// No description provided for @testResultsTitle.
  ///
  /// In en, this message translates to:
  /// **'Language test results'**
  String get testResultsTitle;

  /// No description provided for @languageSupported.
  ///
  /// In en, this message translates to:
  /// **'Supported'**
  String get languageSupported;

  /// No description provided for @languageNotSupported.
  ///
  /// In en, this message translates to:
  /// **'Not supported'**
  String get languageNotSupported;

  /// No description provided for @fullCoverage.
  ///
  /// In en, this message translates to:
  /// **'Full coverage'**
  String get fullCoverage;

  /// No description provided for @partialCoverage.
  ///
  /// In en, this message translates to:
  /// **'Coverage is not complete. Unsupported languages: {languages}'**
  String partialCoverage(String languages);

  /// No description provided for @unsupportedFallbackNotice.
  ///
  /// In en, this message translates to:
  /// **'Translation is not possible for unsupported languages; English text is shown.'**
  String get unsupportedFallbackNotice;

  /// No description provided for @modelTestFailed.
  ///
  /// In en, this message translates to:
  /// **'Loading or testing the model failed: {error}'**
  String modelTestFailed(String error);

  /// No description provided for @retryButton.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get retryButton;

  /// No description provided for @downloadModelFile.
  ///
  /// In en, this message translates to:
  /// **'Download model file'**
  String get downloadModelFile;

  /// No description provided for @firstRunTitle.
  ///
  /// In en, this message translates to:
  /// **'Registration'**
  String get firstRunTitle;

  /// No description provided for @firstRunBody.
  ///
  /// In en, this message translates to:
  /// **'The registration form is built in the next step.'**
  String get firstRunBody;

  /// No description provided for @loginButton.
  ///
  /// In en, this message translates to:
  /// **'Login'**
  String get loginButton;

  /// No description provided for @loginHint.
  ///
  /// In en, this message translates to:
  /// **'Tap “Login” to enter.'**
  String get loginHint;

  /// No description provided for @loginDeviceLockReason.
  ///
  /// In en, this message translates to:
  /// **'Confirm your device lock to enter Gate Wan.'**
  String get loginDeviceLockReason;

  /// No description provided for @loginCancelled.
  ///
  /// In en, this message translates to:
  /// **'Login was cancelled.'**
  String get loginCancelled;

  /// No description provided for @loginFailed.
  ///
  /// In en, this message translates to:
  /// **'Login failed. Try again.'**
  String get loginFailed;

  /// No description provided for @credentialsMissing.
  ///
  /// In en, this message translates to:
  /// **'Login information was not found on this device. Register again.'**
  String get credentialsMissing;

  /// No description provided for @dataDeletionNotice.
  ///
  /// In en, this message translates to:
  /// **'Clearing app data or uninstalling the app deletes all information.'**
  String get dataDeletionNotice;

  /// No description provided for @homeTitle.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get homeTitle;

  /// No description provided for @welcome.
  ///
  /// In en, this message translates to:
  /// **'Welcome'**
  String get welcome;

  /// No description provided for @profile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile;

  /// No description provided for @userPanel.
  ///
  /// In en, this message translates to:
  /// **'User panel'**
  String get userPanel;

  /// No description provided for @accountActive.
  ///
  /// In en, this message translates to:
  /// **'Your account is active on this device.'**
  String get accountActive;

  /// No description provided for @logout.
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get logout;

  /// No description provided for @closeButton.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get closeButton;

  /// No description provided for @backButton.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get backButton;

  /// No description provided for @licenseLegalNotePrefix.
  ///
  /// In en, this message translates to:
  /// **'English:'**
  String get licenseLegalNotePrefix;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'fa'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'fa':
      return AppLocalizationsFa();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
