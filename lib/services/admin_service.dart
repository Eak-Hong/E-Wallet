
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AdminService {
  static final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  static Future<bool> isCurrentUserAdmin() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return false;

    final tokenResult = await user.getIdTokenResult(true);
    return tokenResult.claims?['admin'] == true;
  }

  static Future<Map<String, dynamic>> getDashboardStats() async {
    final isAdmin = await isCurrentUserAdmin();

    if (!isAdmin) {
      throw Exception('Admin access required.');
    }

    final userCountSnapshot =
        await _firestore.collection('users').count().get();

    final walletCountSnapshot =
        await _firestore.collection('wallets').count().get();

    final transactionSnapshot =
        await _firestore.collection('transactions').get();

    double transactionVolume = 0;

    for (final doc in transactionSnapshot.docs) {
      final data = doc.data();
      final amount = data['amount'];

      if (amount is num && amount > 0) {
        transactionVolume += amount.toDouble();
      }
    }

    return {
      'totalUsers': userCountSnapshot.count ?? 0,
      'totalWallets': walletCountSnapshot.count ?? 0,
      'totalTransactions': transactionSnapshot.size,
      'transactionVolume': transactionVolume,
    };
  }
}
