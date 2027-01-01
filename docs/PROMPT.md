# Gate Wan — پرامپت فاز ۱ (نسخه نهایی)
شعار: «دروازه خدمات دیجیتال» · شناسه: `com.gatewan.gatewan` · مخزن: https://github.com/gatewanadmin-eng/Gate-Wan

## ۰) روش کار (اجباری)
- این فایل را در `docs/PROMPT.md` ذخیره کن. در هر درخواست **فقط یک مرحله** از بخش ۱۳ را بساز و بدون تأیید مالک جلو نرو.
- پیش و پس از کار `docs/STATUS.md` را بخوان و به‌روز کن: ساخته‌شده، تست‌شده، ناقص و دلیل.
- مالک کدنویسی بلد نیست و فقط گوشی اندروید دارد. گزارش‌ها کوتاه، ساده و فارسی باشند.
- گزارش ساختگی، داده ساختگی در برنامه اصلی و دکمه بی‌عملکرد ممنوع. «تست گذشت» به معنی «روی گوشی کار می‌کند» نیست.
- فقط فاز ۱. پیام‌رسان، تماس، فروشگاه، خدمات، پرداخت، کیف پول، تراکنش و ترافیک زنده ساخته نشوند؛ فقط معماری ماژولار برای آینده.
- همه چیز رایگان و با مجوز سازگار با استفاده تجاری. بدون سرور مرکزی.

## ۱) فناوری
- رابط: TypeScript (strict)، React، Vite. یک رابط برای هر پنج سیستم و وب.
- پوسته: **Tauri 2** برای Android (8+)، iOS، Windows 10+، Linux، macOS. Expo، React Native، Electron و Capacitor ممنوع.
- هسته: Rust (رمزنگاری، پایگاه داده، فایل، مدل‌ها، شبکه). منطق امنیتی فقط در Rust.
- کد Kotlin/Swift فقط به اندازه plugin کوچک لازم (حافظه امن، دوربین).
- پایگاه داده SQLCipher؛ کلید آن در Keystore/Keychain/مخزن امن سیستم‌عامل.
- فایل‌های موجود: `assets/data/gatewan_job.json` و `assets/brand/gatewan_logo.jpg`. اگر نبودند، پیش از ساخت اطلاع بده.

## ۲) ظاهر
- عالی، رسمی، ساده (کاربر کم‌تجربه)؛ کاملاً Responsive؛ تم روشن و تاریک؛ رنگ اصلی آبی برند (از فایل لوگو) و طیف‌های آبی؛ فونت Vazirmatn داخل برنامه؛ راست‌به‌چپ کامل.
- افکت شیشه‌ای در کارت‌ها و پنجره‌ها با خوانایی کامل متن.
- سه سطح گرافیک بر اساس RAM، پردازنده، GPU و افت فریم. ضعیف‌ترین سطح هم زیبا باشد: بدون blur، با شیشه نیمه‌شفاف، گرادیان و سایه سبک. امنیت و امکانات در هیچ سطحی کم نشود.

## ۳) شروع و ورود
- نمایش لوگو و صفحه بارگذاری؛ تشخیص توان دستگاه.
- بررسی دسترسی واقعی اینترنت (چند نشانی HTTPS؛ اینترنت ملی قبول). بار اول بدون اینترنت: دکمه «اتصال»؛ Android پنل اینترنت را باز کند؛ اگر ممکن نیست: «متأسفانه امکان متصل‌شدن خودکار به اینترنت وجود ندارد. لطفاً اینترنت خود را دستی روشن کنید و دوباره روی دکمه بارگذاری کلیک کنید.» پس از ثبت‌نام، قطعی مانع دیدن داده محلی نشود.
- بار اول ثبت‌نام؛ دفعات بعد صفحه سفید با لوگو و دکمه «ورود» با **قفل خود دستگاه** (اثرانگشت، چهره، PIN). اگر قفلی فعال نیست، درخواست فعال‌کردن.
- داده ورود با پاک‌کردن cache از بین نرود: در حافظه امن ذخیره شود. پشتیبان خودکار Android خاموش. iOS در اولین اجرا Keychain قدیمی را پاک کند.

## ۴) زبان
- fa و en کامل و داخل برنامه؛ در هر فاز متن‌های جدید هر دو کامل شوند (تست خودکار کلید گمشده). زبان شروع از سیستم؛ غیر فارسی: انگلیسی. تغییر زبان با جست‌وجو.
- در مرحله ترجمه: پس از انتخاب کشور دانلود مدل **اجباری** و متناسب با زبان‌های رسمی (CLDR) و توان دستگاه: SMaLL-100 (https://huggingface.co/alirezamsh/small100، MIT)؛ زبان خارج از آن: MADLAD-400 3B (https://huggingface.co/google/madlad400-3b-mt، Apache 2.0). NLLB ممنوع. بدون ترجمه آنلاین.
- هدف: پشتیبانی همه زبان‌های رسمی همه کشورها در همه فازها. جدول «کشور ← زبان ← مدل ← وضعیت» ساخته شود. زبان پوشش‌نداده یا دستگاه ناتوان: دکمه دانلود غیرفعال، متن «ترجمه امکان‌پذیر نیست، زیرا توان سخت‌افزار دستگاه شما کافی نیست…» و نمایش انگلیسی؛ ثبت‌نام متوقف نشود. این موارد صریح گزارش شوند.
- **زبان رابط برنامه پس از انتخاب کشور:** فقط هنگام ثبت‌نام و پیش از انتخاب کشور، رابط برنامه به دو زبان fa و en است. پس از اینکه کاربر کشور خود را انتخاب کرد و مدل ترجمه دانلود شد، همه بخش‌های برنامه (دکمه‌ها، منوها، متن‌ها و بقیه) به زبان رسمی کشور انتخاب‌شده ترجمه می‌شود. اگر کاربر برنامه را حذف کند یا مدل را عمدی یا اشتباهی حذف کند، زبان پیش‌فرض از سیستم‌عامل گرفته می‌شود: اگر سیستم‌عامل فارسی بود فارسی، اگر انگلیسی بود انگلیسی، و اگر زبان دیگری بود فقط انگلیسی نمایش داده می‌شود. همین که مدل حذف شد (عمدی یا غیرعمدی)، برنامه در همان لحظه باید مدل ترجمه متناسب با توان دستگاه (که خود برنامه دقیق تشخیص می‌دهد) را برای دانلود پیشنهاد دهد و پس از دانلود، ترجمه دوباره انجام شود.
- مدل‌های SMaLL-100 و M2M100-418M **از قبل در Release `models-v1` هستند**؛ دوباره دانلود، تبدیل یا آپلود نشوند. پایه نشانی: https://github.com/gatewanadmin-eng/Gate-Wan/releases/download/models-v1/ (M2M100 برای دستگاه متوسط و قوی، SMaLL-100 برای ضعیف):
  - small100-encoder-int8.onnx — `a130f553106646e56c1908094074f354353c45d86b3e8d222b037784035e6dcd`
  - small100-decoder-int8.onnx — `f966ce4f1f484c2307dc007ef0beadc3a1651220c1ff9b33ea8dddbce468a4b0`
  - m2m100-encoder-int8.onnx — `13a94e354a9140764eb81102d77d3ec6952d796e6f113c651eeb3c3443da0386`
  - m2m100-decoder-int8.onnx — `007654bcabb6cea6fd3bde34ce933137b431330b3755781145d7b6906270b45a`
  - mt-tokenizer.json — `e4fb8024a6278640a0e4a2f813e4ed4e0b531cadb12a54e10283a2ed5faf6bf3`
  - پیش از استفاده با ترجمه واقعی تست شوند (از جمله سازگاری tokenizer با هر دو مدل)؛ اگر کار نکردند گزارش بده و بدون اجازه جایگزین نکن.
- MADLAD هنوز موجود نیست؛ در مرحله ترجمه اضافه شود (هر فایل زیر 2GB، با حجم و SHA-256).
- Release `model-v2` (AuraFace) استفاده نشود؛ حذف هم نشود.
- دانلود: «X از Y مگابایت»، درصد، سرعت، زمان باقی‌مانده، توقف/ادامه، بررسی فضای خالی؛ سپس تست هش و ترجمه آزمایشی همه زبان‌های رسمی. متغیرهای `{n}` حفظ و ترجمه‌ها cache شوند.

## ۵) ثبت‌نام (فقط Android و iOS)
دسکتاپ ثبت‌نام ندارد: QR نمایش دهد و گوشیِ ثبت‌نام‌شده پس از تأیید با قفل دستگاه، حساب را رمزشده و با کلید یک‌بارمصرف منتقل کند.
قواعد: شماره صفحه و پیشرفت، قبلی/بعدی، پیش‌نویس رمزشده، خطای ساده زیر هر فیلد، دکمه «گزارش مشکل فرم ثبت».
1. زمان تقریبی، تغییر زبان. کشور (پرچم، کد تلفن، جست‌وجوی انگلیسی و بومی). وضعیت: دانشجو / دانش‌آموز (هرکدام شاغل یا بیکار) / بیکار / شاغل. فقط شاغل: دسته ← شغل ← زیرشغل با آیکون و جست‌وجو از `gatewan_job.json` (بدون تغییر محتوا)؛ اختیاری: نوع سازمان، بخش، نوع استخدام.
2. متن: «هیچ اطلاعاتی به سرور ما ارسال نمی‌شود. اگر نهاد مرتبط کشور شما عضو باشد، فقط موارد لازم با اجازه شما ارسال می‌شود؛ وگرنه اطلاعات در دستگاه شما می‌ماند.» نام و نام خانوادگی، نام پدر، تاریخ تولد (تقویم محلی)، کارت هویتی یا گذرنامه (اجباری؛ زیر ۱۸: مدرک عکس‌دار و رضایت ولی)، کارت خودرو و سند ملک و سایر (اختیاری، توصیه‌شده)، برچسب هر تصویر و انتخاب تصویر مرجع چهره. حداکثر ۲۰ تصویر، هرکدام 10MB، بررسی magic bytes و حذف metadata.
3. احراز چهره (بخش ۶).
4. ۱ تا ۵ موبایل؛ کد و پرچم کشور غیرقابل‌ویرایش؛ با یا بدون صفر؛ اپراتور هر شماره یا «همین برای همه». بدون SMS.
5. کد پستی (یا «ندارم» در کشور بدون کد)، نشانی متنی و محل زندگی روی نقشه؛ شاغل: محل کار.
6. **کارت بانکی (اختیاری):** دستی، اسکن دوربین با OCR آفلاین (متن‌ها نمایش داده شود و کاربر شماره را انتخاب کند)، اسکن QR. ارقام فارسی/عربی به لاتین، **جداسازی زنده حین تایپ** چهار رقم چهار رقم (4-4-4-4؛ کارت ۱۵ رقمی 4-6-5؛ حداقل رقم بدون محدودیت، حداکثر ۱۹ رقم مطابق ISO/IEC 7812) با حفظ جای مکان‌نما هنگام پاک‌کردن، ویرایش و چسباندن؛ همین قالب برای نتیجه OCR و QR؛ کیبورد عددی و جهت چپ‌به‌راست، بررسی Luhn برای کارت‌هایی که آن را دارند. **CVV2، رمز دوم و PIN هرگز خوانده یا ذخیره نشود.** عکس اسکن ذخیره نشود؛ شماره فقط رمزشده و محلی، نمایش با ۴ رقم آخر، امکان حذف، هیچ ارسال و پرداختی نباشد.
7. عبارت ۲۴ کلمه‌ای، کلید عمومی و خصوصی، کپی و ذخیره فایل متنی، توصیه به نوشتن روی کاغذ؛ منع اسکرین‌شات؛ پاک‌شدن clipboard پس از ۶۰ ثانیه؛ انتخاب روش بازیابی.
8. ۵ کلمه تصادفی با شماره؛ «فراموش کردم»: بازگشت با متن «همین الان کلید خصوصی و عبارت بازیابی را در جای امن ذخیره کنید.»
9. عکس پروفایل اجباری (تصویر یا GIF تا 10MB، بدون ویدئو)؛ «پیشنهاد می‌کنیم عکس چهره نگذارید؛ انتخاب با شماست.» ← «تکمیل ثبت‌نام».
پس از آن: صفحه اصلی خالی، خوش‌آمدگویی یک‌بار با ×، آیکون پروفایل بالا چپ (منو فقط: درخواست‌های بازیابی، نهادها) و آیکون جداگانه تنظیمات (زبان، مدل‌ها، نقشه).

## ۶) احراز چهره (روی دستگاه، Rust + `ort`)
دانلود از https://github.com/gatewanadmin-eng/Gate-Wan/releases/download/models-v1/ با درصد و تطبیق SHA-256:
- face_detection_yunet_2023mar.onnx — `8f2383e4dd3cfbb4553ea8718107fc0423210dc964f9f4280604804ed2552fa4`
- face_recognition_sface_2021dec.1.onnx — `0ba9fbfa01b5270c96627c4ef784da859931e02f04419c829e83484087c34e79`
- minifasnet_v2_scale2.7_80x80.onnx — `849418233b941282f40308e78b40b2b3ba31994e9b4ba7ec0633e779e148660d`
- minifasnet_v1se_scale4.0_80x80.onnx — `857475837cee402d3d365faa9f83b70edc4ff4a08bb8e2ca855665b3636e2c10`
سه چالش تصادفی (چرخش چپ/راست/بالا، لبخند) با مهلت؛ هم‌ترازی ۵ نقطه SFace (آستانه اولیه کسینوسی 0.363)؛ پیش‌پردازش MiniFASNet طبق مخزن minivision-ai/Silent-Face-Anti-Spoofing؛ ۵ تلاش ناموفق ← ۱۵ دقیقه وقفه؛ ویدئو ذخیره نشود. «چهره مطابقت ندارد. چهره شما باید با تصویر کارت هویتی یکسان باشد.» این روش همه جعل‌ها را نمی‌گیرد؛ وضعیت «تأیید محلی» باشد.

## ۷) نقشه
MapLibre GL JS؛ آنلاین OpenFreeMap؛ GPS با اجازه، انتخاب دستی سنجاق، «© OpenStreetMap»، بدون گوگل.
- **نقشهٔ آفلاین از فاز اول حذف شد:** دانلود PMTiles شهر کاربر (ساخت از Protomaps و انتشار در Release `maps-v1`) و مسیریابی آفلاین Valhalla در فاز اول ساخته نمی‌شوند. این موارد در فاز دوم و فقط با درخواست مالک اضافه می‌شوند.

## ۸) رمزنگاری
- فقط کتابخانه‌های رسمی: `aws-lc-rs` برای ML-KEM-768+X25519، ML-DSA-65+Ed25519، AES-256-GCM یا ChaCha20-Poly1305، HKDF-SHA-512. BIP-39 انگلیسی ۲۴ کلمه. الگوریتم دست‌ساز ممنوع.
- از ۳۲ بایت entropy («کلید خصوصی») با HKDF-SHA-512، salt=`gatewan-v1` و info برابر `x25519`، `ed25519`، `mldsa65` کلیدها مشتق شوند. ML-KEM کاربر تصادفی و پشتیبانش با کلید مشتق رمز شود؛ به کاربر گفته شود بدون فایل پشتیبان داده رمزشده قبلی باز نمی‌شود.
- قالب‌ها: GWE1 (نسخه، نوع AEAD، کلید موقت X25519، متن رمز ML-KEM، nonce، داده)، GWB1 (فایل پشتیبان)، امضای دوگانه روی JSON استاندارد RFC 8785.
- **هیچ کلید خصوصی مالک در کد، مخزن، GitHub Secrets یا CI قرار نگیرد.** امضای فهرست‌ها فقط در صندوق مدیر روی دستگاه مالک انجام شود. فقط کلیدهای عمومی زیر در برنامه باشند.

کلید رمزگذاری مالک:
```
GW1.t4WLpPBzKEExP0d2qonenuc5B9F5StdwjgtvYkfy+3A=.pHJw6zSQl6OqYWAp2XI+BfUQJVAFrYRL26c7+8NAbFzGfaiISwWXY3CjXtpYTxsxXunCgOWhrTjLjbef8qMFJ0TD0Zikr4hcYOlehNSahkWFRLA0TsBBr2R9J0ys4NGt0KZqs3gm4xXJ7+J5cowCsROIeRIEc1BVdTRzbEOLIoacZKKO9WHI4Kg66muC2HIwjFy0s/A3LejOQ1GmGpZ7s4ympGdk8Wdl/emD96HHnJO/0dRV1eFmj2LHQZFGBoaR6Gaef1yviNgX4xAW3ko8kgJQMVqlpFQtWIx3eUa0BaV+drfB4/GPmTSjpDhMF3OcdNdwjuOexxCLbXaH78J1z6GOzbBS0KwwQhpIvjlW9VRNUEI93ForBtFHKeIlOTkY22FFCYgrOTUnpbKOLKhYSep1+ZMPzyN6b2liUGNoCGe77QUyOaOMfvdF/LVenhcHJlArNBaHE/sYlndvldy0WquCpeES5XXFJsnI6JoCE6pAK4GY4txDuJCrAsc/rkg6J0sw/qZIx3GQsOJH/+ldbtBDsfREv+qXgupR9bQoAsAnnxwSoSNKQKMkdQxS37EgLiJDG4oNLyGcn+orP9yLH6FZkJwSSzUMoPReVMdcmxWQlLQZ0CwbaNCrSmg5Z3PJz+IUyUNf0GhWzVuCWUxLn2tnf+pwT1N6CfYonexiMCajGGuuFEkS8hqxAUp/dXMCZChVwmGKh/URlvZGk6RgSpUQqrwfMibD5gN9gyEw/3duH2sjAuNGERqEB0kiBfi12IpvHEar+YaG9AgeE9ZrjjR68HW4MMh1JYo/7faWO8KBCUZGKgtYuWPClPyNglOu5RpQIctr5LWMQikCHlx0XRS4SyF25TUXb5B5qAQ6DTVRyZE2Eoou9KdIwTK5o4QEUcB5LTCe1yJXFxCD+/coCLY44Sw4oOFoTtIkptjOMEOtwoVTwxxBX5OS3dmHU1putdVpoEaPttRK6FAHaiJic2aVBnKmHeG2UHN/r6YvCPEPAzgFhaGSlRM9AMYCAJw4mCuTCeqsP4iKfPut/8F4uqVoVWplQeSCbMh7Ywxtq1yxESI/L6ObbLcGL4ZnP/oKQPhMl5hZH1Rzcup016lJUUcYpXokbkW7TCnNbRuxa1R+Ste93BApWmRlwiyX5CtDo+suiAiaZ/QIWHDJV4wwf2II9wppAtiIGyuICmey6qFLcDFoJvBmioZCDtx/ybuBbqNW6kM1DvG1BiOMjraZOuSup9ZzKNa9RtKKaYSuf0xPRjZr6tSK2lYrJUAaVvxdwZFmSikCshc6LBEpAbhksdS+uAYCpsyLZ/teNyFN76hg4NqdmnjDy9ieigAu5IV1cAIaZgZQAnCSuMOT15Orv/eM6Usj4fILEaorqKEwoJSAu3p/y8eB2oSdP6PJNhFVZYUU15AKjuBs3Ms7izwH9fiWyRVQ6Qo3UNxU0KwjlkBjzTwN2kwb3QBEbSR9Z/UJfMLFGnVra1JXx+xebQurzLuVDJMYXtu/TwVRgMJ5bPQySztew3BKwXYLNDYtMnVU209iojxcaXe7OEJcYxKei4klgIbnORztWaUxnwwicZA=
```
کلید امضای مالک:
```
GWS1.BnXyPFRXgnmdlP92Bgo39V+Ja4bI1YF/ogPzA8gMdEE=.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
```

## ۹) بازیابی
منوی کشویی: (۱) کارت هویتی + چهره، فقط با تأیید نهاد عضو و ساخت کلید جدید (۲) عبارت ۲۴ کلمه‌ای (۳) کلید خصوصی (۴) اجتماعی: حداقل ۲ آشنا، Shamir، سهم رمزشده در دستگاه آشنا، تطبیق کد ۶ رقمی پیش از تأیید. متن: «اگر آشنایی عضو Gate Wan ندارید، این گزینه را انتخاب نکنید.» فایل پشتیبان رمزشده قابل خروجی. بدون پشتیبان: ثبت‌نام مجدد.

## ۱۰) گزارش مشکل، نهادها و مدیر
- گزارش: کشور، فیلد، شرح (تا ۲۰۰۰ نویسه، بدون پیوست)، کد پیگیری. گیرنده: نهاد عضو کشور، وگرنه مالک. رمز GWE1، ارسال به چند رله Nostr با کلید یک‌بارمصرف، صف آفلاین. tag: `gatewan-report-d46c8e971a1e3e31` (۱۶ رقم اول SHA-256 بایت‌های X25519 و سپس ML-KEM مالک).
- نهاد: درخواست عضویت رمزشده؛ تأیید و فهرست امضاشده توسط مالک؛ ارسال اطلاعات فقط با رضایت و موارد لازم؛ پاسخ تأیید/ناقص/رد؛ ویرایش فرم فقط کشور خود. متن رضایت قابل حذف نیست.
- صندوق مدیر پنهان (۷ ضربه روی لوگو + قفل دستگاه): وارد کردن `gatewan-admin.key` (JSON: x25519، mlkem768_secret دوهزاروچهارصد بایتی، ed25519_seed، mldsa65_seed؛ base64)، تطبیق با کلیدهای عمومی بالا، خواندن گزارش‌ها، تأیید نهادها، امضا. در وب وجود نداشته باشد.

## ۱۱) وب و رفع باگ
- نسخه وب روی GitHub Pages فقط برای تست ظاهر و روند، با نوار «فقط داده ساختگی وارد کنید»، دکمه تغییر حالت (Android، iOS، Windows، Linux، macOS) و برچسب «شبیه‌سازی» برای امکانات دستگاه.
- دکمه «گزارش خطا» (در نسخه‌های آزمایشی): کپی خطا، صفحه، حالت و نسخه، بدون داده شخصی.
- هر باگ: اصلاح در کد مشترک + تست همان باگ.

## ۱۲) Build
GitHub Actions با cache. معمول: lint، typecheck، تست Rust و TypeScript، وب، APK امضاشده `arm64-v8a` (کلید امضای ثابت). شبیه‌ساز و سایر معماری‌ها فقط دستی. Windows و Linux و macOS و iOS در مرحله آخر؛ iOS بدون حساب Apple فقط بررسی build.

## جزئیات تکمیلی
- تصاویر مجاز: JPG، PNG، WEBP، HEIC (پروفایل: GIF هم). امکان دیدن، تعویض و حذف پیش از تکمیل.
- پرچم و کد تلفن داخل برنامه (libphonenumber)، بدون دانلود؛ شماره تکراری پذیرفته نشود؛ تاریخ تولد آینده پذیرفته نشود.
- رد مجوز دوربین یا GPS: توضیح ساده و دکمه باز کردن تنظیمات؛ برنامه متوقف نشود.
- اینترنت محدود: دانلودها قابل ادامه؛ «وارد کردن از فایل» برای مدل با همان بررسی SHA-256 (برای نقشه در فاز دوم)؛ فهرست رله و نشانی جایگزین قابل تنظیم.
- وقفه تلاش ناموفق با ساعت monotonic تا تغییر ساعت گوشی اثری نداشته باشد.
- به‌روزرسانی برنامه داده را حفظ کند (کلید امضای ثابت APK و migration پایگاه داده).

## ۱۳) مراحل (هر بار یکی)
1. اسکلت پروژه، لوگو، تم، fa/en، وب و APK.
2. صفحه ۱ فرم (کشور و مشاغل).
3. صفحه‌های ۲، ۴ و پایگاه داده رمزشده.
4. رمزنگاری، صفحه‌های ۷، ۸، ۹ و ورود.
5. احراز چهره (صفحه ۳).
6. نقشه (صفحه ۵).
7. کارت بانکی (صفحه ۶).
8. مدل‌های ترجمه.
9. بازیابی و انتقال به دسکتاپ.
10. گزارش، نهادها و صندوق مدیر.
11. بیلد سایر سیستم‌ها و آزمون نهایی.
تا مرحله‌ای ساخته نشده، صفحه یا دکمه آن نمایش داده نشود؛ پیش از مرحله ۴ و ۵ فقط داده آزمایشی.
