// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Persian (`fa`).
class AppLocalizationsFa extends AppLocalizations {
  AppLocalizationsFa([String locale = 'fa']) : super(locale);

  @override
  String get appTitle => 'Gate Wan';

  @override
  String get appSubtitle => 'شبکه خدمات دیجیتال';

  @override
  String get foundationError => 'برنامه نتوانست حافظه محلی را آماده کند.';

  @override
  String get loading => 'در حال آماده‌سازی…';

  @override
  String get offlineTitle => 'اینترنت قطع است';

  @override
  String get offlineMessage => 'برای ادامه، اینترنت خود را روشن کنید.';

  @override
  String get connectButton => 'اتصال';

  @override
  String get connectOpening => 'در حال باز کردن تنظیمات اینترنت…';

  @override
  String get manualConnectHelp =>
      'متأسفانه امکان متصل‌شدن خودکار به اینترنت وجود ندارد. لطفاً اینترنت خود را دستی روشن کنید و دوباره روی دکمه بارگذاری کلیک کنید.';

  @override
  String get checkingConnection => 'در حال بررسی اتصال…';

  @override
  String get languageAndTranslation => 'زبان و ترجمه';

  @override
  String get languageTitle => 'زبان برنامه';

  @override
  String languageCurrent(String language) {
    return 'زبان فعلی: $language';
  }

  @override
  String get chooseLanguage => 'انتخاب زبان';

  @override
  String get languageSearchHint => 'جست‌وجوی زبان';

  @override
  String get languageNeedsModel =>
      'برای نمایش برنامه به این زبان، مدل ترجمه لازم است. ابتدا کشور را انتخاب و مدل را دانلود کنید.';

  @override
  String get languageUnsupportedByModel =>
      'این زبان در مدل نصب‌شده پشتیبانی نمی‌شود. متن‌ها به انگلیسی نمایش داده می‌شوند.';

  @override
  String get countryAndModel => 'کشور و مدل ترجمه';

  @override
  String get chooseCountry => 'انتخاب کشور';

  @override
  String get countrySearchHint => 'جست‌وجوی کشور';

  @override
  String officialLanguages(String languages) {
    return 'زبان‌های رسمی: $languages';
  }

  @override
  String recommendedModel(String model, String size) {
    return 'مدل پیشنهادی: $model — $size مگابایت';
  }

  @override
  String get countryNotSelected => 'کشوری انتخاب نشده است.';

  @override
  String get downloadModel => 'دانلود مدل';

  @override
  String get modelInstalled => 'مدل نصب و تست شده است.';

  @override
  String get downloadTitle => 'دانلود مدل ترجمه';

  @override
  String get downloadWarningTitle => 'هشدار مصرف اینترنت';

  @override
  String downloadWarningBody(String model, String size) {
    return 'برای دانلود «$model» به $size مگابایت اینترنت نیاز است. از اتصال و مصرف اینترنت مطمئن شوید.';
  }

  @override
  String diskSpaceLow(String needed) {
    return 'فضای خالی دستگاه کافی نیست. حداقل $needed مگابایت فضای خالی لازم است.';
  }

  @override
  String get startDownload => 'شروع دانلود';

  @override
  String get cancelButton => 'لغو';

  @override
  String get pauseButton => 'توقف';

  @override
  String get resumeButton => 'ادامه دانلود';

  @override
  String downloadingFile(String index, String count, String name) {
    return 'فایل $index از $count: $name';
  }

  @override
  String downloadedOfTotal(String done, String total) {
    return '$done از $total مگابایت';
  }

  @override
  String percentLabel(String percent) {
    return '$percent٪';
  }

  @override
  String speedLabel(String speed) {
    return 'سرعت: $speed مگابایت بر ثانیه';
  }

  @override
  String etaLabel(String eta) {
    return 'زمان تقریبی پایان: $eta';
  }

  @override
  String etaSeconds(String seconds) {
    return '$seconds ثانیه';
  }

  @override
  String etaMinutes(String minutes) {
    return '$minutes دقیقه';
  }

  @override
  String get verifyingFiles => 'در حال بررسی حجم و SHA-256…';

  @override
  String get verifyingModel => 'در حال بارگذاری مدل و تست ترجمه…';

  @override
  String downloadFailed(String error) {
    return 'دانلود ناموفق بود: $error';
  }

  @override
  String get hashMismatch =>
      'فایل دریافتی با SHA-256 مطابقت ندارد؛ فایل حذف و دوباره دانلود می‌شود.';

  @override
  String get downloadComplete => 'دانلود کامل شد.';

  @override
  String get downloadCancelled => 'دانلود لغو شد.';

  @override
  String get testResultsTitle => 'نتیجهٔ تست زبان‌ها';

  @override
  String get languageSupported => 'پشتیبانی می‌شود';

  @override
  String get languageNotSupported => 'پشتیبانی نمی‌شود';

  @override
  String get fullCoverage => 'پوشش کامل';

  @override
  String partialCoverage(String languages) {
    return 'پوشش کامل نیست؛ زبان‌های پشتیبانی‌نشده: $languages';
  }

  @override
  String get unsupportedFallbackNotice =>
      'برای زبان‌های پشتیبانی‌نشده ترجمه ممکن نیست و متن انگلیسی نمایش داده می‌شود.';

  @override
  String modelTestFailed(String error) {
    return 'بارگذاری یا تست مدل ناموفق بود: $error';
  }

  @override
  String get retryButton => 'تلاش دوباره';

  @override
  String get downloadModelFile => 'دریافت فایل مدل';

  @override
  String get firstRunTitle => 'ثبت‌نام';

  @override
  String get firstRunBody => 'فرم ثبت‌نام در گام بعدی ساخته می‌شود.';

  @override
  String get loginButton => 'ورود';

  @override
  String get loginHint => 'برای ورود روی دکمهٔ «ورود» بزنید.';

  @override
  String get loginDeviceLockReason =>
      'برای ورود به Gate Wan، قفل دستگاه را تأیید کنید.';

  @override
  String get loginCancelled => 'ورود لغو شد.';

  @override
  String get loginFailed => 'ورود ناموفق بود. دوباره تلاش کنید.';

  @override
  String get credentialsMissing =>
      'اطلاعات ورود روی این دستگاه پیدا نشد. دوباره ثبت‌نام کنید.';

  @override
  String get dataDeletionNotice =>
      'با پاک کردن داده یا حذف برنامه، همه اطلاعات حذف می‌شود.';

  @override
  String get homeTitle => 'خانه';

  @override
  String get welcome => 'خوش آمدید';

  @override
  String get profile => 'پروفایل';

  @override
  String get userPanel => 'پنل کاربری';

  @override
  String get accountActive => 'حساب کاربری روی این دستگاه فعال است.';

  @override
  String get logout => 'خروج از حساب';

  @override
  String get closeButton => 'بستن';

  @override
  String get backButton => 'بازگشت';

  @override
  String get licenseLegalNotePrefix => 'انگلیسی:';

  @override
  String get regWelcomeTitle => 'ساخت حساب گیت ون';

  @override
  String get regWelcomeBody =>
      'فرم ثبت‌نام را پر کنید تا هویت شما بررسی شود. داده‌های شما روی همین دستگاه می‌ماند و فقط با رضایت شما ارسال می‌شود.';

  @override
  String get regStartButton => 'شروع ثبت‌نام';

  @override
  String get regContinueDraft => 'ادامهٔ فرم ذخیره‌شده';

  @override
  String get regNext => 'بعدی';

  @override
  String get regBack => 'بازگشت';

  @override
  String get regSkip => 'رد کردن';

  @override
  String get regRequired => 'این فیلد لازم است.';

  @override
  String get regStepCountry => 'کشور و اطلاعات شخصی';

  @override
  String get regCountryLabel => 'کشور محل زندگی';

  @override
  String get regSelectCountry => 'انتخاب کشور';

  @override
  String get regFirstName => 'نام';

  @override
  String get regLastName => 'نام خانوادگی';

  @override
  String get regFatherName => 'نام پدر';

  @override
  String get regBirthDate => 'تاریخ تولد';

  @override
  String get regSelectDate => 'انتخاب تاریخ';

  @override
  String get regEducation => 'تحصیلات';

  @override
  String get regEmployment => 'وضعیت اشتغال';

  @override
  String get regEmploymentEmployed => 'شاغل';

  @override
  String get regEmploymentStudent => 'دانشجو یا دانش‌آموز';

  @override
  String get regEmploymentUnemployed => 'بیکار';

  @override
  String get regEmploymentOther => 'سایر';

  @override
  String get regJob => 'شغل';

  @override
  String get regRequestedJob => 'شغل یا خدمت درخواستی';

  @override
  String get regProblemReport => 'گزارش مشکل (اختیاری)';

  @override
  String get regDocumentType => 'نوع مدرک هویتی';

  @override
  String get regDocumentNumber => 'شمارهٔ مدرک هویتی';

  @override
  String get regStepIdentity => 'مدرک هویتی';

  @override
  String get regDocumentHelp =>
      'یک عکس واضح از کارت ملی خود اضافه کنید. چهرهٔ کارت در مرحلهٔ بعد با چهرهٔ زندهٔ شما مقایسه می‌شود.';

  @override
  String get regDocumentRequired => 'عکس مدرک هویتی لازم است.';

  @override
  String get regDocumentOcr => 'استخراج متن از مدرک';

  @override
  String get regDocumentTooLarge => 'حجم تصویر بیشتر از ۱۰ مگابایت است.';

  @override
  String get regDocumentPickerError => 'خواندن تصویر انتخاب‌شده ممکن نشد.';

  @override
  String get regPickImage => 'انتخاب تصویر';

  @override
  String get regRemove => 'حذف';

  @override
  String get regStepContact => 'تماس و نشانی';

  @override
  String get regPhone => 'شماره تلفن';

  @override
  String get regAddPhone => 'افزودن شماره تلفن';

  @override
  String get regPhoneHint => 'شماره تلفن';

  @override
  String get regPhoneMax => 'حداکثر پنج شماره تلفن می‌توانید ذخیره کنید.';

  @override
  String get regPostalCode => 'کد پستی';

  @override
  String get regPostalInvalid => 'کد پستی برای کشور انتخاب‌شده نامعتبر است.';

  @override
  String get regHomeAddress => 'نشانی محل زندگی';

  @override
  String get regWorkAddress => 'نشانی محل کار';

  @override
  String get regStepCards => 'کارت‌های بانکی';

  @override
  String get regCardsHelp =>
      'حداکثر ده شماره کارت اضافه کنید. شماره را دستی وارد کنید، کارت را اسکن کنید یا کد QR آن را اسکن کنید. هرگز CVV یا رمز را وارد نکنید.';

  @override
  String get regAddCard => 'افزودن شماره کارت';

  @override
  String get regCardNumber => 'شماره کارت';

  @override
  String get regCardScanCamera => 'اسکن کارت';

  @override
  String get regCardScanQr => 'اسکن کد QR';

  @override
  String get regCardScanGallery => 'انتخاب از گالری';

  @override
  String get regCardCandidatesTitle => 'انتخاب شماره کارت';

  @override
  String get regCardCandidatesHelp =>
      'اسکن ممکن است متن‌های دیگر را هم بخواند. شمارهٔ مورد نظر را انتخاب کنید یا دستی اصلاح کنید.';

  @override
  String get regCardCandidateVerified => 'طول و رقم کنترلی درست است';

  @override
  String get regCardCandidateUnverified => 'نیاز به بررسی دارد';

  @override
  String get regCardManualEntry => 'ورود دستی';

  @override
  String get regCardNoneFound => 'شماره کارتی پیدا نشد. آن را دستی وارد کنید.';

  @override
  String get regCardQrUnknown => 'این قالب کد QR پشتیبانی نمی‌شود.';

  @override
  String get regCardQrNothing => 'در این کد QR شماره کارتی پیدا نشد.';

  @override
  String get regCardLimit => 'حداکثر ده شماره کارت می‌توانید ذخیره کنید.';

  @override
  String get regCardInvalid =>
      'شماره کارت نیاز به بررسی دارد. رقم‌ها را کنترل کنید.';

  @override
  String get regCardConsent =>
      'با ذخیرهٔ این شماره‌های کارت روی این دستگاه رمزنگاری‌شده موافقم.';

  @override
  String get regTorch => 'چراغ';

  @override
  String get regCapture => 'گرفتن عکس';

  @override
  String get regCameraStarting => 'در حال روشن کردن دوربین…';

  @override
  String get regCameraError => 'دوربین در دسترس نیست.';

  @override
  String get regScanFrameHint => 'کارت را داخل کادر قرار دهید';

  @override
  String get regScanQrHint => 'کد QR را داخل کادر قرار دهید';

  @override
  String get regStepFace => 'بررسی چهره';

  @override
  String get regFaceIntro =>
      'ابتدا چالش زنده‌بودن را کامل کنید. سپس برنامه چهرهٔ زندهٔ شما را با چهرهٔ مدرک هویتی مقایسه می‌کند.';

  @override
  String get regFaceConsent =>
      'با بررسی زنده‌بودن و مقایسهٔ چهره روی این دستگاه موافقم.';

  @override
  String get regStartFace => 'شروع بررسی زنده‌بودن';

  @override
  String get regFaceLivenessTitle => 'بررسی زنده‌بودن';

  @override
  String get regFaceLivenessHint =>
      'چهره‌تان را داخل کادر نگه دارید و مراحل را انجام دهید.';

  @override
  String get regFaceStatusNoFace => 'چهره‌ای پیدا نشد. به دوربین نگاه کنید.';

  @override
  String get regFaceStatusMultiple => 'بیش از یک چهره دیده می‌شود.';

  @override
  String get regFaceStatusTooFar => 'نزدیک‌تر شوید.';

  @override
  String get regFaceStatusTooClose => 'کمی عقب بروید.';

  @override
  String get regFaceStatusNotCentered => 'چهره را در مرکز کادر قرار دهید.';

  @override
  String get regFaceStatusLowLight => 'نور کافی نیست.';

  @override
  String get regFaceStatusOverExposed => 'تصویر بیش از حد روشن است.';

  @override
  String get regFaceStatusBlurry => 'تصویر تار است. گوشی را ثابت نگه دارید.';

  @override
  String get regFaceStatusFake =>
      'تلاش برای جعل تشخیص داده شد. از چهرهٔ واقعی استفاده کنید.';

  @override
  String get regFaceStatusReady => 'آماده. دستور بعدی را انجام دهید.';

  @override
  String get regFaceStatusInProgress => 'در حال انجام چالش…';

  @override
  String get regFaceStatusCompleted => 'بررسی زنده‌بودن موفق شد.';

  @override
  String get regFaceStatusFailed => 'بررسی زنده‌بودن ناموفق بود.';

  @override
  String get regFaceActionBlink => 'پلک بزنید';

  @override
  String get regFaceActionTurnLeft => 'آرام سرتان را به چپ بچرخانید';

  @override
  String get regFaceActionTurnRight => 'آرام سرتان را به راست بچرخانید';

  @override
  String get regFaceActionLookUp => 'به بالا نگاه کنید';

  @override
  String get regFaceActionLookDown => 'به پایین نگاه کنید';

  @override
  String get regFaceActionSmile => 'طبیعی لبخند بزنید';

  @override
  String get regFaceActionOpenMouth => 'دهانتان را باز کنید';

  @override
  String get regFaceProgressLabel => 'پیشرفت';

  @override
  String get regFaceLivenessFailed => 'زنده‌بودن تأیید نشد. دوباره تلاش کنید.';

  @override
  String get regFaceRetry => 'تلاش دوباره';

  @override
  String get regFaceCheckTitle => 'مقایسهٔ چهره';

  @override
  String get regFaceChecking => 'در حال مقایسهٔ چهره با مدرک…';

  @override
  String get regFaceMatchOk => 'چهره با مدرک هویتی مطابقت دارد.';

  @override
  String get regFaceReview =>
      'نتیجه نزدیک آستانه است. بررسی دوباره یا بررسی انسانی لازم است.';

  @override
  String get regFaceNoMatch => 'چهره با مدرک هویتی مطابقت ندارد.';

  @override
  String get regFaceNoFaceLive =>
      'در تصویر زنده چهره‌ای پیدا نشد. دوباره تلاش کنید.';

  @override
  String get regFaceNoFaceDocument => 'در تصویر مدرک هویتی چهره‌ای پیدا نشد.';

  @override
  String get regFaceError => 'مقایسهٔ چهره ناموفق بود.';

  @override
  String get regFaceModelTitle => 'دانلود مدل چهره';

  @override
  String get regFaceModelBody =>
      'مدل تطبیق چهره (حدود ۱۲۵ مگابایت) داخل برنامه نیست. یک بار آن را دانلود کنید تا مقایسه روی همین دستگاه انجام شود.';

  @override
  String get regFaceModelDownload => 'دانلود مدل چهره';

  @override
  String get regFaceModelDownloading => 'در حال دانلود مدل چهره…';

  @override
  String get regFaceModelFailed => 'دانلود مدل چهره ناموفق بود.';

  @override
  String get regFacePassed => 'چهره تأیید شد';

  @override
  String get regFaceFailed => 'چهره تأیید نشد';

  @override
  String get regStepReview => 'بازبینی و پایان';

  @override
  String get regReviewTitle => 'اطلاعات خود را بررسی کنید';

  @override
  String get regReviewCountry => 'کشور';

  @override
  String get regReviewName => 'نام';

  @override
  String get regReviewPhone => 'تلفن';

  @override
  String get regReviewCards => 'کارت‌ها';

  @override
  String get regReviewFace => 'چهره';

  @override
  String get regReviewSecret => 'رمز ورود';

  @override
  String get regSecretLabel =>
      'یک رمز ورود انتخاب کنید (به‌صورت امن ذخیره می‌شود)';

  @override
  String get regConsentFinal =>
      'تأیید می‌کنم اطلاعات درست است و با ذخیرهٔ آن روی این دستگاه رمزنگاری‌شده موافقم.';

  @override
  String get regSubmit => 'تکمیل ثبت‌نام';

  @override
  String get regSubmitting => 'در حال ذخیره…';

  @override
  String get regSubmitError => 'ثبت‌نام ذخیره نشد. دوباره تلاش کنید.';

  @override
  String get regMissingFields => 'ابتدا فیلدهای لازم را کامل کنید.';
}
