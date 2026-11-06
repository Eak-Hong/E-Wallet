import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'dart:convert';

import 'package:http/http.dart' as http;

const Color _usersNavy = Color(0xFF20134D);
const Color _usersPurple = Color(0xFF7047EB);
const Color _usersBackground = Color(0xFFF5F5FF);
const Color _usersBlue = Color(0xFF3182F6);
const Color _usersGreen = Color(0xFF10B981);
const Color _usersPink = Color(0xFFEC4899);
const Color _usersOrange = Color(0xFFF59E0B);

const List<Color> _avatarColors = [
  Color(0xFFEDE9FE),
  Color(0xFFDBEAFE),
  Color(0xFFD1FAE5),
  Color(0xFFFCE7F3),
  Color(0xFFFEF3C7),
  Color(0xFFFFEDD5),
];

class UserManagementScreen extends StatefulWidget {
  const UserManagementScreen({super.key});

  @override
  State<UserManagementScreen> createState() => _UserManagementScreenState();
}

class _UserManagementScreenState extends State<UserManagementScreen> {
  final TextEditingController _searchController = TextEditingController();

  late final Future<bool> _adminAccessFuture;

  String _filter = 'All users';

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

  Color _avatarColor(String id) {
    final index = id.hashCode.abs() % _avatarColors.length;
    return _avatarColors[index];
  }

  Color _avatarForeground(String id) {
    final colors = [
      _usersPurple,
      _usersBlue,
      _usersGreen,
      _usersPink,
      _usersOrange,
      const Color(0xFFEA580C),
    ];

    return colors[id.hashCode.abs() % colors.length];
  }

  List<QueryDocumentSnapshot<Map<String, dynamic>>> _filterUsers(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> users,
  ) {
    final query = _searchController.text.trim().toLowerCase();

    final filtered = users.where((document) {
      final data = document.data();

      final name = _text(data['fullName']).toLowerCase();
      final email = _text(data['email']).toLowerCase();
      final phone = _text(data['phone']).toLowerCase();
      final accountNumber = _text(data['accountNumber']).toLowerCase();
      final uid = document.id.toLowerCase();

      final matchesSearch =
          query.isEmpty ||
          name.contains(query) ||
          email.contains(query) ||
          phone.contains(query) ||
          accountNumber.contains(query) ||
          uid.contains(query);

      final matchesFilter = switch (_filter) {
        'Has phone' => phone.isNotEmpty,
        'Missing phone' => phone.isEmpty,
        _ => true,
      };

      return matchesSearch && matchesFilter;
    }).toList();

    filtered.sort((a, b) {
      final nameA = _text(a.data()['fullName']).toLowerCase();
      final nameB = _text(b.data()['fullName']).toLowerCase();

      return nameA.compareTo(nameB);
    });

    return filtered;
  }

  Future<void> _setUserDisabled(
    QueryDocumentSnapshot<Map<String, dynamic>> document,
    bool disabled,
  ) async {
    final data = document.data();
    final name = _text(data['fullName']);
    final displayName = name.isEmpty ? _text(data['email']) : name;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(disabled ? 'Disable User?' : 'Enable User?'),
        content: Text(
          disabled
              ? 'Are you sure you want to disable $displayName?\n\n'
                    'They will not be able to sign in or use their personal wallet. '
                    'Their balance, profile, and transaction history will be preserved.'
              : 'Are you sure you want to enable $displayName?\n\n'
                    'They will be able to sign in and use their personal wallet again.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: disabled ? Colors.orange : _usersGreen,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(disabled ? 'Disable Account' : 'Enable Account'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    bool loadingDialogOpen = false;

    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        throw Exception('Please sign in again.');
      }

      final idToken = await user.getIdToken(true);

      if (idToken == null) {
        throw Exception('Unable to verify your admin account.');
      }

      if (!mounted) return;

      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => AlertDialog(
          content: Row(
            children: [
              const CircularProgressIndicator(),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  disabled
                      ? 'Disabling user account...'
                      : 'Enabling user account...',
                ),
              ),
            ],
          ),
        ),
      );
      loadingDialogOpen = true;

      final response = await http.post(
        Uri.parse(
          'https://ewallet-boss-backend.onrender.com/admin/setUserDisabled',
        ),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $idToken',
        },
        body: jsonEncode({'uid': document.id, 'disabled': disabled}),
      );

      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop();
      }
      loadingDialogOpen = false;

      final result = jsonDecode(response.body);

      if (response.statusCode != 200 || result['success'] != true) {
        throw Exception(
          result['message'] ?? 'Unable to update user account status.',
        );
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result['message']),
          backgroundColor: _usersGreen,
        ),
      );
    } catch (error) {
      if (!mounted) return;

      if (loadingDialogOpen) {
        Navigator.of(context, rootNavigator: true).pop();
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _deleteUser(
    QueryDocumentSnapshot<Map<String, dynamic>> document,
  ) async {
    final data = document.data();
    final name = _text(data['fullName']);
    final email = _text(data['email']);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete User?'),
        content: Text(
          'Are you sure you want to permanently delete '
          '${name.isEmpty ? email : name}?\n\n'
          'This will delete the Firebase Authentication account, '
          'user profile, and personal wallet. This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete User'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    bool loadingDialogOpen = false;

    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        throw Exception('Please sign in again.');
      }

      final idToken = await user.getIdToken(true);

      if (idToken == null) {
        throw Exception('Unable to verify your admin account.');
      }

      if (!mounted) return;

      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => const AlertDialog(
          content: Row(
            children: [
              CircularProgressIndicator(),
              SizedBox(width: 16),
              Expanded(child: Text('Deleting user account...')),
            ],
          ),
        ),
      );
      loadingDialogOpen = true;

      final response = await http.post(
        Uri.parse('https://ewallet-boss-backend.onrender.com/admin/deleteUser'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $idToken',
        },
        body: jsonEncode({'uid': document.id}),
      );

      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop();
      }
      loadingDialogOpen = false;

      final result = jsonDecode(response.body);

      if (response.statusCode != 200 || result['success'] != true) {
        throw Exception(result['message'] ?? 'Unable to delete user account.');
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result['message'] ?? 'User deleted successfully.'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (error) {
      if (!mounted) return;

      if (loadingDialogOpen && mounted) {
        Navigator.of(context, rootNavigator: true).pop();
        loadingDialogOpen = false;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showUserDetails(QueryDocumentSnapshot<Map<String, dynamic>> document) {
    final data = document.data();

    final name = _text(data['fullName']);
    final email = _text(data['email']);
    final phone = _text(data['phone']);
    final accountNumber = _text(data['accountNumber']);
    final createdAt = _dateText(data['createdAt']);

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
              CircleAvatar(
                radius: 25,
                backgroundColor: _avatarColor(document.id),
                child: Text(
                  name.isEmpty ? '?' : name.substring(0, 1).toUpperCase(),
                  style: TextStyle(
                    color: _avatarForeground(document.id),
                    fontWeight: FontWeight.w900,
                    fontSize: 19,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'USER DETAILS',
                      style: TextStyle(
                        color: _usersPurple,
                        fontSize: 10,
                        letterSpacing: 1.2,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      name.isEmpty ? 'Unnamed user' : name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _usersNavy,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          content: SizedBox(
            width: 440,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _detailRow(Icons.email_rounded, 'Email', email, _usersBlue),
                  _detailRow(Icons.phone_rounded, 'Phone', phone, _usersGreen),
                  _detailRow(
                    Icons.credit_card_rounded,
                    'Account number',
                    accountNumber,
                    _usersPurple,
                  ),
                  _detailRow(
                    Icons.calendar_month_rounded,
                    'Registered',
                    createdAt,
                    _usersOrange,
                  ),
                  _detailRow(
                    Icons.fingerprint_rounded,
                    'Firebase UID',
                    document.id,
                    _usersPink,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton.icon(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                _setUserDisabled(document, data['accountDisabled'] != true);
              },
              icon: Icon(
                data['accountDisabled'] == true
                    ? Icons.check_circle_outline_rounded
                    : Icons.block_rounded,
              ),
              label: Text(
                data['accountDisabled'] == true ? 'Enable' : 'Disable',
              ),
              style: TextButton.styleFrom(
                foregroundColor: data['accountDisabled'] == true
                    ? _usersGreen
                    : _usersOrange,
              ),
            ),
            TextButton.icon(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                _deleteUser(document);
              },
              icon: const Icon(Icons.delete_outline_rounded),
              label: const Text('Delete'),
              style: TextButton.styleFrom(foregroundColor: Colors.red),
            ),
            OutlinedButton.icon(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                _showEditUserDialog(document);
              },
              icon: const Icon(Icons.edit_rounded),
              label: const Text('Edit'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: _usersPurple,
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

  Future<void> _showEditUserDialog(
    QueryDocumentSnapshot<Map<String, dynamic>> document,
  ) async {
    final data = document.data();

    final nameController = TextEditingController(text: _text(data['fullName']));
    final phoneController = TextEditingController(text: _text(data['phone']));
    final accountNumberController = TextEditingController(
      text: _text(data['accountNumber']),
    );

    bool isSaving = false;
    String? errorMessage;

    try {
      final updated = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          return StatefulBuilder(
            builder: (context, setDialogState) {
              Future<void> saveChanges() async {
                final fullName = nameController.text.trim();
                final phone = phoneController.text.trim();
                final accountNumber = accountNumberController.text.trim();

                if (fullName.isEmpty) {
                  setDialogState(() {
                    errorMessage = 'Full name is required.';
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

                  final idToken = await user.getIdToken(true);

                  if (idToken == null) {
                    throw Exception('Unable to verify your account.');
                  }

                  final response = await http.post(
                    Uri.parse(
                      'https://ewallet-boss-backend.onrender.com/admin/updateUserProfile',
                    ),
                    headers: {
                      'Content-Type': 'application/json',
                      'Authorization': 'Bearer $idToken',
                    },
                    body: jsonEncode({
                      'uid': document.id,
                      'fullName': fullName,
                      'phone': phone,
                      'accountNumber': accountNumber,
                    }),
                  );

                  final result = jsonDecode(response.body);

                  if (response.statusCode != 200 || result['success'] != true) {
                    throw Exception(
                      result['message'] ?? 'Unable to update user profile.',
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
                title: const Text('Edit User Profile'),
                content: SizedBox(
                  width: 400,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(
                        controller: nameController,
                        enabled: !isSaving,
                        decoration: const InputDecoration(
                          labelText: 'Full name',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: phoneController,
                        enabled: !isSaving,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'Phone',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: accountNumberController,
                        enabled: !isSaving,
                        keyboardType: TextInputType.text,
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
                actions: [
                  TextButton(
                    onPressed: isSaving
                        ? null
                        : () => Navigator.of(dialogContext).pop(false),
                    child: const Text('Cancel'),
                  ),
                  FilledButton(
                    onPressed: isSaving ? null : saveChanges,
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
          const SnackBar(content: Text('User profile updated successfully.')),
        );
      }
    } finally {
      nameController.dispose();
      phoneController.dispose();
      accountNumberController.dispose();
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
                    color: _usersNavy,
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

  Widget _summaryCard({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
    required String subtitle,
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
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [color, color.withValues(alpha: 0.72)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: color.withValues(alpha: 0.2),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Icon(icon, color: Colors.white, size: 27),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    color: _usersNavy,
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  label,
                  style: const TextStyle(
                    color: _usersNavy,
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

  Widget _buildUserList(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> users,
  ) {
    final filteredUsers = _filterUsers(users);

    final phoneCount = users.where((document) {
      return _text(document.data()['phone']).isNotEmpty;
    }).length;

    final missingPhoneCount = users.length - phoneCount;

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
                    _usersPurple,
                    Color(0xFF9B5DE5),
                    Color(0xFFEC4899),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(26),
                boxShadow: [
                  BoxShadow(
                    color: _usersPurple.withValues(alpha: 0.22),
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
                      Icons.people_alt_rounded,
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
                          color: Colors.white.withValues(alpha: 0.18),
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
                        'User Management',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: isWide ? 32 : 26,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 9),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 470),
                        child: const Text(
                          'Manage your registered users, search accounts, and inspect user information.',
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
                            Icons.people_alt_rounded,
                            '${users.length} users',
                          ),
                          _headerPill(
                            Icons.verified_user_rounded,
                            'Live database',
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Statistics cards
            LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth >= 800 ? 3 : 1;

                return GridView.count(
                  crossAxisCount: columns,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 14,
                  childAspectRatio: columns == 1
                      ? 3.2
                      : columns == 2
                      ? 1.9
                      : 1.55,
                  children: [
                    _summaryCard(
                      label: 'Registered users',
                      value: users.length.toString(),
                      icon: Icons.people_alt_rounded,
                      color: _usersBlue,
                      subtitle: 'Total user accounts',
                    ),
                    _summaryCard(
                      label: 'With phone numbers',
                      value: phoneCount.toString(),
                      icon: Icons.phone_rounded,
                      color: _usersGreen,
                      subtitle: 'Contact information available',
                    ),
                    _summaryCard(
                      label: 'Missing phone numbers',
                      value: missingPhoneCount.toString(),
                      icon: Icons.phone_disabled_rounded,
                      color: _usersOrange,
                      subtitle: 'Contact information incomplete',
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 28),

            // Section heading
            Row(
              children: [
                Container(
                  width: 5,
                  height: 30,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [_usersPurple, _usersPink],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Registered Accounts',
                    style: TextStyle(
                      color: _usersNavy,
                      fontSize: 21,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEDE9FE),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Text(
                    '${filteredUsers.length} found',
                    style: const TextStyle(
                      color: _usersPurple,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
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
                    color: _usersPurple.withValues(alpha: 0.04),
                    blurRadius: 16,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 650;

                  final search = _searchField();
                  final filter = _filterDropdown();

                  if (wide) {
                    return Row(
                      children: [
                        Expanded(child: search),
                        const SizedBox(width: 12),
                        SizedBox(width: 190, child: filter),
                      ],
                    );
                  }

                  return Column(
                    children: [search, const SizedBox(height: 12), filter],
                  );
                },
              ),
            ),
            const SizedBox(height: 14),

            Row(
              children: [
                Expanded(
                  child: Text(
                    '${filteredUsers.length} result(s)',
                    style: TextStyle(
                      color: Colors.grey.shade700,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
                TextButton.icon(
                  style: TextButton.styleFrom(foregroundColor: _usersPurple),
                  onPressed: () {
                    setState(() {
                      _searchController.clear();
                      _filter = 'All users';
                    });
                  },
                  icon: const Icon(Icons.filter_alt_off_rounded),
                  label: const Text('Clear filters'),
                ),
              ],
            ),
            const SizedBox(height: 8),

            if (filteredUsers.isEmpty)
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
                        Icons.person_search_rounded,
                        size: 34,
                        color: _usersPurple,
                      ),
                    ),
                    SizedBox(height: 16),
                    Text(
                      'No users found',
                      style: TextStyle(
                        color: _usersNavy,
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
              ...filteredUsers.map((document) {
                final data = document.data();

                final name = _text(data['fullName']);
                final email = _text(data['email']);
                final phone = _text(data['phone']);
                final accountNumber = _text(data['accountNumber']);

                final displayName = name.isEmpty ? 'Unnamed user' : name;

                return Container(
                  margin: const EdgeInsets.only(bottom: 13),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFE7E5F5)),
                    boxShadow: [
                      BoxShadow(
                        color: _usersPurple.withValues(alpha: 0.045),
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
                      onTap: () => _showUserDetails(document),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CircleAvatar(
                              radius: 27,
                              backgroundColor: _avatarColor(document.id),
                              child: Text(
                                name.isEmpty
                                    ? '?'
                                    : name.substring(0, 1).toUpperCase(),
                                style: TextStyle(
                                  color: _avatarForeground(document.id),
                                  fontSize: 20,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    displayName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: _usersNavy,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.email_outlined,
                                        color: _usersBlue,
                                        size: 15,
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          email.isEmpty ? 'No email' : email,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: Colors.grey.shade700,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 7,
                                    children: [
                                      _infoChip(
                                        icon: Icons.phone_rounded,
                                        text: phone.isEmpty
                                            ? 'No phone'
                                            : phone,
                                        color: phone.isEmpty
                                            ? _usersOrange
                                            : _usersGreen,
                                      ),
                                      if (accountNumber.isNotEmpty)
                                        _infoChip(
                                          icon: Icons.credit_card_rounded,
                                          text: accountNumber,
                                          color: _usersPurple,
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      Icon(
                                        Icons.calendar_month_outlined,
                                        size: 13,
                                        color: Colors.grey.shade500,
                                      ),
                                      const SizedBox(width: 5),
                                      Expanded(
                                        child: Text(
                                          'Registered: ${_dateText(data['createdAt'])}',
                                          style: TextStyle(
                                            color: Colors.grey.shade600,
                                            fontSize: 11,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: const Color(0xFFEDE9FE),
                                borderRadius: BorderRadius.circular(11),
                              ),
                              child: const Icon(
                                Icons.chevron_right_rounded,
                                color: _usersPurple,
                                size: 22,
                              ),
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

  Widget _infoChip({
    required IconData icon,
    required String text,
    required Color color,
  }) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 250),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: color.withValues(alpha: 0.15)),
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

  Widget _searchField() {
    return TextField(
      controller: _searchController,
      onChanged: (_) => setState(() {}),
      decoration: InputDecoration(
        hintText: 'Search name, email, phone, account or UID',
        hintStyle: TextStyle(color: Colors.grey.shade500, fontSize: 12),
        prefixIcon: const Icon(Icons.search_rounded, color: _usersPurple),
        suffixIcon: _searchController.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Clear search',
                onPressed: () {
                  _searchController.clear();
                  setState(() {});
                },
                icon: const Icon(Icons.close_rounded, color: _usersPink),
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
          borderSide: const BorderSide(color: _usersPurple, width: 1.7),
        ),
      ),
    );
  }

  Widget _filterDropdown() {
    return DropdownButtonFormField<String>(
      initialValue: _filter,
      isExpanded: true,
      icon: const Icon(Icons.keyboard_arrow_down_rounded, color: _usersPurple),
      decoration: InputDecoration(
        labelText: 'Filter users',
        labelStyle: const TextStyle(
          color: _usersPurple,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
        prefixIcon: const Icon(Icons.filter_list_rounded, color: _usersPurple),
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
          borderSide: const BorderSide(color: _usersPurple, width: 1.7),
        ),
      ),
      items: const [
        DropdownMenuItem(value: 'All users', child: Text('All users')),
        DropdownMenuItem(value: 'Has phone', child: Text('Has phone')),
        DropdownMenuItem(value: 'Missing phone', child: Text('Missing phone')),
      ],
      onChanged: (value) {
        if (value != null) {
          setState(() => _filter = value);
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _adminAccessFuture,
      builder: (context, accessSnapshot) {
        if (accessSnapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: _usersPurple),
          );
        }

        if (accessSnapshot.hasError || accessSnapshot.data != true) {
          return Center(
            child: Container(
              margin: const EdgeInsets.all(24),
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: const Color(0xFFE7E5F5)),
              ),
              child: const Column(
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
                      color: _usersNavy,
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
          );
        }

        return Container(
          color: _usersBackground,
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance.collection('users').snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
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
                          const Text(
                            'Unable to load users',
                            style: TextStyle(
                              color: _usersNavy,
                              fontWeight: FontWeight.w900,
                              fontSize: 18,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            '${snapshot.error}',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.grey.shade700,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 18),
                          FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: _usersPurple,
                              foregroundColor: Colors.white,
                            ),
                            onPressed: () => setState(() {}),
                            icon: const Icon(Icons.refresh_rounded),
                            label: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }

              if (snapshot.connectionState == ConnectionState.waiting &&
                  !snapshot.hasData) {
                return const Center(
                  child: CircularProgressIndicator(color: _usersPurple),
                );
              }

              if (!snapshot.hasData) {
                return const Center(child: Text('No user data available.'));
              }

              return _buildUserList(snapshot.data!.docs);
            },
          ),
        );
      },
    );
  }
}
