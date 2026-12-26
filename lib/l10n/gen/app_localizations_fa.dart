// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Persian (`fa`).
class AppLocalizationsFa extends AppLocalizations {
  AppLocalizationsFa([String locale = 'fa']) : super(locale);

  @override
  String get appTitle => 'گیت ون، شبکه خدمات دیجیتال';

  @override
  String get slogan => 'گیت ون، شبکه خدمات دیجیتال';

  @override
  String get logIn => 'ورود';

  @override
  String get signUp => 'ثبت‌نام';

  @override
  String get language => 'زبان';

  @override
  String get languageSystem => 'زبان سیستم‌عامل';

  @override
  String get languageEnglish => 'English';

  @override
  String get languagePersian => 'فارسی';

  @override
  String get translationTitle => 'ترجمه';

  @override
  String get translationTarget => 'ترجمه از انگلیسی به:';

  @override
  String get translationInputLabel => 'متن برای ترجمه';

  @override
  String get translationInputHint => 'یک جمله بنویسید...';

  @override
  String get translateButton => 'ترجمه کن';

  @override
  String get translating => 'در حال ترجمه...';

  @override
  String get cancel => 'لغو';

  @override
  String get resultLabel => 'ترجمه';

  @override
  String get modelSectionTitle => 'مدل ترجمه';

  @override
  String get modelNotDownloaded => 'مدل دانلود نشده است.';

  @override
  String get modelDownloaded => 'مدل آماده است.';

  @override
  String get modelCorrupted =>
      'فایل‌های مدل کامل نیستند. مدل را حذف و دوباره دانلود کنید.';

  @override
  String get download => 'دانلود';

  @override
  String downloadingProgress(int percent) {
    return 'دانلود $percent٪';
  }

  @override
  String get downloadPaused => 'دانلود متوقف شد. بعداً می‌توانید ادامه دهید.';

  @override
  String get deleteModel => 'حذف مدل';

  @override
  String get retry => 'تلاش دوباره';

  @override
  String get errNoInternet =>
      'اتصال اینترنت نیست. اتصال را بررسی کنید و دوباره تلاش کنید.';

  @override
  String errNoSpace(int needed, int available) {
    return 'فضای خالی دیسک کافی نیست. لازم: $needed مگابایت، موجود: $available مگابایت.';
  }

  @override
  String get errChecksum =>
      'فایل دانلودشده خراب است (هش مطابقت ندارد). دوباره تلاش کنید.';

  @override
  String get errModelMissing => 'مدل ترجمه هنوز دانلود نشده است.';

  @override
  String get errUnsupportedLanguage =>
      'این زبان با مدل موجود پشتیبانی نمی‌شود.';

  @override
  String get errEngineUnavailable => 'موتور ترجمه در این دستگاه در دسترس نیست.';

  @override
  String get errRamLow => 'حافظهٔ آزاد برای اجرای ترجمه کافی نیست.';

  @override
  String get errCancelled => 'ترجمه لغو شد.';

  @override
  String errTranslateFailed(String message) {
    return 'ترجمه ناموفق بود: $message';
  }

  @override
  String errDownloadFailed(String message) {
    return 'دانلود ناموفق بود: $message';
  }

  @override
  String get unsupportedLanguageNote =>
      'این زبان هنوز موتور آفلاین ندارد. متن انگلیسی نمایش داده می‌شود.';

  @override
  String get aboutTranslation =>
      'ترجمه روی خود دستگاه انجام می‌شود. هیچ متنی از دستگاه خارج نمی‌شود.';
}
