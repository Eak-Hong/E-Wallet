import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';

import '../services/boss_request_service.dart';
import '../services/user_service.dart';
import '../services/onesignal_web_service.dart';
import 'create_business_screen.dart';
import 'staff_management_screen.dart';
import 'business_sales_screen.dart';
import 'login_screen.dart';
import 'dashboard_screen.dart';
import 'business_qr_screen.dart';
import 'business_analytics_screen.dart';
import '../widgets/business_action_button.dart';
import '../widgets/business_recent_transactions.dart';
import 'business_wallet_transfer_screen.dart';

class BossDashboardScreen extends StatefulWidget {
  const BossDashboardScreen({super.key});

  @override
  State<BossDashboardScreen> createState() => _BossDashboardScreenState();
}

class _BossDashboardScreenState extends State<BossDashboardScreen> {
  bool _isLoading = true;
  bool _isApproved = false;

  String? _errorMessage;
  Map<String, dynamic>? _business;
  Map<String, dynamic>? _wallet;

  @override
  void initState() {
    super.initState();
    _loadBusinessData();
  }

  Future<void> _loadBusinessData() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      // Check Boss approval and business information.
      final businessResult = await BossRequestService.getMyBusiness();

      if (!mounted) return;

      _isApproved = businessResult['approved'] == true;

      if (!_isApproved) {
        setState(() {
          _business = null;
          _wallet = null;
          _isLoading = false;
        });
        return;
      }

      if (businessResult['exists'] != true) {
        setState(() {
          _business = null;
          _wallet = null;
          _isLoading = false;
        });
        return;
      }

      _business = businessResult;

      // Retrieve the Business Wallet from the secure backend.
      final walletResult = await BossRequestService.getBusinessWallet();

      if (!mounted) return;

      final walletData = walletResult['wallet'];
      final businessData = walletResult['business'];

      setState(() {
        _wallet = walletData is Map
            ? Map<String, dynamic>.from(walletData)
            : null;

        if (businessData is Map) {
          _business = Map<String, dynamic>.from(businessData);
        }

        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  Future<void> _showLogoutConfirmation() async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text(
            'Sign Out',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          content: const Text('Are you sure you want to sign out?'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                try {
                  if (kIsWeb) {
                    await OneSignalWebService.logout();
                  } else {
                    OneSignal.logout();
                  }
                } catch (e) {
                  debugPrint('OneSignal logout skipped: $e');
                }

                await FirebaseAuth.instance.signOut();

                UserService.currentUserId = '';
                UserService.currentUserName = '';
                UserService.currentUserEmail = '';
                UserService.currentUserPhone = '';
                UserService.currentUserPassword = '';

                if (!mounted || !dialogContext.mounted) return;

                Navigator.of(dialogContext).pop();

                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                  (route) => false,
                );
              },
              child: const Text('Sign Out'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _openCreateBusiness() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const CreateBusinessScreen()),
    );

    if (!mounted) return;

    if (result == true) {
      await _loadBusinessData();
    }
  }

  Future<void> _openStaffManagement() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const StaffManagementScreen()),
    );
  }

  Future<void> _openBusinessWalletTransfer() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const BusinessWalletTransferScreen()),
    );

    if (!mounted) return;

    await _loadBusinessData();
  }

  void _openBusinessQr() {
    final businessId = _business?['businessId']?.toString() ?? '';
    final bossId = UserService.currentUserId;
    final bossName = UserService.currentUserName;

    if (businessId.isEmpty || bossId.isEmpty || bossName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Business or Boss information is incomplete.'),
        ),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BusinessQrScreen(
          businessId: businessId,
          staffId: bossId,
          businessName: _businessName,
          staffName: bossName,
        ),
      ),
    );
  }

  String get _businessName {
    return (_business?['businessName'] ?? 'My Business').toString();
  }

  String get _currency {
    return (_wallet?['currency'] ?? _business?['currency'] ?? 'USD').toString();
  }

  String get _formattedBalance {
    final value = _wallet?['balance'];
    final balance = value is num
        ? value.toDouble()
        : double.tryParse(value?.toString() ?? '') ?? 0.0;

    return balance.toStringAsFixed(2);
  }

  Widget _buildLoading() {
    return const Center(child: CircularProgressIndicator());
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              size: 52,
              color: Colors.red,
            ),
            const SizedBox(height: 16),
            Text(
              _errorMessage ?? 'Unable to load business information.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _loadBusinessData,
              icon: const Icon(Icons.refresh),
              label: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotApproved() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.lock_outline_rounded, size: 64),
            SizedBox(height: 16),
            Text(
              'Boss Access Not Approved',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            Text(
              'Your account does not currently have approved Boss access.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCreateBusiness() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.storefront_rounded,
              size: 76,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 20),
            const Text(
              'Welcome, Boss!',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            const Text(
              'Your Boss request has been approved. '
              'Create your business to set up your Business Wallet.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _openCreateBusiness,
              icon: const Icon(Icons.add_business_rounded),
              label: const Text('Create Business'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBusinessDashboard() {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return RefreshIndicator(
      onRefresh: _loadBusinessData,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Welcome to your business workspace',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 20),

          // Business information.
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: scheme.primaryContainer,
                    child: Icon(
                      Icons.storefront_rounded,
                      color: scheme.onPrimaryContainer,
                      size: 30,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _businessName,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Business Account',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 20),

          // Business Wallet balance.
          Card(
            color: scheme.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.account_balance_wallet_rounded,
                        color: scheme.onPrimaryContainer,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Business Wallet Balance',
                          style: TextStyle(
                            color: scheme.onPrimaryContainer,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: _openBusinessQr,
                        icon: Icon(
                          Icons.qr_code_2,
                          color: scheme.onPrimaryContainer,
                        ),
                        tooltip: 'Business QR',
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text(
                    '$_currency $_formattedBalance',
                    style: theme.textTheme.headlineMedium?.copyWith(
                      color: scheme.onPrimaryContainer,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Staff management.
          Text(
            'Business Management',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),

          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 2.35,
            children: [
              BusinessActionButton(
                icon: Icons.groups_rounded,
                title: 'Staff Management',
                color: Colors.blue,
                onTap: _openStaffManagement,
              ),
              BusinessActionButton(
                icon: Icons.analytics_outlined,
                title: 'Analytics',
                color: Colors.purple,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          const BusinessAnalyticsScreen(isBoss: true),
                    ),
                  );
                },
              ),
              BusinessActionButton(
                icon: Icons.receipt_long_rounded,
                title: 'Business Sales',
                color: Colors.orange,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const BusinessSalesScreen(isBoss: true),
                    ),
                  );
                },
              ),
              BusinessActionButton(
                icon: Icons.send_rounded,
                title: 'Transfer Money',
                color: Colors.teal,
                onTap: _openBusinessWalletTransfer,
              ),
            ],
          ),
          const SizedBox(height: 28),

          const BusinessRecentTransactions(isBoss: true),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Boss Dashboard',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            onPressed: () {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const DashboardScreen()),
              );
            },
            tooltip: 'Personal Wallet',
            icon: const Icon(Icons.account_balance_wallet_outlined),
          ),
          IconButton(
            onPressed: _loadBusinessData,
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh_rounded),
          ),
          IconButton(
            onPressed: _showLogoutConfirmation,
            tooltip: 'Sign Out',
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: _isLoading
          ? _buildLoading()
          : _errorMessage != null
          ? _buildError()
          : !_isApproved
          ? _buildNotApproved()
          : _business == null
          ? _buildCreateBusiness()
          : _buildBusinessDashboard(),
    );
  }
}
