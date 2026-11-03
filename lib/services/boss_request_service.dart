import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

class BossRequestService {
  static const String _baseUrl = 'https://ewallet-boss-backend.onrender.com';

  static Uri get _requestUri => Uri.parse('$_baseUrl/requestBossAccess');

  static Uri get _reviewUri => Uri.parse('$_baseUrl/reviewBossRequest');

  static Uri get _createBusinessUri => Uri.parse('$_baseUrl/createBusiness');

  static Uri get _addStaffUri => Uri.parse('$_baseUrl/addStaff');

  static Uri get _getMyStaffUri => Uri.parse('$_baseUrl/getMyStaff');

  static Uri get _getBusinessWalletUri =>
      Uri.parse('$_baseUrl/getBusinessWallet');

  static Future<String> _getToken() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception('Please sign in again.');
    }

    final token = await user.getIdToken(true);

    if (token == null || token.isEmpty) {
      throw Exception('Unable to authenticate your account.');
    }

    return token;
  }

  static Map<String, dynamic> _decodeResponse(http.Response response) {
    try {
      return jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      throw Exception('The server returned an invalid response.');
    }
  }

  /// Submit a request for Boss access.
  static Future<void> submitBossRequest() async {
    final token = await _getToken();

    final response = await http.post(
      _requestUri,
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({}),
    );

    final data = _decodeResponse(response);

    if (response.statusCode != 201 || data['success'] != true) {
      throw Exception(
        data['message'] ?? 'Unable to submit Boss access request.',
      );
    }
  }

  /// Stream pending Boss access requests for the Admin dashboard.
  static Stream<List<Map<String, dynamic>>> getPendingRequests() {
    return FirebaseFirestore.instance
        .collection('bossRequests')
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs.map((doc) {
            return {'requestId': doc.id, ...doc.data()};
          }).toList(),
        );
  }

  /// Watch the signed-in user's own Boss access request.
  static Stream<Map<String, dynamic>?> watchMyRequest() {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return Stream.value(null);
    }

    return FirebaseFirestore.instance
        .collection('bossRequests')
        .doc(user.uid)
        .snapshots()
        .map((snapshot) {
          if (!snapshot.exists) {
            return null;
          }

          return snapshot.data();
        });
  }

  /// Approve or reject a Boss access request.
  static Future<void> reviewBossRequest({
    required String requestId,
    required String decision,
    String reviewNotes = '',
  }) async {
    if (decision != 'approved' && decision != 'rejected') {
      throw ArgumentError('Decision must be approved or rejected.');
    }

    final token = await _getToken();

    final response = await http.post(
      _reviewUri,
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'requestId': requestId,
        'decision': decision,
        'reviewNotes': reviewNotes,
      }),
    );

    final data = _decodeResponse(response);

    if (response.statusCode != 200 || data['success'] != true) {
      throw Exception(
        data['message'] ?? 'Unable to review Boss access request.',
      );
    }
  }

  /// Create a business for an approved Boss account.
  static Future<Map<String, dynamic>> createBusiness({
    required String businessName,
  }) async {
    final name = businessName.trim();

    if (name.length < 2 || name.length > 100) {
      throw Exception('Business name must be 2 to 100 characters.');
    }

    final token = await _getToken();

    final response = await http.post(
      _createBusinessUri,
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'businessName': name}),
    );

    final data = _decodeResponse(response);

    if (response.statusCode != 201 || data['success'] != true) {
      throw Exception(data['message'] ?? 'Unable to create business.');
    }

    return data;
  }

  static Future<Map<String, dynamic>> getMyBusiness() async {
    final token = await _getToken();

    final response = await http.post(
      Uri.parse('$_baseUrl/getMyBusiness'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({}),
    );

    final data = _decodeResponse(response);

    if (response.statusCode != 200 || data['success'] != true) {
      throw Exception(
        data['message'] ?? 'Unable to retrieve business information.',
      );
    }

    return data;
  }

  /// Create a separate Firebase account for a staff member.
  static Future<Map<String, dynamic>> addStaff({
    required String staffName,
    required String staffEmail,
  }) async {
    final name = staffName.trim();
    final email = staffEmail.trim().toLowerCase();

    if (name.length < 2 || name.length > 80) {
      throw Exception('Staff name must be 2 to 80 characters.');
    }

    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      throw Exception('Please enter a valid staff email address.');
    }

    final token = await _getToken();

    final response = await http.post(
      _addStaffUri,
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'staffName': name, 'staffEmail': email}),
    );

    final data = _decodeResponse(response);

    if (response.statusCode != 201 || data['success'] != true) {
      throw Exception(data['message'] ?? 'Unable to add staff member.');
    }

    return data;
  }

  /// Retrieve staff members belonging to the signed-in Boss's business.
  static Future<List<Map<String, dynamic>>> getMyStaff() async {
    final token = await _getToken();

    final response = await http.get(
      _getMyStaffUri,
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
    );

    final data = _decodeResponse(response);

    if (response.statusCode != 200 || data['success'] != true) {
      throw Exception(data['message'] ?? 'Unable to retrieve staff members.');
    }

    final staffData = data['staff'];

    if (staffData is! List) {
      throw Exception('Invalid staff list returned by server.');
    }

    return staffData
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  /// Retrieve business information for the signed-in staff member.
  static Future<Map<String, dynamic>> getStaffBusiness() async {
    final token = await _getToken();

    final response = await http.get(
      Uri.parse('$_baseUrl/getStaffBusiness'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
    );

    final data = _decodeResponse(response);

    if (response.statusCode != 200 || data['success'] != true) {
      throw Exception(
        data['message'] ?? 'Unable to retrieve staff business information.',
      );
    }

    return data;
  }

  /// Update the authenticated Staff member's own profile.
  static Future<Map<String, dynamic>> updateStaffProfile({
    required String name,
    String? profilePhoto,
  }) async {
    final trimmedName = name.trim();

    if (trimmedName.length < 2 || trimmedName.length > 80) {
      throw Exception('Staff name must be 2 to 80 characters.');
    }

    final token = await _getToken();

    final response = await http.post(
      Uri.parse('$_baseUrl/updateStaffProfile'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'name': trimmedName,
        if (profilePhoto != null) 'profilePhoto': profilePhoto,
      }),
    );

    final data = _decodeResponse(response);

    if (response.statusCode != 200 || data['success'] != true) {
      throw Exception(data['message'] ?? 'Unable to update staff profile.');
    }

    return data;
  }

  /// Retrieve the authenticated user's business wallet.
  static Future<Map<String, dynamic>> getBusinessWallet() async {
    final token = await _getToken();

    final response = await http.get(
      _getBusinessWalletUri,
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
    );

    final data = _decodeResponse(response);

    if (response.statusCode != 200 || data['success'] != true) {
      throw Exception(data['message'] ?? 'Unable to retrieve business wallet.');
    }

    return data;
  }

  /// Retrieve sales visible to the authenticated Boss or Staff member.
  static Future<List<Map<String, dynamic>>> getBusinessSales() async {
    final token = await _getToken();

    final response = await http.get(
      Uri.parse('$_baseUrl/getBusinessSales'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
    );

    final data = _decodeResponse(response);

    if (response.statusCode != 200 || data['success'] != true) {
      throw Exception(data['message'] ?? 'Unable to retrieve business sales.');
    }

    final sales = data['sales'];
    if (sales is! List) return [];

    return sales.map((item) => Map<String, dynamic>.from(item as Map)).toList();
  }

  /// Retrieve outgoing Business Wallet transfers for the authenticated Boss.
  static Future<List<Map<String, dynamic>>> getBusinessWalletTransfers() async {
    final token = await _getToken();

    final response = await http.get(
      Uri.parse('$_baseUrl/getBusinessWalletTransfers'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
    );

    final data = _decodeResponse(response);

    if (response.statusCode != 200 || data['success'] != true) {
      throw Exception(
        data['message'] ?? 'Unable to retrieve Business Wallet transfers.',
      );
    }

    final transfers = data['transfers'];
    if (transfers is! List) return [];

    return transfers
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }

  /// Retrieve verified business and staff details for a scanned Business QR.
  static Future<Map<String, dynamic>> getBusinessPaymentDetails({
    required String businessId,
    required String staffId,
  }) async {
    if (businessId.trim().isEmpty || staffId.trim().isEmpty) {
      throw ArgumentError('Invalid business payment information.');
    }

    final token = await _getToken();

    final uri = Uri.parse('$_baseUrl/getBusinessPaymentDetails').replace(
      queryParameters: {
        'businessId': businessId.trim(),
        'staffId': staffId.trim(),
      },
    );

    final response = await http.get(
      uri,
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
    );

    final data = _decodeResponse(response);

    if (response.statusCode != 200 || data['success'] != true) {
      throw Exception(
        data['message'] ?? 'Unable to verify business payment details.',
      );
    }

    return data;
  }

  /// Pay a business using the authenticated customer's personal wallet.
  static Future<Map<String, dynamic>> payBusiness({
    required String businessId,
    required String staffId,
    required double amount,
    required String pin,
    required String requestId,
  }) async {
    if (businessId.trim().isEmpty ||
        staffId.trim().isEmpty ||
        requestId.trim().isEmpty) {
      throw ArgumentError('Invalid business payment information.');
    }

    if (amount < 1 || amount > 50000) {
      throw ArgumentError('Payment amount must be between \$1 and \$50,000.');
    }

    if (!RegExp(r'^\d{6}$').hasMatch(pin)) {
      throw ArgumentError('Please enter your six-digit Transfer PIN.');
    }

    final token = await _getToken();

    final response = await http.post(
      Uri.parse('$_baseUrl/payBusiness'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'businessId': businessId.trim(),
        'staffId': staffId.trim(),
        'amount': amount,
        'pin': pin,
        'requestId': requestId.trim(),
      }),
    );

    final data = _decodeResponse(response);

    if (response.statusCode != 200 || data['success'] != true) {
      throw Exception(
        data['message'] ?? 'Unable to complete business payment.',
      );
    }

    return data;
  }

  /// Transfer money from the Boss Business Wallet to a Personal Wallet.
  static Future<Map<String, dynamic>> transferBusinessWalletToPersonal({
    required String recipientUid,
    required double amount,
    required String pin,
    required String requestId,
  }) async {
    if (recipientUid.trim().isEmpty || requestId.trim().isEmpty) {
      throw ArgumentError('Invalid recipient or transfer request.');
    }

    if (amount < 1 || amount > 50000) {
      throw ArgumentError('Transfer amount must be between \$1 and \$50,000.');
    }

    if (!RegExp(r'^\d{6}$').hasMatch(pin)) {
      throw ArgumentError('Please enter your six-digit Transfer PIN.');
    }

    final token = await _getToken();

    final response = await http.post(
      Uri.parse('$_baseUrl/transferBusinessWalletToPersonal'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'recipientUid': recipientUid.trim(),
        'amount': amount,
        'pin': pin,
        'requestId': requestId.trim(),
      }),
    );

    final data = _decodeResponse(response);

    if (response.statusCode != 200 || data['success'] != true) {
      throw Exception(
        data['message'] ?? 'Unable to complete Business Wallet transfer.',
      );
    }

    return data;
  }
}
