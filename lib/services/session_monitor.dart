
import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';

import 'session_service.dart';
import 'onesignal_web_service.dart';
import 'user_service.dart';

class SessionMonitor {
  static StreamSubscription<bool>? _subscription;
  static bool _handlingLogout = false;

  static Future<void> start({
    required String userId,
    required String token,
    required VoidCallback onSessionReplaced,
  }) async {
    await stop();

    debugPrint('SESSION MONITOR: Starting');
    debugPrint('SESSION MONITOR: User ID = $userId');

    _subscription = SessionService
        .watchSession(userId, token)
        .listen(
      (isCurrentSession) async {
        debugPrint(
          'SESSION UPDATE: user=$userId, '
          'isCurrentSession=$isCurrentSession',
        );

        if (isCurrentSession || _handlingLogout) {
          return;
        }

        _handlingLogout = true;

        try {
          debugPrint('SESSION REPLACED: Logging out');

          await _subscription?.cancel();
          _subscription = null;

          try {
            if (kIsWeb) {
              await OneSignalWebService.logout();
            } else {
              OneSignal.logout();
            }
          } catch (e) {
            debugPrint('OneSignal detach error: $e');
          }

          await FirebaseAuth.instance.signOut();

          UserService.currentUserId = '';
          UserService.currentUserName = '';
          UserService.currentUserEmail = '';
          UserService.currentUserPhone = '';
          UserService.currentUserPassword = '';

          debugPrint('SESSION REPLACED: Firebase signed out');

          onSessionReplaced();
        } catch (e, stackTrace) {
          debugPrint('SESSION LOGOUT ERROR: $e');
          debugPrintStack(stackTrace: stackTrace);
        } finally {
          _handlingLogout = false;
        }
      },
      onError: (Object error, StackTrace stackTrace) {
        debugPrint('SESSION MONITOR ERROR: $error');
        debugPrintStack(stackTrace: stackTrace);
      },
      onDone: () {
        debugPrint('SESSION MONITOR: Stream closed');
      },
    );
  }

  static Future<void> stop() async {
    debugPrint('SESSION MONITOR: Stopping');

    await _subscription?.cancel();
    _subscription = null;
    _handlingLogout = false;
  }
}
