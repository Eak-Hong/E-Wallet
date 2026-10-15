
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

class WalletService {
  static final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  static const double minimumAmount = 1.0;
  static const double maximumTransactionAmount = 50000.0;
  static const double dailyLimit = 50000.0;

  static const Duration _cambodiaOffset = Duration(hours: 7);

  // ============================================================
  // CAMBODIA DATE HELPERS
  // ============================================================

  static DateTime _cambodiaNow() {
    return DateTime.now().toUtc().add(_cambodiaOffset);
  }

  static String _todayKey() {
    final DateTime now = _cambodiaNow();

    final String month =
        now.month.toString().padLeft(2, '0');
    final String day =
        now.day.toString().padLeft(2, '0');

    return '${now.year}-$month-$day';
  }

  static DateTime _todayStartUtc() {
    final DateTime now = _cambodiaNow();

    return DateTime.utc(
      now.year,
      now.month,
      now.day,
    ).subtract(_cambodiaOffset);
  }

  static DateTime _tomorrowStartUtc() {
    return _todayStartUtc().add(
      const Duration(days: 1),
    );
  }

  static bool _validAmount(double amount) {
    return amount >= minimumAmount &&
        amount <= maximumTransactionAmount;
  }

  // ============================================================
  // GET TODAY'S COMPLETED TOTAL FROM FIRESTORE
  //
  // This also accounts for completed transactions that existed
  // before daily wallet counters were introduced.
  // ============================================================

  static Future<double> _getTodayCompletedTotal({
    required String userId,
    required String operation,
  }) async {
    final QuerySnapshot<Map<String, dynamic>> snapshot =
        await _firestore
            .collection('transactions')
            .where('userId', isEqualTo: userId)
            .where(
              'date',
              isGreaterThanOrEqualTo:
                  Timestamp.fromDate(_todayStartUtc()),
            )
            .where(
              'date',
              isLessThan:
                  Timestamp.fromDate(_tomorrowStartUtc()),
            )
            .get();

    double total = 0.0;

    for (final doc in snapshot.docs) {
      final Map<String, dynamic> data = doc.data();

      final String status =
          (data['status'] ?? '').toString().toLowerCase();

      if (status != 'completed') {
        continue;
      }

      final String title =
          (data['title'] ?? '').toString();
      final String type =
          (data['type'] ?? '').toString().toLowerCase();

      final double amount =
          (data['amount'] as num?)?.toDouble() ?? 0.0;

      bool matches = false;

      switch (operation) {
        case 'transfer':
          matches = type == 'expense' &&
              title.startsWith('Sent to');
          break;

        case 'addMoney':
          matches = type == 'income' &&
              title.startsWith('Add Money');
          break;

        case 'withdraw':
          matches = type == 'expense' &&
              title.startsWith('Withdraw Money');
          break;
      }

      if (matches) {
        total += amount.abs();
      }
    }

    return total;
  }

  // ============================================================
  // GET BALANCE
  // ============================================================

  static Future<double> getBalance(String userId) async {
    if (userId.isEmpty) {
      return 0.0;
    }

    try {
      final walletDoc = await _firestore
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

  // ============================================================
  // GENERATE WALLET ID
  // Format: EW-123456
  // ============================================================

  static Future<String> _generateWalletId() async {
    final random = Random();

    while (true) {
      final int number = 100000 + random.nextInt(900000);
      final String walletId = 'EW-$number';

      final existing = await _firestore
          .collection('wallets')
          .where('walletId', isEqualTo: walletId)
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

  static Future<String> getWalletId(String userId) async {
    if (userId.isEmpty) {
      return '';
    }

    try {
      final walletRef =
          _firestore.collection('wallets').doc(userId);

      final walletDoc = await walletRef.get();
      final data = walletDoc.data();

      if (data != null &&
          data['walletId'] != null &&
          data['walletId'].toString().isNotEmpty) {
        return data['walletId'].toString();
      }

      final String walletId = await _generateWalletId();

      await walletRef.set(
        {'walletId': walletId},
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
    if (userId.isEmpty || !_validAmount(amount)) {
      return false;
    }

    try {
      final double historyTotal =
          await _getTodayCompletedTotal(
        userId: userId,
        operation: 'addMoney',
      );

      final walletRef =
          _firestore.collection('wallets').doc(userId);

      final String today = _todayKey();

      return await _firestore.runTransaction<bool>(
        (transaction) async {
          final snapshot = await transaction.get(walletRef);

          final Map<String, dynamic> data =
              snapshot.data() ?? {};

          final double currentBalance =
              (data['balance'] as num?)?.toDouble() ?? 0.0;

          final double storedTotal =
              data['addMoneyDailyDate'] == today
                  ? (data['addMoneyDailyTotal'] as num?)
                          ?.toDouble() ??
                      0.0
                  : 0.0;

          final double todayTotal =
              storedTotal > historyTotal
                  ? storedTotal
                  : historyTotal;

          if (todayTotal + amount > dailyLimit) {
            return false;
          }

          transaction.set(
            walletRef,
            {
              'balance': currentBalance + amount,
              'currency': 'USD',
              'addMoneyDailyDate': today,
              'addMoneyDailyTotal': todayTotal + amount,
              'updatedAt': FieldValue.serverTimestamp(),
            },
            SetOptions(merge: true),
          );

          return true;
        },
      );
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
        !_validAmount(amount) ||
        senderId == receiverId) {
      return false;
    }

    try {
      final double historyTotal =
          await _getTodayCompletedTotal(
        userId: senderId,
        operation: 'transfer',
      );

      final senderWallet =
          _firestore.collection('wallets').doc(senderId);

      final receiverWallet =
          _firestore.collection('wallets').doc(receiverId);

      final String today = _todayKey();

      return await _firestore.runTransaction<bool>(
        (transaction) async {
          final senderSnapshot =
              await transaction.get(senderWallet);

          final receiverSnapshot =
              await transaction.get(receiverWallet);

          if (!senderSnapshot.exists ||
              !receiverSnapshot.exists) {
            return false;
          }

          final Map<String, dynamic> senderData =
              senderSnapshot.data() ?? {};

          final Map<String, dynamic> receiverData =
              receiverSnapshot.data() ?? {};

          final double senderBalance =
              (senderData['balance'] as num?)?.toDouble() ??
                  0.0;

          final double receiverBalance =
              (receiverData['balance'] as num?)?.toDouble() ??
                  0.0;

          final double storedTotal =
              senderData['transferDailyDate'] == today
                  ? (senderData['transferDailyTotal'] as num?)
                          ?.toDouble() ??
                      0.0
                  : 0.0;

          final double todayTotal =
              storedTotal > historyTotal
                  ? storedTotal
                  : historyTotal;

          if (senderBalance < amount) {
            return false;
          }

          if (todayTotal + amount > dailyLimit) {
            return false;
          }

          transaction.update(
            senderWallet,
            {
              'balance': senderBalance - amount,
              'transferDailyDate': today,
              'transferDailyTotal': todayTotal + amount,
              'updatedAt': FieldValue.serverTimestamp(),
            },
          );

          transaction.update(
            receiverWallet,
            {
              'balance': receiverBalance + amount,
              'updatedAt': FieldValue.serverTimestamp(),
            },
          );

          return true;
        },
      );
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
    if (userId.isEmpty || !_validAmount(amount)) {
      return false;
    }

    try {
      final double historyTotal =
          await _getTodayCompletedTotal(
        userId: userId,
        operation: 'withdraw',
      );

      final walletRef =
          _firestore.collection('wallets').doc(userId);

      final String today = _todayKey();

      return await _firestore.runTransaction<bool>(
        (transaction) async {
          final snapshot = await transaction.get(walletRef);

          if (!snapshot.exists || snapshot.data() == null) {
            return false;
          }

          final Map<String, dynamic> data = snapshot.data()!;

          final double currentBalance =
              (data['balance'] as num?)?.toDouble() ?? 0.0;

          final double storedTotal =
              data['withdrawDailyDate'] == today
                  ? (data['withdrawDailyTotal'] as num?)
                          ?.toDouble() ??
                      0.0
                  : 0.0;

          final double todayTotal =
              storedTotal > historyTotal
                  ? storedTotal
                  : historyTotal;

          if (currentBalance < amount) {
            return false;
          }

          if (todayTotal + amount > dailyLimit) {
            return false;
          }

          transaction.update(
            walletRef,
            {
              'balance': currentBalance - amount,
              'withdrawDailyDate': today,
              'withdrawDailyTotal': todayTotal + amount,
              'updatedAt': FieldValue.serverTimestamp(),
            },
          );

          return true;
        },
      );
    } catch (e) {
      print('WITHDRAW MONEY ERROR: $e');
      return false;
    }
  }

  // ============================================================
  // CREATE WALLET
  // ============================================================

  static Future<void> createWallet(String userId) async {
    if (userId.isEmpty) {
      return;
    }

    try {
      final walletRef =
          _firestore.collection('wallets').doc(userId);

      final walletDoc = await walletRef.get();
      final data = walletDoc.data();

      if (data != null &&
          data['walletId'] != null &&
          data['walletId'].toString().isNotEmpty) {
        return;
      }

      final String walletId = await _generateWalletId();

      await walletRef.set(
        {
          'walletId': walletId,
          'balance': data?['balance'] ?? 0.0,
          'currency': data?['currency'] ?? 'USD',
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    } catch (e) {
      print('CREATE WALLET ERROR: $e');
    }
  }
}