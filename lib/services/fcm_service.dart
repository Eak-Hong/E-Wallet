import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../firebase_options.dart';

class FcmService {
  static final FirebaseMessaging _messaging =
      FirebaseMessaging.instance;

  static final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  static final FlutterLocalNotificationsPlugin
      _localNotifications =
      FlutterLocalNotificationsPlugin();

  static String? _currentUserId;

  static const String _webVapidKey =
      'BASGqNXQB2g3LsXUnf5Ukvx4st3Htsh7Y0JHFRRghlHQAcsrNy7V4r9APF0T2aZ0aWS6tlgZge0bPumH1EGOVCk';

  // ============================================================
  // BACKGROUND MESSAGE HANDLER
  // ============================================================

  @pragma('vm:entry-point')
  static Future<void> firebaseMessagingBackgroundHandler(
    RemoteMessage message,
  ) async {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    debugPrint(
      'FCM BACKGROUND MESSAGE: ${message.messageId}',
    );

    debugPrint(
      'TITLE: ${message.notification?.title}',
    );

    debugPrint(
      'BODY: ${message.notification?.body}',
    );
  }

  // ============================================================
  // INITIALIZE
  // ============================================================

  static Future<void> initialize() async {
    try {
      // ----------------------------------------------------------
      // Register background handler
      // ----------------------------------------------------------

      FirebaseMessaging.onBackgroundMessage(
        firebaseMessagingBackgroundHandler,
      );

      // ----------------------------------------------------------
      // Local notification initialization
      // ----------------------------------------------------------

      if (!kIsWeb) {
        const AndroidInitializationSettings
            androidSettings =
            AndroidInitializationSettings(
          '@mipmap/ic_launcher',
        );

        const DarwinInitializationSettings
            iosSettings =
            DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        );

        const InitializationSettings
            initializationSettings =
            InitializationSettings(
          android: androidSettings,
          iOS: iosSettings,
        );

        await _localNotifications.initialize(
          settings: initializationSettings,
          onDidReceiveNotificationResponse:
              _onNotificationTapped,
        );
        // Android notification channel
        const AndroidNotificationChannel channel =
            AndroidNotificationChannel(
          'ewallet_notifications',
          'E-Wallet Notifications',
          description:
              'Notifications for E-Wallet transactions and activities.',
          importance: Importance.high,
          playSound: true,
        );

        await _localNotifications
            .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin>()
            ?.createNotificationChannel(channel);
      }

      // ----------------------------------------------------------
      // Request permission
      // ----------------------------------------------------------

      final NotificationSettings settings =
          await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        provisional: false,
      );

      debugPrint(
        'FCM permission: '
        '${settings.authorizationStatus}',
      );

      // ----------------------------------------------------------
      // iOS APNs token
      // ----------------------------------------------------------

      if (!kIsWeb &&
          defaultTargetPlatform == TargetPlatform.iOS) {
        String? apnsToken;

        for (int i = 0; i < 10; i++) {
          apnsToken = await _messaging.getAPNSToken();

          if (apnsToken != null) {
            break;
          }

          await Future<void>.delayed(
            const Duration(milliseconds: 500),
          );
        }

        debugPrint(
          'APNs token: $apnsToken',
        );
      }

      // ----------------------------------------------------------
      // Get FCM token
      // ----------------------------------------------------------

      await _getAndPrintToken();

      // ----------------------------------------------------------
      // Token refresh
      // ----------------------------------------------------------

      _messaging.onTokenRefresh.listen(
        (String newToken) async {
          debugPrint(
            'FCM TOKEN REFRESHED: $newToken',
          );

          if (_currentUserId != null &&
              _currentUserId!.isNotEmpty) {
            await _saveToken(
              userId: _currentUserId!,
              token: newToken,
            );
          }
        },
      );

      // ----------------------------------------------------------
      // Foreground messages
      // ----------------------------------------------------------

      FirebaseMessaging.onMessage.listen(
        (RemoteMessage message) async {
          debugPrint(
            'FCM FOREGROUND MESSAGE',
          );

          debugPrint(
            'TITLE: ${message.notification?.title}',
          );

          debugPrint(
            'BODY: ${message.notification?.body}',
          );

          debugPrint(
            'DATA: ${message.data}',
          );

          await _showForegroundNotification(
            message,
          );
        },
      );

      // ----------------------------------------------------------
      // Notification opened from background
      // ----------------------------------------------------------

      FirebaseMessaging.onMessageOpenedApp.listen(
        (RemoteMessage message) {
          debugPrint(
            'FCM NOTIFICATION OPENED',
          );

          debugPrint(
            'TITLE: ${message.notification?.title}',
          );

          debugPrint(
            'DATA: ${message.data}',
          );

          _handleNotificationTap(message);
        },
      );

      // ----------------------------------------------------------
      // Notification opened from terminated state
      // ----------------------------------------------------------

      final RemoteMessage? initialMessage =
          await _messaging.getInitialMessage();

      if (initialMessage != null) {
        debugPrint(
          'FCM INITIAL MESSAGE',
        );

        debugPrint(
          'TITLE: '
          '${initialMessage.notification?.title}',
        );

        debugPrint(
          'DATA: ${initialMessage.data}',
        );

        _handleNotificationTap(
          initialMessage,
        );
      }
    } catch (e) {
      debugPrint(
        'FCM INITIALIZATION ERROR: $e',
      );
    }
  }

  // ============================================================
  // GET TOKEN
  // ============================================================

  static Future<String?> _getAndPrintToken() async {
    try {
      String? token;

      if (kIsWeb) {
        token = await _messaging.getToken(
          vapidKey: _webVapidKey,
        );
      } else {
        token = await _messaging.getToken();
      }

      debugPrint(
        'FCM TOKEN: $token',
      );

      return token;
    } catch (e) {
      debugPrint(
        'FCM GET TOKEN ERROR: $e',
      );

      return null;
    }
  }

  // ============================================================
  // SAVE TOKEN
  // ============================================================

  static Future<void> saveToken({
    required String userId,
  }) async {
    if (userId.isEmpty) {
      return;
    }

    _currentUserId = userId;

    try {
      final String? token =
          await _getAndPrintToken();

      if (token == null || token.isEmpty) {
        debugPrint(
          'FCM TOKEN IS EMPTY',
        );
        return;
      }

      await _saveToken(
        userId: userId,
        token: token,
      );
    } catch (e) {
      debugPrint(
        'FCM SAVE TOKEN ERROR: $e',
      );
    }
  }

  // ============================================================
  // SAVE TOKEN TO FIRESTORE
  // ============================================================

  static Future<void> _saveToken({
    required String userId,
    required String token,
  }) async {
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('fcmTokens')
          .doc(token)
          .set({
        'token': token,
        'platform': _platformName(),
        'updatedAt':
            FieldValue.serverTimestamp(),
      });

      debugPrint(
        'FCM TOKEN SAVED FOR USER: $userId',
      );
    } catch (e) {
      debugPrint(
        'FCM FIRESTORE SAVE ERROR: $e',
      );
    }
  }

  // ============================================================
  // PLATFORM
  // ============================================================

  static String _platformName() {
    if (kIsWeb) {
      return 'web';
    }

    if (defaultTargetPlatform ==
        TargetPlatform.android) {
      return 'android';
    }

    if (defaultTargetPlatform ==
        TargetPlatform.iOS) {
      return 'ios';
    }

    return defaultTargetPlatform.name;
  }

  // ============================================================
  // SHOW FOREGROUND NOTIFICATION
  // ============================================================

  static Future<void> _showForegroundNotification(
    RemoteMessage message,
  ) async {
    if (kIsWeb) {
      // Web foreground notification will be handled
      // separately through the browser/service worker.
      return;
    }

    final RemoteNotification? notification =
        message.notification;

    if (notification == null) {
      return;
    }

    const AndroidNotificationDetails
        androidDetails =
        AndroidNotificationDetails(
      'ewallet_notifications',
      'E-Wallet Notifications',
      channelDescription:
          'Notifications for E-Wallet transactions and activities.',
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
    );

    const DarwinNotificationDetails
        iosDetails =
        DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const NotificationDetails
        notificationDetails =
        NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

      await _localNotifications.show(
        id: notification.hashCode,
        title: notification.title ?? 'E-Wallet',
        body: notification.body ?? '',
        notificationDetails: notificationDetails,
        payload: message.data.toString(),
      );
  }

  // ============================================================
  // NOTIFICATION TAP
  // ============================================================

  static void _onNotificationTapped(
    NotificationResponse response,
  ) {
    debugPrint(
      'LOCAL NOTIFICATION TAPPED: '
      '${response.payload}',
    );
  }

  static void _handleNotificationTap(
    RemoteMessage message,
  ) {
    final String? type =
        message.data['type'];

    final String? transactionId =
        message.data['transactionId'];

    debugPrint(
      'Notification type: $type',
    );

    debugPrint(
      'Transaction ID: $transactionId',
    );

    // Later we can navigate the user to:
    // Transaction History
    // Transaction Details
    // Receive Money
    // etc.
  }
}