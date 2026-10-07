import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

class WalletService {
  static final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  // ============================================================
  // GET BALANCE
  // ============================================================

  static Future<double> getBalance(
    String userId,
  ) async {
    if (userId.isEmpty) {
      return 0.0;
    }

    try {
      final DocumentSnapshot<Map<String, dynamic>> walletDoc =
          await _firestore
              .collection('wallets')
              .doc(userId)
              .get();

      if (!walletDoc.exists || walletDoc.data() == null) {
        return 0.0;
      }

      final data = walletDoc.data()!;

      return (data['balance'] as num?)?.toDouble() ?? 0.0;
    } catch (e) {
      print('GET BALANCE ERROR: $e');
      return 0.0;
    }
  }

  // ============================= ===============================
  // GENERATE WALLET ID
  // Format: EW-123456
  // ============================================================

  static Future<String> _generateWalletId() async {
    final random = Random();

    while (true) {
      final int number =
          100000 + random.nextInt(900000);

      final String walletId = 'EW-$number';

      final existing = await _firestore
          .collection('wallets')
          .where(
            'walletId',
            isEqualTo: walletId,
          )
          .limit(1)
          .get();

      if (existing.docs.isEmpty) {
        return walletId;
      }
    }
  }

  // ============================================================
  // GET WALLET ID
  // ============================================================

  static Future<String> getWalletId(
    String userId,
  ) async {
    if (userId.isEmpty) {
      return '';
    }

    try {
      final DocumentReference<Map<String, dynamic>> walletRef =
          _firestore
              .collection('wallets')
              .doc(userId);

      final DocumentSnapshot<Map<String, dynamic>> walletDoc =
          await walletRef.get();

      final data = walletDoc.data();

      // Existing wallet ID
      if (data != null &&
          data['walletId'] != null &&
          data['walletId'].toString().isNotEmpty) {
        return data['walletId'].toString();
      }

      // Create new wallet ID
      final String walletId =
          await _generateWalletId();

      await walletRef.set(
        {
          'walletId': walletId,
        },
        SetOptions(merge: true),
      );

      return walletId;
    } catch (e) {
      print('GET WALLET ID ERROR: $e');
      return '';
    }
  }

  // ============================================================
  // ADD MONEY
  // ============================================================

  static Future<bool> addMoney(
    String userId,
    double amount,
  ) async {
    if (userId.isEmpty || amount <= 0) {
      return false;
    }

    try {
      final DocumentReference<Map<String, dynamic>> walletRef =
          _firestore
              .collection('wallets')
              .doc(userId);

      await _firestore.runTransaction(
        (transaction) async {
          final walletSnapshot =
              await transaction.get(walletRef);

          double currentBalance = 0.0;

          if (walletSnapshot.exists &&
              walletSnapshot.data() != null) {
            currentBalance =
                (walletSnapshot.data()!['balance'] as num?)
                        ?.toDouble() ??
                    0.0;
          }

          transaction.set(
            walletRef,
            {
              'balance': currentBalance + amount,
              'currency': 'USD',
              'updatedAt':
                  FieldValue.serverTimestamp(),
            },
            SetOptions(merge: true),
          );
        },
      );

      return true;
    } catch (e) {
      print('ADD MONEY ERROR: $e');
      return false;
    }
  }

  // ============================================================
  // SEND MONEY
  // ============================================================

  static Future<bool> sendMoney(
    String senderId,
    String receiverId,
    double amount,
  ) async {
    if (senderId.isEmpty ||
        receiverId.isEmpty ||
        amount <= 0) {
      return false;
    }

    if (senderId == receiverId) {
      return false;
    }

    try {
      final DocumentReference<Map<String, dynamic>> senderWallet =
          _firestore
              .collection('wallets')
              .doc(senderId);

      final DocumentReference<Map<String, dynamic>> receiverWallet =
          _firestore
              .collection('wallets')
              .doc(receiverId);

      final bool success =
          await _firestore.runTransaction<bool>(
        (transaction) async {
          final senderSnapshot =
              await transaction.get(
            senderWallet,
          );

          final receiverSnapshot =
              await transaction.get(
            receiverWallet,
          );

          if (!senderSnapshot.exists ||
              !receiverSnapshot.exists) {
            return false;
          }

          final double senderBalance =
              (senderSnapshot.data()?['balance']
                          as num?)
                      ?.toDouble() ??
                  0.0;

          final double receiverBalance =
              (receiverSnapshot.data()?['balance']
                          as num?)
                      ?.toDouble() ??
                  0.0;

          // Not enough money
          if (senderBalance < amount) {
            return false;
          }

          // Remove money from sender
          transaction.update(
            senderWallet,
            {
              'balance':
                  senderBalance - amount,
              'updatedAt':
                  FieldValue.serverTimestamp(),
            },
          );

          // Add money to receiver
          transaction.update(
            receiverWallet,
            {
              'balance':
                  receiverBalance + amount,
              'updatedAt':
                  FieldValue.serverTimestamp(),
            },
          );

          return true;
        },
      );

      return success;
    } catch (e) {
      print('SEND MONEY ERROR: $e');
      return false;
    }
  }

  // ============================================================
  // WITHDRAW MONEY
  // ============================================================

  static Future<bool> withdrawMoney(
    String userId,
    double amount,
  ) async {
    if (userId.isEmpty || amount <= 0) {
      return false;
    }

    try {
      final DocumentReference<Map<String, dynamic>> walletRef =
          _firestore
              .collection('wallets')
              .doc(userId);

      final bool success =
          await _firestore.runTransaction<bool>(
        (transaction) async {
          final walletSnapshot =
              await transaction.get(walletRef);

          if (!walletSnapshot.exists ||
              walletSnapshot.data() == null) {
            return false;
          }

          final double currentBalance =
              (walletSnapshot.data()!['balance']
                          as num?)
                      ?.toDouble() ??
                  0.0;

          // Not enough money
          if (currentBalance < amount) {
            return false;
          }

          // Remove money from wallet
          transaction.update(
            walletRef,
            {
              'balance':
                  currentBalance - amount,
              'updatedAt':
                  FieldValue.serverTimestamp(),
            },
          );

          return true;
        },
      );

      return success;
    } catch (e) {
      print('WITHDRAW MONEY ERROR: $e');
      return false;
    }
  }

  // ============================================================
  // CREATE WALLET
  // ============================================================

  static Future<void> createWallet(
    String userId,
  ) async {
    if (userId.isEmpty) {
      return;
    }

    try {
      final DocumentReference<Map<String, dynamic>> walletRef =
          _firestore
              .collection('wallets')
              .doc(userId);

      final DocumentSnapshot<Map<String, dynamic>> walletDoc =
          await walletRef.get();

      final data = walletDoc.data();

      // Keep existing wallet ID
      if (data != null &&
          data['walletId'] != null &&
          data['walletId'].toString().isNotEmpty) {
        return;
      }

      final String walletId =
          await _generateWalletId();

      await walletRef.set(
        {
          'walletId': walletId,
          'balance': data?['balance'] ?? 0.0,
          'currency': data?['currency'] ?? 'USD',
          'updatedAt':
              FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    } catch (e) {
      print('CREATE WALLET ERROR: $e');
    }
  }
}