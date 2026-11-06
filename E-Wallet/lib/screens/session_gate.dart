import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'admin_dashboard_screen.dart';
import 'dashboard_screen.dart';
import 'login_screen.dart';

import '../services/session_service.dart';
import '../services/user_service.dart';
import '../services/onesignal_web_service.dart';
import '../services/settings_service.dart';
import '../services/language_service.dart';

import 'package:onesignal_flutter/onesignal_flutter.dart';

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
    _startupScreen = _checkSession().timeout(
      const Duration(seconds: 20),
      onTimeout: () => const SessionCheckErrorScreen(),
    );
  }

  Future<Widget> _checkSession() async {
    final auth = FirebaseAuth.instance;
    final user = auth.currentUser;

    if (user == null) {
      return const LoginScreen();
    }

    final uid = user.uid;

    try {
      // 1. Verify the local session.
      final isVerified = await SessionService.isLocallyVerified(uid);

      final localToken = await SessionService.getLocalToken(uid);

      if (!isVerified || localToken == null || localToken.isEmpty) {
        await SessionService.clearLocalSession(uid);
        try {
          if (kIsWeb) {
            await OneSignalWebService.logout();
          } else {
            OneSignal.logout();
          }
        } catch (e) {
          debugPrint('OneSignal logout skipped: $e');
        }
        await auth.signOut();
        return const LoginScreen();
      }

      // 2. Verify that this device owns the active session.
      final sessionDoc = await FirebaseFirestore.instance
          .collection('sessions')
          .doc(uid)
          .get();

      final sessionData = sessionDoc.data();
      final activeToken = sessionData?['token'];

      if (!sessionDoc.exists || activeToken != localToken) {
        await SessionService.clearLocalSession(uid);
        try {
          if (kIsWeb) {
            await OneSignalWebService.logout();
          } else {
            OneSignal.logout();
          }
        } catch (e) {
          debugPrint('OneSignal logout skipped: $e');
        }
        await auth.signOut();
        return const LoginScreen();
      }

      // 3. Restore the user's profile.
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .get();

      if (!userDoc.exists) {
        await SessionService.clearLocalSession(uid);
        try {
          if (kIsWeb) {
            await OneSignalWebService.logout();
          } else {
            OneSignal.logout();
          }
        } catch (e) {
          debugPrint('OneSignal logout skipped: $e');
        }
        await auth.signOut();
        return const LoginScreen();
      }

      final data = userDoc.data() ?? <String, dynamic>{};

      UserService.currentUserId = uid;
      UserService.currentUserName = (data['fullName'] ?? '').toString();
      UserService.currentUserEmail = (data['email'] ?? user.email ?? '')
          .toString();
      UserService.currentUserPhone = (data['phone'] ?? '').toString();
      UserService.currentUserPassword = '';

      // 4. Restore settings and language.
      await SettingsService.loadUserSettings(uid);
      await LanguageService.loadUserLanguage(uid);

      // 5. Restore notification identity.
      try {
        if (kIsWeb) {
          await OneSignalWebService.login(uid);
        } else {
          OneSignal.login(uid);
        }
      } catch (e) {
        debugPrint('OneSignal restore skipped: $e');
      }

      // 6. Determine whether this user is an admin.
      final tokenResult = await user.getIdTokenResult(true);
      final claims = tokenResult.claims ?? <String, dynamic>{};
      final isAdmin = claims['admin'] == true;

      if (isAdmin) {
        return const AdminDashboardScreen();
      }

      return const DashboardScreen();
    } catch (e, stackTrace) {
      debugPrint('Session restoration failed: $e');
      debugPrintStack(stackTrace: stackTrace);

      // Do not clear a valid session automatically for every
      // temporary error, such as a network interruption.
      return const SessionCheckErrorScreen();
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Widget>(
      future: _startupScreen,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        return snapshot.data ?? const LoginScreen();
      },
    );
  }
}

class SessionCheckErrorScreen extends StatelessWidget {
  const SessionCheckErrorScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.wifi_off, size: 48),
              const SizedBox(height: 16),
              const Text(
                'Unable to verify your session.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              const Text(
                'Check your internet connection and try again.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () {
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute<void>(
                      builder: (_) => const SessionGate(),
                    ),
                    (route) => false,
                  );
                },
                child: const Text('Try Again'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
