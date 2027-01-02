# اشتراكي برو · NXS (Flutter — GitHub Ready)

مشروع Flutter جاهز للرفع مباشرة على GitHub وبناء ملف APK تلقائياً عبر **GitHub Actions**.

## طريقة البناء والتنزيل على الموبايل
1. فك الضغط وارفع **كل الملفات الموجودة داخل المجلد** (بما في ذلك مجلد `.github`) إلى Repository جديد على GitHub (على فرع `main`).
2. بمجرد الرفع، سيعمل ملف `.github/workflows/build-flutter-apk.yml` تلقائياً:
   - ينشئ ملفات `android/` بالكامل.
   - يضيف صلاحية الإنترنت (`INTERNET`) ودعم اتصال HTTP (`usesCleartextTraffic="true"`).
   - يفعّل حماية لقطات الشاشة (`FLAG_SECURE`) في `MainActivity.kt`.
   - يبني ملفات APK بصيغة Release مقسمة حسب المعالج (`--split-per-abi`).
3. بعد اكتمال البناء (علامة صح خضراء في تبويب **Actions**):
   - ادخل على آخر تشغيل -> انزل إلى **Artifacts** -> حمّل `eshtraky-pro-apk`.
   - فك الضغط وثبّت ملف `app-arm64-v8a-release.apk` على الموبايل.
