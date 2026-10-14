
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

    _subscription = SessionService
        .watchSession(userId, token)
        .listen(
      (isCurrentSession) async {
        if (!isCurrentSession && !_handlingLogout) {
          _handlingLogout = true;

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

          onSessionReplaced();

          _handlingLogout = false;
        }
      },
      onError: (Object error) {
        debugPrint('Session monitor error: $error');
      },
    );
  }

  static Future<void> stop() async {
    await _subscription?.cancel();
    _subscription = null;
    _handlingLogout = false;
  }
}
