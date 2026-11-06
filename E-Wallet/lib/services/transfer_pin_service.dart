import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';

class TransferPinService {
  static final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  // ============================================================
  // HASH PIN
  // ============================================================

  static String _hashPin(String pin) {
    final bytes = utf8.encode(pin);
    final digest = sha256.convert(bytes);

    return digest.toString();
  }

  // ============================================================
  // SAVE TRANSFER PIN
  // ============================================================

  static Future<bool> setTransferPin({
    required String userId,
    required String pin,
  }) async {
    if (userId.isEmpty || pin.length != 6) {
      return false;
    }

    try {
      final String pinHash = _hashPin(pin);

      await _firestore
          .collection('users')
          .doc(userId)
          .update({
        'transferPinHash': pinHash,
        'transferPinSet': true,
        'transferPinUpdatedAt':
            FieldValue.serverTimestamp(),
      });

      return true;
    } catch (e) {
      print('SET TRANSFER PIN ERROR: $e');
      return false;
    }
  }

  // ============================================================
  // VERIFY TRANSFER PIN
  // ============================================================

  static Future<bool> verifyTransferPin({
    required String userId,
    required String pin,
  }) async {
    if (userId.isEmpty || pin.length != 6) {
      return false;
    }

    try {
      final DocumentSnapshot<Map<String, dynamic>> userDoc =
          await _firestore
              .collection('users')
              .doc(userId)
              .get();

      if (!userDoc.exists || userDoc.data() == null) {
        return false;
      }

      final data = userDoc.data()!;

      final String? storedHash =
          data['transferPinHash'] as String?;

      if (storedHash == null || storedHash.isEmpty) {
        return false;
      }

      final String enteredHash = _hashPin(pin);

      return enteredHash == storedHash;
    } catch (e) {
      print('VERIFY TRANSFER PIN ERROR: $e');
      return false;
    }
  }

  // ============================================================
  // CHECK WHETHER PIN HAS BEEN SET
  // ============================================================

  static Future<bool> hasTransferPin(
    String userId,
  ) async {
    if (userId.isEmpty) {
      return false;
    }

    try {
      final DocumentSnapshot<Map<String, dynamic>> userDoc =
          await _firestore
              .collection('users')
              .doc(userId)
              .get();

      if (!userDoc.exists || userDoc.data() == null) {
        return false;
      }

      return userDoc.data()?['transferPinSet'] == true;
    } catch (e) {
      print('CHECK TRANSFER PIN ERROR: $e');
      return false;
    }
  }
}