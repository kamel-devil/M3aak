import 'dart:convert';
import 'dart:developer';
import 'dart:io';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;
import 'package:kk_thotix_m3aak/features/address/controllers/address_controller.dart';
import 'package:kk_thotix_m3aak/features/auth/controllers/auth_controller.dart';
import 'package:kk_thotix_m3aak/features/patient_profile/controllers/patient_profile_controller.dart';
import 'package:kk_thotix_m3aak/features/patient_profile/domain/services/local_dose_reminder_service.dart';
import 'package:kk_thotix_m3aak/features/restock/controllers/restock_controller.dart';
import 'package:kk_thotix_m3aak/features/restock/widgets/restock_bottom_sheet.dart';
import 'package:kk_thotix_m3aak/features/splash/controllers/splash_controller.dart';
import 'package:kk_thotix_m3aak/features/splash/domain/models/config_model.dart';
import 'package:kk_thotix_m3aak/features/wallet/controllers/wallet_controller.dart';
import 'package:kk_thotix_m3aak/helper/route_healper.dart';
import 'package:kk_thotix_m3aak/main.dart';
import 'package:kk_thotix_m3aak/push_notification/models/notification_body.dart';
import 'package:kk_thotix_m3aak/utill/app_constants.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';

class NotificationHelper {
  static const String _channelId = 'm3aak_notifications';
  static const String _channelName = 'M3aak';

  /// iOS: show the banner and play the default sound for notifications the
  /// app displays itself while it is open.
  static const DarwinNotificationDetails _iosDetails =
      DarwinNotificationDetails(
    presentAlert: true,
    presentBanner: true,
    presentList: true,
    presentBadge: true,
    presentSound: true,
    sound: 'default',
  );

  static String? resolveNotificationImageUrl(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final String trimmed = raw.trim();
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    final String normalized =
        trimmed.startsWith('/') ? trimmed.substring(1) : trimmed;
    return '${AppConstants.baseUrl}/storage/notification/$normalized';
  }

  static void navigateFromNotificationBody(NotificationBody payload) {
    if (payload.type == 'order' && payload.orderId != null) {
      RouterHelper.getOrderDetailsScreenRoute(
        action: RouteAction.pushReplacement,
        orderId: payload.orderId!,
        isNotification: true,
      );
    } else if (payload.type == 'prescription') {
      RouterHelper.getPrescriptionListRoute(
        action: RouteAction.pushReplacement,
      );
    } else if (payload.type == 'chronic_refill_reminder' ||
        payload.type == 'dose_reminder') {
      RouterHelper.getPatientHealthFileRoute(
        action: RouteAction.pushReplacement,
      );
    } else if (payload.type == 'wallet') {
      RouterHelper.getWalletRoute(
        action: RouteAction.pushReplacement,
        isBackButtonExist: true,
      );
    } else if (payload.type == 'chatting') {
      RouterHelper.getInboxScreenRoute(
        action: RouteAction.pushReplacement,
        isBackButtonExist: true,
        initIndex:
            payload.messageKey == 'message_from_delivery_man' ? 0 : 1,
        fromNotification: true,
      );
    } else if (payload.type == 'product_restock_update') {
      final int? parsedProductId = int.tryParse(payload.productId ?? '');
      if (parsedProductId != null) {
        RouterHelper.getProductDetailsRoute(
          action: RouteAction.pushReplacement,
          productId: parsedProductId,
          slug: payload.slug,
          isNotification: true,
        );
      } else {
        RouterHelper.getNotificationRoute(
          action: RouteAction.pushReplacement,
          fromNotification: true,
        );
      }
    } else if (payload.type == 'referral_code_used') {
      // No navigation required.
    } else {
      RouterHelper.getNotificationRoute(
        action: RouteAction.pushReplacement,
        fromNotification: true,
      );
    }
  }

  static Future<void> initialize(
    FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin,
  ) async {
    try {
      await FirebaseMessaging.instance
          .setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );
    } catch (e) {
      debugPrint('Error setting foreground notification options: $e');
    }

    const AndroidInitializationSettings androidInitialize =
        AndroidInitializationSettings('notification_icon');
    const DarwinInitializationSettings iOSInitialize =
        DarwinInitializationSettings();
    const InitializationSettings initializationsSettings =
        InitializationSettings(android: androidInitialize, iOS: iOSInitialize);
    flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();

    flutterLocalNotificationsPlugin.initialize(
      initializationsSettings,
      onDidReceiveNotificationResponse: (NotificationResponse load) async {
        try {
          if (load.payload != null && load.payload!.isNotEmpty) {
            final NotificationBody payload =
                NotificationBody.fromJson(jsonDecode(load.payload!));
            if (kDebugMode) {
              log("Notification tap payload type: ${payload.type}");
            }
            navigateFromNotificationBody(payload);
          }
        } catch (_) {}
      },
    );

    FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
      if (kDebugMode) {
        debugPrint(
          "-----------onMessage: ${message.notification?.title}/${message.notification?.body}/${message.notification?.titleLocKey}",
        );
        debugPrint(
          "---------onMessage type: ${message.data['type']}/${message.data}",
        );
      }

      final BuildContext? ctx = Get.context;
      final String? msgType = message.data['type']?.toString();

      // Security: always enforce blocked-account logout in Release AND Debug.
      if (msgType == 'block' && ctx != null && ctx.mounted) {
        Provider.of<PatientProfileController>(ctx, listen: false).clear();
        await LocalDoseReminderService.cancelAllDoseReminders();
        if (!ctx.mounted) return;
        await Provider.of<AuthController>(ctx, listen: false).clearSharedData();
        if (ctx.mounted) {
          Provider.of<AddressController>(ctx, listen: false).getAddressList();
          RouterHelper.getLoginRoute(
            action: RouteAction.pushNamedAndRemoveUntil,
          );
        }
        return;
      }

      if (msgType == 'referral_code_used' && ctx != null && ctx.mounted) {
        await Provider.of<WalletController>(ctx, listen: false)
            .getTransactionList(1);
      }

      if (msgType == 'maintenance_mode' && ctx != null && ctx.mounted) {
        final SplashController splashProvider =
            Provider.of<SplashController>(ctx, listen: false);
        await splashProvider.initConfig(ctx, null, null);

        final ConfigModel? config = splashProvider.configModel;
        final bool isMaintenanceRoute = splashProvider.isMaintenanceModeScreen();

        if (config?.maintenanceModeData?.maintenanceStatus == 1 &&
            (config?.maintenanceModeData?.selectedMaintenanceSystem
                    ?.customerApp ==
                1)) {
          RouterHelper.getMaintenanceRoute(action: RouteAction.pushReplacement);
        } else if (config?.maintenanceModeData?.maintenanceStatus == 0 &&
            isMaintenanceRoute) {
          RouterHelper.getDashboardRoute(action: RouteAction.pushReplacement);
        }
      }

      if (msgType != 'maintenance_mode' &&
          msgType != 'product_restock_update') {
        NotificationHelper.showNotification(
          message,
          flutterLocalNotificationsPlugin,
          false,
        );
      }

      if (msgType == 'product_restock_update' && ctx != null && ctx.mounted) {
        final RestockController restockController =
            Provider.of<RestockController>(ctx, listen: false);
        if (!restockController.isBottomSheetOpen) {
          final NotificationBody notificationBody =
              convertNotification(message.data);
          restockController.setBottomSheetOpen(true);
          final result = await showModalBottomSheet(
            context: ctx,
            isScrollControlled: true,
            backgroundColor:
                Theme.of(ctx).primaryColor.withValues(alpha: 0),
            builder: (con) =>
                RestockSheetWidget(notificationBody: notificationBody),
          );

          if (result == null) {
            restockController.setBottomSheetOpen(false);
          }
        }
      }
    });

    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) async {
      if (kDebugMode) {
        debugPrint(
          "onOpenApp: ${message.notification?.title}/${message.data}/${message.notification?.titleLocKey}",
        );
      }

      final BuildContext? ctx = Get.context;
      final String? msgType = message.data['type']?.toString();

      if (msgType == 'block' && ctx != null && ctx.mounted) {
        Provider.of<PatientProfileController>(ctx, listen: false).clear();
        await LocalDoseReminderService.cancelAllDoseReminders();
        if (!ctx.mounted) return;
        await Provider.of<AuthController>(ctx, listen: false).clearSharedData();
        RouterHelper.getLoginRoute(action: RouteAction.pushNamedAndRemoveUntil);
        return;
      }

      try {
        if (message.data.isNotEmpty) {
          final NotificationBody notificationBody =
              convertNotification(message.data);
          navigateFromNotificationBody(notificationBody);
        }
      } catch (_) {}

      if (msgType == 'maintenance_mode' && ctx != null && ctx.mounted) {
        final SplashController splashProvider =
            Provider.of<SplashController>(ctx, listen: false);
        await splashProvider.initConfig(ctx, null, null);

        final ConfigModel? config = splashProvider.configModel;
        final bool isMaintenanceRoute = splashProvider.isMaintenanceModeScreen();

        if (config?.maintenanceModeData?.maintenanceStatus == 1 &&
            (config?.maintenanceModeData?.selectedMaintenanceSystem
                    ?.customerApp ==
                1)) {
          RouterHelper.getMaintenanceRoute(action: RouteAction.pushReplacement);
        } else if (config?.maintenanceModeData?.maintenanceStatus == 0 &&
            isMaintenanceRoute) {
          RouterHelper.getDashboardRoute(action: RouteAction.pushReplacement);
        }
      }
    });
  }

  static Future<void> showNotification(
    RemoteMessage message,
    FlutterLocalNotificationsPlugin fln,
    bool data,
  ) async {
    String? title;
    String? body;
    String? orderID;
    String? image;
    final NotificationBody notificationBody = convertNotification(message.data);
    if (data) {
      title = message.data['title']?.toString();
      body = message.data['body']?.toString();
      orderID = message.data['order_id']?.toString();
      image = resolveNotificationImageUrl(message.data['image']?.toString());
    } else {
      title = message.notification?.title ?? message.data['title']?.toString();
      body = message.notification?.body ?? message.data['body']?.toString();
      orderID = message.notification?.titleLocKey;
      if (Platform.isAndroid) {
        image = resolveNotificationImageUrl(
          message.notification?.android?.imageUrl ??
              message.data['image']?.toString(),
        );
      } else if (Platform.isIOS) {
        image = resolveNotificationImageUrl(
          message.notification?.apple?.imageUrl ??
              message.data['image']?.toString(),
        );
      }
    }

    if (body == null || body.isEmpty) return;

    if (image != null && image.isNotEmpty) {
      try {
        await showBigPictureNotificationHiddenLargeIcon(
          title,
          body,
          orderID,
          notificationBody,
          image,
          fln,
        );
      } catch (_) {
        await showBigTextNotification(
          title,
          body,
          orderID,
          notificationBody,
          fln,
        );
      }
    } else {
      await showBigTextNotification(title, body, orderID, notificationBody, fln);
    }
  }

  static Future<void> showTextNotification(
    String title,
    String body,
    String orderID,
    NotificationBody? notificationBody,
    FlutterLocalNotificationsPlugin fln,
  ) async {
    const AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
      _channelId,
      _channelName,
      playSound: true,
      importance: Importance.max,
      priority: Priority.max,
      sound: RawResourceAndroidNotificationSound('notification'),
    );
    const NotificationDetails platformChannelSpecifics = NotificationDetails(
      android: androidPlatformChannelSpecifics,
      iOS: _iosDetails,
    );
    await fln.show(
      0,
      title,
      body,
      platformChannelSpecifics,
      payload: notificationBody != null
          ? jsonEncode(notificationBody.toJson())
          : null,
    );
  }

  static Future<void> showBigTextNotification(
    String? title,
    String body,
    String? orderID,
    NotificationBody? notificationBody,
    FlutterLocalNotificationsPlugin fln,
  ) async {
    final BigTextStyleInformation bigTextStyleInformation =
        BigTextStyleInformation(
      body,
      htmlFormatBigText: true,
      contentTitle: title,
      htmlFormatContentTitle: true,
    );
    final AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
      _channelId,
      _channelName,
      importance: Importance.max,
      styleInformation: bigTextStyleInformation,
      priority: Priority.max,
      playSound: true,
      sound: const RawResourceAndroidNotificationSound('notification'),
    );
    final NotificationDetails platformChannelSpecifics = NotificationDetails(
      android: androidPlatformChannelSpecifics,
      iOS: _iosDetails,
    );
    await fln.show(
      0,
      title,
      body,
      platformChannelSpecifics,
      payload: notificationBody != null
          ? jsonEncode(notificationBody.toJson())
          : null,
    );
  }

  static Future<void> showBigPictureNotificationHiddenLargeIcon(
    String? title,
    String? body,
    String? orderID,
    NotificationBody? notificationBody,
    String image,
    FlutterLocalNotificationsPlugin fln,
  ) async {
    final String imagePath =
        await _downloadAndSaveFile(image, 'notification_banner');
    final BigPictureStyleInformation bigPictureStyleInformation =
        BigPictureStyleInformation(
      FilePathAndroidBitmap(imagePath),
      hideExpandedLargeIcon: true,
      contentTitle: title,
      htmlFormatContentTitle: true,
      summaryText: body,
      htmlFormatSummaryText: true,
    );
    final AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
      _channelId,
      _channelName,
      largeIcon: FilePathAndroidBitmap(imagePath),
      priority: Priority.max,
      playSound: true,
      styleInformation: bigPictureStyleInformation,
      importance: Importance.max,
      sound: const RawResourceAndroidNotificationSound('notification'),
    );
    final NotificationDetails platformChannelSpecifics = NotificationDetails(
      android: androidPlatformChannelSpecifics,
      iOS: _iosDetails,
    );
    await fln.show(
      0,
      title,
      body,
      platformChannelSpecifics,
      payload: notificationBody != null
          ? jsonEncode(notificationBody.toJson())
          : null,
    );
  }

  static Future<String> _downloadAndSaveFile(
    String url,
    String fileName,
  ) async {
    final Directory directory = await getTemporaryDirectory();
    final String filePath = '${directory.path}/$fileName';
    final http.Response response = await http
        .get(Uri.parse(url))
        .timeout(const Duration(seconds: 10));
    final File file = File(filePath);
    await file.writeAsBytes(response.bodyBytes);
    return filePath;
  }

  static NotificationBody convertNotification(Map<String, dynamic> data) {
    final String? type = data['type']?.toString();
    if (type == 'notification') {
      return NotificationBody(type: 'notification');
    } else if (type == 'order') {
      return NotificationBody(
        type: 'order',
        orderId: int.tryParse(data['order_id']?.toString() ?? ''),
      );
    } else if (type == 'prescription') {
      return NotificationBody(
        type: 'prescription',
        title: data['title']?.toString(),
      );
    } else if (type == 'chronic_refill_reminder' || type == 'dose_reminder') {
      return NotificationBody(
        type: type,
        title: data['title']?.toString(),
        productId: data['product_id']?.toString(),
        slug: data['slug']?.toString(),
      );
    } else if (type == 'wallet') {
      return NotificationBody(type: 'wallet');
    } else if (type == 'block') {
      return NotificationBody(type: 'block');
    } else if (type == 'product_restock_update') {
      return NotificationBody(
        type: 'product_restock_update',
        title: data['title']?.toString(),
        image: data['image']?.toString(),
        productId: data['product_id']?.toString(),
        slug: data['slug']?.toString(),
        status: data['status']?.toString(),
      );
    } else if (type == 'referral_code_used') {
      return NotificationBody(
        type: 'referral_code_used',
        title: data['title']?.toString(),
        messageKey: data['body']?.toString(),
        image: data['image']?.toString(),
        productId: data['product_id']?.toString(),
        slug: data['slug']?.toString(),
        status: data['status']?.toString(),
      );
    } else {
      return NotificationBody(
        type: 'chatting',
        messageKey: data['message_key']?.toString(),
      );
    }
  }
}

@pragma('vm:entry-point')
Future<dynamic> myBackgroundMessageHandler(RemoteMessage message) async {
  if (kDebugMode) {
    debugPrint(
      "onBackground: ${message.notification?.title}/${message.notification?.body}/${message.notification?.titleLocKey}",
    );
  }
}
