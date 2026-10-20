
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'notification_service.dart';
import 'wallet_service.dart';

class UtilityBillService {
  static final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  static const double maximumTransactionAmount = 50000.0;

  static CollectionReference<Map<String, dynamic>>
      get _bills => _firestore.collection('utilityBills');

  static CollectionReference<Map<String, dynamic>>
      get _transactions => _firestore.collection('transactions');

  // Generate transaction IDs using the same format
  // as Send Money and Receive Money.
  static DocumentReference<Map<String, dynamic>>
      _newTransactionRef() {
    final transactionId =
        'TX-${DateTime.now().millisecondsSinceEpoch}';

    return _transactions.doc(transactionId);
  }

  // ------------------------------------------------------------
  // VALIDATION
  // ------------------------------------------------------------

  static void _requireSignedInUser(String userId) {
    final currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null || currentUser.uid != userId) {
      throw Exception('Please sign in again before making a payment.');
    }
  }

  static double _parseAmount(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0.0;
  }

  static void _validateAmount(double amount) {
    if (!amount.isFinite ||
        amount < 1.0 ||
        amount > maximumTransactionAmount) {
      throw Exception(
        'Enter an amount between \$1.00 and '
        '\$${maximumTransactionAmount.toStringAsFixed(2)}.',
      );
    }
  }

  // ------------------------------------------------------------
  // ADMIN: CREATE AN INDIVIDUAL UTILITY BILL
  //
  // utilityType must be: electricity, water, or garbage.
  // Admin authorization must also be enforced by Firestore rules.
  // ------------------------------------------------------------

  static Future<String> createBill({
    required String customerId,
    required String utilityType,
    required double amount,
  }) async {
    final normalizedCustomerId = customerId.trim();
    final normalizedType = utilityType.trim().toLowerCase();

    if (normalizedCustomerId.isEmpty) {
      throw Exception('Customer ID is required.');
    }

    if (!{'electricity', 'water', 'garbage'}
        .contains(normalizedType)) {
      throw Exception('Invalid utility type.');
    }

    _validateAmount(amount);

    final existing = await _bills
        .where('customerId', isEqualTo: normalizedCustomerId)
        .where('utilityType', isEqualTo: normalizedType)
        .get();

    final hasUnpaidBill = existing.docs.any(
      (doc) =>
          (doc.data()['status']?.toString().toLowerCase() ??
              'unpaid') ==
          'unpaid',
    );

    if (hasUnpaidBill) {
      throw Exception(
        'This customer already has an unpaid '
        '$normalizedType bill. Update that bill instead.',
      );
    }

    final docRef = _bills.doc();

    await docRef.set({
      'customerId': normalizedCustomerId,
      'utilityType': normalizedType,
      'amount': amount,
      'status': 'unpaid',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      'createdBy': FirebaseAuth.instance.currentUser!.uid,
    });

    return docRef.id;
  }

  // ------------------------------------------------------------
  // ADMIN: UPDATE A BILL'S AMOUNT OR STATUS
  // ------------------------------------------------------------

  static Future<void> updateBill({
    required String billId,
    double? amount,
    String? status,
  }) async {
    final updates = <String, dynamic>{
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (amount != null) {
      _validateAmount(amount);
      updates['amount'] = amount;
    }

    if (status != null) {
      final normalizedStatus = status.trim().toLowerCase();

      if (!{'unpaid', 'paid'}.contains(normalizedStatus)) {
        throw Exception('Status must be paid or unpaid.');
      }

      updates['status'] = normalizedStatus;
    }

    if (updates.length == 1) return;

    await _bills.doc(billId).update(updates);
  }

    // ------------------------------------------------------------
    // ADMIN: DELETE AN UNPAID UTILITY BILL
    // ------------------------------------------------------------


    static Future<void> deleteBill({
      required String billId,
    }) async {
      if (billId.trim().isEmpty) {
        throw Exception('Invalid bill ID.');
      }

      final billRef = _bills.doc(billId);

      await _firestore.runTransaction((transaction) async {
        final snapshot = await transaction.get(billRef);

        if (!snapshot.exists) {
          throw Exception('This bill no longer exists.');
        }

        final billData = snapshot.data()!;
        final status =
            (billData['status'] ?? 'unpaid').toString().toLowerCase();

        if (status != 'unpaid') {
          throw Exception(
            'Paid bills cannot be deleted. Keep them for transaction history.',
          );
        }

        transaction.delete(billRef);
      });
    }


  // ------------------------------------------------------------
  // LOOK UP AN UNPAID BILL BY CUSTOMER ID + UTILITY TYPE
  // ------------------------------------------------------------

  static Future<Map<String, dynamic>?> findUnpaidBill({
    required String customerId,
    required String utilityType,
  }) async {
    final normalizedCustomerId = customerId.trim();
    final normalizedType = utilityType.trim().toLowerCase();

    if (normalizedCustomerId.isEmpty) return null;

    final snapshot = await _bills
        .where('customerId', isEqualTo: normalizedCustomerId)
        .where('utilityType', isEqualTo: normalizedType)
        .get();

    final unpaidBills = snapshot.docs.where((doc) {
      final status =
          (doc.data()['status']?.toString() ?? 'unpaid')
              .toLowerCase();
      return status == 'unpaid';
    }).toList();

    if (unpaidBills.length > 1) {
      throw Exception(
        'Multiple unpaid bills were found. '
        'Please contact the administrator.',
      );
    }

    if (unpaidBills.isEmpty) return null;

    final doc = unpaidBills.first;

    return {
      ...doc.data(),
      'id': doc.id,
    };
  }

  // ------------------------------------------------------------
  // PAY A UTILITY BILL
  //
  // Wallet debit + bill status + transaction record are atomic.
  // ------------------------------------------------------------

  static Future<String> payUtilityBill({
    required String userId,
    required String billId,
  }) async {
    _requireSignedInUser(userId);

    final walletId = await WalletService.getWalletId(userId);
    final walletRef = _firestore.collection('wallets').doc(userId);
    final billRef = _bills.doc(billId);
    final transactionRef = _newTransactionRef();

    late double paidAmount;
    late String customerId;
    late String utilityType;

    await _firestore.runTransaction((transaction) async {
      // Read all documents before performing any writes.
      final walletSnapshot = await transaction.get(walletRef);
      final billSnapshot = await transaction.get(billRef);

      if (!walletSnapshot.exists) {
        throw Exception('Your wallet could not be found.');
      }

      if (!billSnapshot.exists) {
        throw Exception('This utility bill no longer exists.');
      }

      final walletData = walletSnapshot.data()!;
      final billData = billSnapshot.data()!;

      final status =
          (billData['status']?.toString() ?? 'unpaid')
              .toLowerCase();

      if (status != 'unpaid') {
        throw Exception('This bill has already been paid.');
      }

      paidAmount = _parseAmount(billData['amount']);
      _validateAmount(paidAmount);

      final balance = _parseAmount(walletData['balance']);

      if (balance < paidAmount) {
        throw Exception('Insufficient E-Wallet balance.');
      }

      customerId = billData['customerId']?.toString() ?? '';
      utilityType =
          billData['utilityType']?.toString() ?? 'utility';

      final newBalance = balance - paidAmount;

      transaction.update(walletRef, {
        'balance': newBalance,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      transaction.update(billRef, {
        'status': 'paid',
        'paidBy': userId,
        'paidAt': FieldValue.serverTimestamp(),
        'paymentTransactionId': transactionRef.id,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      transaction.set(transactionRef, {
        'userId': userId,
        'walletId': walletId,
        'title':
            '${_displayUtility(utilityType)} Bill Payment - $customerId',
        'amount': paidAmount,
        'type': 'expense',
        'method': 'Utility Bill',
        'status': 'Completed',
        'date': FieldValue.serverTimestamp(),
        'billId': billId,
        'customerId': customerId,
        'utilityType': utilityType,
      });
    });

    // Notification is best-effort; it must not undo a successful payment.
      await _addPaymentNotification(
        userId: userId,
        type: 'utility_payment',
        amount: paidAmount,
        personName: '${_displayUtility(utilityType)} bill',
      );

    return transactionRef.id;
  }

  // ------------------------------------------------------------
  // PHONE CARRIER DETECTION
  // Supports the prefixes specified for this project:
  // 011 = Cellcard; 017 = Smart.
  // ------------------------------------------------------------

  static String normalizePhoneNumber(String input) {
    var number = input.trim().replaceAll(RegExp(r'[\s()-]'), '');

    if (number.startsWith('+855')) {
      number = '0${number.substring(4)}';
    } else if (number.startsWith('855')) {
      number = '0${number.substring(3)}';
    }

    return number;
  }

  static String detectPhoneProvider(String input) {
    final number = normalizePhoneNumber(input);

    if (!RegExp(r'^0\d{8,9}$').hasMatch(number)) {
      throw Exception(
        'Enter a valid Cambodian phone number.',
      );
    }

    final prefix = number.substring(0, 3);

    switch (prefix) {
      case '011':
        return 'Cellcard';
      case '017':
        return 'Smart';
      default:
        throw Exception(
          'The phone prefix $prefix is not configured yet.',
        );
    }
  }

  // ------------------------------------------------------------
  // PHONE TOP-UP
  //
  // This records an internal wallet payment. It does not perform
  // an actual carrier recharge without a provider integration.
  // ------------------------------------------------------------

  static Future<String> topUpPhone({
    required String userId,
    required String phoneNumber,
    required double amount,
  }) async {
    _requireSignedInUser(userId);
    _validateAmount(amount);

    final normalizedNumber = normalizePhoneNumber(phoneNumber);
    final provider = detectPhoneProvider(normalizedNumber);
    final walletId = await WalletService.getWalletId(userId);

    final walletRef = _firestore.collection('wallets').doc(userId);
    final transactionRef = _newTransactionRef();

    await _firestore.runTransaction((transaction) async {
      final walletSnapshot = await transaction.get(walletRef);

      if (!walletSnapshot.exists) {
        throw Exception('Your wallet could not be found.');
      }

      final walletData = walletSnapshot.data()!;
      final balance = _parseAmount(walletData['balance']);

      if (balance < amount) {
        throw Exception('Insufficient E-Wallet balance.');
      }

      transaction.update(walletRef, {
        'balance': balance - amount,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      transaction.set(transactionRef, {
        'userId': userId,
        'walletId': walletId,
        'title': '$provider Phone Top-Up - $normalizedNumber',
        'amount': amount,
        'type': 'expense',
        'method': 'Phone Top-Up',
        'status': 'Completed',
        'date': FieldValue.serverTimestamp(),
        'phoneNumber': normalizedNumber,
        'provider': provider,
      });
    });

    await _addPaymentNotification(
      userId: userId,
      type: 'phone_topup',
      amount: amount,
      personName: '$provider ($normalizedNumber)',
    );

    return transactionRef.id;
  }

  // ------------------------------------------------------------
  // HELPERS
  // ------------------------------------------------------------

  static String _displayUtility(String utilityType) {
    switch (utilityType.toLowerCase()) {
      case 'electricity':
        return 'Electricity';
      case 'water':
        return 'Water';
      case 'garbage':
        return 'Garbage';
      default:
        return 'Utility';
    }
  }

  static Future<void> _addPaymentNotification({
    required String userId,
    required String type,
    required double amount,
    required String personName,
  }) async {
    await NotificationService.addNotification(
      userId: userId,
      type: type,
      amount: amount,
      personName: personName,
    );
  }
}
