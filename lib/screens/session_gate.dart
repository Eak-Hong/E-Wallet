import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';

import '../services/session_service.dart';
import '../services/user_service.dart';
import '../services/onesignal_web_service.dart';
import '../services/fcm_service.dart';
import 'login_screen.dart';
import 'dashboard_screen.dart';
import '../services/settings_service.dart';
import '../services/language_service.dart';
import 'admin_dashboard_screen.dart';

class SessionGate extends StatefulWidget {
  const SessionGate({super.key});

  @override
  State<SessionGate> createState() => _SessionGateState();
}

class _SessionGateState extends State<SessionGate> {
  late final Future<Widget> _startupScreen;

  @override
  void initState() {
    super.initState();
    _startupScreen = _checkSession();
  }

  Future<Widget> _checkSession() async {
    final auth = FirebaseAuth.instance;
    final user = auth.currentUser;

    if (user == null) {
      return const LoginScreen();
    }

    final uid = user.uid;

    try {
      // Require a session that was created after successful login
      // and, if enabled, successful OTP verification.
      final isVerified =
          await SessionService.isLocallyVerified(uid);
      final localToken =
          await SessionService.getLocalToken(uid);

      if (!isVerified ||
          localToken == null ||
          localToken.isEmpty) {
        await SessionService.clearLocalSession(uid);
        await auth.signOut();
        return const LoginScreen();
      }

      // Verify this device still owns the active session.
      final sessionDoc = await FirebaseFirestore.instance
          .collection('sessions')
          .doc(uid)
          .get();

      final sessionData = sessionDoc.data();
      final activeToken = sessionData?['token'];

      if (!sessionDoc.exists || activeToken != localToken) {
        await SessionService.clearLocalSession(uid);
        await auth.signOut();
        return const LoginScreen();
      }

      // Restore the user's profile information.
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .get();

      if (!userDoc.exists) {
        await SessionService.clearLocalSession(uid);
        await auth.signOut();
        return const LoginScreen();
      }

      final data = userDoc.data() ?? <String, dynamic>{};

      UserService.currentUserId = uid;
      UserService.currentUserName =
          (data['fullName'] ?? '').toString();
      UserService.currentUserEmail =
          (data['email'] ?? user.email ?? '').toString();
      UserService.currentUserPhone =
          (data['phone'] ?? '').toString();
      UserService.currentUserPassword = '';
      await SettingsService.loadUserSettings(uid);
      await LanguageService.loadUserLanguage(uid);
      // Restore the notification identity for this signed-in user.
      try {
        if (kIsWeb) {
          await OneSignalWebService.login(uid);
        } else {
          OneSignal.login(uid);
        }
      } catch (e) {
        debugPrint('OneSignal restore skipped: $e');
      }

      try {
        await FcmService.saveToken(userId: uid);
      } catch (e) {
        debugPrint('FCM token restore skipped: $e');
      }

      // Restore the correct dashboard based on the Firebase admin claim.
        final tokenResult = await user.getIdTokenResult(true);
        final isAdmin = tokenResult.claims?['admin'] == true;

        if (isAdmin) {
          debugPrint('Session restored: admin dashboard');
          return const AdminDashboardScreen();
        }

        debugPrint('Session restored: user dashboard');
        return const DashboardScreen();
    } catch (e) {
      debugPrint('Session restoration failed: $e');

      // Fail closed if the session cannot be verified.
      await SessionService.clearLocalSession(uid);
      await auth.signOut();
      return const LoginScreen();
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Widget>(
      future: _startupScreen,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        return snapshot.data ?? const LoginScreen();
      },
    );
  }
}