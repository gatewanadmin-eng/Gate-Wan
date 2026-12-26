# گزارش سه لایهٔ ترجمه و پشتیبانی زبان‌ها

تاریخ: ۲۰۲۶-۱۲-۲۶ · شاخه: `feat/translation-l10n`

## ۱. تصمیم‌ها و انحراف ثبت‌شده

- **لایهٔ ۱ (رابط کاربری ثابت):** ARB و `flutter_localizations`. زبان‌های دارای ترجمهٔ کامل و بازبینی‌شده: `en`، `fa`. زبان پیش‌فرض از سیستم‌عامل، تغییر دستی و ذخیرهٔ محلی، fallback انگلیسی. زبان‌های دیگر UI فعلاً fallback انگلیسی هستند.
- **لایهٔ ۲ و ۳ یکی شد:** ML Kit حذف شد چون مجوز غیرآزاد دارد (شرایط Google، الزام attribution، وابستگی احتمالی به Play services) و مجوز پروژه هم مشخص نیست. هر پنج پلتفرم یک موتور دارند: OPUS-MT (Marian) روی candle در Rust.
- **انحراف از §۶.۲ پرامپت فاز ۱ و `AGENTS.md`:** آن‌ها ترجمهٔ AI در زمان اجرا را ممنوع کرده‌اند. طبق دستور مالک، ترجمهٔ لوکال روی دستگاه مجاز شد. این گزارش ثبت انحراف است. `AGENTS.md` هم به‌روز شد.
- **انحراف از پرامپت جدید:** به‌جای `flutter_rust_bridge v2` اتصال دستی `dart:ffi` + یک Isolate کارگر استفاده شد (نصب کدجن نیازمند ابزار جدا بود و در این محیط قابل تأیید نبود). استنتاج در Isolate جدا اجرا می‌شود و لغو با `gw_engine_cancel` از Isolate اصلی انجام می‌شود.
- **حداقل سیستم‌عامل‌ها تغییر نکرد:** Android 7.0/API 24 (`minSdk = flutter.minSdkVersion` که در Flutter 3.50 برابر 24 است)، iOS 15.0، Windows 10 x64، macOS 12.0، Ubuntu 20.04 x86_64 با GTK 3.

## ۲. چه چیزی ساخته شد

| بخش | مسیر |
| --- | --- |
| فهرست زبان‌ها و پوشش موتور | `assets/languages.json` (تولید با `tools/build_languages.py`) |
| فهرست مدل‌های قابل دانلود | `assets/translation_models.json` |
| پیکربندی l10n | `l10n.yaml`، `lib/l10n/app_en.arb`، `app_fa.arb`، `lib/l10n/gen/*` |
| کنترل زبان | `lib/core/i18n/locale_controller.dart` |
| هستهٔ Rust | `rust/Cargo.toml`، `rust/src/lib.rs`، `rust/src/spm.rs` |
| پل FFI و Isolate | `lib/core/translate/native_engine.dart` |
| دانلودر مدل | `lib/core/translate/model_manager.dart` (resume با Range، SHA-256، فضای خالی، حذف، لغو) |
| صفحهٔ ترجمه | `lib/features/translation/translation_page.dart` |
| شروع و انتخاب زبان | `lib/main.dart` |
| تست‌ها | `rust/src/lib.rs` (تست‌های واحد)، `test/*.dart` |
| CI پنج پلتفرم | `tools/ci/translation-ci.yml` (باید به `.github/workflows/` کپی شود؛ توکن فعلی scope مربوط به workflow ندارد) |
| اسکریپت بیلد Rust | `tools/build_rust_targets.py` → `tools/build_rust_targets.sh` |

### مدل‌های آپلودشده در GitHub Releases

- Release: `translate-models-v1` در `gatewanadmin-eng/Gate-Wan`
- مدل: `Helsinki-NLP/opus-mt-en-fr` (مجوز CC-BY-4.0) که از `pytorch_model.bin` به `model.safetensors` (F32) تبدیل شد.
- فایل‌ها: `config.json`، `source.spm`، `target.spm`، `vocab.json`، `model.safetensors` (حدود ۵۴۵MB). هر فایل با SHA-256 در `assets/translation_models.json` ثبت شده و لینک مستقیم Release دارد.

## ۳. پوشش زبان‌ها (خروجی `assets/languages.json`)

- کشورها: ۲۰۶ (۱۹۳ عضو سازمان ملل + چند سرزمین).
- زبان‌ها: ۱۱۷ زبان یکتا. این فهرست از جدول رسمی داخل اسکریپت آمده و **کامل نیست**؛ زبان‌های بومی/منطقه‌ای بیشتر (مثلاً زبان‌های بولیوی) و بازبینی حقوقی لازم دارد.
- OPUS-MT (جفت‌های مستقیم با انگلیسی از فهرست `Helsinki-NLP/OPUS-MT-train`):
  - هر دو جهت: ۶۵ زبان
  - فقط یک جهت: ۱۹ زبان
  - بدون پوشش مستقیم: ۳۳ زبان: `ay, be, dv, dz, fa, fil, fo, gn, kk, ku, ky, la, lb, lo, mi, mn, my, na, nd, nr, ps, qu, rm, rn, seh, tet, tk, ur, uz, vi, zgh, zh, zu`
- **نکتهٔ مهم:** پوشش «جفت مدل» با «مدل آپلودشده» یکی نیست. الان فقط `en→fr` در Releases آپلود شده است. برای `fa` هیچ مدل سازگار با این موتور در دسترس نبود (مدل `opus-mt-en-fa` روی HuggingFace وجود ندارد/در دسترس نبود و ModelScope فقط `opus-mt-en-fr` را داشت؛ بسته‌های Argos برای fa قالب CTranslate2 دارند و سازگار نیستند).
- MADLAD-400 در این مرحله نیامد (طبق توافق: بستهٔ اختیاری بعدی).

## ۴. آنچه واقعاً تست شد

محیط: Linux x86_64، Flutter 3.50.4، Dart 3.14.4، Rust 1.101.0.

- `cargo build --release` موفق؛ بیلد پرتابل (بدون `target-cpu=native`/AVX2).
- `cargo test --release` با `GW_TEST_MODEL_DIR=/tmp/opus-en-fr`: ۴ تست موفق؛ ترجمهٔ واقعی: `Hello, how are you?` → `Bonjour, comment allez-vous ?`.
- `flutter analyze`: فقط infoهای deprecation (از جمله `material.dart` طبق Flutter 3.50)؛ خطا ندارد.
- `flutter test` با کتابخانهٔ Rust و مدل واقعی: ۱۶ تست موفق، شامل:
  - ترجمهٔ end-to-end از Dart/FFI/Isolate با Rust (خروجی `Bonjour, comment allez-vous ?`)
  - دانلود، resume با Range، SHA-256، فضای خالی، حذف، لغو دانلود، خطای noInternet
  - انتخاب زبان، fallback انگلیسی، ذخیرهٔ انتخاب
  - ویجت تست صفحهٔ شروع فارسی/انگلیسی
- آپلود فایل‌های مدل به Release و بررسی اندازه/URL آن‌ها.

## ۵. آنچه تست نشد (باید بعداً انجام شود)

- بیلد و اجرای Android، iOS، Windows، macOS: این VM Android SDK/NDK، Xcode و Windows ندارد. workflow نوشته شد ولی تا اجرا در GitHub Actions تأیید نشده است.
- بیلد Linux desktop در این VM ممکن نشد (نبود `libgtk-3-dev` بدون root).
- **ML Kit حذف شد؛ بنابراین هیچ تست دستگاه واقعی مربوط به آن لازم نیست.**
- روی گوشی واقعی Android/iOS: کپی/لینک شدن کتابخانهٔ Rust به APK/IPA. در CI اندروید `.so`ها با cargo-ndk به `jniLibs` کپی می‌شوند؛ برای iOS باید `libgatewan_translate.a` (دستگاه + شبیه‌ساز) در Xcode به Runner لینک شود — این مرحله هنوز خودکار نشده است.
- ترجمهٔ واقعی روی ویندوز/مک/گوشی و سنجش سرعت/RAM روی آن‌ها.
- CPU بدون AVX2 و ARM64: بیلد پرتابل است ولی روی سخت‌افزار واقعی آزموده نشد.
- کیفیت ترجمهٔ جفت‌های دیگر و زبان‌های کم‌منبع.
- CI واقعی پنج پلتفرم هنوز سبز نشده (اولین اجرا در PR).

## ۶. کارهایی که مالک باید انجام دهد

1. **مجوز پروژه:** فایل `LICENSE` را انتخاب و اضافه کند (پیشنهاد: `Apache-2.0` یا `GPL-3.0`). تا آن زمان هیچ مجوز عمومی‌ای اعلام نشده است.
2. **بازبینی حقوقی فهرست زبان‌های رسمی** در `tools/build_languages.py` و گسترش آن (زبان‌های بومی/منطقه‌ای).
3. **مدل‌های بیشتر:** برای فارسی (و زبان‌های دیگر) مدل سازگار OPUS-MT/Marian با مجوز آزاد تهیه و مثل `translate-models-v1` در Releases آپلود شود؛ سپس یک ورودی به `assets/translation_models.json` اضافه شود. یا اگر مدل fa لازم است، باید تصمیم بگیرد از CTranslate2/Argos استفاده شود (موتور جدید) یا مدل دیگری.
4. **اجرای CI در PR** و بررسی نتیجهٔ jobهای Android/iOS/Windows/macOS/Linux؛ خطاهای احتمالی بیلد را بفرستد.
5. **اتصال iOS:** لینک کردن کتابخانهٔ Rust در Xcode یا افزودن Podspec.
6. **آزمون روی گوشی واقعی:** دانلود مدل، ترجمه، لغو، حذف، فضای کم.
7. **متن‌های ARB:** بازبینی ترجمهٔ فارسی/انگلیسی UI و افزودن زبان‌های بعدی با ترجمهٔ کامل.
8. **پروانهٔ مدل‌ها:** رعایت attribution مجوز CC-BY-4.0 مدل OPUS-MT در برنامه (لینک به Helsinki-NLP/Opus-MT).

## ۷. نکات فنی

- مدل F32 حدود ۵۴۵MB است و برای بارگذاری حدود ۱.۲GB RAM آزاد لازم دارد. پیش از بارگذاری بررسی RAM (روی Linux) انجام می‌شود و در صورت کمبود پیام `errRamLow` نمایش داده می‌شود؛ روی ویندوز/مک/موبایل این بررسی فعلاً انجام نمی‌شود.
- فضای خالی با `df` (Linux/macOS) و PowerShell (Windows) خوانده می‌شود؛ اگر قابل خواندن نباشد، خطای نوشتن/دانلود نشان داده می‌شود.
- فایل‌های `.part` پس از لغو یا قطع اینترنت می‌مانند و دانلود بعدی با هدر Range ادامه می‌دهد. SHA-256 فقط پس از کامل شدن فایل بررسی می‌شود.
- بیلد Rust پرتابل است: بدون AVX2 هم کرش نمی‌کند (کندتر است).
