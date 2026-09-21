import 'package:cloud_firestore/cloud_firestore.dart';

class AccountService {
  static final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  // ============================================================
  // FIND ACCOUNT BY ACCOUNT NUMBER
  // ============================================================

  static Future<Map<String, String>?> findAccount(
    String accountNumber,
  ) async {
    final input = accountNumber.trim();

    if (input.isEmpty) {
      return null;
    }

    try {
      final query = await _firestore
          .collection('users')
          .where(
            'accountNumber',
            isEqualTo: input,
          )
          .limit(1)
          .get();

      if (query.docs.isEmpty) {
        return null;
      }

      final doc = query.docs.first;
      final data = doc.data();

      return {
        'accountNumber':
            data['accountNumber']?.toString() ?? '',
        'userId': doc.id,
        'name':
            data['fullName']?.toString() ?? '',
        'email':
            data['email']?.toString() ?? '',
        'phone':
            data['phone']?.toString() ?? '',
      };
    } catch (e) {
      return null;
    }
  }

  // ============================================================
  // FIND ACCOUNT BY USER ID
  // ============================================================

  static Future<Map<String, String>?> findAccountByUserId(
    String userId,
  ) async {
    final input = userId.trim();

    if (input.isEmpty) {
      return null;
    }

    try {
      final doc = await _firestore
          .collection('users')
          .doc(input)
          .get();

      if (!doc.exists || doc.data() == null) {
        return null;
      }

      final data = doc.data()!;

      return {
        'accountNumber':
            data['accountNumber']?.toString() ?? '',
        'userId': doc.id,
        'name':
            data['fullName']?.toString() ?? '',
        'email':
            data['email']?.toString() ?? '',
        'phone':
            data['phone']?.toString() ?? '',
      };
    } catch (e) {
      return null;
    }
  }

  // ============================================================
  // FIND ACCOUNT BY EMAIL
  // ============================================================

  static Future<Map<String, String>?> findAccountByEmail(
    String email,
  ) async {
    final input = email.trim().toLowerCase();

    if (input.isEmpty) {
      return null;
    }

    try {
      final query = await _firestore
          .collection('users')
          .where(
            'email',
            isEqualTo: input,
          )
          .limit(1)
          .get();

      if (query.docs.isEmpty) {
        return null;
      }

      final doc = query.docs.first;
      final data = doc.data();

      return {
        'accountNumber':
            data['accountNumber']?.toString() ?? '',
        'userId': doc.id,
        'name':
            data['fullName']?.toString() ?? '',
        'email':
            data['email']?.toString() ?? '',
        'phone':
            data['phone']?.toString() ?? '',
      };
    } catch (e) {
      return null;
    }
  }

  // ============================================================
  // GET ALL ACCOUNTS
  // ============================================================

  static Future<List<Map<String, String>>> getAccounts() async {
    try {
      final snapshot =
          await _firestore.collection('users').get();

      return snapshot.docs.map((doc) {
        final data = doc.data();

        return {
          'accountNumber':
              data['accountNumber']?.toString() ?? '',
          'userId': doc.id,
          'name':
              data['fullName']?.toString() ?? '',
          'email':
              data['email']?.toString() ?? '',
          'phone':
              data['phone']?.toString() ?? '',
        };
      }).toList();
    } catch (e) {
      return [];
    }
  }
}