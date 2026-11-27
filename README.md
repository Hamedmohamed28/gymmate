# GymMate (MVP — Android, عربي RTL أولًا)

تطبيق Flutter لتتبّع التمرين والتغذية والقياسات، محلي بالكامل (offline-first، SQLite).

## ⚠️ الحالة بصراحة
- الكود اتكتب في بيئة **مفيهاش Flutter/Dart ولا Android SDK ولا إنترنت**.
- **لم يتم تشغيل** `flutter pub get` / `flutter analyze` / `flutter test` / `flutter build apk`، **ولا يوجد APK**.
- الاختبارات في `test/` مكتوبة لكن **لم تُنفَّذ**. توقّع أخطاء compile صغيرة في أول تشغيل (خصوصًا لو إصدار Flutter أحدث) — أصلحها بـ `flutter analyze`.

## التشغيل
```bash
cd gymmate
flutter create . --platforms=android --org com.gymmate --project-name gymmate   # بيولّد مجلد android/
flutter pub get
flutter analyze
flutter test
flutter run
flutter build apk --release        # الناتج: build/app/outputs/flutter-apk/app-release.apk
```
متطلبات: Flutter 3.22+ / Dart 3.3+ وAndroid SDK. (لو `flutter create .` عدّل `test/widget_test.dart` ارجع لنسختي.)

## القرارات التقنية
- State: Riverpod 2 (بدون codegen) · Router: go_router (StatefulShellRoute) · DB: sqflite (بدون codegen، migrations عبر `version` في `db.dart`) · Charts: fl_chart 0.68.
- الإعدادات (ثيم/لغة/وحدات) في SharedPreferences. الترجمة عبر `context.tr('عربي','English')` (أبسط من ARB؛ ممكن ترحيلها لاحقًا).
- الوزن/الأطوال بتتخزن kg/cm وبتتحوّل للعرض. الأكل بيحفظ snapshot للماكروز وقت التسجيل (أعمدة بدل JSON).
- الحجم = Σ(وزن×تكرار) للمجموعات المكتملة بوزن > 0. **لا PR** (ما اتنفّذش عشان ما نعرضش حساب مضلل).
- قيم الأكل في seed **تقديرية** ومعلّمة كده. نصوص التمارين مختصرة وأصلية وتحتاج مراجعة مختص. لا صور/فيديو.

## اللي اتنفّذ (MVP)
Onboarding/تعديل البروفايل (وحدات/لغة، كل شيء اختياري) · Home فعلي (حالات: خطة/راحة/استكمال) · خطط تمرين (قوالب، أيام، تمارين، إعادة ترتيب، تعديل، حذف، تأكيد الاستبدال) · مكتبة تمارين (بحث/فلتر/مفضلة/مخصص) · جلسة تمرين (حفظ تلقائي واستكمال بعد إعادة التشغيل، مؤقت راحة، سجل سابق، ملخص) · تغذية (تاريخ، أهداف، أكل مخصص، تعديل/حذف) · تقدم (قياسات، رسوم بفلاتر زمنية، CRUD) · إعدادات (ثيم/لغة/وحدات، تصدير JSON للحافظة، حذف كل البيانات).

## لم يُنفَّذ بعد
Backend/Auth/Supabase/RLS/sync · AI Coach (الشاشة بتوضّح إنه غير مفعّل وتحفظ اختيارات السياق فقط) · Meal planner/ميزانية · Recovery · Safety constraints · Supplements · Reports · Challenges · إشعارات · إخفاء كروت الرئيسية · إيقاف مؤقت للجلسة وpause للراحة · صوت/إشعار للراحة في الخلفية · تصدير CSV/PDF · اختبارات integration · خط Noto Sans Arabic (بيستخدم خط النظام).

## الخصوصية
كل البيانات على الجهاز فقط. مفيش analytics ولا مفاتيح API ولا اتصال شبكة. التصدير والحذف من الإعدادات.
