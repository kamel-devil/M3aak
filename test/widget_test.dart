import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kk_thotix_m3aak/common/basewidget/whatsapp_support_button_widget.dart';
import 'package:kk_thotix_m3aak/data/datasource/remote/dio/dio_client.dart';
import 'package:kk_thotix_m3aak/data/datasource/remote/dio/logging_interceptor.dart';
import 'package:kk_thotix_m3aak/data/datasource/remote/exception/api_error_handler.dart';
import 'package:kk_thotix_m3aak/data/model/api_response.dart';
import 'package:kk_thotix_m3aak/data/model/error_response.dart';
import 'package:kk_thotix_m3aak/data/reposotories/data_sync_repo.dart';
import 'package:kk_thotix_m3aak/features/auth/controllers/auth_controller.dart';
import 'package:kk_thotix_m3aak/features/auth/domain/models/user_log_data.dart';
import 'package:kk_thotix_m3aak/features/auth/domain/repositories/auth_repository.dart';
import 'package:kk_thotix_m3aak/features/auth/domain/services/auth_service.dart';
import 'package:kk_thotix_m3aak/features/banner/controllers/banner_controller.dart';
import 'package:kk_thotix_m3aak/features/banner/domain/models/banner_model.dart';
import 'package:kk_thotix_m3aak/features/chat/controllers/chat_controller.dart';
import 'package:kk_thotix_m3aak/features/location/controllers/location_controller.dart';
import 'package:kk_thotix_m3aak/features/order_details/domain/repositories/order_details_repository.dart';
import 'package:kk_thotix_m3aak/features/prescription/domain/repositories/prescription_repository.dart';
import 'package:kk_thotix_m3aak/helper/api_checker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:kk_thotix_m3aak/localization/controllers/localization_controller.dart';
import 'package:kk_thotix_m3aak/main.dart';
import 'package:kk_thotix_m3aak/push_notification/notification_helper.dart';
import 'package:kk_thotix_m3aak/utill/app_constants.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _RecordingAdapter implements HttpClientAdapter {
  RequestOptions? lastOptions;
  final ResponseBody Function(RequestOptions options) responder;

  _RecordingAdapter(this.responder);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    lastOptions = options;
    if (requestStream != null) {
      await requestStream.drain<void>();
    }
    return responder(options);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('M3aak Backend ↔ Mobile Contract & Security Regression Tests', () {
    test(
      'AppConstants targets https://ma3ak.thotix.net v1.0.3 with AR(SA) default + EN(US) and clean URIs',
      () {
        expect(
          AppConstants.baseUrl,
          anyOf(
            'https://ma3ak.thotix.net',
            'https://ma3ak-v2.191.215.45.250.sslip.io',
          ),
        );
        expect(AppConstants.appVersion, '1.0.3');
        expect(AppConstants.languages.length, 2);
        expect(AppConstants.languages[0].languageCode, 'ar');
        expect(AppConstants.languages[0].countryCode, 'SA');
        expect(AppConstants.languages[1].languageCode, 'en');
        expect(AppConstants.languages[1].countryCode, 'US');

        expect(AppConstants.latestProductUri.contains('&&offset='), isFalse);
        expect(AppConstants.newArrivalProductUri.contains('&&offset='), isFalse);
        expect(AppConstants.topProductUri.contains('&&offset='), isFalse);
        expect(AppConstants.discountedProductUri.contains('&&offset='), isFalse);
        expect(AppConstants.featuredProductUri.contains('&&offset='), isFalse);
      },
    );

    test(
      'DioClient omits Authorization when guest, preserves Accept, supports clearToken/X-Zone-Id & getDownload filePath',
      () async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final SharedPreferences prefs = await SharedPreferences.getInstance();
        final Dio dio = Dio();
        dio.httpClientAdapter = _RecordingAdapter(
          (_) => ResponseBody.fromString(
            '%PDF-1.4 fake-invoice',
            200,
            headers: <String, List<String>>{
              Headers.contentTypeHeader: <String>['application/pdf'],
            },
          ),
        );

        final DioClient client = DioClient(
          AppConstants.baseUrl,
          dio,
          loggingInterceptor: LoggingInterceptor(),
          sharedPreferences: prefs,
        );

        // Guest: never sends Authorization: Bearer null
        expect(client.dio!.options.headers.containsKey('Authorization'), isFalse);
        expect(client.dio!.options.headers['Accept'], 'application/json');
        expect(client.dio!.options.headers[AppConstants.langKey], 'sa');
        expect(client.dio!.options.headers.containsKey(AppConstants.zoneHeaderKey), isFalse);

        // Literal 'null' token must also be omitted
        client.updateHeader('null', 'US');
        expect(client.dio!.options.headers.containsKey('Authorization'), isFalse);
        expect(client.dio!.options.headers['Accept'], 'application/json');
        expect(client.dio!.options.headers[AppConstants.langKey], 'en');

        // Valid token + zone header
        client.updateHeader('live-jwt-token', 'SA', zoneId: '3');
        expect(client.dio!.options.headers['Authorization'], 'Bearer live-jwt-token');
        expect(client.dio!.options.headers['Accept'], 'application/json');
        expect(client.dio!.options.headers[AppConstants.langKey], 'sa');
        expect(client.dio!.options.headers[AppConstants.zoneHeaderKey], '3');

        // Clearing via updateHeader('', null) removes Authorization & preserves Accept
        client.updateHeader('', null);
        expect(client.dio!.options.headers.containsKey('Authorization'), isFalse);
        expect(client.dio!.options.headers['Accept'], 'application/json');
        expect(client.dio!.options.headers[AppConstants.zoneHeaderKey], '3');

        // Zone persistence & clearing
        await client.updateZone('5');
        expect(prefs.getString(AppConstants.selectedZoneId), '5');
        expect(client.dio!.options.headers[AppConstants.zoneHeaderKey], '5');
        await client.updateZone(null);
        expect(prefs.getString(AppConstants.selectedZoneId), isNull);
        expect(client.dio!.options.headers.containsKey(AppConstants.zoneHeaderKey), isFalse);

        // getDownload honors caller-provided filePath instead of shadowing with order.pdf
        final Directory tempDir = await Directory.systemTemp.createTemp('m3aak_dl_');
        addTearDown(() => tempDir.deleteSync(recursive: true));
        final String customPath = '${tempDir.path}${Platform.pathSeparator}custom_invoice_42.pdf';
        final Response dlResponse = await client.getDownload(
          '/api/v1/customer/order/generate-invoice?order_id=42',
          filePath: customPath,
        );
        expect(dlResponse.statusCode, 200);
        expect(File(customPath).existsSync(), isTrue);
        expect(File(customPath).readAsStringSync(), '%PDF-1.4 fake-invoice');
      },
    );

    test(
      'LocalizationController defaults to Arabic (RTL) and returns lowercase API language codes',
      () async {
        SharedPreferences.setMockInitialValues(<String, Object>{
          AppConstants.languageCode: 'fr',
          AppConstants.countryCode: 'FR',
        });
        final SharedPreferences prefs = await SharedPreferences.getInstance();
        final DioClient client = DioClient(
          AppConstants.baseUrl,
          Dio(),
          loggingInterceptor: LoggingInterceptor(),
          sharedPreferences: prefs,
        );
        final LocalizationController loc = LocalizationController(
          sharedPreferences: prefs,
          dioClient: client,
        );

        expect(loc.locale, const Locale('ar', 'SA'));
        expect(loc.isLtr, isFalse);

        await prefs.setString(AppConstants.countryCode, 'US');
        expect(loc.getCurrentLanguage(), 'en');

        await prefs.setString(AppConstants.countryCode, 'SA');
        expect(loc.getCurrentLanguage(), 'sa');
      },
    );

    testWidgets(
      'ApiChecker handles HTTP 401 directly and clears auth session without crashing or looping',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{
          AppConstants.userLoginToken: 'stale-token-999',
          AppConstants.userPassword: 'old-plaintext-password',
        });
        final SharedPreferences prefs = await SharedPreferences.getInstance();
        final DioClient client = DioClient(
          AppConstants.baseUrl,
          Dio(),
          loggingInterceptor: LoggingInterceptor(),
          sharedPreferences: prefs,
        );
        final AuthRepository repo = AuthRepository(
          dioClient: client,
          sharedPreferences: prefs,
        );
        final AuthController authController = AuthController(
          authServiceInterface: AuthService(authRepoInterface: repo),
        );

        expect(authController.isLoggedIn(), isTrue);
        expect(client.dio!.options.headers['Authorization'], 'Bearer stale-token-999');

        await tester.pumpWidget(
          ChangeNotifierProvider<AuthController>.value(
            value: authController,
            child: MaterialApp(
              navigatorKey: navigatorKey,
              home: const Scaffold(body: SizedBox.shrink()),
            ),
          ),
        );

        final Response<dynamic> unauthorizedResponse = Response<dynamic>(
          requestOptions: RequestOptions(path: '/api/v1/customer/info'),
          statusCode: 401,
          data: <String, dynamic>{'message': 'Unauthenticated.'},
        );
        final ApiResponseModel apiResp = ApiResponseModel(
          unauthorizedResponse,
          'Unauthenticated.',
          false,
        );

        ApiChecker.checkApi(apiResp);
        await tester.pumpAndSettle();

        expect(authController.isLoggedIn(), isFalse);
        expect(prefs.getString(AppConstants.userLoginToken), isNull);
        expect(prefs.getString(AppConstants.userPassword), isNull);
        expect(client.dio!.options.headers.containsKey('Authorization'), isFalse);

        // ErrorResponse object in apiResponse.error must not crash getError
        final ErrorResponse parsed = ApiChecker.getError(
          ApiResponseModel.withError(
            ErrorResponse(errors: <Errors>[Errors(code: '422', message: 'Invalid field')]),
          ),
        );
        expect(parsed.errors?.first.message, 'Invalid field');
      },
    );

    test(
      'ApiErrorHandler handles HTML/non-Map errors, connectionError, and badCertificate safely',
      () {
        final RequestOptions req = RequestOptions(path: '/api/v1/cart');
        final dynamic html502 = ApiErrorHandler.getMessage(
          DioException(
            requestOptions: req,
            type: DioExceptionType.badResponse,
            response: Response<dynamic>(
              requestOptions: req,
              statusCode: 502,
              data: '<html><body>502 Bad Gateway</body></html>',
            ),
          ),
        );
        expect(html502, 'Failed to load data - status code: 502');

        expect(
          ApiErrorHandler.getMessage(
            DioException(requestOptions: req, type: DioExceptionType.connectionError),
          ),
          'Connection to API server failed due to internet connection',
        );
        expect(
          ApiErrorHandler.getMessage(
            DioException(requestOptions: req, type: DioExceptionType.badCertificate),
          ),
          'SSL certificate verification failed',
        );
      },
    );

    test(
      'ChatController.isVideoExtension handles Signed URLs with query parameters accurately',
      () {
        final ChatController chat = ChatController(chatServiceInterface: null);

        expect(
          chat.isVideoExtension(
            'https://ma3ak.thotix.net/private-media/chatting/clip.mp4?expires=1799999999&signature=abc123',
          ),
          isTrue,
        );
        expect(
          chat.isVideoExtension(
            'https://ma3ak.thotix.net/private-media/chatting/demo.MOV?expires=1799999999&signature=xyz',
          ),
          isTrue,
        );
        expect(
          chat.isVideoExtension(
            'https://ma3ak.thotix.net/private-media/chatting/photo.jpg?expires=1799999999&signature=xyz',
          ),
          isFalse,
        );
      },
    );

    test(
      'DataSyncRepo strips Authorization/Cookie headers before SQLite caching and builds zone-isolated keys',
      () {
        final Map<String, dynamic> sanitized = DataSyncRepo.sanitizeHeadersForCache(
          <String, dynamic>{
            'Authorization': 'Bearer secret-jwt-token',
            'authorization': 'Bearer lowercase-secret',
            'Cookie': 'laravel_session=abc',
            'Set-Cookie': 'token=123',
            'Accept': 'application/json',
            'lang': 'sa',
            'X-Zone-Id': '3',
          },
        );

        expect(sanitized.containsKey('Authorization'), isFalse);
        expect(sanitized.containsKey('authorization'), isFalse);
        expect(sanitized.containsKey('Cookie'), isFalse);
        expect(sanitized.containsKey('Set-Cookie'), isFalse);
        expect(sanitized['Accept'], 'application/json');
        expect(sanitized['lang'], 'sa');
        expect(sanitized['X-Zone-Id'], '3');

        expect(
          DataSyncRepo.zoneCacheKey('/api/v1/banners', zoneId: '3', langCode: 'sa'),
          'z:3:l:sa::/api/v1/banners',
        );
        expect(
          DataSyncRepo.zoneCacheKey('/api/v1/banners', zoneId: null, langCode: 'en'),
          'l:en::/api/v1/banners',
        );
      },
    );

    test(
      'WhatsApp Egypt phone formatter, NotificationHelper, BannerController, LocationController & Auth password security',
      () async {
        // Egypt WhatsApp normalization (never +966)
        expect(WhatsAppSupportButton.formatPhoneForWhatsApp('01012345678'), '201012345678');
        expect(WhatsAppSupportButton.formatPhoneForWhatsApp('+20 11 2233 4455'), '201122334455');
        expect(WhatsAppSupportButton.formatPhoneForWhatsApp('00201234567890'), '201234567890');
        expect(WhatsAppSupportButton.formatPhoneForWhatsApp('1555123456'), '201555123456');

        // NotificationHelper URL resolution & prescription payload
        expect(
          NotificationHelper.resolveNotificationImageUrl('banner.png'),
          '${AppConstants.baseUrl}/storage/notification/banner.png',
        );
        expect(
          NotificationHelper.resolveNotificationImageUrl('https://cdn.example.com/a.jpg'),
          'https://cdn.example.com/a.jpg',
        );
        expect(
          NotificationHelper.convertNotification(<String, dynamic>{
            'type': 'prescription',
            'title': 'Pharmacist replied',
          }).type,
          'prescription',
        );
        expect(
          NotificationHelper.convertNotification(<String, dynamic>{
            'type': 'order',
            'order_id': 'not-a-number',
          }).orderId,
          isNull,
        );

        // BannerController resets all 9 single banners
        final BannerController bannerCtrl = BannerController(bannerServiceInterface: null);
        final BannerModel stub = BannerModel(id: 1);
        bannerCtrl.mainSectionBanner = stub;
        bannerCtrl.sideBarBanner = stub;
        bannerCtrl.promoBannerMiddleTop = stub;
        bannerCtrl.promoBannerRight = stub;
        bannerCtrl.promoBannerMiddleBottom = stub;
        bannerCtrl.promoBannerLeft = stub;
        bannerCtrl.promoBannerBottom = stub;
        bannerCtrl.sideBarBannerBottom = stub;
        bannerCtrl.topSideBarBannerBottom = stub;
        bannerCtrl.clearBanners();
        expect(bannerCtrl.mainSectionBanner, isNull);
        expect(bannerCtrl.sideBarBanner, isNull);
        expect(bannerCtrl.promoBannerMiddleTop, isNull);
        expect(bannerCtrl.promoBannerRight, isNull);
        expect(bannerCtrl.promoBannerMiddleBottom, isNull);
        expect(bannerCtrl.promoBannerLeft, isNull);
        expect(bannerCtrl.promoBannerBottom, isNull);
        expect(bannerCtrl.sideBarBannerBottom, isNull);
        expect(bannerCtrl.topSideBarBannerBottom, isNull);

        // LocationController Null-Island guard
        expect(LocationController.isValidCoordinate(0, 0), isFalse);
        expect(
          LocationController.isValidCoordinate(
            LocationController.defaultEgyptLatitude,
            LocationController.defaultEgyptLongitude,
          ),
          isTrue,
        );

        // AuthRepository never stores plaintext password
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final SharedPreferences prefs = await SharedPreferences.getInstance();
        final DioClient client = DioClient(
          AppConstants.baseUrl,
          Dio(),
          loggingInterceptor: LoggingInterceptor(),
          sharedPreferences: prefs,
        );
        final AuthRepository authRepo = AuthRepository(
          dioClient: client,
          sharedPreferences: prefs,
        );
        final AuthController authCtrl = AuthController(
          authServiceInterface: AuthService(authRepoInterface: authRepo),
        );
        await authCtrl.saveUserEmailAndPassword(
          UserLogData(
            countryCode: '+20',
            phoneNumber: '1012345678',
            email: 'patient@m3aak.com',
            password: 'SuperSecretPassword123!',
          ),
        );
        expect(prefs.getString(AppConstants.userPassword), isNull);
        expect(authCtrl.getUserData()?.password, isNull);
        expect(authCtrl.getUserData()?.email, 'patient@m3aak.com');
        expect(authCtrl.countryDialCode, '+20');
      },
    );

    test(
      'Native security configs enforce HTTPS-only & disable iOS file sharing, and language files have zero Adel/6valley leaks',
      () {
        final String manifest =
            File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
        expect(manifest.contains('android:usesCleartextTraffic="false"'), isTrue);
        expect(manifest.contains('android:usesCleartextTraffic="true"'), isFalse);

        final String netConfig =
            File('android/app/src/main/res/xml/network_security_config.xml')
                .readAsStringSync();
        expect(netConfig.contains('cleartextTrafficPermitted="false"'), isTrue);

        final String infoPlist = File('ios/Runner/Info.plist').readAsStringSync();
        expect(infoPlist.contains('NSAllowsArbitraryLoads'), isFalse);
        expect(
          RegExp(r'<key>UIFileSharingEnabled</key>\s*<false/>').hasMatch(infoPlist),
          isTrue,
        );

        final String arRaw = File('assets/language/ar.json').readAsStringSync();
        final String enRaw = File('assets/language/en.json').readAsStringSync();
        expect(arRaw.contains('صيدلية عادل'), isFalse);
        expect(arRaw.contains('6 فالي'), isFalse);
        expect(enRaw.contains('Adel Pharmacy'), isFalse);
        expect(enRaw.contains('Welcome to Premium'), isFalse);
      },
    );

    test(
      'Auth temp_token, Guest Track real phone, and Prescription DioClient upload contracts hold',
      () async {
        SharedPreferences.setMockInitialValues(<String, Object>{
          AppConstants.userLoginToken: 'rx-token-123',
          AppConstants.selectedZoneId: '7',
        });
        final SharedPreferences prefs = await SharedPreferences.getInstance();
        final Dio dio = Dio();
        final _RecordingAdapter adapter = _RecordingAdapter(
          (_) => ResponseBody.fromString(
            '{"status":true}',
            200,
            headers: <String, List<String>>{
              Headers.contentTypeHeader: <String>[Headers.jsonContentType],
            },
          ),
        );
        dio.httpClientAdapter = adapter;

        final DioClient client = DioClient(
          AppConstants.baseUrl,
          dio,
          loggingInterceptor: LoggingInterceptor(),
          sharedPreferences: prefs,
        );
        final AuthRepository authRepo = AuthRepository(
          dioClient: client,
          sharedPreferences: prefs,
        );

        await authRepo.registerWithOtp(
          'Kareem',
          email: 'k@m3aak.com',
          phone: '+201012345678',
          tempToken: 'srv-temp-otp-1',
        );
        expect(
          (adapter.lastOptions?.data as Map<String, dynamic>)['temp_token'],
          'srv-temp-otp-1',
        );

        await authRepo.registerWithSocialMedia(
          'Kareem',
          email: 'k@m3aak.com',
          phone: '+201012345678',
          tempToken: 'srv-temp-social-2',
        );
        expect(
          (adapter.lastOptions?.data as Map<String, dynamic>)['temp_token'],
          'srv-temp-social-2',
        );

        await authRepo.existingAccountCheck(
          email: 'k@m3aak.com',
          userResponse: 1,
          medium: 'google',
          tempToken: 'srv-temp-link-3',
        );
        expect(
          (adapter.lastOptions?.data as Map<String, dynamic>)['temp_token'],
          'srv-temp-link-3',
        );

        // Guest track sends real phone number (never hardcoded '23672346')
        final OrderDetailsRepository orderDetailsRepo =
            OrderDetailsRepository(dioClient: client);
        await orderDetailsRepo.trackYourOrder('10055', '01099887766');
        final Map<String, dynamic> trackBody =
            adapter.lastOptions!.data as Map<String, dynamic>;
        expect(trackBody['order_id'], '10055');
        expect(trackBody['phone_number'], '01099887766');
        expect(trackBody['phone_number'], isNot('23672346'));

        // Prescription upload uses DioClient with Authorization + Accept + X-Zone-Id + 60s timeout
        final Directory tempDir =
            await Directory.systemTemp.createTemp('m3aak_rx_');
        addTearDown(() => tempDir.deleteSync(recursive: true));
        final File rxFile = File('${tempDir.path}${Platform.pathSeparator}rx.jpg')
          ..writeAsBytesSync(<int>[0xFF, 0xD8, 0xFF, 0xD9]);
        final PrescriptionRepository rxRepo =
            PrescriptionRepository(dioClient: client);
        final ApiResponseModel rxRes = await rxRepo.create(
          <XFile>[XFile(rxFile.path)],
          'Need 2 boxes please',
        );
        expect(rxRes.response?.statusCode, 200);
        expect(adapter.lastOptions?.path, AppConstants.prescriptionUri);
        expect(adapter.lastOptions?.headers['Authorization'], 'Bearer rx-token-123');
        expect(adapter.lastOptions?.headers['Accept'], 'application/json');
        expect(adapter.lastOptions?.headers[AppConstants.zoneHeaderKey], '7');
        expect(adapter.lastOptions?.sendTimeout, const Duration(seconds: 60));
      },
    );
  });
}
