
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SessionService {
  static final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  static String _tokenKey(String uid) =>
      'ewallet_session_token_$uid';

  static String _verifiedKey(String uid) =>
      'ewallet_session_verified_$uid';

  // Generate a unique token for this login session.
  static String _generateToken() {
    final random = Random.secure();

    return List.generate(
      32,
      (_) => random.nextInt(16).toRadixString(16),
    ).join();
  }

  // Call only after login verification has succeeded.
  static Future<void> createSession(String uid) async {
    if (uid.isEmpty) {
      throw ArgumentError('User ID cannot be empty.');
    }

    final prefs = await SharedPreferences.getInstance();
    final token = _generateToken();
        debugPrint('========== SESSION CREATE DEBUG ==========');
    debugPrint('Creating session for UID: $uid');
    debugPrint('New token hash: ${token.hashCode}');

    // Save the new active session to Firestore.
    await _firestore.collection('sessions').doc(uid).set({
      'token': token,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    debugPrint('SESSION CREATE: Firestore write completed');

    // Save this device's token locally for PWA persistence.
    await prefs.setString(_tokenKey(uid), token);
    await prefs.setBool(_verifiedKey(uid), true);
    debugPrint('SESSION CREATE: Local token saved');

  }

  // Check whether this device previously completed login verification.
  static Future<bool> isLocallyVerified(String uid) async {
    final prefs = await SharedPreferences.getInstance();

    return prefs.getBool(_verifiedKey(uid)) ?? false;
  }

  // Get this device's stored session token.
  static Future<String?> getLocalToken(String uid) async {
    final prefs = await SharedPreferences.getInstance();

    return prefs.getString(_tokenKey(uid));
  }

  // Emits false if another login replaces this device's session.
static Stream<bool> watchSession(String uid, String token) {
  return _firestore
      .collection('sessions')
      .doc(uid)
      .snapshots()
      .map((snapshot) {
    final data = snapshot.data();
    final firestoreToken = data?['token'];

    final matches = snapshot.exists &&
        firestoreToken != null &&
        firestoreToken == token;

    debugPrint('========== SESSION WATCH DEBUG ==========');
    debugPrint('Session UID: $uid');
    debugPrint('Document exists: ${snapshot.exists}');
    debugPrint('Firestore token exists: ${firestoreToken != null}');
    debugPrint('Local token hash: ${token.hashCode}');
    debugPrint(
      'Firestore token hash: ${firestoreToken is String ? firestoreToken.hashCode : null}',
    );
    debugPrint('Token matches: $matches');

    return matches;
  });
}

  // Clear local session data when this device signs out.
  static Future<void> clearLocalSession(String uid) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.remove(_tokenKey(uid));
    await prefs.remove(_verifiedKey(uid));
  }
}
