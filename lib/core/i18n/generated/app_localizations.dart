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

  /// No description provided for @regWelcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Create your Gate Wan account'**
  String get regWelcomeTitle;

  /// No description provided for @regWelcomeBody.
  ///
  /// In en, this message translates to:
  /// **'Fill the registration form to verify your identity. Your data stays on this device and is sent only after your consent.'**
  String get regWelcomeBody;

  /// No description provided for @regStartButton.
  ///
  /// In en, this message translates to:
  /// **'Start registration'**
  String get regStartButton;

  /// No description provided for @regContinueDraft.
  ///
  /// In en, this message translates to:
  /// **'Continue saved form'**
  String get regContinueDraft;

  /// No description provided for @regNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get regNext;

  /// No description provided for @regBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get regBack;

  /// No description provided for @regSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get regSkip;

  /// No description provided for @regRequired.
  ///
  /// In en, this message translates to:
  /// **'This field is required.'**
  String get regRequired;

  /// No description provided for @regStepCountry.
  ///
  /// In en, this message translates to:
  /// **'Country and personal details'**
  String get regStepCountry;

  /// No description provided for @regCountryLabel.
  ///
  /// In en, this message translates to:
  /// **'Country of residence'**
  String get regCountryLabel;

  /// No description provided for @regSelectCountry.
  ///
  /// In en, this message translates to:
  /// **'Choose country'**
  String get regSelectCountry;

  /// No description provided for @regFirstName.
  ///
  /// In en, this message translates to:
  /// **'First name'**
  String get regFirstName;

  /// No description provided for @regLastName.
  ///
  /// In en, this message translates to:
  /// **'Last name'**
  String get regLastName;

  /// No description provided for @regFatherName.
  ///
  /// In en, this message translates to:
  /// **'Father name'**
  String get regFatherName;

  /// No description provided for @regBirthDate.
  ///
  /// In en, this message translates to:
  /// **'Birth date'**
  String get regBirthDate;

  /// No description provided for @regSelectDate.
  ///
  /// In en, this message translates to:
  /// **'Choose date'**
  String get regSelectDate;

  /// No description provided for @regEducation.
  ///
  /// In en, this message translates to:
  /// **'Education'**
  String get regEducation;

  /// No description provided for @regEmployment.
  ///
  /// In en, this message translates to:
  /// **'Employment status'**
  String get regEmployment;

  /// No description provided for @regEmploymentEmployed.
  ///
  /// In en, this message translates to:
  /// **'Employed'**
  String get regEmploymentEmployed;

  /// No description provided for @regEmploymentStudent.
  ///
  /// In en, this message translates to:
  /// **'Student'**
  String get regEmploymentStudent;

  /// No description provided for @regEmploymentUnemployed.
  ///
  /// In en, this message translates to:
  /// **'Unemployed'**
  String get regEmploymentUnemployed;

  /// No description provided for @regEmploymentOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get regEmploymentOther;

  /// No description provided for @regJob.
  ///
  /// In en, this message translates to:
  /// **'Job title'**
  String get regJob;

  /// No description provided for @regRequestedJob.
  ///
  /// In en, this message translates to:
  /// **'Requested job or service'**
  String get regRequestedJob;

  /// No description provided for @regProblemReport.
  ///
  /// In en, this message translates to:
  /// **'Problem report (optional)'**
  String get regProblemReport;

  /// No description provided for @regDocumentType.
  ///
  /// In en, this message translates to:
  /// **'Identity document type'**
  String get regDocumentType;

  /// No description provided for @regDocumentNumber.
  ///
  /// In en, this message translates to:
  /// **'Identity document number'**
  String get regDocumentNumber;

  /// No description provided for @regStepIdentity.
  ///
  /// In en, this message translates to:
  /// **'Identity document'**
  String get regStepIdentity;

  /// No description provided for @regDocumentHelp.
  ///
  /// In en, this message translates to:
  /// **'Add a clear photo of your national ID card. The face on the card is compared with your live face in a later step.'**
  String get regDocumentHelp;

  /// No description provided for @regDocumentRequired.
  ///
  /// In en, this message translates to:
  /// **'An identity document photo is required.'**
  String get regDocumentRequired;

  /// No description provided for @regDocumentOcr.
  ///
  /// In en, this message translates to:
  /// **'Extract text from document'**
  String get regDocumentOcr;

  /// No description provided for @regDocumentTooLarge.
  ///
  /// In en, this message translates to:
  /// **'The image is larger than 10 MB.'**
  String get regDocumentTooLarge;

  /// No description provided for @regDocumentPickerError.
  ///
  /// In en, this message translates to:
  /// **'Could not read the selected image.'**
  String get regDocumentPickerError;

  /// No description provided for @regPickImage.
  ///
  /// In en, this message translates to:
  /// **'Choose photo'**
  String get regPickImage;

  /// No description provided for @regRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get regRemove;

  /// No description provided for @regStepContact.
  ///
  /// In en, this message translates to:
  /// **'Contact and address'**
  String get regStepContact;

  /// No description provided for @regPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get regPhone;

  /// No description provided for @regAddPhone.
  ///
  /// In en, this message translates to:
  /// **'Add phone number'**
  String get regAddPhone;

  /// No description provided for @regPhoneHint.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get regPhoneHint;

  /// No description provided for @regPhoneMax.
  ///
  /// In en, this message translates to:
  /// **'You can save up to five phone numbers.'**
  String get regPhoneMax;

  /// No description provided for @regPostalCode.
  ///
  /// In en, this message translates to:
  /// **'Postal code'**
  String get regPostalCode;

  /// No description provided for @regPostalInvalid.
  ///
  /// In en, this message translates to:
  /// **'Invalid postal code for the selected country.'**
  String get regPostalInvalid;

  /// No description provided for @regHomeAddress.
  ///
  /// In en, this message translates to:
  /// **'Home address'**
  String get regHomeAddress;

  /// No description provided for @regWorkAddress.
  ///
  /// In en, this message translates to:
  /// **'Work address'**
  String get regWorkAddress;

  /// No description provided for @regStepCards.
  ///
  /// In en, this message translates to:
  /// **'Bank cards'**
  String get regStepCards;

  /// No description provided for @regCardsHelp.
  ///
  /// In en, this message translates to:
  /// **'Add up to ten card numbers. Enter the number by hand, scan the card, or scan its QR code. Never enter the CVV or PIN.'**
  String get regCardsHelp;

  /// No description provided for @regAddCard.
  ///
  /// In en, this message translates to:
  /// **'Add card number'**
  String get regAddCard;

  /// No description provided for @regCardNumber.
  ///
  /// In en, this message translates to:
  /// **'Card number'**
  String get regCardNumber;

  /// No description provided for @regCardScanCamera.
  ///
  /// In en, this message translates to:
  /// **'Scan card'**
  String get regCardScanCamera;

  /// No description provided for @regCardScanQr.
  ///
  /// In en, this message translates to:
  /// **'Scan QR code'**
  String get regCardScanQr;

  /// No description provided for @regCardScanGallery.
  ///
  /// In en, this message translates to:
  /// **'Choose from gallery'**
  String get regCardScanGallery;

  /// No description provided for @regCardCandidatesTitle.
  ///
  /// In en, this message translates to:
  /// **'Select the card number'**
  String get regCardCandidatesTitle;

  /// No description provided for @regCardCandidatesHelp.
  ///
  /// In en, this message translates to:
  /// **'The scan may read other text too. Choose the number you want, or correct it by hand.'**
  String get regCardCandidatesHelp;

  /// No description provided for @regCardCandidateVerified.
  ///
  /// In en, this message translates to:
  /// **'Passes length and Luhn check'**
  String get regCardCandidateVerified;

  /// No description provided for @regCardCandidateUnverified.
  ///
  /// In en, this message translates to:
  /// **'Needs review'**
  String get regCardCandidateUnverified;

  /// No description provided for @regCardManualEntry.
  ///
  /// In en, this message translates to:
  /// **'Use manual entry'**
  String get regCardManualEntry;

  /// No description provided for @regCardNoneFound.
  ///
  /// In en, this message translates to:
  /// **'No card number found. Enter it by hand.'**
  String get regCardNoneFound;

  /// No description provided for @regCardQrUnknown.
  ///
  /// In en, this message translates to:
  /// **'This QR code format is not supported.'**
  String get regCardQrUnknown;

  /// No description provided for @regCardQrNothing.
  ///
  /// In en, this message translates to:
  /// **'No card number found in this QR code.'**
  String get regCardQrNothing;

  /// No description provided for @regCardLimit.
  ///
  /// In en, this message translates to:
  /// **'You can save up to ten card numbers.'**
  String get regCardLimit;

  /// No description provided for @regCardInvalid.
  ///
  /// In en, this message translates to:
  /// **'The card number needs review. Check the digits.'**
  String get regCardInvalid;

  /// No description provided for @regCardConsent.
  ///
  /// In en, this message translates to:
  /// **'I agree to save these card numbers on this encrypted device.'**
  String get regCardConsent;

  /// No description provided for @regTorch.
  ///
  /// In en, this message translates to:
  /// **'Flash'**
  String get regTorch;

  /// No description provided for @regCapture.
  ///
  /// In en, this message translates to:
  /// **'Capture'**
  String get regCapture;

  /// No description provided for @regCameraStarting.
  ///
  /// In en, this message translates to:
  /// **'Starting camera…'**
  String get regCameraStarting;

  /// No description provided for @regCameraError.
  ///
  /// In en, this message translates to:
  /// **'Camera is not available.'**
  String get regCameraError;

  /// No description provided for @regScanFrameHint.
  ///
  /// In en, this message translates to:
  /// **'Place the card inside the frame'**
  String get regScanFrameHint;

  /// No description provided for @regScanQrHint.
  ///
  /// In en, this message translates to:
  /// **'Place the QR code inside the frame'**
  String get regScanQrHint;

  /// No description provided for @regStepFace.
  ///
  /// In en, this message translates to:
  /// **'Face verification'**
  String get regStepFace;

  /// No description provided for @regFaceIntro.
  ///
  /// In en, this message translates to:
  /// **'First, complete the liveness challenge. Then the app compares your live face with the face on your identity document.'**
  String get regFaceIntro;

  /// No description provided for @regFaceConsent.
  ///
  /// In en, this message translates to:
  /// **'I agree to the liveness check and the face comparison on this device.'**
  String get regFaceConsent;

  /// No description provided for @regStartFace.
  ///
  /// In en, this message translates to:
  /// **'Start liveness check'**
  String get regStartFace;

  /// No description provided for @regFaceLivenessTitle.
  ///
  /// In en, this message translates to:
  /// **'Liveness check'**
  String get regFaceLivenessTitle;

  /// No description provided for @regFaceLivenessHint.
  ///
  /// In en, this message translates to:
  /// **'Keep your face inside the frame and follow the steps.'**
  String get regFaceLivenessHint;

  /// No description provided for @regFaceStatusNoFace.
  ///
  /// In en, this message translates to:
  /// **'No face found. Look at the camera.'**
  String get regFaceStatusNoFace;

  /// No description provided for @regFaceStatusMultiple.
  ///
  /// In en, this message translates to:
  /// **'More than one face is visible.'**
  String get regFaceStatusMultiple;

  /// No description provided for @regFaceStatusTooFar.
  ///
  /// In en, this message translates to:
  /// **'Move closer.'**
  String get regFaceStatusTooFar;

  /// No description provided for @regFaceStatusTooClose.
  ///
  /// In en, this message translates to:
  /// **'Move back.'**
  String get regFaceStatusTooClose;

  /// No description provided for @regFaceStatusNotCentered.
  ///
  /// In en, this message translates to:
  /// **'Center your face in the frame.'**
  String get regFaceStatusNotCentered;

  /// No description provided for @regFaceStatusLowLight.
  ///
  /// In en, this message translates to:
  /// **'The light is too low.'**
  String get regFaceStatusLowLight;

  /// No description provided for @regFaceStatusOverExposed.
  ///
  /// In en, this message translates to:
  /// **'The image is too bright.'**
  String get regFaceStatusOverExposed;

  /// No description provided for @regFaceStatusBlurry.
  ///
  /// In en, this message translates to:
  /// **'The image is blurry. Hold the phone still.'**
  String get regFaceStatusBlurry;

  /// No description provided for @regFaceStatusFake.
  ///
  /// In en, this message translates to:
  /// **'Spoof attempt detected. Use a real face.'**
  String get regFaceStatusFake;

  /// No description provided for @regFaceStatusReady.
  ///
  /// In en, this message translates to:
  /// **'Ready. Follow the next instruction.'**
  String get regFaceStatusReady;

  /// No description provided for @regFaceStatusInProgress.
  ///
  /// In en, this message translates to:
  /// **'Performing the challenge…'**
  String get regFaceStatusInProgress;

  /// No description provided for @regFaceStatusCompleted.
  ///
  /// In en, this message translates to:
  /// **'Liveness check passed.'**
  String get regFaceStatusCompleted;

  /// No description provided for @regFaceStatusFailed.
  ///
  /// In en, this message translates to:
  /// **'Liveness check failed.'**
  String get regFaceStatusFailed;

  /// No description provided for @regFaceActionBlink.
  ///
  /// In en, this message translates to:
  /// **'Blink your eyes'**
  String get regFaceActionBlink;

  /// No description provided for @regFaceActionTurnLeft.
  ///
  /// In en, this message translates to:
  /// **'Slowly turn your head left'**
  String get regFaceActionTurnLeft;

  /// No description provided for @regFaceActionTurnRight.
  ///
  /// In en, this message translates to:
  /// **'Slowly turn your head right'**
  String get regFaceActionTurnRight;

  /// No description provided for @regFaceActionLookUp.
  ///
  /// In en, this message translates to:
  /// **'Look up'**
  String get regFaceActionLookUp;

  /// No description provided for @regFaceActionLookDown.
  ///
  /// In en, this message translates to:
  /// **'Look down'**
  String get regFaceActionLookDown;

  /// No description provided for @regFaceActionSmile.
  ///
  /// In en, this message translates to:
  /// **'Smile naturally'**
  String get regFaceActionSmile;

  /// No description provided for @regFaceActionOpenMouth.
  ///
  /// In en, this message translates to:
  /// **'Open your mouth'**
  String get regFaceActionOpenMouth;

  /// No description provided for @regFaceProgressLabel.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get regFaceProgressLabel;

  /// No description provided for @regFaceLivenessFailed.
  ///
  /// In en, this message translates to:
  /// **'Liveness failed. Try again.'**
  String get regFaceLivenessFailed;

  /// No description provided for @regFaceRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get regFaceRetry;

  /// No description provided for @regFaceCheckTitle.
  ///
  /// In en, this message translates to:
  /// **'Face comparison'**
  String get regFaceCheckTitle;

  /// No description provided for @regFaceChecking.
  ///
  /// In en, this message translates to:
  /// **'Comparing your face with the document…'**
  String get regFaceChecking;

  /// No description provided for @regFaceMatchOk.
  ///
  /// In en, this message translates to:
  /// **'The face matches the identity document.'**
  String get regFaceMatchOk;

  /// No description provided for @regFaceReview.
  ///
  /// In en, this message translates to:
  /// **'The result is near the threshold. It needs a new check or human review.'**
  String get regFaceReview;

  /// No description provided for @regFaceNoMatch.
  ///
  /// In en, this message translates to:
  /// **'The face does not match the identity document.'**
  String get regFaceNoMatch;

  /// No description provided for @regFaceNoFaceLive.
  ///
  /// In en, this message translates to:
  /// **'No face was found in the live image. Try again.'**
  String get regFaceNoFaceLive;

  /// No description provided for @regFaceNoFaceDocument.
  ///
  /// In en, this message translates to:
  /// **'No face was found on the identity document image.'**
  String get regFaceNoFaceDocument;

  /// No description provided for @regFaceError.
  ///
  /// In en, this message translates to:
  /// **'Face comparison failed.'**
  String get regFaceError;

  /// No description provided for @regFaceModelTitle.
  ///
  /// In en, this message translates to:
  /// **'Face model download'**
  String get regFaceModelTitle;

  /// No description provided for @regFaceModelBody.
  ///
  /// In en, this message translates to:
  /// **'The face matching model (about 125 MB) is not in the app. Download it once to compare faces on this device.'**
  String get regFaceModelBody;

  /// No description provided for @regFaceModelDownload.
  ///
  /// In en, this message translates to:
  /// **'Download face model'**
  String get regFaceModelDownload;

  /// No description provided for @regFaceModelDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading the face model…'**
  String get regFaceModelDownloading;

  /// No description provided for @regFaceModelFailed.
  ///
  /// In en, this message translates to:
  /// **'The face model download failed.'**
  String get regFaceModelFailed;

  /// No description provided for @regFacePassed.
  ///
  /// In en, this message translates to:
  /// **'Face verified'**
  String get regFacePassed;

  /// No description provided for @regFaceFailed.
  ///
  /// In en, this message translates to:
  /// **'Face not verified'**
  String get regFaceFailed;

  /// No description provided for @regStepReview.
  ///
  /// In en, this message translates to:
  /// **'Review and finish'**
  String get regStepReview;

  /// No description provided for @regReviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Check your information'**
  String get regReviewTitle;

  /// No description provided for @regReviewCountry.
  ///
  /// In en, this message translates to:
  /// **'Country'**
  String get regReviewCountry;

  /// No description provided for @regReviewName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get regReviewName;

  /// No description provided for @regReviewPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get regReviewPhone;

  /// No description provided for @regReviewCards.
  ///
  /// In en, this message translates to:
  /// **'Cards'**
  String get regReviewCards;

  /// No description provided for @regReviewFace.
  ///
  /// In en, this message translates to:
  /// **'Face'**
  String get regReviewFace;

  /// No description provided for @regReviewSecret.
  ///
  /// In en, this message translates to:
  /// **'Login secret'**
  String get regReviewSecret;

  /// No description provided for @regSecretLabel.
  ///
  /// In en, this message translates to:
  /// **'Choose a login secret (stored securely)'**
  String get regSecretLabel;

  /// No description provided for @regConsentFinal.
  ///
  /// In en, this message translates to:
  /// **'I confirm that the information is correct and I agree to save it on this encrypted device.'**
  String get regConsentFinal;

  /// No description provided for @regSubmit.
  ///
  /// In en, this message translates to:
  /// **'Complete registration'**
  String get regSubmit;

  /// No description provided for @regSubmitting.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get regSubmitting;

  /// No description provided for @regSubmitError.
  ///
  /// In en, this message translates to:
  /// **'Registration could not be saved. Try again.'**
  String get regSubmitError;

  /// No description provided for @regMissingFields.
  ///
  /// In en, this message translates to:
  /// **'Complete the required fields first.'**
  String get regMissingFields;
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
