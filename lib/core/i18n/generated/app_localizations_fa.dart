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
}
