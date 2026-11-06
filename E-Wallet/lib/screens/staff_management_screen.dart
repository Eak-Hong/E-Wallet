import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../services/app_text.dart';
import '../services/boss_request_service.dart';

class StaffManagementScreen extends StatefulWidget {
  const StaffManagementScreen({super.key});

  @override
  State<StaffManagementScreen> createState() => _StaffManagementScreenState();
}

class _StaffManagementScreenState extends State<StaffManagementScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();

  List<Map<String, dynamic>> _staff = [];

  bool _isLoading = true;
  bool _isAdding = false;
  String? _emailSendingUid;

  @override
  void initState() {
    super.initState();
    _loadStaff();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  String _text(String key) => AppText.get(key);

  void _showMessage(String message, {bool error = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? Colors.red : null,
      ),
    );
  }

  Future<void> _loadStaff() async {
    if (mounted) {
      setState(() => _isLoading = true);
    }

    try {
      final staff = await BossRequestService.getMyStaff();

      if (!mounted) return;

      setState(() {
        _staff = staff;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => _isLoading = false);

      _showMessage(e.toString().replaceFirst('Exception: ', ''), error: true);
    }
  }

  Future<void> _sendPasswordSetupEmail({
    required String email,
    required String staffUid,
  }) async {
    if (_emailSendingUid != null) return;

    setState(() => _emailSendingUid = staffUid);

    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);

      if (!mounted) return;

      _showMessage(_text('staff_email_sent'));
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      final message = e.code == 'invalid-email'
          ? 'Invalid staff email address.'
          : 'Staff account exists, but the password setup email '
                'could not be sent. Please try again.';

      _showMessage(message, error: true);
    } catch (_) {
      if (!mounted) return;

      _showMessage(
        'Unable to send password setup email. Please try again.',
        error: true,
      );
    } finally {
      if (mounted) {
        setState(() => _emailSendingUid = null);
      }
    }
  }

  Future<void> _addStaff() async {
    if (!_formKey.currentState!.validate() || _isAdding) return;

    setState(() => _isAdding = true);

    try {
      final result = await BossRequestService.addStaff(
        staffName: _nameController.text,
        staffEmail: _emailController.text,
      );

      if (!mounted) return;

      final staffUid = result['staffUid']?.toString() ?? '';
      final email = result['staffEmail']?.toString() ?? '';

      _nameController.clear();
      _emailController.clear();

      await _loadStaff();

      if (!mounted) return;

      _showMessage(_text('staff_added_successfully'));

      if (staffUid.isNotEmpty && email.isNotEmpty) {
        await _sendPasswordSetupEmail(email: email, staffUid: staffUid);
      }
    } catch (e) {
      if (!mounted) return;

      _showMessage(e.toString().replaceFirst('Exception: ', ''), error: true);
    } finally {
      if (mounted) {
        setState(() => _isAdding = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _text('manage_staff'),
          style: GoogleFonts.notoSans(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            onPressed: _loadStaff,
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadStaff,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(20),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Icon(Icons.groups_rounded, size: 64, color: scheme.primary),
                    const SizedBox(height: 12),
                    Text(
                      _text('staff_members'),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 24),

                    // ADD STAFF FORM
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                _text('add_staff'),
                                style: theme.textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 18),
                              TextFormField(
                                controller: _nameController,
                                maxLength: 80,
                                textCapitalization: TextCapitalization.words,
                                decoration: InputDecoration(
                                  labelText: _text('staff_name'),
                                  prefixIcon: const Icon(Icons.person_outline),
                                  border: const OutlineInputBorder(),
                                ),
                                validator: (value) {
                                  final name = value?.trim() ?? '';

                                  if (name.length < 2 || name.length > 80) {
                                    return _text('enter_staff_name');
                                  }

                                  return null;
                                },
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _emailController,
                                keyboardType: TextInputType.emailAddress,
                                autocorrect: false,
                                decoration: InputDecoration(
                                  labelText: _text('staff_email'),
                                  prefixIcon: const Icon(Icons.email_outlined),
                                  border: const OutlineInputBorder(),
                                ),
                                validator: (value) {
                                  final email = value?.trim() ?? '';

                                  if (!RegExp(
                                    r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
                                  ).hasMatch(email)) {
                                    return _text('enter_staff_email');
                                  }

                                  return null;
                                },
                              ),
                              const SizedBox(height: 20),
                              FilledButton.icon(
                                onPressed: _isAdding ? null : _addStaff,
                                icon: _isAdding
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Icon(Icons.person_add_alt_1),
                                label: Text(_text('add_staff')),
                                style: FilledButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 15,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 28),

                    Text(
                      _text('staff_members'),
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // STAFF LIST
                    if (_isLoading)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.all(30),
                          child: CircularProgressIndicator(),
                        ),
                      )
                    else if (_staff.isEmpty)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(28),
                          child: Column(
                            children: [
                              Icon(
                                Icons.people_outline,
                                size: 48,
                                color: scheme.onSurfaceVariant,
                              ),
                              const SizedBox(height: 12),
                              Text(_text('no_staff_members')),
                            ],
                          ),
                        ),
                      )
                    else
                      ..._staff.map((member) {
                        final name = member['name']?.toString() ?? '';
                        final email = member['email']?.toString() ?? '';
                        final uid = member['staffUid']?.toString() ?? '';
                        final status = member['status']?.toString() ?? '';

                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: scheme.primaryContainer,
                              child: Icon(
                                Icons.person_rounded,
                                color: scheme.onPrimaryContainer,
                              ),
                            ),
                            title: Text(
                              name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(email),
                                const SizedBox(height: 4),
                                Text(
                                  '${_text('staff_status')}: '
                                  '${status == 'active' ? _text('active') : status}',
                                  style: TextStyle(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                TextButton.icon(
                                  onPressed:
                                      _emailSendingUid == uid || uid.isEmpty
                                      ? null
                                      : () => _sendPasswordSetupEmail(
                                          email: email,
                                          staffUid: uid,
                                        ),
                                  icon: _emailSendingUid == uid
                                      ? const SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : const Icon(Icons.email_outlined),
                                  label: Text(
                                    _text('send_password_setup_email'),
                                  ),
                                ),
                              ],
                            ),
                            isThreeLine: true,
                          ),
                        );
                      }),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
