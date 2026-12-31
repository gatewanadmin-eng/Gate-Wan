# وضعیت Gate Wan

> این فایل پیش و پس از هر کار خوانده و به‌روز می‌شود.
> «تست گذشت» یعنی تست خودکار گذشت. یعنی «روی گوشی کار می‌کند» نه.

## مرحله ۱ — اسکلت پروژه، لوگو، تم، fa/en، وب و APK

### ساخته‌شده
- اسکلت پروژه:
  - رابط: React 19 + TypeScript (strict) + Vite 8 در `src/`.
  - پوسته: Tauri 2 در `src-tauri/` (`Cargo.toml`، `build.rs`، `src/main.rs`، `src/lib.rs`، `tauri.conf.json`، `capabilities/default.json`). شناسه: `com.gatewan.gatewan`. کمترین Android: 8 (API 26).
  - آیکون‌ها از لوگوی برند ساخته شدند: `src-tauri/icons/` و `public/favicon.png`.
- لوگو: `assets/brand/gatewan_logo.jpg` در صفحه اصلی نشان داده می‌شود. شعار درست شد: «دروازه خدمات دیجیتال» (انگلیسی: Digital Services Gateway).
- آیکون برنامه از لوگو ساخته شد: `assets/brand/app-icon.png` (پس‌زمینه آبی و نوشته بزرگ Gate Wan) و `assets/brand/app-icon-fg.png` (نوشته سفید بدون پس‌زمینه برای آیکون تطبیقی اندروید). فایل `assets/brand/app-icon.json` تنظیم آیکون‌ها است. در گردش‌کار، بعد از ساخت پروژه اندروید دستور `tauri icon` اجرا می‌شود تا آیکون لانچر اندروید از لوگو بیاید.
- تم (`src/styles/theme.css`): روشن، تاریک و «هماهنگ با سیستم». رنگ اصلی آبی برند از خود لوگو نمونه‌گیری شد (`#00309b`). فونت Vazirmatn داخل برنامه است (بسته `@fontsource-variable/vazirmatn`، بدون اینترنت). راست‌به‌چپ کامل. کارت‌های شیشه‌ای.
- سه سطح گرافیک ضعیف/متوسط/قوی بر اساس RAM، هسته پردازنده، GPU و افت فریم (`src/device/`). سطح ضعیف blur ندارد و از شیشه نیمه‌شفاف استفاده می‌کند. امکانات در هیچ سطحی کم نمی‌شود.
- زبان fa و en کامل داخل برنامه (`src/i18n/`). زبان شروع از سیستم: فارسی ← فارسی، بقیه ← انگلیسی. تغییر زبان با پنجره جست‌وجو. تست خودکار کلید گم‌شده و متن خالی و جای‌نگهدار `{n}`.
- نسخه وب آزمایشی: نوار «فقط داده ساختگی وارد کنید»، دکمه تغییر حالت (Android، iOS، Windows، Linux، macOS) و برچسب «شبیه‌سازی». این نوار در نسخه دستگاه (Tauri) دیده نمی‌شود.
- گردش‌کارهای GitHub Actions:
  - `.github/workflows/ci.yml`: lint، typecheck، تست TypeScript، build وب، تست Rust.
  - `.github/workflows/pages.yml`: انتشار نسخه وب آزمایشی روی GitHub Pages.
  - `.github/workflows/android.yml`: ساخت APK امضاشده `arm64-v8a` با cache. با هر push به `main` و همچنین دستی (workflow_dispatch) اجرا می‌شود. بازبینی و اصلاح شد: پلتفرم `platforms;android-37.0`، build-tools `36.0.0`، NDK `29.0.13846066` (بر اساس Tauri CLI نسخه 2.13.1)، افزودن امضای release به `app/build.gradle.kts` پس از init، و بررسی امضا با `apksigner verify` پیش از بارگذاری.
- کلید امضای ثابت APK: یک بار ساخته شد و در `secrets/` است (این پوشه در git نیست). راه‌اندازی در پایین آمده است.

### تست‌شده (در این محیط)
- `npm run lint`: گذشت.
- `npm run typecheck`: گذشت.
- `npm test`: ۱۶ تست در ۳ فایل گذشت (کلیدهای fa/en، تشخیص زبان سیستم، جست‌وجوی زبان، تقسیم‌بندی سطح دستگاه، تم).
- `npm run build`: گذشت. خروجی وب ساخته شد و فونت‌ها و لوگو داخل بسته هستند.
- نسخه وب در مرورگر باز شد: تم روشن/تاریک، تغییر زبان به فارسی، جست‌وجوی زبان، راست‌به‌چپ شدن، نوار آزمایشی و حفظ زبان و تم پس از بارگذاری دوباره دیده شد. دو عکس در `docs/` هست.

### تست‌شده در GitHub Actions (اجرای `17dd8fd`)
- CI: lint، typecheck، تست TypeScript، build وب و تست Rust گذشتند.
- **APK امضاشده ساخته شد:** گردش‌کار «Android APK (arm64-v8a)» (run `52949238002`) در مرحله ساخت، مرحله `apksigner verify` و بارگذاری Artifact موفق بود. فایل: `gatewan-android-arm64` (حدود ۳ مگابایت).
- آیکون‌ها اصلاح شدند از RGB به RGBA (Tauri آیکون RGBA لازم دارد)؛ علت شکست اول همین بود.

### تست‌نشده و دلیل
- **روی گوشی اندروید نصب و اجرا نشد.**
- **نسخه وب روی GitHub Pages فعال و منتشر شد:** https://gatewanadmin-eng.github.io/Gate-Wan/ (گردش‌کار `52951547410` موفق؛ پاسخ صفحه ۲۰۰ و عنوان Gate Wan بررسی شد).
- صفحه‌های ثبت‌نام، رمزنگاری، چهره، نقشه، کارت بانکی و بقیه مرحله‌ها (طبق بخش ۱۳) ساخته نشدند.

### کار لازم مالک
- سه Secret امضا در GitHub ساخته شد و APK امضاشده با موفقیت ساخته شد.
- GitHub Pages فعال شد و نسخه وب آزمایشی منتشر شد: https://gatewanadmin-eng.github.io/Gate-Wan/
- APK را از تب Actions، اجرای «Android APK (arm64-v8a)»، بخش Artifacts دانلود کن و روی گوشی نصب کن. این نصب هنوز تست نشده است.

کلید امضا و رمز آن در پوشه `secrets/` همین پروژه هستند (در git نیستند): `secrets/android-upload.p12`، `secrets/android-keystore.base64` و `secrets/README.txt`. همان کلید قبلی را نگه دار تا به‌روزرسانی‌های بعدی روی نسخه نصب‌شده قبلی نصب شوند.

این سه Secret در `Settings → Secrets and variables → Actions` ساخته شده‌اند:
1. `ANDROID_KEYSTORE_BASE64`: کل محتوای فایل `secrets/android-keystore.base64`.
2. `ANDROID_KEY_ALIAS`: `gatewan`
3. `ANDROID_KEY_PASSWORD`: رمزی که در فایل `secrets/README.txt` هست.

بعد در تب Actions، گردش‌کار «Android APK (arm64-v8a)» را دستی اجرا کن. خروجی APK در بخش Artifacts است.
این کلید را گم نکن. برای به‌روزرسانی برنامه باید همین کلید امضا باشد.

### مرحله بعد
طبق بخش ۱۳: مرحله ۲ (صفحه ۱ فرم: کشور و مشاغل). بدون تأیید مالک ساخته نمی‌شود.
