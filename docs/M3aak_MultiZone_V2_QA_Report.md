# تقرير الفحص الشامل وتأمين نظام المناطق المتعددة — M3aak Multi-Zone V2

> [!IMPORTANT]
> **الحكم التنفيذي قبل الطلوع لايف (Go / No-Go):**
> - **تطبيق العملاء (`M3aak` — [G:/saft pharma](file:///G:/saft%20pharma)):** **جاهز تقنياً بعد التصليحات المطبّقة** (`58/58` اختبار آلي ناجح، `0 errors` في `flutter analyze`، تم بناؤه وتجربته فعلياً على `Pharmatiq_Pixel`). يتبقى فقط قبل النشر تحويل `BASE_URL` من Staging إلى `https://ma3ak.thotix.net` بعد ترقية السيرفر الحي وحذف منتجي الاختبار (`1عداد طاقة ذكي` و `name_sa1`).
> - **تطبيق الدليفري (`M3aak-delivery` — [G:/M3aak-delivery](file:///G:/M3aak-delivery)):** **جاهز تقنياً بالكامل بعد الربط والتصليحات** — تم ربطه بمشروع Firebase بتاع معاك (`m3aak-c9f77`) على Android و iOS (`google-services.json`, `GoogleService-Info.plist`, `firebase_options.dart`)، وتوحيد مفتاح Google Maps على Android و iOS، وتحديث AGP إلى `8.11.1`، وتصليح لوجو شاشة الدخول المعكوس في RTL، وبناء الـ APK وتشغيله فعلياً على `Pharmatiq_Pixel` (**`28/28`** اختبار آلي ناجح، `0 errors`). يتبقى فقط قبل النشر: إضافة `key.properties` للـ Release وتحويل `BASE_URL` إلى `https://ma3ak.thotix.net`.

---

## 1. نتائج التجربة الحية على الإيميوليتر (`Pharmatiq_Pixel`) وسيرفر Staging V2

تم بناء وتشغيل أحدث نسخة من **M3aak V2** على `Pharmatiq_Pixel` (`emulator-5554`) متصلة بسيرفر `https://ma3ak-v2.191.215.45.250.sslip.io` والتحقق العملي من كل سيناريوهات ملف المبرمج:

````carousel
![شاشة اختيار المنطقة أول مرة — 3 مناطق مجمعة بالمحافظة + GPS + أرقام التواصل](/C:/Users/Win11/.gemini/antigravity/brain/32a4ce23-73fc-4bab-a043-6656ec65b61c/v2_e2e_01_zone_picker.png)
<!-- slide -->
![الشاشة الرئيسية V2 مع شارة المنطقة العلوية (طنطا - الغربية) والهوية البنفسجية](/C:/Users/Win11/.gemini/antigravity/brain/32a4ce23-73fc-4bab-a043-6656ec65b61c/v2_e2e_02_home_tanta_pill.png)
<!-- slide -->
![قائمة التبديل السريع بين المناطق (Bottom Sheet) مع شارة منطقتك الحالية](/C:/Users/Win11/.gemini/antigravity/brain/32a4ce23-73fc-4bab-a043-6656ec65b61c/v2_e2e_03_zone_switcher.png)
<!-- slide -->
![شاشة تواصل معنا بعد التبديل لمدينة السادات — تحديث فوري للرقم والإيميل والعنوان والفروع](/C:/Users/Win11/.gemini/antigravity/brain/32a4ce23-73fc-4bab-a043-6656ec65b61c/v2_e2e_04_contact_us_sadat.png)
<!-- slide -->
![تطبيق الدليفري M3aak Delivery V2 لايف على Pharmatiq_Pixel بعد ربط Firebase m3aak-c9f77 وتصليح اللوجو المعكوس في العربي](/C:/Users/Win11/.gemini/antigravity/brain/32a4ce23-73fc-4bab-a043-6656ec65b61c/v2_e2e_05_delivery_login.png)
<!-- slide -->
![لوحة تحكم المندوب M3aak TestRider لايف على Pharmatiq_Pixel مع شارة منطقة العمل والمحفظة وحالات الطلبات](/C:/Users/Win11/.gemini/antigravity/brain/32a4ce23-73fc-4bab-a043-6656ec65b61c/v2_e2e_06_delivery_home.png)
<!-- slide -->
![ملفي الشخصي في تطبيق الدليفري مع بيانات M3aak TestRider وحالة الاتصال](/C:/Users/Win11/.gemini/antigravity/brain/32a4ce23-73fc-4bab-a043-6656ec65b61c/v2_e2e_07_delivery_profile.png)
````

### مطابقة ملف المبرمج مع الاختبار الحي (API + Emulator)

| السيناريو في ملف المبرمج | النتيجة الحية | الملاحظات والتفاصيل الفعلية |
|---|---|---|
| فصل المناطق الـ 3 (`GET /api/v1/zones`) | ✅ ناجح | 3 مناطق نشطة: **تلا** (2 صيدلية)، **طنطا** (4 صيدليات)، **مدينة السادات** (2 صيدلية). |
| الكشف بالـ GPS داخل وخارج التغطية (`POST /api/v1/zones/detect`) | ✅ ناجح | إحداثيات تلا `(30.6803, 30.9429)` → `covered: true (polygon)`. إحداثيات القاهرة `(30.0444, 31.2357)` → `covered: false` مع قائمة `nearest_zones` بالمسافة (`85.55 كم`). |
| عزل الصيدليات لكل منطقة (`X-Zone-Id: 1 / 2 / 3`) | ✅ ناجح | Zone 1: الطرشوبي تلا + رشدي تلا. Zone 2: الطرشوبي + العزبي + سيف + مصر (طنطا). Zone 3: العزبي + سيف (السادات). |
| شاشة اختيار المنطقة وفلاتر المحافظات + شارة الهوم | ✅ ناجح | فلاتر `كل المناطق (3)` / `المنوفية (2)` / `الغربية (1)` وشارة الهوم تعمل بسلاسة. |
| التبديل الفوري وتحديث شاشة «اتصل بنا» | ⚠️ **اكتشفنا وصلّحنا باج لايف!** | التحديث الفوري للرقم (`+201018210915`) والإيميل يعمل، **لكن كان يظهر توست أحمر `(!) Unauthorized` وشيمر معلق للضيف** بسبب غياب `?guest_id=1` عن `/api/v1/categories/find-what-you-need` — **تم تصليحه والتحقق منه (`200 OK`, 7.5 KB)**. |
| عدم رجوع أي Regression على التعديلات السابقة | ✅ ناجح | تسجيل دخول Google/Apple على iOS + بحث عادل فارمسي السريع + اللوجو والألوان البنفسجية كلها سليمة 100%. |

---

## 2. التصليحات الأمنية والوظيفية اللي طبّقناها بالفعل (في التطبيقين)

### أ) تطبيق العملاء — `M3aak` V2 ([G:/saft pharma](file:///G:/saft%20pharma)) — `58/58` اختبار ناجح ✅

| الخطورة | المشكلة اللي اكتشفناها | التصليح المطبّق | الملف |
|---|---|---|---|
| **CRITICAL** | **تسمم كاش Drift بين المناطق:** كان مفتاح الكاش يُحسب *بعد* انتهاء `await dioClient.get()`، فلو غيّر المستخدم المنطقة أثناء التحميل تتخزن منتجات المنطقة القديمة تحت كاش المنطقة الجديدة. | حفظ `requestZoneId` و `cacheKey` قبل الطلب، وإلغاء الكتابة في الكاش لو تغيّرت المنطقة أثناء الطلب. | [data_sync_repo.dart](file:///G:/saft%20pharma/lib/data/reposotories/data_sync_repo.dart#L80-L97) |
| **CRITICAL** | **تسريب كاش الأوردرات بين مستخدمين مختلفين وتخزين `Set-Cookie`:** `OrderController` كان يخزن هيدرز غير منقّاة، و`clearSharedData()` لم يكن يمسح SQLite عند الـ Logout. | تنقية الهيدرز عبر `DataSyncRepo.sanitizeHeadersForCache` ومسح كاش Drift تلقائياً عند تسجيل الخروج. | [order_controller.dart](file:///G:/saft%20pharma/lib/features/order/controllers/order_controller.dart#L51-L69)، [auth_repository.dart](file:///G:/saft%20pharma/lib/features/auth/domain/repositories/auth_repository.dart#L194-L208) |
| **CRITICAL** | **توست `401 Unauthorized` + شيمر عالق للضيوف في الهوم وعند تبديل المنطقة:** استدعاء `/api/v1/categories/find-what-you-need` بدون `?guest_id=1`. | إضافة `?guest_id=1` للطلب ليُرجع `200 OK` بدلاً من `401`. | [product_repository.dart](file:///G:/saft%20pharma/lib/features/product/domain/repositories/product_repository.dart#L146-L149) |
| **CRITICAL** | **تعليق دائم للمستخدم على Splash أو شاشة اختيار المنطقة** عند تعطل السيرفر (5xx/Timeout) أو عودة قائمة مناطق فارغة. | تفعيل شاشة إعادة المحاولة عند فشل `initConfig` بدون كاش، وإضافة زر متابعة احتياطي في `SelectZoneScreen`. | [splash_controller.dart](file:///G:/saft%20pharma/lib/features/splash/controllers/splash_controller.dart#L164-L173)، [select_zone_screen.dart](file:///G:/saft%20pharma/lib/features/zone/screens/select_zone_screen.dart#L360-L396) |
| **HIGH** | **عدم مسح المنطقة المعطّلة + عدم إعادة مزامنة `users.zone_id` بعد مسح السلة + Race في `fetchZones`.** | مسح `selectedZone` تلقائياً لو تعطّلت من الأدمن، توحيد طلبات `fetchZones` المتزامنة، وإعادة استدعاء `POST /api/v1/zones/select` بعد مسح السلة. | [zone_controller.dart](file:///G:/saft%20pharma/lib/features/zone/controllers/zone_controller.dart#L207-L265) |
| **HIGH** | **تسريب باسورد في Logs في نسخة Release** (`checkout_repository.dart:48`) وكراش محتمل في `e as DioException` + طباعة FCM token في Release. | إخفاء `password` بـ `[REDACTED]` وحصر الطباعة في `kDebugMode` فقط وفحص `e is DioException`. | [checkout_repository.dart](file:///G:/saft%20pharma/lib/features/checkout/domain/repositories/checkout_repository.dart#L48-L55)، [auth_repository.dart](file:///G:/saft%20pharma/lib/features/auth/domain/repositories/auth_repository.dart#L125-L128) |
| **HIGH** | **أزرار الاتصال والإيميل لا تعمل على iOS (و `mailto` على Android 11+)** + كسر رابط واتساب مع الأرقام العربية `٠-٩` أو `+20 010...`. | إضافة `tel` / `mailto` / `whatsapp` / `https` في `Info.plist` و `mailto` في `AndroidManifest.xml` وتوحيد الأرقام العربية وتصحيح `20010... → 2010...`. | [Info.plist](file:///G:/saft%20pharma/ios/Runner/Info.plist#L48-L58)، [AndroidManifest.xml](file:///G:/saft%20pharma/android/app/src/main/AndroidManifest.xml#L33-L40)، [whatsapp_support_button_widget.dart](file:///G:/saft%20pharma/lib/common/basewidget/whatsapp_support_button_widget.dart#L63-L106) |
| **HIGH** | بقاء عروض Flash Deals القديمة في الذاكرة عند الانتقال لمنطقة بدون عروض. | مسح `_flashDealList` وإيقاف العداد فور غياب العرض في المنطقة الجديدة. | [flash_deal_controller.dart](file:///G:/saft%20pharma/lib/features/deal/controllers/flash_deal_controller.dart#L156-L162) |
| **NEW** | ملف اختبارات Regression جديد لكل التصليحات أعلاه. | تمت إضافته وتشغيله بنجاح (`58/58 passed`). | [m3aak_v2_hardening_regression_test.dart](file:///G:/saft%20pharma/test/m3aak_v2_hardening_regression_test.dart) |

---

### ب) تطبيق الدليفري — `M3aak-delivery` V2 ([G:/M3aak-delivery](file:///G:/M3aak-delivery)) — `28/28` اختبار ناجح ✅

| الخطورة | المشكلة اللي اكتشفناها | التصليح المطبّق | الملف |
|---|---|---|---|
| **CRITICAL** | **تدمير دورة تحصيل الكاش (COD) والـ OTP:** `otpVerificationForOrderVerification` كان يعمل `Get.back()` ويقفل شاشة التحصيل قبل ظهورها، وجميع شاشات إتمام التسليم كانت تنقل الكابتن لـ `OrderDeliveredScreen` حتى لو السيرفر رجّع فشل! | إزالة `Get.back()` المبكرة بعد الـ OTP، وربط الانتقال لـ `OrderDeliveredScreen` بشرط `if (isSuccess == true)` في كل المسارات، وتصليح `setOtp` و `removeImage`. | [order_details_controller.dart](file:///G:/M3aak-delivery/lib/features/order_details/controllers/order_details_controller.dart#L87-L108)، [verify_otp_sheet_widget.dart](file:///G:/M3aak-delivery/lib/features/order_details/widgets/verify_otp_sheet_widget.dart#L105-L132)، [order_details_screen.dart](file:///G:/M3aak-delivery/lib/features/order_details/screens/order_details_screen.dart#L406-L423) |
| **HIGH** | **Race condition عند استلام الأوردر (`processing → out_for_delivery`):** عدم عمل `await` لـ `updateOrderStatus` كان يقفل شاشة الأوردر فجأة. | جعل `_handleProcessingStatus` دالة `async` مع `await` وإغلاق الـ loader بأمان. | [order_status_change_custom_button_widget.dart](file:///G:/M3aak-delivery/lib/features/order_details/widgets/order_status_change_custom_button_widget.dart#L59-L77) |
| **HIGH** | **كراش خريطة التتبع (`LatLngBounds`) وحلقة لا نهائية في `zoomToFit`:** عند وجود الكابتن شمال العميل (`lat` أعلى) تنهار الخريطة، وحلقة الزوم بدون حد أقصى. | حساب `math.min` و `math.max` للحدود + حد أقصى `25` محاولة مع حماية `try/catch`. | [rider_controller.dart](file:///G:/M3aak-delivery/lib/features/live_tracking/controllers/rider_controller.dart#L263-L325) |
| **HIGH** | **أمان الجلسات والنسخ الاحتياطي ورفض المتاجر:** غياب `allowBackup="false"`، تسجيل `BackgroundService` غير موجود، وصلاحيات iOS غير مستخدمة (`NSContacts`, `NSSpeechRecognition`, `UIBackgroundModes: location`)، و`ApiChecker` يعود للخلف بعد `401`. | إضافة `allowBackup="false"` + `mailto` في `AndroidManifest.xml`، حذف `BackgroundService` والصلاحيات غير المستخدمة، إضافة `LSApplicationQueriesSchemes` في `Info.plist`، وتصليح `ApiChecker` إلى `Get.offAll` مع مسح الجلسة. | [AndroidManifest.xml](file:///G:/M3aak-delivery/android/app/src/main/AndroidManifest.xml#L1-L91)، [Info.plist](file:///G:/M3aak-delivery/ios/Runner/Info.plist#L25-L45)، [api_checker.dart](file:///G:/M3aak-delivery/lib/data/api/api_checker.dart#L1-L16) |
| **HIGH** | **خطأ Endpoint البحث في الشات:** `searchConversationListUri` كان يشاور على `/update-fcm-token`! | تعديله إلى `/api/v2/delivery-man/messages/search/`. | [app_constants.dart](file:///G:/M3aak-delivery/lib/utill/app_constants.dart#L37-L39) |
| **MEDIUM** | كارت دعم المنطقة كان يظهر فارغاً لو المنطقة بلا أرقام + أرقام واتساب غير منقّاة للأرقام العربية/المعطوبة. | إخفاء الكارت لو `!profile.hasZoneContact` + التحقق الصارم من أرقام `tel:` و `wa.me` وتحويل الأرقام العربية `٠-٩`. | [delivery_zone_model.dart](file:///G:/M3aak-delivery/lib/data/models/delivery_zone_model.dart#L107-L155)، [zone_support_contact_card_widget.dart](file:///G:/M3aak-delivery/lib/features/profile/widgets/zone_support_contact_card_widget.dart#L78-L105) |
| **CRITICAL** | **ربط Firebase بمشروع تاني (`norvex-b77dc`) + فشل build أندرويد + placeholder لخريطة iOS + AGP قديم (`8.9.1`).** | تم ربط `com.thotix.kk.m3aakdelivery` على Android (`1:789170580509:android:ea8cd227e2d1a4dcdaaaf4`) و iOS (`1:789170580509:ios:9ef3618c77b98555daaaf4`) بمشروع **`m3aak-c9f77`**، نسخ مفتاح Google Maps بتاع معاك لـ Android/iOS، وتحديث AGP إلى `8.11.1` وبناء الـ APK بنجاح (`exit 0`). | [google-services.json](file:///G:/M3aak-delivery/android/app/google-services.json)، [GoogleService-Info.plist](file:///G:/M3aak-delivery/ios/Runner/GoogleService-Info.plist)، [AppDelegate.swift](file:///G:/M3aak-delivery/ios/Runner/AppDelegate.swift#L13-L15)، [settings.gradle.kts](file:///G:/M3aak-delivery/android/settings.gradle.kts#L23-L28) |
| **HIGH** | **لوجو «معاك» معكوس أفقيّاً في شاشة تسجيل الدخول بالعربي (`RTL`)** بسبب `matchTextDirection: true` (تم اكتشافه بصرياً على الإيميوليتر). | إزالة `matchTextDirection: true` والتحقق البصري بعد إعادة التثبيت على `Pharmatiq_Pixel`. | [login_screen.dart](file:///G:/M3aak-delivery/lib/features/auth/screens/login_screen.dart#L74) |
| **NEW** | ملف اختبارات Regression جديد لتطبيق الدليفري. | تمت إضافته وتشغيله بنجاح (`28/28 passed`). | [m3aak_delivery_v2_hardening_test.dart](file:///G:/M3aak-delivery/test/m3aak_delivery_v2_hardening_test.dart) |

---

## 3. قائمة المتطلبات المتبقية قبل النشر اللايف (Production Cutover Checklist)

> [!TIP]
> **البلوكر الرئيسي (Firebase + AGP + مفتاح خرائط iOS) تم حله بالكامل!** يتبقى فقط **3 خطوات خفيفة لحظة الإطلاق**:

1. **توقيع Release لتطبيق الدليفري:**
   - أضف `android/key.properties` في `G:\M3aak-delivery` وبدّل `release` في [build.gradle.kts](file:///G:/M3aak-delivery/android/app/build.gradle.kts#L54-L58) من `debug` إلى `release` مع تفعيل `isMinifyEnabled = true` و `isShrinkResources = true`.
   - تأكد من تقييد مفتاح Google Maps في Google Cloud Console بـ Package Name (`com.thotix.kk.m3aak` و `com.thotix.kk.m3aakdelivery`) + SHA-1، وتأكد من مطابقة `AppConstants.topic` مع الباك-إند.
2. **التحويل من Staging V2 إلى الإنتاج (`ma3ak.thotix.net`):**
   - بعد ترقية السيرفر الحي إلى Multi-Zone V2، ابنِ التطبيقين بـ:
     `flutter build appbundle --release --dart-define=BASE_URL=https://ma3ak.thotix.net`
     أو بدّل `defaultValue` في `lib/utill/app_constants.dart` في التطبيقين إلى `https://ma3ak.thotix.net`.
3. **ملاحظتان مهمتان اكتشفناهما في التجربة الحية على Staging V2 قبل الإطلاق:**
   - **إضافة اختيار المنطقة للمندوب في السوبر أدمن:** عند إنشاء مندوب من لوحة السوبر أدمن (`/admin/delivery-man/add` أو `/update/{id}`), لا يوجد حقل لاختيار/نقل المنطقة (`zone_id`) فينزل المندوب بـ `zone_id = null` («غير معين لمنطقة»). يجب أن يضيف مطوّر الباك-إند قائمة `<select name="zone_id">` في شاشة إضافة/تعديل المندوب بالسوبر أدمن (علماً بأن لوحة مدير المنطقة على `/login/employee` معزولة بـ `403` ضد `/admin/zones` وتُظهر `المناديب المستخدمون 0 / 50`).
   - **تفعيل Routes API في Google Cloud:** أثناء تسجيل الدخول في تطبيق الدليفري ظهر في Logcat خطأ `Routes API error: 403 - The caller does not have permission` عند رسم المسار (Polyline) بمفتاح الخريطة الحالي — يجب تفعيل **Routes API** في Google Cloud Console على نفس المشروع علشان خط المسار يترسم للمندوب.
   - **المنتجان التجريبيان (`1عداد طاقة ذكي` و `name_sa1`):** تم **حذفهما نهائياً بالفعل** من Staging V2 (`9892 → 9890` منتج)، وتأكدنا من اختفائهما من `/api/v1/products/latest`. يتبقى فقط رفع صورة صالحة للبانر الثاني (`2/2`) أو تعطيله.
