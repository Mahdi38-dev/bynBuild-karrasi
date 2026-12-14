# كراسي - Karrasi

دفتر الدين والدكان الرقمي. يعمل بدون إنترنت، والبيانات محفوظة في SQLite على التلفون.

## التشغيل محليًا
```
flutter create --platforms=android --org com.karrasi --project-name karrasi .
flutter pub get
flutter run
```

## بناء APK عبر GitHub Actions
ارفع محتويات المشروع إلى الجذر في المستودع، ثم افتح Actions وشغّل Build APK.
بعد انتهاء البناء نزّل `karrasi-apk` من Artifacts.

## ملاحظات
- البيانات التجريبية (4 زباين) تتضاف مرة واحدة عند أول تشغيل. لإيقافها غيّر `kSeedDemoData` إلى false في `lib/database_service.dart`.
- اسم الدكان في `kShopName` داخل `lib/utils.dart`.
