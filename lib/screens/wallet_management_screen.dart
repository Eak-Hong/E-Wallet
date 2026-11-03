import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'dart:convert';

import 'package:http/http.dart' as http;

const Color _walletNavy = Color(0xFF20134D);
const Color _walletPurple = Color(0xFF7047EB);
const Color _walletBackground = Color(0xFFF5F5FF);
const Color _walletBlue = Color(0xFF3182F6);
const Color _walletGreen = Color(0xFF10B981);
const Color _walletPink = Color(0xFFEC4899);
const Color _walletOrange = Color(0xFFF59E0B);

const List<Color> _walletAvatarColors = [
  Color(0xFFEDE9FE),
  Color(0xFFDBEAFE),
  Color(0xFFD1FAE5),
  Color(0xFFFCE7F3),
  Color(0xFFFEF3C7),
  Color(0xFFFFEDD5),
];

class WalletManagementScreen extends StatefulWidget {
  const WalletManagementScreen({super.key});

  @override
  State<WalletManagementScreen> createState() => _WalletManagementScreenState();
}

class _WalletManagementScreenState extends State<WalletManagementScreen> {
  final TextEditingController _searchController = TextEditingController();

  late final Future<bool> _adminAccessFuture;

  String _filter = 'All wallets';

  @override
  void initState() {
    super.initState();
    _adminAccessFuture = _checkAdminAccess();
  }

  Future<bool> _checkAdminAccess() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return false;

    final result = await user.getIdTokenResult(true);
    return result.claims?['admin'] == true;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _text(dynamic value) {
    return value?.toString().trim() ?? '';
  }

  double _number(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0.0;
  }

  String _money(double amount) {
    return '\$${amount.toStringAsFixed(2)}';
  }

  String _dateText(dynamic value) {
    DateTime? date;

    if (value is Timestamp) {
      date = value.toDate();
    } else if (value is DateTime) {
      date = value;
    }

    if (date == null) return 'Not available';

    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}';
  }

  Color _avatarColor(String uid) {
    return _walletAvatarColors[uid.hashCode.abs() % _walletAvatarColors.length];
  }

  Color _avatarForeground(String uid) {
    const colors = [
      _walletPurple,
      _walletBlue,
      _walletGreen,
      _walletPink,
      _walletOrange,
      Color(0xFFEA580C),
    ];

    return colors[uid.hashCode.abs() % colors.length];
  }

  List<QueryDocumentSnapshot<Map<String, dynamic>>> _filterWallets(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> wallets,
    Map<String, Map<String, dynamic>> usersByUid,
  ) {
    final query = _searchController.text.trim().toLowerCase();

    final filtered = wallets.where((document) {
      final data = document.data();
      final uid = document.id;
      final owner = usersByUid[uid] ?? {};

      final walletId = _text(data['walletId']).toLowerCase();
      final name = _text(owner['fullName']).toLowerCase();
      final email = _text(owner['email']).toLowerCase();
      final accountNumber = _text(owner['accountNumber']).toLowerCase();
      final currency = _text(data['currency']).toUpperCase();
      final balance = _number(data['balance']);

      final matchesSearch =
          query.isEmpty ||
          walletId.toLowerCase().contains(query) ||
          name.contains(query) ||
          email.contains(query) ||
          accountNumber.contains(query) ||
          uid.toLowerCase().contains(query);

      final matchesFilter = switch (_filter) {
        'With balance' => balance > 0,
        'Zero balance' => balance == 0,
        'USD wallets' => currency == 'USD',
        _ => true,
      };

      return matchesSearch && matchesFilter;
    }).toList();

    filtered.sort((a, b) {
      final walletA = _text(a.data()['walletId']).toLowerCase();
      final walletB = _text(b.data()['walletId']).toLowerCase();

      return walletA.compareTo(walletB);
    });

    return filtered;
  }

  Widget _headerPill(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: Colors.white),
          const SizedBox(width: 7),
          Text(
            text,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryCard({
    required String label,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.22)),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.08),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [color, color.withValues(alpha: 0.72)],
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: Colors.white, size: 26),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _walletNavy,
                    fontSize: 25,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  label,
                  style: const TextStyle(
                    color: _walletNavy,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 10),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title, int count) {
    return Row(
      children: [
        Container(
          width: 5,
          height: 30,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [_walletPurple, _walletPink],
            ),
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              color: _walletNavy,
              fontSize: 21,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: const Color(0xFFEDE9FE),
            borderRadius: BorderRadius.circular(30),
          ),
          child: Text(
            '$count found',
            style: const TextStyle(
              color: _walletPurple,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }

  Widget _searchField() {
    return TextField(
      controller: _searchController,
      onChanged: (_) => setState(() {}),
      decoration: InputDecoration(
        hintText: 'Search Wallet ID, name, email or UID',
        hintStyle: TextStyle(color: Colors.grey.shade500, fontSize: 12),
        prefixIcon: const Icon(Icons.search_rounded, color: _walletPurple),
        suffixIcon: _searchController.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Clear search',
                onPressed: () {
                  _searchController.clear();
                  setState(() {});
                },
                icon: const Icon(Icons.close_rounded, color: _walletPink),
              ),
        filled: true,
        fillColor: const Color(0xFFF9F8FF),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFE7E5F5)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFE7E5F5)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _walletPurple, width: 1.7),
        ),
      ),
    );
  }

  Widget _filterDropdown() {
    return DropdownButtonFormField<String>(
      initialValue: _filter,
      isExpanded: true,
      icon: const Icon(Icons.keyboard_arrow_down_rounded, color: _walletPurple),
      decoration: InputDecoration(
        labelText: 'Filter wallets',
        labelStyle: const TextStyle(
          color: _walletPurple,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
        prefixIcon: const Icon(Icons.filter_list_rounded, color: _walletPurple),
        filled: true,
        fillColor: const Color(0xFFF9F8FF),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 15,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFE7E5F5)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFE7E5F5)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _walletPurple, width: 1.7),
        ),
      ),
      items: const [
        DropdownMenuItem(value: 'All wallets', child: Text('All wallets')),
        DropdownMenuItem(value: 'With balance', child: Text('With balance')),
        DropdownMenuItem(value: 'Zero balance', child: Text('Zero balance')),
        DropdownMenuItem(value: 'USD wallets', child: Text('USD wallets')),
      ],
      onChanged: (value) {
        if (value != null) {
          setState(() => _filter = value);
        }
      },
    );
  }

  Widget _infoChip({
    required IconData icon,
    required String text,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: color.withValues(alpha: 0.16)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 13),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 10,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showWalletDetails({
    required QueryDocumentSnapshot<Map<String, dynamic>> walletDocument,
    required Map<String, dynamic> owner,
  }) {
    final data = walletDocument.data();

    final walletId = _text(data['walletId']);
    final balance = _number(data['balance']);
    final currency = _text(data['currency']).isEmpty
        ? 'USD'
        : _text(data['currency']).toUpperCase();

    final name = _text(owner['fullName']);
    final email = _text(owner['email']);
    final phone = _text(owner['phone']);
    final accountNumber = _text(owner['accountNumber']);

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [_walletPurple, _walletPink],
                  ),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: const Icon(
                  Icons.account_balance_wallet_rounded,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'WALLET DETAILS',
                      style: TextStyle(
                        color: _walletPurple,
                        fontSize: 10,
                        letterSpacing: 1.2,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Wallet information',
                      style: TextStyle(
                        color: _walletNavy,
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          content: SizedBox(
            width: 450,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xFF5B2CC9),
                          _walletPurple,
                          Color(0xFF9B5DE5),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'AVAILABLE BALANCE',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 10,
                            letterSpacing: 1.1,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '$currency ${balance.toStringAsFixed(2)}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          walletId.isEmpty
                              ? 'Wallet ID not assigned'
                              : walletId,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  _detailRow(
                    Icons.person_rounded,
                    'Owner',
                    name.isEmpty ? 'Unknown user' : name,
                    _walletPurple,
                  ),
                  _detailRow(Icons.email_rounded, 'Email', email, _walletBlue),
                  _detailRow(Icons.phone_rounded, 'Phone', phone, _walletGreen),
                  _detailRow(
                    Icons.credit_card_rounded,
                    'Account number',
                    accountNumber,
                    _walletOrange,
                  ),
                  _detailRow(
                    Icons.payments_rounded,
                    'Currency',
                    currency,
                    _walletPink,
                  ),
                  _detailRow(
                    Icons.fingerprint_rounded,
                    'Firebase UID',
                    walletDocument.id,
                    _walletPurple,
                  ),
                  _detailRow(
                    Icons.update_rounded,
                    'Last updated',
                    _dateText(data['updatedAt']),
                    _walletBlue,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            OutlinedButton.icon(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                _editWalletAccountNumber(uid: walletDocument.id, owner: owner);
              },
              icon: const Icon(Icons.edit_rounded),
              label: const Text('Edit User Information'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: _walletPurple,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _editWalletAccountNumber({
    required String uid,
    required Map<String, dynamic> owner,
  }) async {
    final nameController = TextEditingController(
      text: _text(owner['fullName']),
    );
    final phoneController = TextEditingController(text: _text(owner['phone']));
    final accountController = TextEditingController(
      text: _text(owner['accountNumber']),
    );

    try {
      final updated = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          bool isSaving = false;
          String? errorMessage;

          return StatefulBuilder(
            builder: (context, setDialogState) {
              Future<void> save() async {
                final fullName = nameController.text.trim();
                final phone = phoneController.text.trim();
                final accountNumber = accountController.text.trim();

                if (fullName.isEmpty) {
                  setDialogState(() {
                    errorMessage = 'Full name is required.';
                  });
                  return;
                }

                if (accountNumber.isEmpty) {
                  setDialogState(() {
                    errorMessage = 'Account number is required.';
                  });
                  return;
                }

                setDialogState(() {
                  isSaving = true;
                  errorMessage = null;
                });

                try {
                  final user = FirebaseAuth.instance.currentUser;
                  if (user == null) {
                    throw Exception('Please sign in again.');
                  }

                  final token = await user.getIdToken(true);
                  if (token == null) {
                    throw Exception('Unable to verify your account.');
                  }

                  final response = await http.post(
                    Uri.parse(
                      'https://ewallet-boss-backend.onrender.com/admin/updateUserProfile',
                    ),
                    headers: {
                      'Content-Type': 'application/json',
                      'Authorization': 'Bearer $token',
                    },
                    body: jsonEncode({
                      'uid': uid,
                      'fullName': fullName,
                      'phone': phone,
                      'accountNumber': accountNumber,
                    }),
                  );

                  final result = jsonDecode(response.body);

                  if (response.statusCode != 200 || result['success'] != true) {
                    throw Exception(
                      result['message'] ?? 'Unable to update user information.',
                    );
                  }

                  if (dialogContext.mounted) {
                    Navigator.of(dialogContext).pop(true);
                  }
                } catch (e) {
                  setDialogState(() {
                    errorMessage = e.toString().replaceFirst('Exception: ', '');
                    isSaving = false;
                  });
                }
              }

              return AlertDialog(
                title: const Text('Edit User Information'),
                content: SizedBox(
                  width: 400,
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextField(
                          controller: nameController,
                          enabled: !isSaving,
                          decoration: const InputDecoration(
                            labelText: 'Full Name',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: phoneController,
                          enabled: !isSaving,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(
                            labelText: 'Phone Number',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: accountController,
                          enabled: !isSaving,
                          decoration: const InputDecoration(
                            labelText: 'Account Number',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        if (errorMessage != null) ...[
                          const SizedBox(height: 12),
                          Text(
                            errorMessage!,
                            style: const TextStyle(color: Colors.red),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: isSaving
                        ? null
                        : () => Navigator.of(dialogContext).pop(false),
                    child: const Text('Cancel'),
                  ),
                  FilledButton(
                    onPressed: isSaving ? null : save,
                    child: isSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Save'),
                  ),
                ],
              );
            },
          );
        },
      );

      if (updated == true && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('User information updated successfully.'),
          ),
        );
      }
    } finally {
      nameController.dispose();
      phoneController.dispose();
      accountController.dispose();
    }
  }

  Widget _detailRow(IconData icon, String label, String value, Color color) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F7FF),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.15)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 19),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: Colors.grey,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                SelectableText(
                  value.isEmpty ? 'Not provided' : value,
                  style: const TextStyle(
                    color: _walletNavy,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWalletList(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> wallets,
    Map<String, Map<String, dynamic>> usersByUid,
  ) {
    final filteredWallets = _filterWallets(wallets, usersByUid);

    final walletsWithBalance = wallets.where((document) {
      return _number(document.data()['balance']) > 0;
    }).length;

    // Only sum USD balances together. Do not mix currencies.
    final totalUsdBalance = wallets.fold<double>(0.0, (total, document) {
      final data = document.data();
      final currency = _text(data['currency']).isEmpty
          ? 'USD'
          : _text(data['currency']).toUpperCase();

      if (currency != 'USD') return total;

      return total + _number(data['balance']);
    });

    return LayoutBuilder(
      builder: (context, pageConstraints) {
        final isWide = pageConstraints.maxWidth >= 1000;

        return ListView(
          padding: EdgeInsets.all(isWide ? 28 : 18),
          children: [
            Container(
              padding: EdgeInsets.all(isWide ? 30 : 24),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFF5B2CC9),
                    _walletPurple,
                    Color(0xFF9B5DE5),
                    Color(0xFFEC4899),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(26),
                boxShadow: [
                  BoxShadow(
                    color: _walletPurple.withValues(alpha: 0.22),
                    blurRadius: 24,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Stack(
                children: [
                  Positioned(
                    right: -10,
                    top: -16,
                    child: Icon(
                      Icons.account_balance_wallet_rounded,
                      size: isWide ? 150 : 105,
                      color: Colors.white.withValues(alpha: 0.10),
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(30),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.22),
                          ),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.admin_panel_settings_rounded,
                              color: Colors.white,
                              size: 16,
                            ),
                            SizedBox(width: 7),
                            Text(
                              'ADMIN PANEL',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        'Wallet Management',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: isWide ? 32 : 26,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 9),
                      ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: 470),
                        child: Text(
                          'Monitor wallet balances, inspect wallet IDs, and view account ownership.',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            height: 1.6,
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        children: [
                          _headerPill(
                            Icons.account_balance_wallet_rounded,
                            '${wallets.length} wallets',
                          ),
                          _headerPill(
                            Icons.visibility_rounded,
                            'Read-only monitoring',
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Summary cards
            LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth >= 1000 ? 3 : 1;

                return GridView.count(
                  crossAxisCount: columns,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 14,
                  childAspectRatio: columns == 1 ? 3.2 : 1.55,
                  children: [
                    _summaryCard(
                      label: 'Total wallets',
                      value: wallets.length.toString(),
                      subtitle: 'Wallet records found',
                      icon: Icons.account_balance_wallet_rounded,
                      color: _walletBlue,
                    ),
                    _summaryCard(
                      label: 'With balance',
                      value: walletsWithBalance.toString(),
                      subtitle: 'Wallets with balance above zero',
                      icon: Icons.account_balance_rounded,
                      color: _walletGreen,
                    ),
                    _summaryCard(
                      label: 'Combined USD balance',
                      value: _money(totalUsdBalance),
                      subtitle: 'USD wallets only',
                      icon: Icons.payments_rounded,
                      color: _walletPink,
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 28),

            _sectionTitle('Wallet Accounts', filteredWallets.length),
            const SizedBox(height: 16),

            // Search and filter panel
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFE7E5F5)),
                boxShadow: [
                  BoxShadow(
                    color: _walletPurple.withValues(alpha: 0.04),
                    blurRadius: 16,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 650;

                  if (wide) {
                    return Row(
                      children: [
                        Expanded(child: _searchField()),
                        const SizedBox(width: 12),
                        SizedBox(width: 190, child: _filterDropdown()),
                      ],
                    );
                  }

                  return Column(
                    children: [
                      _searchField(),
                      const SizedBox(height: 12),
                      _filterDropdown(),
                    ],
                  );
                },
              ),
            ),
            const SizedBox(height: 14),

            Row(
              children: [
                Expanded(
                  child: Text(
                    '${filteredWallets.length} result(s)',
                    style: TextStyle(
                      color: Colors.grey.shade700,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                TextButton.icon(
                  style: TextButton.styleFrom(foregroundColor: _walletPurple),
                  onPressed: () {
                    setState(() {
                      _searchController.clear();
                      _filter = 'All wallets';
                    });
                  },
                  icon: const Icon(Icons.filter_alt_off_rounded),
                  label: const Text('Clear filters'),
                ),
              ],
            ),
            const SizedBox(height: 8),

            if (filteredWallets.isEmpty)
              Container(
                padding: const EdgeInsets.all(36),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: const Color(0xFFE7E5F5)),
                ),
                child: const Column(
                  children: [
                    CircleAvatar(
                      radius: 34,
                      backgroundColor: Color(0xFFEDE9FE),
                      child: Icon(
                        Icons.account_balance_wallet_outlined,
                        size: 34,
                        color: _walletPurple,
                      ),
                    ),
                    SizedBox(height: 16),
                    Text(
                      'No wallets found',
                      style: TextStyle(
                        color: _walletNavy,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    SizedBox(height: 7),
                    Text(
                      'Try another search term or change your filter.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                  ],
                ),
              )
            else
              ...filteredWallets.map((document) {
                final data = document.data();
                final uid = document.id;
                final owner = usersByUid[uid] ?? {};

                final walletId = _text(data['walletId']);
                final name = _text(owner['fullName']);
                final email = _text(owner['email']);
                final currency = _text(data['currency']).isEmpty
                    ? 'USD'
                    : _text(data['currency']).toUpperCase();
                final balance = _number(data['balance']);

                final displayName = name.isEmpty ? 'Unknown user' : name;

                return Container(
                  margin: const EdgeInsets.only(bottom: 13),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFE7E5F5)),
                    boxShadow: [
                      BoxShadow(
                        color: _walletPurple.withValues(alpha: 0.045),
                        blurRadius: 14,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(20),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () => _showWalletDetails(
                        walletDocument: document,
                        owner: owner,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CircleAvatar(
                              radius: 27,
                              backgroundColor: _avatarColor(uid),
                              child: Icon(
                                Icons.account_balance_wallet_rounded,
                                color: _avatarForeground(uid),
                                size: 25,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    walletId.isEmpty
                                        ? 'Wallet ID not assigned'
                                        : walletId,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: _walletNavy,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    displayName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: Colors.grey.shade700,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  if (email.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.email_outlined,
                                          color: _walletBlue,
                                          size: 14,
                                        ),
                                        const SizedBox(width: 5),
                                        Expanded(
                                          child: Text(
                                            email,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              color: Colors.grey.shade600,
                                              fontSize: 11,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 7,
                                    children: [
                                      _infoChip(
                                        icon: Icons.payments_rounded,
                                        text: currency,
                                        color: _walletBlue,
                                      ),
                                      _infoChip(
                                        icon: balance > 0
                                            ? Icons.check_circle_rounded
                                            : Icons
                                                  .account_balance_wallet_outlined,
                                        text: balance > 0
                                            ? 'Has balance'
                                            : 'Zero balance',
                                        color: balance > 0
                                            ? _walletGreen
                                            : _walletOrange,
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  _money(balance),
                                  style: const TextStyle(
                                    color: _walletGreen,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Container(
                                  width: 34,
                                  height: 34,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFEDE9FE),
                                    borderRadius: BorderRadius.circular(11),
                                  ),
                                  child: const Icon(
                                    Icons.chevron_right_rounded,
                                    color: _walletPurple,
                                    size: 22,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }),
          ],
        );
      },
    );
  }

  Widget _errorPanel({
    required String title,
    required String message,
    required VoidCallback onRetry,
  }) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 500),
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: const Color(0xFFE7E5F5)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircleAvatar(
                radius: 30,
                backgroundColor: Color(0xFFFEE2E2),
                child: Icon(
                  Icons.cloud_off_rounded,
                  color: Colors.redAccent,
                  size: 30,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: _walletNavy,
                  fontWeight: FontWeight.w900,
                  fontSize: 18,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey.shade700, fontSize: 12),
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: _walletPurple,
                  foregroundColor: Colors.white,
                ),
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _adminAccessFuture,
      builder: (context, accessSnapshot) {
        if (accessSnapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: _walletPurple),
          );
        }

        if (accessSnapshot.hasError || accessSnapshot.data != true) {
          return Container(
            color: _walletBackground,
            child: const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircleAvatar(
                      radius: 34,
                      backgroundColor: Color(0xFFFEE2E2),
                      child: Icon(
                        Icons.lock_rounded,
                        size: 34,
                        color: Colors.redAccent,
                      ),
                    ),
                    SizedBox(height: 16),
                    Text(
                      'Admin access required',
                      style: TextStyle(
                        color: _walletNavy,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Your account does not have the admin claim.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        return Container(
          color: _walletBackground,
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('wallets')
                .snapshots(),
            builder: (context, walletSnapshot) {
              if (walletSnapshot.hasError) {
                return _errorPanel(
                  title: 'Unable to load wallets',
                  message: '${walletSnapshot.error}',
                  onRetry: () => setState(() {}),
                );
              }

              if (!walletSnapshot.hasData) {
                return const Center(
                  child: CircularProgressIndicator(color: _walletPurple),
                );
              }

              final wallets = walletSnapshot.data!.docs;

              return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: FirebaseFirestore.instance
                    .collection('users')
                    .snapshots(),
                builder: (context, userSnapshot) {
                  if (userSnapshot.hasError) {
                    return _errorPanel(
                      title: 'Unable to load wallet owners',
                      message: '${userSnapshot.error}',
                      onRetry: () => setState(() {}),
                    );
                  }

                  if (!userSnapshot.hasData) {
                    return const Center(
                      child: CircularProgressIndicator(color: _walletPurple),
                    );
                  }

                  final usersByUid = <String, Map<String, dynamic>>{
                    for (final document in userSnapshot.data!.docs)
                      document.id: document.data(),
                  };

                  return _buildWalletList(wallets, usersByUid);
                },
              );
            },
          ),
        );
      },
    );
  }
}
