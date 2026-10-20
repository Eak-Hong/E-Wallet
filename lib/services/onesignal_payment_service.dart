
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Sends push notifications for saved E-Wallet payment transactions
/// through the existing Render-hosted OneSignal backend.
class OneSignalPaymentService {
  static const String _backendUrl =
      'https://ewallet-onesignal-backend.onrender.com';

  static Future<bool> sendForTransaction({
    required String transactionId,
  }) async {
    try {
      final User? user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        debugPrint(
          'Payment push skipped: user is not signed in.',
        );
        return false;
      }

      if (transactionId.trim().isEmpty) {
        debugPrint(
          'Payment push skipped: transaction ID is empty.',
        );
        return false;
      }

      final String? idToken = await user.getIdToken();

      if (idToken == null || idToken.isEmpty) {
        debugPrint(
          'Payment push skipped: Firebase ID token is missing.',
        );
        return false;
      }

      final http.Response response = await http
          .post(
            Uri.parse(
              '$_backendUrl/send-payment-notification',
            ),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $idToken',
            },
            body: jsonEncode({
              'transactionId': transactionId,
            }),
          )
          .timeout(const Duration(seconds: 20));

      debugPrint(
        'OneSignal payment response: '
        '${response.statusCode} ${response.body}',
      );

      if (response.statusCode == 200) {
        final dynamic result = jsonDecode(response.body);

        return result is Map<String, dynamic> &&
            result['success'] == true;
      }

      return false;
    } catch (e, stackTrace) {
      debugPrint('OneSignal payment notification error: $e');
      debugPrint('$stackTrace');
      return false;
    }
  }
}
