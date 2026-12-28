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

  @override
  String get regWelcomeTitle => 'Create your Gate Wan account';

  @override
  String get regWelcomeBody =>
      'Fill the registration form to verify your identity. Your data stays on this device and is sent only after your consent.';

  @override
  String get regStartButton => 'Start registration';

  @override
  String get regContinueDraft => 'Continue saved form';

  @override
  String get regNext => 'Next';

  @override
  String get regBack => 'Back';

  @override
  String get regSkip => 'Skip';

  @override
  String get regRequired => 'This field is required.';

  @override
  String get regStepCountry => 'Country and personal details';

  @override
  String get regCountryLabel => 'Country of residence';

  @override
  String get regSelectCountry => 'Choose country';

  @override
  String get regFirstName => 'First name';

  @override
  String get regLastName => 'Last name';

  @override
  String get regFatherName => 'Father name';

  @override
  String get regBirthDate => 'Birth date';

  @override
  String get regSelectDate => 'Choose date';

  @override
  String get regEducation => 'Education';

  @override
  String get regEmployment => 'Employment status';

  @override
  String get regEmploymentEmployed => 'Employed';

  @override
  String get regEmploymentStudent => 'Student';

  @override
  String get regEmploymentUnemployed => 'Unemployed';

  @override
  String get regEmploymentOther => 'Other';

  @override
  String get regJob => 'Job title';

  @override
  String get regRequestedJob => 'Requested job or service';

  @override
  String get regProblemReport => 'Problem report (optional)';

  @override
  String get regDocumentType => 'Identity document type';

  @override
  String get regDocumentNumber => 'Identity document number';

  @override
  String get regStepIdentity => 'Identity document';

  @override
  String get regDocumentHelp =>
      'Add a clear photo of your national ID card. The face on the card is compared with your live face in a later step.';

  @override
  String get regDocumentRequired => 'An identity document photo is required.';

  @override
  String get regDocumentOcr => 'Extract text from document';

  @override
  String get regDocumentTooLarge => 'The image is larger than 10 MB.';

  @override
  String get regDocumentPickerError => 'Could not read the selected image.';

  @override
  String get regPickImage => 'Choose photo';

  @override
  String get regRemove => 'Remove';

  @override
  String get regStepContact => 'Contact and address';

  @override
  String get regPhone => 'Phone number';

  @override
  String get regAddPhone => 'Add phone number';

  @override
  String get regPhoneHint => 'Phone number';

  @override
  String get regPhoneMax => 'You can save up to five phone numbers.';

  @override
  String get regPostalCode => 'Postal code';

  @override
  String get regPostalInvalid =>
      'Invalid postal code for the selected country.';

  @override
  String get regHomeAddress => 'Home address';

  @override
  String get regWorkAddress => 'Work address';

  @override
  String get regStepCards => 'Bank cards';

  @override
  String get regCardsHelp =>
      'Add up to ten card numbers. Enter the number by hand, scan the card, or scan its QR code. Never enter the CVV or PIN.';

  @override
  String get regAddCard => 'Add card number';

  @override
  String get regCardNumber => 'Card number';

  @override
  String get regCardScanCamera => 'Scan card';

  @override
  String get regCardScanQr => 'Scan QR code';

  @override
  String get regCardScanGallery => 'Choose from gallery';

  @override
  String get regCardCandidatesTitle => 'Select the card number';

  @override
  String get regCardCandidatesHelp =>
      'The scan may read other text too. Choose the number you want, or correct it by hand.';

  @override
  String get regCardCandidateVerified => 'Passes length and Luhn check';

  @override
  String get regCardCandidateUnverified => 'Needs review';

  @override
  String get regCardManualEntry => 'Use manual entry';

  @override
  String get regCardNoneFound => 'No card number found. Enter it by hand.';

  @override
  String get regCardQrUnknown => 'This QR code format is not supported.';

  @override
  String get regCardQrNothing => 'No card number found in this QR code.';

  @override
  String get regCardLimit => 'You can save up to ten card numbers.';

  @override
  String get regCardInvalid =>
      'The card number needs review. Check the digits.';

  @override
  String get regCardConsent =>
      'I agree to save these card numbers on this encrypted device.';

  @override
  String get regTorch => 'Flash';

  @override
  String get regCapture => 'Capture';

  @override
  String get regCameraStarting => 'Starting camera…';

  @override
  String get regCameraError => 'Camera is not available.';

  @override
  String get regScanFrameHint => 'Place the card inside the frame';

  @override
  String get regScanQrHint => 'Place the QR code inside the frame';

  @override
  String get regStepFace => 'Face verification';

  @override
  String get regFaceIntro =>
      'First, complete the liveness challenge. Then the app compares your live face with the face on your identity document.';

  @override
  String get regFaceConsent =>
      'I agree to the liveness check and the face comparison on this device.';

  @override
  String get regStartFace => 'Start liveness check';

  @override
  String get regFaceLivenessTitle => 'Liveness check';

  @override
  String get regFaceLivenessHint =>
      'Keep your face inside the frame and follow the steps.';

  @override
  String get regFaceStatusNoFace => 'No face found. Look at the camera.';

  @override
  String get regFaceStatusMultiple => 'More than one face is visible.';

  @override
  String get regFaceStatusTooFar => 'Move closer.';

  @override
  String get regFaceStatusTooClose => 'Move back.';

  @override
  String get regFaceStatusNotCentered => 'Center your face in the frame.';

  @override
  String get regFaceStatusLowLight => 'The light is too low.';

  @override
  String get regFaceStatusOverExposed => 'The image is too bright.';

  @override
  String get regFaceStatusBlurry =>
      'The image is blurry. Hold the phone still.';

  @override
  String get regFaceStatusFake => 'Spoof attempt detected. Use a real face.';

  @override
  String get regFaceStatusReady => 'Ready. Follow the next instruction.';

  @override
  String get regFaceStatusInProgress => 'Performing the challenge…';

  @override
  String get regFaceStatusCompleted => 'Liveness check passed.';

  @override
  String get regFaceStatusFailed => 'Liveness check failed.';

  @override
  String get regFaceActionBlink => 'Blink your eyes';

  @override
  String get regFaceActionTurnLeft => 'Slowly turn your head left';

  @override
  String get regFaceActionTurnRight => 'Slowly turn your head right';

  @override
  String get regFaceActionLookUp => 'Look up';

  @override
  String get regFaceActionLookDown => 'Look down';

  @override
  String get regFaceActionSmile => 'Smile naturally';

  @override
  String get regFaceActionOpenMouth => 'Open your mouth';

  @override
  String get regFaceProgressLabel => 'Progress';

  @override
  String get regFaceLivenessFailed => 'Liveness failed. Try again.';

  @override
  String get regFaceRetry => 'Try again';

  @override
  String get regFaceCheckTitle => 'Face comparison';

  @override
  String get regFaceChecking => 'Comparing your face with the document…';

  @override
  String get regFaceMatchOk => 'The face matches the identity document.';

  @override
  String get regFaceReview =>
      'The result is near the threshold. It needs a new check or human review.';

  @override
  String get regFaceNoMatch => 'The face does not match the identity document.';

  @override
  String get regFaceNoFaceLive =>
      'No face was found in the live image. Try again.';

  @override
  String get regFaceNoFaceDocument =>
      'No face was found on the identity document image.';

  @override
  String get regFaceError => 'Face comparison failed.';

  @override
  String get regFaceModelTitle => 'Face model download';

  @override
  String get regFaceModelBody =>
      'The face matching model (about 125 MB) is not in the app. Download it once to compare faces on this device.';

  @override
  String get regFaceModelDownload => 'Download face model';

  @override
  String get regFaceModelDownloading => 'Downloading the face model…';

  @override
  String get regFaceModelFailed => 'The face model download failed.';

  @override
  String get regFacePassed => 'Face verified';

  @override
  String get regFaceFailed => 'Face not verified';

  @override
  String get regStepReview => 'Review and finish';

  @override
  String get regReviewTitle => 'Check your information';

  @override
  String get regReviewCountry => 'Country';

  @override
  String get regReviewName => 'Name';

  @override
  String get regReviewPhone => 'Phone';

  @override
  String get regReviewCards => 'Cards';

  @override
  String get regReviewFace => 'Face';

  @override
  String get regReviewSecret => 'Login secret';

  @override
  String get regSecretLabel => 'Choose a login secret (stored securely)';

  @override
  String get regConsentFinal =>
      'I confirm that the information is correct and I agree to save it on this encrypted device.';

  @override
  String get regSubmit => 'Complete registration';

  @override
  String get regSubmitting => 'Saving…';

  @override
  String get regSubmitError => 'Registration could not be saved. Try again.';

  @override
  String get regMissingFields => 'Complete the required fields first.';
}
