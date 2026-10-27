import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'wallet_service.dart';

class TransactionService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static final List<Map<String, dynamic>> transactions = [];

  static CollectionReference<Map<String, dynamic>> _transactionCollection() {
    return _firestore.collection('transactions');
  }

  // ============================================================
  // ADD TRANSACTION
  // ============================================================

  static Future<String?> addTransaction({
    required String userId,
    required String title,
    required double amount,
    required String type,
    String? method,
    String status = 'Completed',
    String? relatedUserId,
    String? bankName,
    String? bankAccountNumber,
  }) async {
    if (userId.isEmpty) {
      return null;
    }

    try {
      final String walletId = await WalletService.getWalletId(userId);

      String relatedWalletId = '';

      if (relatedUserId != null && relatedUserId.isNotEmpty) {
        relatedWalletId = await WalletService.getWalletId(relatedUserId);
      }

      final Map<String, dynamic> transactionData = {
        'userId': userId,
        'walletId': walletId,
        'title': title,
        'amount': amount,
        'type': type,
        'method': method,
        'status': status,
        'date': FieldValue.serverTimestamp(),
      };

      if (relatedUserId != null && relatedUserId.isNotEmpty) {
        transactionData['relatedUserId'] = relatedUserId;
        transactionData['relatedWalletId'] = relatedWalletId;
      }

      if (bankName != null && bankName.isNotEmpty) {
        transactionData['bankName'] = bankName;
      }

      if (bankAccountNumber != null && bankAccountNumber.isNotEmpty) {
        transactionData['bankAccountNumber'] = bankAccountNumber;
      }

      // Use a Firestore-generated ID to avoid timestamp ID collisions.
      final DocumentReference<Map<String, dynamic>> docRef =
          _transactionCollection().doc();

      await docRef.set(transactionData);

      // Add a local copy with a usable DateTime.
      transactions.insert(0, {
        ...transactionData,
        'id': docRef.id,
        'date': DateTime.now(),
      });

      return docRef.id;
    } catch (e, stackTrace) {
      debugPrint('Error adding transaction: $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  // ============================================================
  // CREATE PENDING ADD MONEY REQUEST
  // ============================================================

  static Future<String?> createPendingAddMoneyRequest({
    required String userId,
    required double amount,
    required String method,
    String? bankName,
    String? receiptUrl,
    String? receiptImage,
  }) async {
    if (userId.isEmpty ||
        !amount.isFinite ||
        amount < 1 ||
        amount > 50000 ||
        method.trim().isEmpty) {
      throw ArgumentError('Invalid Add Money request.');
    }

    try {
      final walletId = await WalletService.getWalletId(userId);
      final docRef = _transactionCollection().doc();

      final Map<String, dynamic> requestData = {
        'userId': userId,
        'walletId': walletId,
        'title': 'Add Money via $method',
        'amount': amount,
        'type': 'Income',
        'method': method,
        'status': 'pending',
        'requestType': 'add_money',
        'requestStatus': 'pending',
        'date': FieldValue.serverTimestamp(),
      };

      if (bankName != null && bankName.trim().isNotEmpty) {
        requestData['bankName'] = bankName.trim();
      }

      if (receiptUrl != null && receiptUrl.trim().isNotEmpty) {
        requestData['receiptUrl'] = receiptUrl.trim();
      }

      if (receiptImage != null && receiptImage.trim().isNotEmpty) {
        requestData['receiptImage'] = receiptImage.trim();
      }

      await docRef.set(requestData);

      transactions.insert(0, {
        ...requestData,
        'id': docRef.id,
        'date': DateTime.now(),
      });

      return docRef.id;
    } catch (e, stackTrace) {
      debugPrint('Error creating pending Add Money request: $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  // ============================================================
  // CREATE PENDING WITHDRAW MONEY REQUEST
  // ============================================================

  static Future<String?> createPendingWithdrawRequest({
    required String userId,
    required double amount,
    required String bankName,
    required String bankAccountNumber,
  }) async {
    if (userId.isEmpty ||
        !amount.isFinite ||
        amount < 1 ||
        amount > 50000 ||
        bankName.trim().isEmpty ||
        !RegExp(r'^\d{8,20}$').hasMatch(bankAccountNumber.trim())) {
      throw ArgumentError('Invalid withdrawal request.');
    }

    try {
      final String walletId = await WalletService.getWalletId(userId);

      if (walletId.isEmpty) {
        throw StateError('Wallet ID not found.');
      }

      final walletRef = _firestore.collection('wallets').doc(userId);
      final docRef = _transactionCollection().doc();

      // Cambodia local date (UTC+7).
      final DateTime cambodiaNow = DateTime.now().toUtc().add(
        const Duration(hours: 7),
      );

      final String today =
          '${cambodiaNow.year}-'
          '${cambodiaNow.month.toString().padLeft(2, '0')}-'
          '${cambodiaNow.day.toString().padLeft(2, '0')}';

      final DateTime startUtc = DateTime.utc(
        cambodiaNow.year,
        cambodiaNow.month,
        cambodiaNow.day,
      ).subtract(const Duration(hours: 7));

      final DateTime tomorrowUtc = startUtc.add(const Duration(days: 1));

      // Preserve compatibility with older completed withdrawals.
      final historySnapshot = await _transactionCollection()
          .where('userId', isEqualTo: userId)
          .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(startUtc))
          .where('date', isLessThan: Timestamp.fromDate(tomorrowUtc))
          .get();

      double historyTotal = 0;

      for (final item in historySnapshot.docs) {
        final data = item.data();
        final status = (data['status'] ?? '').toString().toLowerCase();
        final title = (data['title'] ?? '').toString();
        final type = (data['type'] ?? '').toString().toLowerCase();

        if (status == 'completed' &&
            type == 'expense' &&
            title.startsWith('Withdraw Money')) {
          final rawAmount = data['amount'];
          if (rawAmount is num && rawAmount.isFinite) {
            historyTotal += rawAmount.abs().toDouble();
          }
        }
      }

      final requestData = <String, dynamic>{
        'userId': userId,
        'walletId': walletId,
        'title': 'Withdraw Money to ${bankName.trim()}',
        'amount': -amount,
        'type': 'Expense',
        'method': 'Bank Account',
        'bankName': bankName.trim(),
        'bankAccountNumber': bankAccountNumber.trim(),
        'status': 'pending',
        'requestType': 'withdraw_money',
        'requestStatus': 'pending',
        'fundsReserved': true,
        'reservedAmount': amount,
        'reservedDate': today,
        'date': FieldValue.serverTimestamp(),
      };

      await _firestore.runTransaction((transaction) async {
        final walletSnapshot = await transaction.get(walletRef);

        if (!walletSnapshot.exists || walletSnapshot.data() == null) {
          throw StateError('Wallet not found.');
        }

        final wallet = walletSnapshot.data()!;

        if (wallet['walletId'] != walletId) {
          throw StateError('Wallet ID mismatch.');
        }

        final rawBalance = wallet['balance'];
        if (rawBalance is! num || !rawBalance.isFinite) {
          throw StateError('Invalid wallet balance.');
        }

        final double balance = rawBalance.toDouble();

        if (balance < amount) {
          throw StateError('Insufficient balance.');
        }

        final rawStoredTotal = wallet['withdrawDailyTotal'];
        final double storedTotal =
            wallet['withdrawDailyDate'] == today &&
                rawStoredTotal is num &&
                rawStoredTotal.isFinite
            ? rawStoredTotal.toDouble()
            : 0.0;

        final double todayTotal = storedTotal > historyTotal
            ? storedTotal
            : historyTotal;

        if (todayTotal + amount > 50000) {
          throw StateError('Daily withdrawal limit exceeded.');
        }

        // Reserve funds and create the request atomically.
        transaction.update(walletRef, {
          'balance': balance - amount,
          'withdrawDailyDate': today,
          'withdrawDailyTotal': todayTotal + amount,
          'updatedAt': FieldValue.serverTimestamp(),
        });

        transaction.set(docRef, requestData);
      });

      transactions.insert(0, {
        ...requestData,
        'id': docRef.id,
        'date': DateTime.now(),
      });

      return docRef.id;
    } catch (e, stackTrace) {
      debugPrint('Error creating pending withdrawal request: $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  // ============================================================
  // LOAD TRANSACTIONS
  // ============================================================

  static Future<void> loadTransactions(String userId) async {
    if (userId.isEmpty) {
      transactions.clear();
      return;
    }

    try {
      final QuerySnapshot<Map<String, dynamic>> snapshot =
          await _transactionCollection()
              .where('userId', isEqualTo: userId)
              .get();

      final List<Map<String, dynamic>> loadedTransactions = [];

      for (final doc in snapshot.docs) {
        final Map<String, dynamic> data = doc.data();
        final dynamic rawDate = data['date'];

        DateTime transactionDate;

        if (rawDate is Timestamp) {
          transactionDate = rawDate.toDate();
        } else if (rawDate is DateTime) {
          transactionDate = rawDate;
        } else if (rawDate is String) {
          transactionDate =
              DateTime.tryParse(rawDate) ??
              DateTime.fromMillisecondsSinceEpoch(0);
        } else {
          // Missing server timestamps are not counted as today's activity.
          transactionDate = DateTime.fromMillisecondsSinceEpoch(0);
        }

        loadedTransactions.add({
          ...data,
          'id': doc.id,
          'date': transactionDate,
        });
      }

      loadedTransactions.sort((a, b) {
        final DateTime dateA = a['date'] as DateTime;
        final DateTime dateB = b['date'] as DateTime;
        return dateB.compareTo(dateA);
      });

      transactions
        ..clear()
        ..addAll(loadedTransactions);
    } catch (e, stackTrace) {
      debugPrint('Error loading transactions: $e');
      debugPrint('Stack trace: $stackTrace');
    }
  }

  // ============================================================
  // GET USER TRANSACTIONS
  // ============================================================

  static List<Map<String, dynamic>> getUserTransactions(String userId) {
    return transactions.where((transaction) {
      return transaction['userId'] == userId;
    }).toList();
  }

  // ============================================================
  // CLEAR LOCAL CACHE
  // ============================================================

  static void clearLocalTransactions() {
    transactions.clear();
  }
}
