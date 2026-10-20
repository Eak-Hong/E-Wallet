import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'wallet_service.dart';

class TransactionService {
  // ============================================================
  // FIRESTORE
  // ============================================================

  static final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  // ============================================================
  // LOCAL CACHE
  // ============================================================

  static final List<Map<String, dynamic>> transactions = [];

  // ============================================================
  // TRANSACTION COLLECTION
  // ============================================================

  static CollectionReference<Map<String, dynamic>>
      _transactionCollection() {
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
      // ----------------------------------------------------------
      // GET USER WALLET ID
      // ----------------------------------------------------------

      final String walletId =
          await WalletService.getWalletId(userId);

      // ----------------------------------------------------------
      // GET RELATED USER WALLET ID
      // ----------------------------------------------------------

      String relatedWalletId = '';

      if (relatedUserId != null &&
          relatedUserId.isNotEmpty) {
        relatedWalletId =
            await WalletService.getWalletId(relatedUserId);
      }

      // ----------------------------------------------------------
      // TRANSACTION DATA
      // ----------------------------------------------------------

      final Map<String, dynamic> transactionData = {
        // Internal Firebase identity
        'userId': userId,

        // User-facing wallet identity
        'walletId': walletId,

        // Transaction information
        'title': title,
        'amount': amount,
        'type': type,
        'method': method,
        'status': status,

        // Server time
        'date': FieldValue.serverTimestamp(),
      };

      // ----------------------------------------------------------
      // RELATED USER
      // ----------------------------------------------------------

      if (relatedUserId != null &&
          relatedUserId.isNotEmpty) {
        transactionData['relatedUserId'] =
            relatedUserId;

        transactionData['relatedWalletId'] =
            relatedWalletId;
      }

      // ----------------------------------------------------------
      // BANK INFORMATION
      // ----------------------------------------------------------

      if (bankName != null &&
          bankName.isNotEmpty) {
        transactionData['bankName'] =
            bankName;
      }

      if (bankAccountNumber != null &&
          bankAccountNumber.isNotEmpty) {
        transactionData['bankAccountNumber'] =
            bankAccountNumber;
      }

      // ----------------------------------------------------------
      // CREATE TRANSACTION DOCUMENT
      // ----------------------------------------------------------

      final String transactionId =
          'TX-${DateTime.now().millisecondsSinceEpoch}';

      final DocumentReference<Map<String, dynamic>> docRef =
          _transactionCollection().doc(transactionId);

      await docRef.set(transactionData);

      // ----------------------------------------------------------
      // LOCAL CACHE
      // ----------------------------------------------------------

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
  // LOAD TRANSACTIONS
  // ============================================================

  static Future<void> loadTransactions(
    String userId,
  ) async {
    if (userId.isEmpty) {
      return;
    }

    try {
      final QuerySnapshot<Map<String, dynamic>> snapshot =
          await _transactionCollection()
              .where(
                'userId',
                isEqualTo: userId,
              )
              .get();

      transactions.clear();

      for (final doc in snapshot.docs) {
        final Map<String, dynamic> data =
            doc.data();

        DateTime date;

        final dynamic timestamp =
            data['date'];

        if (timestamp is Timestamp) {
          date = timestamp.toDate();
        } else {
          date = DateTime.now();
        }

        transactions.add({
          ...data,
          'id': doc.id,
          'date': date,
        });
      }

      // ----------------------------------------------------------
      // NEWEST FIRST
      // ----------------------------------------------------------

      transactions.sort(
        (a, b) {
          final DateTime dateA =
              a['date'] as DateTime;

          final DateTime dateB =
              b['date'] as DateTime;

          return dateB.compareTo(dateA);
        },
      );
    } catch (e) {
      debugPrint('Error loading transactions: $e');
    }
  }

  // ============================================================
  // GET USER TRANSACTIONS
  // ============================================================

  static List<Map<String, dynamic>>
      getUserTransactions(
    String userId,
  ) {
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