import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

class LanguageService {
  // ============================================================
  // FIRESTORE
  // ============================================================

  static final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  // ============================================================
  // LANGUAGE FOR EACH USER
  // ============================================================

  static final Map<String, String> userLanguages = {};

  // ============================================================
  // DEFAULT LANGUAGE
  // ============================================================

  static String defaultLanguage = 'English';

  // ============================================================
  // TEMPORARY LANGUAGE BEFORE LOGIN
  // ============================================================

  static String? preLoginLanguage;

  // ============================================================
  // LANGUAGE NOTIFIER
  // ============================================================

  static final ValueNotifier<String> languageNotifier =
      ValueNotifier<String>('English');

  // ============================================================
  // GET CURRENT LANGUAGE FOR USER
  // ============================================================

  static String getLanguage(String userId) {
    return userLanguages[userId] ?? defaultLanguage;
  }

  // ============================================================
  // SET LANGUAGE FOR LOGGED-IN USER
  // ============================================================

  static Future<void> setLanguage(
    String userId,
    String language,
  ) async {
    if (userId.isEmpty) {
      return;
    }

    userLanguages[userId] = language;

    // Update UI immediately
    languageNotifier.value = language;

    // Save to Firebase
    try {
      await _firestore
          .collection('settings')
          .doc(userId)
          .set(
        {
          'language': language,
        },
        SetOptions(merge: true),
      );
    } catch (e) {
      debugPrint(
        'Error saving language: $e',
      );
    }
  }

  // ============================================================
  // SET LANGUAGE BEFORE LOGIN
  // ============================================================

  static void setDefaultLanguage(
    String language,
  ) {
    defaultLanguage = language;

    preLoginLanguage = language;

    languageNotifier.value = language;
  }

  // ============================================================
  // LOAD USER LANGUAGE AFTER LOGIN
  // ============================================================

  static Future<void> loadUserLanguage(
    String userId,
  ) async {
    if (userId.isEmpty) {
      return;
    }

    // ----------------------------------------------------------
    // 1. Load from Firebase
    // ----------------------------------------------------------

    try {
      final doc = await _firestore
          .collection('settings')
          .doc(userId)
          .get();

      if (doc.exists && doc.data() != null) {
        final data = doc.data()!;

        final firebaseLanguage =
            data['language']?.toString();

        if (firebaseLanguage != null &&
            firebaseLanguage.isNotEmpty) {
          userLanguages[userId] =
              firebaseLanguage;

          languageNotifier.value =
              firebaseLanguage;

          return;
        }
      }
    } catch (e) {
      debugPrint(
        'Error loading language: $e',
      );
    }

    // ----------------------------------------------------------
    // 2. Pre-login language
    // ----------------------------------------------------------

    if (preLoginLanguage != null) {
      final language = preLoginLanguage!;

      userLanguages[userId] = language;

      languageNotifier.value = language;

      // Save pre-login choice to Firebase
      try {
        await _firestore
            .collection('settings')
            .doc(userId)
            .set(
          {
            'language': language,
          },
          SetOptions(merge: true),
        );
      } catch (e) {
        debugPrint(
          'Error saving pre-login language: $e',
        );
      }

      preLoginLanguage = null;

      return;
    }

    // ----------------------------------------------------------
    // 3. Existing in-memory language
    // ----------------------------------------------------------

    final userLanguage =
        userLanguages[userId];

    if (userLanguage != null) {
      languageNotifier.value =
          userLanguage;
      return;
    }

    // ----------------------------------------------------------
    // 4. Default language
    // ----------------------------------------------------------

    languageNotifier.value =
        defaultLanguage;
  }

  // ============================================================
  // RESET AFTER LOGOUT
  // ============================================================

  static void resetAfterLogout() {
    preLoginLanguage = null;

    languageNotifier.value =
        defaultLanguage;
  }
}