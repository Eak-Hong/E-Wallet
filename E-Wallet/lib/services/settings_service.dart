import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsService {
  static final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  static final Map<String, bool> notificationsEnabled = {};
  static final Map<String, bool> darkModeEnabled = {};
  static final Map<String, bool> transferVerificationEnabled = {};
  static final Map<String, bool> balanceVisible = {};
  static final Map<String, bool> twoFactorEnabled = {};

  static final ValueNotifier<bool> darkModeNotifier =
      ValueNotifier<bool>(false);

  static const String _darkModeKey = 'dark_mode';
  static const String _transferVerificationKey =
      'transfer_verification';
  static const String _balanceVisibilityKey =
      'balance_visibility';

  // ============================================================
  // NOTIFICATIONS
  // ============================================================

  static bool areNotificationsEnabled(String userId) {
    return notificationsEnabled[userId] ?? true;
  }

  static Future<void> setNotificationsEnabled(
    String userId,
    bool enabled,
  ) async {
    if (userId.isEmpty) return;

    notificationsEnabled[userId] = enabled;

    try {
      await _firestore
          .collection('settings')
          .doc(userId)
          .set(
        {
          'notificationsEnabled': enabled,
        },
        SetOptions(merge: true),
      );
    } catch (e) {
      debugPrint(
        'Error saving notification setting: $e',
      );
    }
  }

  // ============================================================
  // DARK MODE
  // ============================================================

  static bool isDarkModeEnabled(String userId) {
    return darkModeEnabled[userId] ?? false;
  }

  static Future<void> setDarkModeEnabled(
    String userId,
    bool enabled,
  ) async {
    if (userId.isEmpty) return;

    darkModeEnabled[userId] = enabled;
    darkModeNotifier.value = enabled;

    // Local backup
    final prefs =
        await SharedPreferences.getInstance();

    await prefs.setBool(
      '${_darkModeKey}_$userId',
      enabled,
    );

    // Firebase
    try {
      await _firestore
          .collection('settings')
          .doc(userId)
          .set(
        {
          'darkMode': enabled,
        },
        SetOptions(merge: true),
      );
    } catch (e) {
      debugPrint(
        'Error saving dark mode: $e',
      );
    }
  }

  // ============================================================
  // TRANSFER VERIFICATION
  // ============================================================

  static bool isTransferVerificationEnabled(
    String userId,
  ) {
    return transferVerificationEnabled[userId] ?? true;
  }

  static Future<void>
      setTransferVerificationEnabled(
    String userId,
    bool enabled,
  ) async {
    if (userId.isEmpty) return;

    transferVerificationEnabled[userId] =
        enabled;

    final prefs =
        await SharedPreferences.getInstance();

    await prefs.setBool(
      '${_transferVerificationKey}_$userId',
      enabled,
    );

    try {
      await _firestore
          .collection('settings')
          .doc(userId)
          .set(
        {
          'transferVerification': enabled,
        },
        SetOptions(merge: true),
      );
    } catch (e) {
      debugPrint(
        'Error saving transfer verification: $e',
      );
    }
  }

  // ============================================================
  // BALANCE VISIBILITY
  // ============================================================

  static bool isBalanceVisible(String userId) {
    return balanceVisible[userId] ?? true;
  }

  static Future<void> setBalanceVisible(
    String userId,
    bool visible,
  ) async {
    if (userId.isEmpty) return;

    balanceVisible[userId] = visible;

    final prefs =
        await SharedPreferences.getInstance();

    await prefs.setBool(
      '${_balanceVisibilityKey}_$userId',
      visible,
    );

    try {
      await _firestore
          .collection('settings')
          .doc(userId)
          .set(
        {
          'balanceVisible': visible,
        },
        SetOptions(merge: true),
      );
    } catch (e) {
      debugPrint(
        'Error saving balance visibility: $e',
      );
    }
  }

      // ============================================================
      // TWO-FACTOR AUTHENTICATION
      // ============================================================

      static bool isTwoFactorEnabled(String userId) {
        return twoFactorEnabled[userId] ?? false;
      }

      static Future<void> setTwoFactorEnabled(
        String userId,
        bool enabled,
      ) async {
        if (userId.isEmpty) return;

        twoFactorEnabled[userId] = enabled;

        try {
          await _firestore
              .collection('settings')
              .doc(userId)
              .set(
            {
              'twoFactorEnabled': enabled,
            },
            SetOptions(merge: true),
          );
        } catch (e) {
          debugPrint(
            'Error saving two-factor authentication setting: $e',
          );
        }
      }

  // ============================================================
  // LOAD USER SETTINGS
  // ============================================================

  static Future<void> loadUserSettings(
    String userId,
  ) async {
    if (userId.isEmpty) return;

    final prefs =
        await SharedPreferences.getInstance();

    // ------------------------------------------------------------
    // Local defaults
    // ------------------------------------------------------------

    bool isDark = prefs.getBool(
          '${_darkModeKey}_$userId',
        ) ??
        false;

    bool transferVerification =
        prefs.getBool(
              '${_transferVerificationKey}_$userId',
            ) ??
            true;

    bool isBalanceVisible =
        prefs.getBool(
              '${_balanceVisibilityKey}_$userId',
            ) ??
            true;

    bool notifications =
        notificationsEnabled[userId] ?? true;

    bool isTwoFactorEnabled =
        twoFactorEnabled[userId] ?? false;

    // ------------------------------------------------------------
    // Firebase
    // ------------------------------------------------------------

    try {
      final doc = await _firestore
          .collection('settings')
          .doc(userId)
          .get();

      if (doc.exists && doc.data() != null) {
        final data = doc.data()!;

        if (data['twoFactorEnabled'] is bool) {
          isTwoFactorEnabled =
              data['twoFactorEnabled'] as bool;
        }

        if (data['darkMode'] is bool) {
          isDark = data['darkMode'] as bool;
        }

        if (data['transferVerification'] is bool) {
          transferVerification =
              data['transferVerification'] as bool;
        }

        if (data['balanceVisible'] is bool) {
          isBalanceVisible =
              data['balanceVisible'] as bool;
        }

        if (data['notificationsEnabled'] is bool) {
          notifications =
              data['notificationsEnabled'] as bool;
        }
      }
    } catch (e) {
      debugPrint(
        'Error loading user settings: $e',
      );
    }

    // ------------------------------------------------------------
    // Save loaded values locally too
    // ------------------------------------------------------------

    darkModeEnabled[userId] = isDark;
    darkModeNotifier.value = isDark;

    transferVerificationEnabled[userId] =
        transferVerification;

    balanceVisible[userId] =
        isBalanceVisible;

    notificationsEnabled[userId] =
        notifications;

    twoFactorEnabled[userId] =
        isTwoFactorEnabled;

    await prefs.setBool(
      '${_darkModeKey}_$userId',
      isDark,
    );

    await prefs.setBool(
      '${_transferVerificationKey}_$userId',
      transferVerification,
    );

    await prefs.setBool(
      '${_balanceVisibilityKey}_$userId',
      isBalanceVisible,
    );
  }
}