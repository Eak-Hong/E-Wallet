import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../services/notification_service.dart';

class TransactionManagementScreen extends StatefulWidget {
  const TransactionManagementScreen({super.key});

  @override
  State<TransactionManagementScreen> createState() =>
      _TransactionManagementScreenState();
}

class _TransactionManagementScreenState
    extends State<TransactionManagementScreen> {
  static const Color purple = Color(0xFF7047EB);
  static const Color pink = Color(0xFFEC4899);
  static const Color blue = Color(0xFF3182F6);
  static const Color green = Color(0xFF10B981);
  static const Color orange = Color(0xFFF59E0B);
  static const Color navy = Color(0xFF20134D);
  static const Color background = Color(0xFFF5F5FF);

  final TextEditingController _searchController = TextEditingController();

  // Keep this stream stable so typing does not resubscribe to Firestore.
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _transactionsStream =
      FirebaseFirestore.instance.collection('transactions').snapshots();

  String _searchQuery = '';
  String _statusFilter = 'All';
  String _typeFilter = 'All';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _text(dynamic value, [String fallback = 'N/A']) {
    if (value == null || value.toString().trim().isEmpty) {
      return fallback;
    }
    return value.toString();
  }

  double _amount(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  Future<void> _addRequestStatusNotification({
    required String requestId,
    required String notificationType,
  }) async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('transactions')
          .doc(requestId)
          .get();

      final data = snapshot.data();

      if (!snapshot.exists || data == null) {
        debugPrint('Cannot notify: transaction $requestId was not found.');
        return;
      }

      final userId = data['userId']?.toString() ?? '';
      final rawAmount = data['amount'];

      final double amount = rawAmount is num
          ? rawAmount.toDouble().abs()
          : (double.tryParse(rawAmount?.toString() ?? '') ?? 0).abs();

      if (userId.isEmpty || !amount.isFinite || amount <= 0) {
        debugPrint('Cannot notify: invalid user ID or amount for $requestId.');
        return;
      }

      await NotificationService.addNotification(
        userId: userId,
        type: notificationType,
        amount: amount,
        personName: data['method']?.toString() ?? data['bankName']?.toString(),
        notificationId: '${requestId}_$notificationType',
      );
    } catch (error) {
      debugPrint('Error creating request-status notification: $error');
    }
  }

  DateTime? _date(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }

  String _formatDate(dynamic value) {
    final date = _date(value);
    if (date == null) return 'Date unavailable';

    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');

    return '$day/$month/${date.year}  $hour:$minute';
  }

  String _displayValue(dynamic value) {
    if (value == null) return 'Not set';
    if (value is Timestamp || value is DateTime) {
      return _formatDate(value);
    }
    if (value is Map || value is List) return value.toString();
    if (value.toString().trim().isEmpty) return 'Empty';
    return value.toString();
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
      case 'success':
      case 'successful':
        return green;
      case 'pending':
      case 'processing':
        return orange;
      case 'failed':
      case 'cancelled':
      case 'canceled':
      case 'rejected':
        return Colors.red;
      default:
        return blue;
    }
  }

  IconData _statusIcon(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
      case 'success':
      case 'successful':
        return Icons.check_circle_rounded;
      case 'pending':
      case 'processing':
        return Icons.schedule_rounded;
      case 'failed':
      case 'cancelled':
      case 'canceled':
        return Icons.cancel_rounded;
      default:
        return Icons.info_rounded;
    }
  }

  Color _typeColor(String type) {
    final value = type.toLowerCase();

    if (value.contains('transfer') ||
        value.contains('send') ||
        value.contains('receive')) {
      return purple;
    }
    if (value.contains('withdraw')) return orange;
    if (value.contains('deposit') ||
        value.contains('add') ||
        value.contains('received')) {
      return green;
    }
    if (value.contains('payment')) return pink;

    return blue;
  }

  IconData _typeIcon(String type) {
    final value = type.toLowerCase();

    if (value.contains('transfer') || value.contains('send')) {
      return Icons.swap_horiz_rounded;
    }
    if (value.contains('withdraw')) {
      return Icons.south_west_rounded;
    }
    if (value.contains('deposit') ||
        value.contains('add') ||
        value.contains('receive')) {
      return Icons.account_balance_wallet_rounded;
    }
    if (value.contains('payment')) {
      return Icons.shopping_bag_rounded;
    }

    return Icons.receipt_long_rounded;
  }

  bool _matches(Map<String, dynamic> data, String id) {
    String normalize(dynamic value) {
      return (value ?? '')
          .toString()
          .trim()
          .toLowerCase()
          .replaceAll('_', ' ')
          .replaceAll('-', ' ');
    }

    final search = _searchQuery.trim().toLowerCase();

    // Search transaction ID and all Firestore fields.
    final searchable = [
      id,
      ...data.entries.map((entry) => '${entry.key} ${entry.value ?? ''}'),
    ].join(' ').toLowerCase();

    final matchesSearch = search.isEmpty || searchable.contains(search);

    // STATUS FILTER
    final status = normalize(data['status']);

    final matchesStatus = switch (_statusFilter) {
      'Completed' => ['completed', 'success', 'successful'].contains(status),
      'Pending' => ['pending', 'processing'].contains(status),
      _ => true,
    };

    // TYPE FILTER
    final type = normalize(data['type']);
    final title = normalize(data['title']);
    final method = normalize(data['method']);

    final typeText = '$type $title $method';

    final matchesType = switch (_typeFilter) {
      'Transfer' => typeText.contains('sent'),

      'Deposit' =>
        typeText.contains('deposit') ||
            typeText.contains('add money') ||
            typeText.contains('added') ||
            typeText.contains('top up') ||
            typeText.contains('topup'),

      'Withdrawal' => typeText.contains('withdraw'),

      'Receive' =>
        typeText.contains('receive') ||
            typeText.contains('received') ||
            typeText.contains('receive money'),

      _ => true,
    };

    return matchesSearch && matchesStatus && matchesType;
  }

  void _resetFilters() {
    _searchController.clear();
    setState(() {
      _searchQuery = '';
      _statusFilter = 'All';
      _typeFilter = 'All';
    });
  }

  Widget _gradientStat({
    required String title,
    required String value,
    required IconData icon,
    required List<Color> colors,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: colors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: colors.first.withValues(alpha: 0.22),
            blurRadius: 15,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.20),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, color: Colors.white, size: 20),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _filterDropdown({
    required String value,
    required List<String> options,
    required Color color,
    required ValueChanged<String?> onChanged,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.30)),
      ),
      child: DropdownButtonFormField<String>(
        initialValue: value,
        isExpanded: true,
        icon: Icon(Icons.keyboard_arrow_down_rounded, color: color),
        decoration: InputDecoration(
          prefixIcon: Icon(Icons.filter_list_rounded, color: color),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 12,
          ),
          border: InputBorder.none,
        ),
        items: options.map((item) {
          return DropdownMenuItem<String>(
            value: item,
            child: Text(
              item,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
          );
        }).toList(),
        onChanged: onChanged,
      ),
    );
  }

  Widget _pill(String text, Color color, {IconData? icon}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: color.withValues(alpha: 0.22)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, color: color, size: 13),
            const SizedBox(width: 4),
          ],
          Text(
            text,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(
    String title,
    String subtitle,
    IconData icon,
    Color color,
  ) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: navy,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: const TextStyle(color: Colors.black54, fontSize: 12),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _transactionCard(String id, Map<String, dynamic> data) {
    final type = _text(data['type'], 'Transaction');
    final title = _text(data['title'], type);
    final status = _text(data['status'], 'Unknown');
    final typeColor = _typeColor(type);
    final statusColor = _statusColor(status);
    final amount = _amount(data['amount']);

    return Container(
      margin: const EdgeInsets.only(bottom: 13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: typeColor.withValues(alpha: 0.18)),
        boxShadow: [
          BoxShadow(
            color: typeColor.withValues(alpha: 0.07),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(19),
        child: InkWell(
          borderRadius: BorderRadius.circular(19),
          onTap: () => _showDetails(id, data),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [typeColor, typeColor.withValues(alpha: 0.65)],
                    ),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Icon(_typeIcon(type), color: Colors.white, size: 25),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: navy,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        id,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.black45,
                          fontSize: 10,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Wrap(
                        spacing: 5,
                        runSpacing: 5,
                        children: [
                          _pill(type, typeColor),
                          _pill(status, statusColor, icon: _statusIcon(status)),
                        ],
                      ),
                      const SizedBox(height: 7),
                      Row(
                        children: [
                          Icon(
                            Icons.access_time_rounded,
                            color: blue.withValues(alpha: 0.8),
                            size: 13,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              _formatDate(data['date']),
                              style: const TextStyle(
                                color: Colors.black54,
                                fontSize: 10,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '\$${amount.toStringAsFixed(2)}',
                      style: TextStyle(
                        color: typeColor,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 9),
                    Icon(
                      Icons.arrow_forward_ios_rounded,
                      color: typeColor.withValues(alpha: 0.65),
                      size: 15,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _detailRow(String label, dynamic value, Color color) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.12)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 5),
          SelectableText(
            _displayValue(value),
            style: const TextStyle(
              color: navy,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  void _showDetails(String id, Map<String, dynamic> data) {
    final type = _text(data['type'], 'Transaction');
    final color = _typeColor(type);
    final receiptBytes = _decodeReceiptImage(data['receiptImage']);

    // Display common fields in a stable order, then show extra fields.
    final Map<String, dynamic> details = {
      'id': id,
      for (final key in [
        'userId',
        'walletId',
        'title',
        'amount',
        'type',
        'method',
        'status',
        'date',
        'relatedUserId',
        'relatedWalletId',
        'bankName',
        'bankAccountNumber',
      ])
        if (data.containsKey(key)) key: data[key],
      for (final entry in data.entries)
        if (![
          'userId',
          'walletId',
          'title',
          'amount',
          'type',
          'method',
          'status',
          'date',
          'relatedUserId',
          'relatedWalletId',
          'bankName',
          'bankAccountNumber',
          'receiptImage',
          'id',
        ].contains(entry.key))
          entry.key: entry.value,
    };

    showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [color, color.withValues(alpha: 0.70)],
                    ),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.receipt_long_rounded,
                        color: Colors.white,
                        size: 35,
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Transaction Details',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '\$${_amount(data['amount']).toStringAsFixed(2)}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 7),
                      _pill(
                        _text(data['status'], 'Unknown'),
                        Colors.white,
                        icon: Icons.info_outline_rounded,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                if (receiptBytes != null) ...[
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Uploaded Receipt',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),

                  InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () {
                      showDialog<void>(
                        context: context,
                        builder: (dialogContext) {
                          return Dialog(
                            insetPadding: const EdgeInsets.all(16),
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Row(
                                    children: [
                                      const Expanded(
                                        child: Text(
                                          'Uploaded Receipt',
                                          style: TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: 'Close',
                                        icon: const Icon(Icons.close),
                                        onPressed: () =>
                                            Navigator.of(dialogContext).pop(),
                                      ),
                                    ],
                                  ),
                                  Flexible(
                                    child: InteractiveViewer(
                                      minScale: 0.5,
                                      maxScale: 5,
                                      child: Image.memory(
                                        receiptBytes,
                                        fit: BoxFit.contain,
                                        errorBuilder:
                                            (context, error, stackTrace) {
                                              return const Text(
                                                'Unable to display receipt image.',
                                              );
                                            },
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    },
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.memory(
                        receiptBytes,
                        width: double.infinity,
                        height: 280,
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) {
                          return const Text('Unable to display receipt image.');
                        },
                      ),
                    ),
                  ),

                  const SizedBox(height: 18),
                ],

                ...details.entries.map((entry) {
                  final key = entry.key;
                  final value = entry.value;

                  final fieldColor =
                      key == 'bankName' || key == 'bankAccountNumber'
                      ? orange
                      : key == 'relatedUserId' || key == 'relatedWalletId'
                      ? pink
                      : key.toLowerCase().contains('wallet')
                      ? green
                      : key.toLowerCase().contains('user')
                      ? blue
                      : purple;

                  return _detailRow(key, value, fieldColor);
                }),

                if (data['requestType'] == 'add_money' &&
                    data['requestStatus'] == 'pending' &&
                    (data['status'] ?? '').toString().toLowerCase() ==
                        'pending') ...[
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: green,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(13),
                        ),
                      ),
                      onPressed: () =>
                          _approveAddMoneyRequest(id, dialogContext),
                      icon: const Icon(Icons.check_circle_outline_rounded),
                      label: const Text('Confirm Add Money'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(13),
                        ),
                      ),
                      onPressed: () =>
                          _rejectAddMoneyRequest(id, dialogContext),
                      icon: const Icon(Icons.cancel_outlined),
                      label: const Text('Reject Add Money'),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],

                if (data['requestType'] == 'withdraw_money' &&
                    data['requestStatus'] == 'pending' &&
                    (data['status'] ?? '').toString().toLowerCase() ==
                        'pending') ...[
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: green,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(13),
                        ),
                      ),
                      onPressed: () =>
                          _approveWithdrawRequest(id, dialogContext),
                      icon: const Icon(Icons.check_circle_outline_rounded),
                      label: const Text('Approve Withdrawal'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(13),
                        ),
                      ),
                      onPressed: () =>
                          _rejectWithdrawRequest(id, dialogContext),
                      icon: const Icon(Icons.cancel_outlined),
                      label: const Text('Reject Withdrawal'),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],

                if (data['requestType'] == 'withdraw_money' &&
                    data['requestStatus'] == 'completed' &&
                    (data['status'] ?? '').toString().toLowerCase() ==
                        'completed' &&
                    data['withdrawalPushStatus'] != 'sent') ...[
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: orange,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(13),
                        ),
                      ),
                      onPressed: () => _approveWithdrawRequest(
                        id,
                        dialogContext,
                        retryNotification: true,
                      ),
                      icon: const Icon(Icons.notifications_active_outlined),
                      label: const Text('Retry Withdrawal Notification'),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                const SizedBox(height: 6),

                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: color,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(13),
                      ),
                    ),
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    icon: const Icon(Icons.check_rounded),
                    label: const Text('Close Details'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _approveAddMoneyRequest(
    String requestId,
    BuildContext dialogContext,
  ) async {
    final confirmed = await showDialog<bool>(
      context: dialogContext,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Add Money'),
        content: const Text(
          'Approve this request and add the amount to the user’s wallet?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception('Please sign in again.');
      }

      final token = await user.getIdToken(true);
      if (token == null || token.isEmpty) {
        throw Exception('Unable to authenticate. Please sign in again.');
      }

      final uri = Uri.parse(
        'https://ewallet-onesignal-backend.onrender.com/approve-add-money-request',
      );

      final response = await http.post(
        uri,
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'requestId': requestId}),
      );

      final Map<String, dynamic> result =
          jsonDecode(response.body) as Map<String, dynamic>;

      if (response.statusCode < 200 ||
          response.statusCode >= 300 ||
          result['success'] != true) {
        throw Exception(
          result['message']?.toString() ??
              'Unable to approve Add Money request.',
        );
      }

      await _addRequestStatusNotification(
        requestId: requestId,
        notificationType: 'add_money_approved',
      );

      if (!mounted) return;

      if (dialogContext.mounted) {
        Navigator.of(dialogContext).pop();
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result['message']?.toString() ?? 'Add Money request approved.',
          ),
          backgroundColor: green,
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _rejectAddMoneyRequest(
    String requestId,
    BuildContext dialogContext,
  ) async {
    final confirmed = await showDialog<bool>(
      context: dialogContext,
      builder: (context) => AlertDialog(
        title: const Text('Reject Add Money'),
        content: const Text(
          'Are you sure you want to reject this Add Money request?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Reject'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception('Please sign in again.');
      }

      final token = await user.getIdToken(true);
      if (token == null || token.isEmpty) {
        throw Exception('Unable to authenticate. Please sign in again.');
      }

      final response = await http.post(
        Uri.parse(
          'https://ewallet-onesignal-backend.onrender.com/'
          'reject-add-money-request',
        ),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'requestId': requestId}),
      );

      final Map<String, dynamic> result =
          jsonDecode(response.body) as Map<String, dynamic>;

      if (response.statusCode < 200 ||
          response.statusCode >= 300 ||
          result['success'] != true) {
        throw Exception(
          result['message']?.toString() ??
              'Unable to reject Add Money request.',
        );
      }

      await _addRequestStatusNotification(
        requestId: requestId,
        notificationType: 'add_money_rejected',
      );

      if (!mounted) return;

      if (dialogContext.mounted) {
        Navigator.of(dialogContext).pop();
      }

      final notificationSent = result['notificationSent'] == true;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            notificationSent
                ? 'Add Money request rejected. Notification sent.'
                : 'Add Money request rejected. Notification was not confirmed.',
          ),
          backgroundColor: notificationSent ? green : Colors.orange,
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _approveWithdrawRequest(
    String requestId,
    BuildContext dialogContext, {
    bool retryNotification = false,
  }) async {
    final confirmed = await showDialog<bool>(
      context: dialogContext,
      builder: (context) => AlertDialog(
        title: Text(
          retryNotification
              ? 'Retry Withdrawal Notification'
              : 'Approve Withdrawal',
        ),
        content: Text(
          retryNotification
              ? 'Retry sending the notification for this already-approved withdrawal? The wallet will not be debited again.'
              : 'Approve this withdrawal and deduct the amount from the user’s wallet?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(retryNotification ? 'Retry Notification' : 'Approve'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception('Please sign in again.');
      }

      final token = await user.getIdToken(true);
      if (token == null || token.isEmpty) {
        throw Exception('Unable to authenticate. Please sign in again.');
      }

      final response = await http.post(
        Uri.parse(
          'https://ewallet-onesignal-backend.onrender.com/approve-withdraw-request',
        ),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'requestId': requestId}),
      );

      final Map<String, dynamic> result =
          jsonDecode(response.body) as Map<String, dynamic>;

      if (response.statusCode < 200 ||
          response.statusCode >= 300 ||
          result['success'] != true) {
        throw Exception(
          result['message']?.toString() ??
              'Unable to approve withdrawal request.',
        );
      }

      if (!retryNotification) {
        await _addRequestStatusNotification(
          requestId: requestId,
          notificationType: 'withdraw_money_approved',
        );
      }

      if (!mounted) return;

      if (dialogContext.mounted) {
        Navigator.of(dialogContext).pop();
      }

      final notificationStatus = (result['notificationStatus'] ?? '')
          .toString();

      String feedback;
      Color feedbackColor;

      if (notificationStatus == 'sent') {
        feedback = 'Withdrawal approved and notification sent.';
        feedbackColor = green;
      } else if (notificationStatus == 'failed') {
        feedback =
            'Withdrawal approved, but the notification failed. '
            'Reopen the request and retry the notification.';
        feedbackColor = Colors.orange;
      } else if (notificationStatus == 'in_progress') {
        feedback =
            'Withdrawal approved. The notification is still processing. '
            'Please check again shortly.';
        feedbackColor = Colors.orange;
      } else {
        feedback =
            'Withdrawal approved. Notification status: '
            '${notificationStatus.isEmpty ? 'unknown' : notificationStatus}.';
        feedbackColor = Colors.orange;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(feedback), backgroundColor: feedbackColor),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _rejectWithdrawRequest(
    String requestId,
    BuildContext dialogContext,
  ) async {
    final confirmed = await showDialog<bool>(
      context: dialogContext,
      builder: (context) => AlertDialog(
        title: const Text('Reject Withdrawal'),
        content: const Text(
          'Are you sure you want to reject this withdrawal request? '
          'The user’s wallet balance will not be deducted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Reject'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception('Please sign in again.');
      }

      final token = await user.getIdToken(true);
      if (token == null || token.isEmpty) {
        throw Exception('Unable to authenticate. Please sign in again.');
      }

      final response = await http.post(
        Uri.parse(
          'https://ewallet-onesignal-backend.onrender.com/reject-withdraw-request',
        ),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'requestId': requestId}),
      );

      final Map<String, dynamic> result =
          jsonDecode(response.body) as Map<String, dynamic>;

      if (response.statusCode < 200 ||
          response.statusCode >= 300 ||
          result['success'] != true) {
        throw Exception(
          result['message']?.toString() ??
              'Unable to reject withdrawal request.',
        );
      }

      await _addRequestStatusNotification(
        requestId: requestId,
        notificationType: 'withdraw_money_rejected',
      );

      if (!mounted) return;

      if (dialogContext.mounted) {
        Navigator.of(dialogContext).pop();
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result['message']?.toString() ?? 'Withdrawal request rejected.',
          ),
          backgroundColor: Colors.orange,
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Uint8List? _decodeReceiptImage(dynamic value) {
    if (value is! String || !value.startsWith('data:image/')) {
      return null;
    }

    final commaIndex = value.indexOf(',');
    if (commaIndex < 0) return null;

    try {
      return base64Decode(value.substring(commaIndex + 1));
    } catch (_) {
      return null;
    }
  }

  Widget _statePanel({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    Widget? action,
  }) {
    return Center(
      child: Container(
        margin: const EdgeInsets.all(24),
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: color.withValues(alpha: 0.2)),
          boxShadow: [
            BoxShadow(color: color.withValues(alpha: 0.08), blurRadius: 20),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 38),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: navy,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.black54, fontSize: 13),
            ),
            if (action != null) ...[const SizedBox(height: 15), action],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (FirebaseAuth.instance.currentUser == null) {
      return _statePanel(
        icon: Icons.lock_rounded,
        title: 'Sign in required',
        subtitle: 'Sign in to access transaction management.',
        color: purple,
      );
    }

    return Container(
      color: background,
      child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _transactionsStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _statePanel(
              icon: Icons.cloud_off_rounded,
              title: 'Unable to load transactions',
              subtitle: 'Check your connection and access permissions.',
              color: Colors.red,
              action: FilledButton.icon(
                onPressed: () => setState(() {}),
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Retry'),
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return _statePanel(
              icon: Icons.sync_rounded,
              title: 'Loading transactions',
              subtitle: 'Getting the latest transaction records.',
              color: purple,
              action: const SizedBox(
                width: 26,
                height: 26,
                child: CircularProgressIndicator(strokeWidth: 3, color: purple),
              ),
            );
          }

          final transactions = (snapshot.data?.docs ?? [])
              .map((doc) => <String, dynamic>{...doc.data(), 'id': doc.id})
              .toList();

          final total = transactions.length;

          final completed = transactions.where((item) {
            final status = _text(item['status'], '').toLowerCase();
            return status == 'completed' ||
                status == 'success' ||
                status == 'successful';
          }).length;

          final pending = transactions.where((item) {
            final status = _text(item['status'], '').toLowerCase();
            return status == 'pending' || status == 'processing';
          }).length;

          final failed = transactions.where((item) {
            final status = _text(item['status'], '').toLowerCase();
            return status == 'failed' ||
                status == 'cancelled' ||
                status == 'canceled';
          }).length;

          final filtered =
              transactions.where((item) {
                return _matches(item, item['id'].toString());
              }).toList()..sort((a, b) {
                final dateA = _date(a['date']);
                final dateB = _date(b['date']);

                if (dateA == null && dateB == null) return 0;
                if (dateA == null) return 1;
                if (dateB == null) return -1;

                return dateB.compareTo(dateA);
              });

          return LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxWidth < 650;

              return ListView(
                padding: EdgeInsets.all(compact ? 14 : 24),
                children: [
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [purple, pink, blue],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: purple.withValues(alpha: 0.22),
                          blurRadius: 22,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(13),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.20),
                            borderRadius: BorderRadius.circular(17),
                          ),
                          child: const Icon(
                            Icons.receipt_long_rounded,
                            color: Colors.white,
                            size: 34,
                          ),
                        ),
                        const SizedBox(width: 15),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Transaction Management',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 21,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              SizedBox(height: 7),
                              Text(
                                'Monitor wallet transactions in real time',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  _sectionTitle(
                    'Transaction Overview',
                    'Live summary of transaction statuses',
                    Icons.analytics_rounded,
                    purple,
                  ),
                  const SizedBox(height: 14),
                  GridView.count(
                    crossAxisCount: compact ? 2 : 4,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: compact ? 0.45 : 0.95,
                    children: [
                      _gradientStat(
                        title: 'Total Transactions',
                        value: '$total',
                        icon: Icons.receipt_long_rounded,
                        colors: const [purple, Color(0xFF9877FF)],
                      ),
                      _gradientStat(
                        title: 'Completed',
                        value: '$completed',
                        icon: Icons.check_circle_rounded,
                        colors: const [green, Color(0xFF54D6AD)],
                      ),
                      _gradientStat(
                        title: 'Pending',
                        value: '$pending',
                        icon: Icons.schedule_rounded,
                        colors: const [orange, Color(0xFFFFC76B)],
                      ),
                      _gradientStat(
                        title: 'Failed / Cancelled',
                        value: '$failed',
                        icon: Icons.error_rounded,
                        colors: const [Color(0xFFEF4444), pink],
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  _sectionTitle(
                    'All Transactions',
                    'Search, filter, and open a transaction to see details',
                    Icons.manage_search_rounded,
                    blue,
                  ),
                  const SizedBox(height: 15),

                  // setState updates the filter; the Firestore stream
                  // remains the same stream and is not resubscribed.
                  TextField(
                    controller: _searchController,
                    onChanged: (value) {
                      setState(() {
                        _searchQuery = value;
                      });
                    },
                    decoration: InputDecoration(
                      hintText: 'Search ID, bank, wallet, user, or title...',
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: purple,
                      ),
                      suffixIcon: _searchQuery.isEmpty
                          ? null
                          : IconButton(
                              onPressed: () {
                                _searchController.clear();
                                setState(() {
                                  _searchQuery = '';
                                });
                              },
                              icon: const Icon(
                                Icons.close_rounded,
                                color: pink,
                              ),
                            ),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.all(16),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15),
                        borderSide: BorderSide(
                          color: purple.withValues(alpha: 0.18),
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15),
                        borderSide: const BorderSide(color: purple, width: 1.6),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  if (compact)
                    Column(
                      children: [
                        // LEFT: STATUS FILTER
                        _filterDropdown(
                          value: _statusFilter,
                          color: pink,
                          options: const ['All', 'Completed', 'Pending'],
                          onChanged: (value) {
                            if (value != null) {
                              setState(() {
                                _statusFilter = value;
                              });
                            }
                          },
                        ),
                        const SizedBox(height: 10),

                        // RIGHT: TYPE FILTER
                        _filterDropdown(
                          value: _typeFilter,
                          color: blue,
                          options: const [
                            'All',
                            'Transfer',
                            'Deposit',
                            'Withdrawal',
                            'Receive',
                          ],
                          onChanged: (value) {
                            if (value != null) {
                              setState(() {
                                _typeFilter = value;
                              });
                            }
                          },
                        ),
                      ],
                    )
                  else
                    Row(
                      children: [
                        // LEFT: STATUS FILTER
                        Expanded(
                          child: _filterDropdown(
                            value: _statusFilter,
                            color: pink,
                            options: const ['All', 'Completed', 'Pending'],
                            onChanged: (value) {
                              if (value != null) {
                                setState(() {
                                  _statusFilter = value;
                                });
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 12),

                        // RIGHT: TYPE FILTER
                        Expanded(
                          child: _filterDropdown(
                            value: _typeFilter,
                            color: blue,
                            options: const [
                              'All',
                              'Transfer',
                              'Deposit',
                              'Withdrawal',
                              'Receive',
                            ],
                            onChanged: (value) {
                              if (value != null) {
                                setState(() {
                                  _typeFilter = value;
                                });
                              }
                            },
                          ),
                        ),
                      ],
                    ),

                  const SizedBox(height: 15),

                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          purple.withValues(alpha: 0.10),
                          blue.withValues(alpha: 0.08),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.filter_alt_rounded, color: purple),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${filtered.length} transaction(s) found',
                            style: const TextStyle(
                              color: navy,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: _resetFilters,
                          child: const Text(
                            'Reset',
                            style: TextStyle(color: pink),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 13),

                  if (filtered.isEmpty)
                    _statePanel(
                      icon: Icons.search_off_rounded,
                      title: 'No transactions found',
                      subtitle: 'Try another search term or reset the filters.',
                      color: orange,
                      action: OutlinedButton.icon(
                        onPressed: _resetFilters,
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Clear Filters'),
                      ),
                    )
                  else
                    ...filtered.map(
                      (item) => _transactionCard(item['id'].toString(), item),
                    ),

                  const SizedBox(height: 20),
                  Center(
                    child: _pill(
                      'Read-only admin view',
                      purple,
                      icon: Icons.verified_user_rounded,
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
