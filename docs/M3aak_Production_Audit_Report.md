# التقرير الفني الشامل لجاهزية الإطلاق والاختبارات والأمان — تطبيق معاك (M3aak)

**المسار:** `G:\saft pharma` (`kk_thotix_m3aak`)  
**القالب الأساسي:** CodeCanyon 6Valley v15.6 (مُعدّل لتجارة الأدوية والروشتات)  
**النطاق الفعلي (Live Domain):** `https://ma3ak.thotix.net`  
**تاريخ الفحص:** 29 نوفمبر 2026  
**بيئة الاختبار:** Flutter `3.47.1` / Dart `3.13.1` — عدد ملفات Dart في `lib/`: **640 ملفاً** — الكتالوج الفعلي على السيرفر: **8,586 منتجاً** (مستهدف +10,000 منتج دوائي)

---

> **الحكم النهائي لجاهزية الإطلاق (Go-Live Verdict): ❌ NO-GO حالياً (غير جاهز للإطلاق المباشر قبل إغلاق بنود P0 الحرجة)**
>
> تم نقل تعديلات `lib/` من تطبيق عادل فارمسي بنجاح 100% واجتازت جميع الاختبارات المؤتمتة (27/27) ونجح بناء نسخة الـ Release APK (`68.38 MB`)، **إلا أن الفحص الشامل لكود CodeCanyon كشف عن ثغرات أمنية حرجة** (رفع مفتاح التوقيع `upload-keystore.jks` على GitHub بكلمة مرور ضعيفة، حفظ وتسجيل كلمات المرور نصياً، تسريب `Bearer Token` في قاعدة بيانات SQLite غير مشفرة ومكشوفة على iOS، تعطيل فحص SSL في التنزيلات وتفعيل HTTP غير المشفر)، **وأعطال قاتلة في الدفع والسلة والأداء مع +10,000 منتج** (إغلاق WebView الدفع قبل اكتمال التحقق مع إمكانية التلاعب بالرابط، عاصفة طلبات `/api/v1/cart` من كل كارت منتج، استهلاك RAM مفرط للصور، وإغلاق الدفع الإلكتروني حالياً على السيرفر الفعلي).

---

## 1. ملخص نقل التعديلات من تطبيق «عادل فارمسي» إلى «معاك»

تمت مقارنة شاملة لـ 100% من ملفات `lib/` بين `G:\elbsomy\adel-pharmacy\User app\lib` و`G:\saft pharma\lib` (640 ملفاً)، وتبيّن أن التعديلات الوظيفية الجديدة الوحيدة في عادل فارمسي هي الـ commits `0645991` (البحث الفوري عبر Elasticsearch) و`1fc02b3` (معالجة أخطاء Dio عبر الإصدارات).

### الملفات المنقولة إلى معاك (`G:\saft pharma`)
| الملف | التعديل المنقول | الحالة |
|---|---|---|
| `lib/data/datasource/remote/exception/api_error_handler.dart` (L98-L108) | استبدال `case DioExceptionType.transformTimeout: throw UnimplementedError()` بفرع `default:` آمن ومتوافق مع كل إصدارات `dio` | ✅ تم النقل والاختبار |
| `lib/features/search_product/domain/repositories/search_product_repository.dart` (L43-L64) | تحويل `getSearchProductName` إلى `POST /api/v1/products/filter` مع Base64 UTF-8 (`limit: 6`) لجلب الصورة والسعر وإجمالي النتائج ودعم البحث الضبابي وثنائي اللغة | ✅ تم النقل والاختبار |
| `lib/features/search_product/controllers/search_product_controller.dart` (L163-L390) | إضافة `_dismissSuggestions()`، وتحديث `SuggestionOptionData` لحمل `Product` و`total`، وإلغاء الاقتراحات المعلّقة فور بدء البحث الكامل | ✅ تم النقل والاختبار |
| `lib/features/search_product/screens/search_product_screen.dart` (L131-L138) | إخفاء `_SearchIdleView` تلقائياً عند ظهور قائمة الاقتراحات الحية | ✅ تم النقل والاختبار |
| `lib/features/search_product/widgets/partial_matched_widget.dart` (L1-L314) | واجهة القائمة المنسدلة الحية للمنتجات (صورة، تمييز النص، السعر والخصم، عداد النتائج، وزر «عرض كل النتائج لـ») مع استيرادات `kk_thotix_m3aak` | ✅ تم النقل والاختبار |
| `assets/language/ar.json` و `assets/language/en.json` | إضافة مفتاح `view_all_results_for` (بالعربية والإنجليزية) وتعديل `products` في العربية حتى يعمل زر القائمة المنسدلة بدون عرض مفتاح خام | ✅ تم النقل والاختبار |

### الهوية والإعدادات الخاصة بمعاك التي تم الحفاظ عليها بالكامل (بدون تغيير)
- `lib/utill/app_constants.dart`: `appName = 'M3aak'`، `slogan = 'M3aak Marketplace'`، `baseUrl = 'https://ma3ak.thotix.net'`، ومعرّف `googleServerClientId` الخاص بمعاك.
- `lib/theme/app_palette.dart`: ألوان هوية معاك الطبية (Teal `#0E9F8E` / `#0A6F6B` / `#2F8FEA`).
- `lib/firebase_options.dart`: إعدادات مشروع Firebase `m3aak-c9f77`.
- `lib/features/prescription/screens/prescription_list_screen.dart`: الإبقاء على نسخة معاك الأكثر أماناً (`addPostFrameCallback`).
- **التحقق الآلي من العزل:** فحص كل الـ 640 ملفاً في `lib/` أثبت وجود **0** إشارات متسربة لـ `kk_thotix_adelpharmacy` أو `adel-pharmacy.thotix.net`.

---

## 2. لوحة نتائج الاختبارات الفعليّة (Test Execution Matrix)

| نوع الاختبار / الفحص | الأداة / الملف | النتيجة | التفاصيل الرئيسية |
|---|---|---|---|
| **الفحص الاستاتيكي (Static Analysis)** | `flutter analyze --no-pub` | ⚠️ **0 Errors** / 16 Warnings / 53 Info | **0 أخطاء** في الـ 640 ملفاً و**0 تنبيهات** في الملفات المنقولة. 16 تحذيراً (متغيرات/استيرادات غير مستخدمة) و53 ملاحظة أسلوب/APIs مهجورة (`withOpacity`, `announce`). |
| **الاختبار الأصلي الموجود في القالب** | `test/widget_test.dart` | ❌ **فشل (0/1)** | اختبار الـ Counter الافتراضي لـ Flutter لم يُعدّل أصلاً (تغطية اختبارات أصلية = **0%**). |
| **اختبارات الوحدات للبحث المنقول وDio** | `test/m3aak_ported_search_test.dart` | ✅ **نجح 12/12** | فحص `transformTimeout` وكل حالات `DioExceptionType`، ترميز Base64 عربي/إنجليزي، Debounce، إلغاء الطلبات القديمة، الكاش، والباركود. |
| **اختبارات الواجهة (Widget Tests)** | `test/m3aak_search_widget_test.dart` | ✅ **نجح 3/3** | فحص عرض القائمة الحية باللغتين الإنجليزية والعربية (`عرض كل النتائج لـ`، `108.00 ج.م`، شارة `128`) ووضع المقارنة `fromCompare`. |
| **اختبارات ضغط +10,000 منتج والتسعير** | `test/m3aak_scale_and_pricing_test.dart` | ✅ **نجح 7/7** | تحليل **10,000 منتج JSON** في أقل من ثانيتين، تجاوز العناصر التالفة، ترقيم 50 صفحة (1,000 منتج من 12,000)، `PriceConverter`، `ProductPricing`، `CartModel`. |
| **اختبارات الأمان وعزل الإعدادات** | `test/m3aak_security_config_test.dart` | ✅ **نجح 5/5** | التحقق من دومين `https://ma3ak.thotix.net`، ألوان معاك، صفر تسريبات من عادل فارمسي، صلاحية JSON، و`allowBackup="false"`. |
| **فحص السيرفر الحي (Live API Check)** | `https://ma3ak.thotix.net` | ⚠️ **البحث يعمل / الدفع معطّل** | البحث المنقول يعمل 100% عربي/إنجليزي (`panadol` ← `بانادول اكسترا` في 319–1,113ms)؛ **لكن `digital_payment: false` (0 بوابات دفع مفعلة)** وبطء في `home-categories` (`1,978ms` / `170.3 KB`) و`brands` (`1,834ms`). |
| **بناء نسخة الإنتاج (Release APK)** | `flutter build apk --release --no-pub` | ✅ **تم البناء (`68.38 MB`)** | نجح التجميع في 421.5 ثانية. كُشف تضخم ~7 MB من `libpdfium` غير مستخدمة، عدم تفعيل `--obfuscate`، تعارض NDK (`28.2.13676358`)، وغياب `keep.xml`. |

---

## 3. نتائج فحص السيرفر الفعلي (`https://ma3ak.thotix.net`)

| نقطة النهاية / الفحص | الحالة | زمن الاستجابة | الحجم | الملاحظات الحرجة |
|---|---:|---:|---:|---|
| `GET /api/v1/config` | `200` | `703 ms` | `30.7 KB` | **`digital_payment = false` وعدد بوابات الدفع `0`** (فقط `COD = true` و`Wallet = 1`). |
| `POST /api/v1/products/filter` (`panadol`) | `200` | `1,113 ms` (بارد) | `7.8 KB` | أرجع `total_size: 10` و6 منتجات منها `بانادول اكسترا اوبتي زورب 48 قرص` (بحث ثنائي اللغة ناجح). |
| `POST /api/v1/products/filter` (`بانادول`) | `200` | `319 ms` (دافئ) | — | أرجع `total_size: 9` و6 منتجات مع الصور والأسعار. |
| `GET /api/v1/products/latest?limit=10` | `200` | `213 ms` | `13.5 KB` | إجمالي الكتالوج الحي: **`8,586` منتجاً** حالياً. |
| `GET /api/v1/products/home-categories` | `200` | **`1,978 ms`** | **`170.3 KB`** | ثقيل جداً وبطيء (~2 ثانية) على الصفحة الرئيسية وبدون Pagination. |
| `GET /api/v1/brands?guest_id=1` | `200` | **`1,834 ms`** | `14.7 KB` | استجابة بطيئة (~1.8 ثانية) لـ 14.7 KB فقط (يحتاج Indexing/Caching في السيرفر). |
| `GET /api/v1/categories` | `200` | `503 ms` | Chunked | بدون Pagination؛ يُعاد طلبه في كل مرة تُفتح فيها شاشة البحث. |
| **رؤوس أمان HTTP (Nginx)** | ⚠️ ناقصة | — | — | `Strict-Transport-Security: max-age=31536000` موجود والتحويل `HTTP → HTTPS (301)` مفعل، لكن ينقص السيرفر `X-Content-Type-Options: nosniff` و`X-Frame-Options` و`Content-Security-Policy`. |

---

## 4. تقرير التدقيق الأمني الشامل (Security Audit — 19 ثغرة موثّقة)

### 🔴 ثغرات حرجة (Critical — 5 ثغرات تمنع الإطلاق)

1. **رفع مفتاح توقيع أندرويد للإنتاج داخل Git بكلمة مرور بدائية (C-1)**
   - **الموقع:** `android/app/upload-keystore.jks` (متتبَّع في Git ومرفوع على `github.com/kamel-devil/M3aak.git`) + `android/key.properties:1-4` + `android/app/build.gradle.kts:43-58`.
   - **الخطورة:** كلمة مرور الـ keystore والـ key عبارة عن 6 أرقام متسلسلة بسيطة (`12**56`)، وملف `.gitignore` لا يستثني `*.jks`/`*.keystore`.
   - **الحل:** تدوير مفتاح الرفع فوراً عبر Google Play App Signing بكلمة مرور عشوائية قوية، وحذف الملف من تاريخ Git (`git filter-repo`)، وإضافة `*.jks` و`*.keystore` إلى `.gitignore`.

2. **حفظ كلمات مرور المستخدمين نصياً (Plaintext) في `SharedPreferences` مع عطل في الحذف (C-2)**
   - **الموقع:** `lib/features/auth/screens/login_screen.dart:311-320`، `lib/features/auth/domain/repositories/auth_repository.dart:194-198, 355-377`.
   - **الخطورة:** عند تفعيل «تذكرني» تُحفظ كلمة المرور الأصلية في مفتاح `user_log_data` بدون تشفير؛ وإلغاء التفعيل معطّل، و`clearUserEmailAndPassword()` تحذف مفاتيح خاطئة ولا تمسح `user_log_data` أبداً.
   - **الحل:** منع تخزين كلمة المرور على الجهاز نهائياً والاعتماد على الـ Token في `flutter_secure_storage` وحذف `user_log_data` عند الخروج.

3. **تخزين `Authorization: Bearer Token` نصياً في قاعدة بيانات SQLite وكشفها عبر iOS File Sharing (C-3)**
   - **الموقع:** `lib/data/reposotories/data_sync_repo.dart:38-43`، `lib/data/local/cache_response.dart:5-61`، `ios/Runner/Info.plist:47-91`.
   - **الخطورة:** كل صف مخزّن في Drift SQLite (`cache_response_new_db`) يحفظ `dio.options.headers` شاملاً الـ Bearer Token الحي وسلات الأدوية وطلبات المستخدم، ولا يُستدعى `clearCacheResponses()` أبداً! و`UIFileSharingEnabled = true` و`LSSupportsOpeningDocumentsInPlace = true` في `Info.plist` تكشفان مجلد `Documents/` عبر تطبيق Files وFinder على iOS بدون Jailbreak.
   - **الحل:** إيقاف حفظ الـ Headers داخل SQLite، ومسح الكاش عند الخروج/401، وتعطيل `UIFileSharingEnabled` و`LSSupportsOpeningDocumentsInPlace`، ونقل التوكن إلى `flutter_secure_storage`.

4. **تسجيل كلمات المرور نصياً في الـ Logs وإرسالها داخل روابط `HTTP GET` (C-4)**
   - **الموقع:** `lib/features/checkout/domain/repositories/checkout_repository.dart:32-51, 156-158`.
   - **الخطورة:** السطر 48 يطبع `queryParams` (بما فيه `password`) عبر `debugPrint` في الإنتاج، وتُرسل كلمات المرور في روابط `GET` لـ COD والمحفظة.
   - **الحل:** حذف `debugPrint` فوراً، وتحويل نقاط إنشاء الطلبات إلى `POST` مع JSON Body.

5. **تعطيل التحقق من شهادة SSL في `FlutterDownloader` والسماح بحركة HTTP غير المشفرة عالمياً (C-5)**
   - **الموقع:** `lib/main.dart:111` (`ignoreSsl: true`), `android/app/src/main/AndroidManifest.xml:47`, `android/app/src/main/res/xml/network_security_config.xml:3`, `ios/Runner/Info.plist:49-53`.
   - **الحل:** ضبط `ignoreSsl: false` و`debug: kDebugMode`، وتعطيل Cleartext HTTP على Android وiOS.

### 🟠 ثغرات عالية الخطورة (High — 5 ثغرات)
- **H-1:** عدم مسح الـ Bearer Token من `DioClient` بعد Logout/401 (`auth_repository.dart:194-198`, `dio_client.dart:45-55`)، ووضع حظر الحساب الفوري `"block"` داخل `if (kDebugMode)` (`notification_helper.dart:89-97`).
- **H-2:** طباعة توكنات Google OAuth وApple Identity JWT وFCM في الإنتاج (`social_login_widget.dart:256,310`, `main.dart:138-140`, `auth_repository.dart:126`).
- **H-3:** `AndroidWebViewController.enableDebugging(true)` بدون `kDebugMode` في `youtube_video_widget.dart:65-68` (يفتح DevTools على شاشات الدفع أيضاً على مستوى العملية!).
- **H-4:** حماية بيانات الروشتات (PHI): صور الروشتات تُجلب بلا `Authorization` وتُخزن على القرص غير مشفرة ولا تُمسح عند الخروج، و`PrescriptionController` لا يُفرّغ عند الخروج، وغياب فحص الحجم/النوع/EXIF والـ Timeout.
- **H-5:** التحقق السطحي لروابط الدفع (`url.contains('success') && url.contains(AppConstants.baseUrl)`) وقبول روابط ومسارات ملفات غير مفحوصة في GoRouter (`/blog?url=`, `/digital-payment?url=`, `/media-viewer?localMedia=`).

### 🟡 ثغرات متوسطة ومنخفضة (Medium & Low — 9 نقاط)
- **M-1:** مفتاح Google Maps واحد مشترك بين Android وiOS (`AIzaSyDo...573g`) بلا قيود منصة، وبيانات Facebook غير مهيأة (`YOUR_APP_ID`, `Premium `).
- **M-2:** إرسال `otp` في رابط متصفح خارجي (`order_details_controller.dart:225`) وحذف الحساب عبر `GET /delete/$customerId` (`profile_repository.dart:31-38`).
- **M-3:** استدعاء `launchUrl` بلا Scheme Allowlist في HTML والبانرات والتحديثات، وتنزيل صور الإشعارات بلا تحقق Host أو سقف حجم.
- **M-4:** `_routeHandler` يعمل في `errorBuilder` فقط بلا حارس مصادقة مركزي، و`reset_password_screen.dart` لا يطبق قواعد قوة كلمة المرور عند الإرسال.
- **M-5:** دمج `fileName` بدون `path.basename` في التنزيلات (`order_details_controller.dart:268,292`, `media_viewer_screen.dart:249`).
- **L-1..L-4:** `Runner.entitlements` يحتوي `aps-environment = development` ومجموعة keychain لتطبيق آخر `com.thotix.kk.premium`؛ أذونات `BLUETOOTH` و`Always Location` غير لازمة؛ الاشتراك في `demo_reset`؛ بقاء سجل بحث الأدوية بعد الخروج؛ وعدم تفعيل `FLAG_SECURE`.

---

## 5. تقرير الأداء والتوسع لـ +10,000 منتج دوائي (Scale & Performance Audit)

### 🔴 معوّقات حرجة (Critical — 7 نقاط)
1. **عاصفة `/api/v1/cart` (Self-DDoS):** `QuickAddCartButton.initState` (`pharmacy_product_parts.dart:269-280`) يستدعي `getCartData` لكل كارت منتج معروض عندما تكون السلة فارغة (30–100+ طلب متزامن!).
2. **تعطيل `memCacheWidth` على كل كروت الأدوية (OOM):** `ProductImageTile` (`pharmacy_product_parts.dart:555`) و`partial_matched_widget.dart:274` و+31 موضعاً لا تمرر `width`/`height` مباشرة إلى `CustomImageWidget`، فتفك الصور بكامل دقتها الأصلية في الذاكرة.
3. **21–29 طلب API متزامناً عند بدء التطبيق:** `dashboard_screen.dart:48-76` و`aster_theme_home_screen.dart:66-152` (بما فيها طلبات كتب رقمية ومتعدد بائعين غير مستخدمة).
4. **فقدان الفلاتر والترتيب والباركود عند ترقيم صفحات البحث (صفحة 2+):** `search_product_screen.dart:120-130` و`search_product_widget.dart:125-131`.
5. **`shrinkWrap: true` في +90 موضعاً:** يُلغي الـ Virtualization في البحث والطلبات والماركات والعروض وقوائم المتجر.
6. **تضخم SQLite بلا TTL ولا مسح + كتابة صفحات `offset > 1` دون قراءتها + أسعار/مخزون قديم + تسريب طلبات بين الحسابات:** `cache_response.dart`, `data_sync_repo.dart`, `order_controller.dart`.
7. **تحويل كل ردود API لنصوص ضخمة في الإنتاج:** `logging_interceptor.dart:37-54` يعمل خارج `if (kDebugMode)`.

### 🟠 نقاط عالية ومتوسطة
- نقاط نهاية غير مرقمة (`categories`, `home-categories` بـ `170 KB` / `2s`, `related-products`, `wish-list`, `flash-deals`, `featured-deals`, `restock?getAll`).
- 100% من JSON Parsing على الـ Main Isolate مع تكرار `fromJson` 2–3 مرات في `SplashController`, `ShopController`, `SearchProductController`, `OrderController`, `RestockController`.
- عواصف إعادة البناء: مؤقت 1Hz دائم في `FlashDealController`، `AnimatedSwitcher` في `DashBoardScreen` يدمر التبويبات مع كل تبديل، تداخل `BackdropFilter` في الهيدر وكروت الروشتات، وأنيميشن 60fps لا نهائي في الرئيسية.
- تسريبات موارد في +56 ملفاً (`ScrollController()` داخل `build()` في `product_details_screen.dart:73`، `NetworkInfo` stream، وتضخم لا نهائي في `product_filter_dialog_widget.dart:56-66` وسقف 24 براند).
- مسح نتائج `getMostSearchingProduct` داخل كتلة `finally` (`product_controller.dart:521-527`)، ومسح البحث عند العودة من الخلفية (`partial_matched_widget.dart:54-60`)، ونقص `UPC-A`/`UPC-E`/`DataMatrix` في الباركود.

---

## 6. تقرير تدقيق الدفع والسلة والطلبات والروشتات (Checkout & Business Logic)

### 🔴 أعطال حرجة (Critical — 9 أعطال)
1. **WebView الدفع (`digital_payment_order_place_screen.dart`, `add_fund_to_wallet_screen.dart`):** إغلاق المتصفح في `onLoadStart` قبل اكتمال callback السيرفر + مطابقة نصية ساذجة تسمح بتأكيد نجاح خاطئ + عدم تحديث السلة/الرصيد + الدفع الإلكتروني معطّل حالياً على السيرفر (`digital_payment: false`).
2. **فساد `totalPhysical` داخل `itemBuilder` (`cart_screen.dart:658-665`):** يُعطّل COD أو يتجاوز عنوان التوصيل حسب التمرير.
3. **إرسال `variant: null` دائماً (`cart_bottom_sheet_widget.dart:121-128`):** تظليل المتغير `variation = variation;` يمنع اختيار التركيزات/العبوات.
4. **حذف المنتج عند الضغط على `+` إذا تجاوز المخزون (`cart_quantity_button_widget.dart:29-37`).**
5. **شحن المحفظة يُغلق شاشة الدفع فوراً ويفك ترميز الرابط مرتين (`add_fund_dialogue_widget.dart:147`, `route_healper.dart:890,1647`).**
6. **خطأ فهرسة تبويبات Dashboard (`route_healper.dart:1012-1018`):** `orders` ← السلة، `more` ← الطلبات، `cart` ← الرئيسية.
7. **انهيار وجمود الطلبات الرقمية وغياب فحص عنوان الفوترة الأوفلاين (`shipping_details_widget.dart:35-37`, `offline_payment_screen.dart:222-223`).**
8. **انهيار `digitalPaymentPlaceOrder` عند الأخطاء غير-Dio (`checkout_repository.dart:210`).**
9. **اختفاء رسائل انقطاع الإنترنت وانهيارات `ApiErrorHandler`/`ApiChecker` وسقوط `Accept: application/json` في `DioClient.updateHeader`.**

### 🟠 أعطال عالية إضافية
- غياب حماية Double-Tap في إنشاء الطلبات، الدفع، شحن المحفظة، رفع/حذف الروشتات، وإعادة الطلب.
- سباق `getOfflinePaymentList()` يُغيّر وسيلة الدفع المختارة بصمت إلى الدفع الأوفلاين.
- تجاهل `minimumOrderQty` والمخزون في `QuickAddCartButton`، وازدواجية احتساب VAT عندما يكون `taxModel == 'include'`.
- تعطل تحميل فواتير PDF على Android 10+ وiOS (مسار ثابت `/storage/emulated/0/Download`).
- انهيارات `RangeError`/`Null Check` في اختيار الشحن، تفاصيل الاسترجاع، تتبع طلب الضيف، إلغاء الطلب، الكوبون، و441 موضع `Get.context!`.
- عدم وجود تدفق لتحويل الروشتة المقبولة إلى سلة/طلب.

---

## 7. جاهزية البناء والاعتماديات (Build & Dependencies)

- **حجم الـ Release APK المبني:** `68.38 MB` (بما فيها ~7 MB من `libpdfium` لحزمة `flutter_pdfview` غير المستخدمة إطلاقاً).
- **حزم زائدة/مكررة/غير مثبّتة:** `flutter_pdfview`, `flutter_facebook_auth`, `flutter_widget_from_html`, `app_tracking_transparency`, ازدواج `webview_flutter` مع `flutter_inappwebview` و`http` مع `dio`؛ وعدم تثبيت `mobile_scanner:` و`icons_launcher:` وإهمال `pubspec.lock` في `.gitignore`.
- **متطلبات البناء قبل الرفع للمتاجر:**
  - إضافة `android/app/src/main/res/raw/keep.xml` واستكمال `proguard-rules.pro` (WorkManager/Room/Plugins).
  - تعيين `ndkVersion = "28.2.13676358"` في `android/app/build.gradle.kts`.
  - البناء النهائي بصيغة App Bundle مع التشفير: `flutter build appbundle --release --obfuscate --split-debug-info=build/app/outputs/symbols`.
  - توحيد iOS Bundle ID وتحديث أذونات الكاميرا/الصور في `Info.plist` وإلغاء `TextScaler.noScaling`.

---

## 8. خارطة طريق التنفيذ المرتّبة بالأولوية

- **P0 (مانع إطلاق — 1–2 يوم):** تدوير keystore وحذفه من Git؛ إزالة حفظ/طباعة/GET لكلمات المرور؛ تنظيف SQLite وتعطيل `UIFileSharingEnabled` ونقل التوكن لـ `flutter_secure_storage` وإصلاح Logout/401/`"block"`؛ تعطيل `ignoreSsl` وCleartext وWebView Debugging؛ إصلاح WebView الدفع وشحن المحفظة وتفعيل بوابة الدفع على `ma3ak.thotix.net`؛ إضافة `keep.xml` وقواعد R8.
- **P1 (أعطال حرجة — 2–3 أيام):** حذف `getCartData` من `QuickAddCartButton`؛ تمرير `width`/`height` لـ `CustomImageWidget`؛ إصلاح `LoggingInterceptor` في الإنتاج؛ إصلاح `variation = variation` و`totalPhysical` وزر `+` وتبويبات Dashboard و`ApiErrorHandler`/`ApiChecker`/`Accept: application/json`؛ حماية Double-Tap؛ إصلاح سباق الدفع الأوفلاين وترقيم البحث مع الفلاتر.
- **P2 (توسّع +10,000 منتج — 3–4 أيام):** إزالة `shrinkWrap: true` واستخدام `IndexedStack` في Dashboard؛ إضافة TTL وتنظيف SQLite وإصلاح `getMostSearchingProduct`؛ تأمين صور الروشتات وتحسين الباركود؛ تسريع `/home-categories` و`/brands` في السيرفر.
- **P3 (تنظيف وتصليب — 1–2 يوم):** فصل وتقييد مفاتيح Google Maps؛ إضافة رؤوس Nginx الأمنية؛ حذف الحزم الميتة وتثبيت `pubspec.lock`؛ إصلاح تسريبات `dispose()` وتنظيف `Info.plist` و`Runner.entitlements`.
