# إشعارات العروض الجديدة — خطوات التفعيل (مرة واحدة)

الفكرة: كل واحد يثبّت التطبيق بيتسجّل تلقائيًا في موضوع اسمه `offers`. أول ما تنزل عرض جديد ظاهر من لوحة الإدارة، الباك إند (Code.gs) بيبعت إشعار لكل المشتركين.

## 1) Firebase
1. ادخل https://console.firebase.google.com وأنشئ مشروع (مثلًا Khuta).
2. Add app → Android. الـ package name هو `applicationId` الموجود في `android/app/build.gradle`.
3. نزّل `google-services.json` وحطه في `android/app/`.

## 2) تعديلات أندرويد
- `android/settings.gradle(.kts)` داخل plugins: `id("com.google.gms.google-services") version "4.4.2" apply false`
- `android/app/build.gradle(.kts)` داخل plugins: `id("com.google.gms.google-services")`
- في نفس الملف: `minSdk = 23`، وفعّل `isCoreLibraryDesugaringEnabled = true` في compileOptions، وضيف في dependencies: `coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")`
- `android/app/src/main/AndroidManifest.xml` قبل `<application>`: `<uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>`

## 3) pubspec.yaml (dependencies)
```yaml
  firebase_core: ^3.8.0
  firebase_messaging: ^15.1.5
  flutter_local_notifications: ^18.0.1
```
وبعدها: `flutter pub get` ثم ابني الـ APK من جديد. حط `push.dart` و`main.dart` الجداد جنب باقي ملفات Dart.

## 4) ربط الباك إند
1. Firebase → Project settings → Service accounts → Generate new private key (بينزل ملف JSON).
2. Apps Script → Project Settings → Script properties → Add: الاسم `FCM_SA` والقيمة محتوى ملف الـ JSON كله.
3. الصق `Code.gs` الجديد، واعمل Deploy بنسخة جديدة (New version).
4. شغّل الدالة `testPush()` من المحرر (وافق على الصلاحيات). لازم الإشعار يوصل لموبايل مثبّت عليه التطبيق الجديد.

## كيف يشتغل
- إشعار بيتبعت لما تضيف عرض جديد بحالة ظاهر، أو لما تنشر عرض كان مخفي.
- كل عرض بيتبعت عنه إشعار مرة واحدة بس، فتعديل العرض بعد كده ما بيبعتش إشعار تاني.
- لو حصل خطأ في الإرسال بيتسجّل في شيت Log باسم `push-fail` أو `push-error` وما بيعطّلش حفظ العرض.
- ضغطة المستخدم على الإشعار بتفتح التطبيق على تاب العروض.
