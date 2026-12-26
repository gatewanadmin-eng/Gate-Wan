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
/// import 'gen/app_localizations.dart';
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
  /// **'Gate Wan, digital services network'**
  String get appTitle;

  /// No description provided for @slogan.
  ///
  /// In en, this message translates to:
  /// **'Gate Wan, digital services network'**
  String get slogan;

  /// No description provided for @logIn.
  ///
  /// In en, this message translates to:
  /// **'Log in'**
  String get logIn;

  /// No description provided for @signUp.
  ///
  /// In en, this message translates to:
  /// **'Sign up'**
  String get signUp;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @languageSystem.
  ///
  /// In en, this message translates to:
  /// **'System language'**
  String get languageSystem;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @languagePersian.
  ///
  /// In en, this message translates to:
  /// **'فارسی'**
  String get languagePersian;

  /// No description provided for @translationTitle.
  ///
  /// In en, this message translates to:
  /// **'Translation'**
  String get translationTitle;

  /// No description provided for @translationTarget.
  ///
  /// In en, this message translates to:
  /// **'Translate from English to:'**
  String get translationTarget;

  /// No description provided for @translationInputLabel.
  ///
  /// In en, this message translates to:
  /// **'Text to translate'**
  String get translationInputLabel;

  /// No description provided for @translationInputHint.
  ///
  /// In en, this message translates to:
  /// **'Type a sentence...'**
  String get translationInputHint;

  /// No description provided for @translateButton.
  ///
  /// In en, this message translates to:
  /// **'Translate'**
  String get translateButton;

  /// No description provided for @translating.
  ///
  /// In en, this message translates to:
  /// **'Translating...'**
  String get translating;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @resultLabel.
  ///
  /// In en, this message translates to:
  /// **'Translation'**
  String get resultLabel;

  /// No description provided for @modelSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Translation model'**
  String get modelSectionTitle;

  /// No description provided for @modelNotDownloaded.
  ///
  /// In en, this message translates to:
  /// **'The model is not downloaded.'**
  String get modelNotDownloaded;

  /// No description provided for @modelDownloaded.
  ///
  /// In en, this message translates to:
  /// **'The model is ready.'**
  String get modelDownloaded;

  /// No description provided for @modelCorrupted.
  ///
  /// In en, this message translates to:
  /// **'Model files are incomplete. Delete and download again.'**
  String get modelCorrupted;

  /// No description provided for @download.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get download;

  /// No description provided for @downloadingProgress.
  ///
  /// In en, this message translates to:
  /// **'Downloading {percent}%'**
  String downloadingProgress(int percent);

  /// No description provided for @downloadPaused.
  ///
  /// In en, this message translates to:
  /// **'Download stopped. You can resume it later.'**
  String get downloadPaused;

  /// No description provided for @deleteModel.
  ///
  /// In en, this message translates to:
  /// **'Delete model'**
  String get deleteModel;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @errNoInternet.
  ///
  /// In en, this message translates to:
  /// **'No internet connection. Check your connection and try again.'**
  String get errNoInternet;

  /// No description provided for @errNoSpace.
  ///
  /// In en, this message translates to:
  /// **'Not enough free disk space. Needed: {needed} MB, available: {available} MB.'**
  String errNoSpace(int needed, int available);

  /// No description provided for @errChecksum.
  ///
  /// In en, this message translates to:
  /// **'The downloaded file is corrupted (checksum mismatch). Try again.'**
  String get errChecksum;

  /// No description provided for @errModelMissing.
  ///
  /// In en, this message translates to:
  /// **'The translation model is not downloaded yet.'**
  String get errModelMissing;

  /// No description provided for @errUnsupportedLanguage.
  ///
  /// In en, this message translates to:
  /// **'This language is not supported by the available model.'**
  String get errUnsupportedLanguage;

  /// No description provided for @errEngineUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The translation engine is not available on this device.'**
  String get errEngineUnavailable;

  /// No description provided for @errRamLow.
  ///
  /// In en, this message translates to:
  /// **'Not enough free memory to run translation.'**
  String get errRamLow;

  /// No description provided for @errCancelled.
  ///
  /// In en, this message translates to:
  /// **'Translation was cancelled.'**
  String get errCancelled;

  /// No description provided for @errTranslateFailed.
  ///
  /// In en, this message translates to:
  /// **'Translation failed: {message}'**
  String errTranslateFailed(String message);

  /// No description provided for @errDownloadFailed.
  ///
  /// In en, this message translates to:
  /// **'Download failed: {message}'**
  String errDownloadFailed(String message);

  /// No description provided for @unsupportedLanguageNote.
  ///
  /// In en, this message translates to:
  /// **'This language has no offline engine yet. English fallback is shown.'**
  String get unsupportedLanguageNote;

  /// No description provided for @aboutTranslation.
  ///
  /// In en, this message translates to:
  /// **'On-device translation. No text leaves this device.'**
  String get aboutTranslation;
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
