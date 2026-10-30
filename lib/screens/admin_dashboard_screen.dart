import 'package:flutter/material.dart';
import '../services/admin_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/session_service.dart';
import 'login_screen.dart';
import 'user_management_screen.dart';
import 'wallet_management_screen.dart';
import 'transaction_management_screen.dart';
import 'fraud_detection_screen.dart';
import 'utility_bill_management_screen.dart';

import 'package:flutter/foundation.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';

import '../services/onesignal_web_service.dart';
import 'boss_requests_screen.dart';

const Color _navy = Color(0xFF20134D);
const Color _purple = Color(0xFF7047EB);
const Color _blue = Color(0xFF3182F6);
const Color _pink = Color(0xFFEC4899);
const Color _orange = Color(0xFFF59E0B);
const Color _green = Color(0xFF10B981);
const Color _background = Color(0xFFF5F5FF);

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  late Future<Map<String, dynamic>> _statsFuture;
  int _selectedIndex = 0;

  final List<_AdminMenuItem> _menuItems = const [
    _AdminMenuItem('Overview', Icons.dashboard_rounded, _purple),
    _AdminMenuItem('User Management', Icons.people_alt_rounded, _blue),
    _AdminMenuItem(
      'Wallet Management',
      Icons.account_balance_wallet_rounded,
      _green,
    ),
    _AdminMenuItem('Transactions', Icons.swap_horiz_rounded, _orange),
    _AdminMenuItem(
      'Utility Bill Management',
      Icons.receipt_long_rounded,
      Color(0xFF14B8A6),
    ),
    _AdminMenuItem('Fraud Detection', Icons.shield_rounded, _pink),
    _AdminMenuItem(
      'User Risk Management',
      Icons.manage_accounts_rounded,
      Color(0xFF06B6D4),
    ),
    _AdminMenuItem('Audit Logs', Icons.receipt_long_rounded, Color(0xFF8B5CF6)),
    _AdminMenuItem(
      'Analytics & Reports',
      Icons.insights_rounded,
      Color(0xFFEF4444),
    ),
    _AdminMenuItem('Settings', Icons.settings_rounded, Color(0xFF64748B)),
    _AdminMenuItem(
      'Boss Requests',
      Icons.business_center_rounded,
      Color(0xFFFFC857),
    ),
  ];

  @override
  void initState() {
    super.initState();
    _statsFuture = AdminService.getDashboardStats();
  }

  Future<void> _refresh() async {
    final future = AdminService.getDashboardStats();
    setState(() => _statsFuture = future);
    await future;
  }

  String _formatNumber(num value) => value.toStringAsFixed(0);

  String _formatMoney(num value) => '\$${value.toStringAsFixed(2)}';

  Widget _statCard({
    required String title,
    required String value,
    required IconData icon,
    required List<Color> colors,
    required String subtitle,
  }) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: colors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: colors.first.withValues(alpha: 0.24),
            blurRadius: 14,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.20),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, color: Colors.white, size: 25),
                ),
                const Spacer(),
                const Icon(Icons.arrow_outward_rounded, color: Colors.white70),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 25,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              subtitle,
              style: const TextStyle(color: Colors.white70, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSidebar({bool compact = false}) {
    return Container(
      width: compact ? null : 260,
      color: const Color(0xFF20134D),
      child: Column(
        children: [
          const Padding(
            padding: EdgeInsets.all(20),
            child: Row(
              children: [
                Icon(
                  Icons.account_balance_wallet_rounded,
                  color: Color(0xFFFFC857),
                  size: 38,
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'E-WALLET\nADMIN CONTROL CENTER',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      height: 1.6,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(color: Colors.white24),
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'MAIN MENU',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                ),
              ),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                for (int index = 0; index < _menuItems.length; index++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: ListTile(
                      leading: Icon(
                        _menuItems[index].icon,
                        color: _menuItems[index].color,
                      ),
                      title: Text(
                        _menuItems[index].title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                        ),
                      ),
                      selected: index == _selectedIndex,
                      selectedTileColor: const Color(0xFF49319A),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      onTap: () {
                        _selectPage(index);
                        if (compact) {
                          Navigator.of(context).pop();
                        }
                      },
                    ),
                  ),
              ],
            ),
          ),

          const Divider(color: Colors.white24),
          const ListTile(
            leading: Icon(
              Icons.admin_panel_settings_rounded,
              color: Color(0xFF6EE7B7),
            ),
            title: Text('Administrator', style: TextStyle(color: Colors.white)),
            subtitle: Text(
              'Control panel',
              style: TextStyle(color: Colors.white70),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: ListTile(
              leading: const Icon(
                Icons.logout_rounded,
                color: Color(0xFFFCA5A5),
              ),
              title: const Text(
                'Sign Out',
                style: TextStyle(
                  color: Color(0xFFFCA5A5),
                  fontWeight: FontWeight.w600,
                ),
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              onTap: () {
                if (compact) {
                  Navigator.of(context).pop();
                }
                _signOut();
              },
            ),
          ),
        ],
      ),
    );
  }

  void _selectPage(int index) {
    setState(() => _selectedIndex = index);
  }

  Future<void> _signOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          icon: const Icon(
            Icons.logout_rounded,
            color: Colors.deepPurple,
            size: 42,
          ),
          title: const Text('Confirm Sign Out', textAlign: TextAlign.center),
          content: const Text(
            'Are you sure you want to sign out of your admin account?',
            textAlign: TextAlign.center,
          ),
          actionsAlignment: MainAxisAlignment.center,
          actions: [
            OutlinedButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
              },
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                Navigator.of(dialogContext).pop(true);
              },
              child: const Text('Sign Out'),
            ),
          ],
        );
      },
    );

    // Do nothing if the admin cancels or closes the dialog.
    if (confirmed != true || !mounted) return;

    final auth = FirebaseAuth.instance;
    final user = auth.currentUser;

    try {
      if (user != null) {
        await SessionService.clearLocalSession(user.uid);
      }

      try {
        if (kIsWeb) {
          await OneSignalWebService.logout();
        } else {
          OneSignal.logout();
        }
      } catch (e) {
        debugPrint('OneSignal logout skipped: $e');
      }

      await auth.signOut();

      if (!mounted) return;

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Sign out failed: $e')));
    }
  }

  Widget _buildOverview() {
    return FutureBuilder<Map<String, dynamic>>(
      future: _statsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: _purple));
        }

        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.cloud_off_rounded, color: _pink, size: 56),
                  const SizedBox(height: 16),
                  const Text(
                    'Unable to load dashboard',
                    style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text('${snapshot.error}', textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () {
                      setState(() {
                        _statsFuture = AdminService.getDashboardStats();
                      });
                    },
                    icon: const Icon(Icons.refresh),
                    label: const Text('Try again'),
                  ),
                ],
              ),
            ),
          );
        }

        final stats = snapshot.data;
        if (stats == null) {
          return const Center(child: Text('No dashboard data available.'));
        }

        return RefreshIndicator(
          color: _purple,
          onRefresh: _refresh,
          child: ListView(
            padding: const EdgeInsets.all(22),
            children: [
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [_purple, Color(0xFF9B5DE5), Color(0xFFF15BB5)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: _purple.withValues(alpha: 0.23),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'WELCOME BACK, ADMIN 👋',
                            style: TextStyle(
                              color: Colors.white70,
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                              letterSpacing: 1.1,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Dashboard Overview',
                            style: Theme.of(context).textTheme.headlineSmall
                                ?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Manage your E-Wallet platform from one place.',
                            style: TextStyle(color: Colors.white, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(
                      Icons.auto_graph_rounded,
                      color: Colors.white70,
                      size: 65,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 26),
              const Text(
                'Platform Statistics',
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  color: _navy,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'A snapshot of your wallet platform.',
                style: TextStyle(color: Colors.grey.shade600),
              ),
              const SizedBox(height: 18),
              LayoutBuilder(
                builder: (context, constraints) {
                  final columns = constraints.maxWidth >= 1050
                      ? 4
                      : constraints.maxWidth >= 570
                      ? 2
                      : 1;

                  return GridView.count(
                    crossAxisCount: columns,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    childAspectRatio: columns == 1
                        ? 2.0
                        : columns == 4
                        ? 0.95
                        : 1.25,
                    children: [
                      _statCard(
                        title: 'Total Users',
                        value: _formatNumber(
                          (stats['totalUsers'] as num?) ?? 0,
                        ),
                        icon: Icons.people_alt_rounded,
                        colors: const [_blue, Color(0xFF60A5FA)],
                        subtitle: 'Registered accounts',
                      ),
                      _statCard(
                        title: 'Total Wallets',
                        value: _formatNumber(
                          (stats['totalWallets'] as num?) ?? 0,
                        ),
                        icon: Icons.account_balance_wallet_rounded,
                        colors: const [_green, Color(0xFF34D399)],
                        subtitle: 'Wallet records',
                      ),
                      _statCard(
                        title: 'Transactions',
                        value: _formatNumber(
                          (stats['totalTransactions'] as num?) ?? 0,
                        ),
                        icon: Icons.swap_horiz_rounded,
                        colors: const [_orange, Color(0xFFFBBF24)],
                        subtitle: 'Recorded transactions',
                      ),
                      _statCard(
                        title: 'Transaction Volume',
                        value: _formatMoney(
                          (stats['transactionVolume'] as num?) ?? 0,
                        ),
                        icon: Icons.insights_rounded,
                        colors: const [_pink, Color(0xFFF472B6)],
                        subtitle: 'Reported transaction total',
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 24),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFE7E5F5)),
                ),
                child: const ListTile(
                  contentPadding: EdgeInsets.all(16),
                  leading: CircleAvatar(
                    backgroundColor: Color(0xFFEDE9FE),
                    child: Icon(Icons.verified_user_rounded, color: _purple),
                  ),
                  title: Text(
                    'Administrator Access',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    'Dashboard statistics use your existing admin access check.',
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPlaceholder(_AdminMenuItem item) {
    return Center(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 430),
        margin: const EdgeInsets.all(24),
        padding: const EdgeInsets.all(30),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(25),
          boxShadow: [
            BoxShadow(
              color: item.color.withValues(alpha: 0.12),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 86,
              height: 86,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [item.color, item.color.withValues(alpha: 0.65)],
                ),
                borderRadius: BorderRadius.circular(25),
              ),
              child: Icon(item.icon, color: Colors.white, size: 43),
            ),
            const SizedBox(height: 22),
            Text(
              item.title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: _navy,
                fontSize: 23,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'This section is ready for development. '
              'We can build its features next.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade600, height: 1.5),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: item.color,
                padding: const EdgeInsets.symmetric(
                  horizontal: 22,
                  vertical: 14,
                ),
              ),
              onPressed: () => _selectPage(0),
              icon: const Icon(Icons.dashboard_rounded),
              label: const Text('Back to Overview'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final selectedItem = _menuItems[_selectedIndex];

    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= 900;

        return Scaffold(
          backgroundColor: _background,
          appBar: AppBar(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            title: Text(
              selectedItem.title,
              style: const TextStyle(color: _navy, fontWeight: FontWeight.w800),
            ),
            iconTheme: const IconThemeData(color: _purple),
            actions: [
              if (_selectedIndex == 0)
                IconButton(
                  tooltip: 'Refresh statistics',
                  onPressed: () {
                    _refresh().catchError((_) {});
                  },
                  icon: const Icon(Icons.refresh_rounded),
                ),
              const SizedBox(width: 8),
            ],
          ),
          drawer: isDesktop
              ? null
              : Drawer(
                  backgroundColor: _navy,
                  child: SafeArea(child: _buildSidebar(compact: true)),
                ),
          body: Row(
            children: [
              if (isDesktop) ...[
                _buildSidebar(),
                const VerticalDivider(width: 1, color: Color(0xFFE7E5F5)),
              ],

              Expanded(
                child: _selectedIndex == 0
                    ? _buildOverview()
                    : _selectedIndex == 1
                    ? const UserManagementScreen()
                    : _selectedIndex == 2
                    ? const WalletManagementScreen()
                    : _selectedIndex == 3
                    ? const TransactionManagementScreen()
                    : _selectedIndex == 4
                    ? const UtilityBillManagementScreen()
                    : _selectedIndex == 5
                    ? const FraudDetectionScreen()
                    : _selectedIndex == 10
                    ? const BossRequestsScreen()
                    : _buildPlaceholder(selectedItem),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _AdminMenuItem {
  final String title;
  final IconData icon;
  final Color color;

  const _AdminMenuItem(this.title, this.icon, this.color);
}
