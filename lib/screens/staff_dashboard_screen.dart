import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';

import '../services/boss_request_service.dart';
import '../services/user_service.dart';
import '../services/onesignal_web_service.dart';
import 'login_screen.dart';
import 'business_qr_screen.dart';
import 'business_sales_screen.dart';
import 'business_analytics_screen.dart';
import '../widgets/business_action_button.dart';
import 'staff_profile_screen.dart';
import '../widgets/business_recent_transactions.dart';

class StaffDashboardScreen extends StatefulWidget {
  const StaffDashboardScreen({super.key});

  @override
  State<StaffDashboardScreen> createState() => _StaffDashboardScreenState();
}

class _StaffDashboardScreenState extends State<StaffDashboardScreen> {
  bool isLoading = true;
  String? errorMessage;

  Map<String, dynamic>? business;
  Map<String, dynamic>? staff;

  TextStyle get appFont {
    return GoogleFonts.notoSans();
  }

  @override
  void initState() {
    super.initState();
    _loadBusiness();
  }

  // ============================================================
  // LOAD STAFF BUSINESS
  // ============================================================

  Future<void> _loadBusiness() async {
    if (mounted) {
      setState(() {
        isLoading = true;
        errorMessage = null;
      });
    }

    try {
      final result = await BossRequestService.getStaffBusiness();

      if (result['success'] != true) {
        throw Exception(
          result['message'] ?? 'Unable to load business information.',
        );
      }

      final businessData = result['business'];
      final staffData = result['staff'];

      if (businessData is! Map || staffData is! Map) {
        throw Exception('Invalid business information.');
      }

      if (!mounted) return;

      setState(() {
        business = Map<String, dynamic>.from(businessData);
        staff = Map<String, dynamic>.from(staffData);
        isLoading = false;
      });
    } catch (e) {
      debugPrint('STAFF DASHBOARD ERROR: $e');

      if (!mounted) return;

      setState(() {
        errorMessage = e.toString();
        isLoading = false;
      });
    }
  }

  // ============================================================
  // LOGOUT
  // ============================================================

  Future<void> _confirmLogout() async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(
            'Sign Out',
            style: appFont.copyWith(fontWeight: FontWeight.bold),
          ),
          content: Text('Are you sure you want to sign out?', style: appFont),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
              },
              child: Text('Cancel', style: appFont),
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
                  MaterialPageRoute(builder: (context) => const LoginScreen()),
                  (route) => false,
                );
              },
              child: Text('Sign Out', style: appFont),
            ),
          ],
        );
      },
    );
  }

  Future<void> _openBusinessQr() async {
    final businessId = business?['businessId']?.toString() ?? '';
    final staffId = staff?['staffUid']?.toString() ?? '';
    final businessName = business?['businessName']?.toString() ?? '';
    final staffName = staff?['name']?.toString() ?? '';

    if (businessId.isEmpty || staffId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Business or Staff information is incomplete.',
            style: appFont,
          ),
        ),
      );
      return;
    }

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => BusinessQrScreen(
          businessId: businessId,
          staffId: staffId,
          businessName: businessName,
          staffName: staffName,
        ),
      ),
    );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          'Staff Dashboard',
          style: appFont.copyWith(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'My Profile',
            onPressed: staff == null
                ? null
                : () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => StaffProfileScreen(staff: staff!),
                      ),
                    ).then((_) {
                      if (mounted) {
                        _loadBusiness();
                      }
                    });
                  },
            icon: const Icon(Icons.person_outline),
          ),
          IconButton(
            tooltip: 'Refresh',
            onPressed: isLoading ? null : _loadBusiness,
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: 'Sign Out',
            onPressed: _confirmLogout,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: SafeArea(
        child: isLoading
            ? const Center(child: CircularProgressIndicator())
            : errorMessage != null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.error_outline,
                        size: 52,
                        color: Colors.red,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Unable to load Staff Dashboard',
                        textAlign: TextAlign.center,
                        style: appFont.copyWith(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        errorMessage!,
                        textAlign: TextAlign.center,
                        style: appFont,
                      ),
                      const SizedBox(height: 20),
                      ElevatedButton.icon(
                        onPressed: _loadBusiness,
                        icon: const Icon(Icons.refresh),
                        label: Text('Try Again', style: appFont),
                      ),
                    ],
                  ),
                ),
              )
            : RefreshIndicator(
                onRefresh: _loadBusiness,
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    Text(
                      'Welcome, ${staff?['name'] ?? UserService.currentUserName}',
                      style: appFont.copyWith(
                        fontSize: 23,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Here is your business workspace.',
                      style: appFont.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 24),

                    // BUSINESS INFORMATION
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            theme.colorScheme.primary,
                            theme.colorScheme.primary.withValues(alpha: 0.75),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.store,
                            color: Colors.white,
                            size: 32,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            business?['businessName']?.toString() ?? 'Business',
                            style: appFont.copyWith(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              const Icon(
                                Icons.verified,
                                color: Colors.white,
                                size: 17,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Business: ${business?['status'] ?? 'Unknown'}',
                                style: appFont.copyWith(color: Colors.white),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 28),

                    Text(
                      'Business Workspace',
                      style: appFont.copyWith(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),

                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          SizedBox(
                            width: 145,
                            child: BusinessActionButton(
                              icon: Icons.qr_code_2_rounded,
                              title: 'Business QR',
                              color: Colors.green,
                              onTap: _openBusinessQr,
                            ),
                          ),
                          const SizedBox(width: 10),
                          SizedBox(
                            width: 145,
                            child: BusinessActionButton(
                              icon: Icons.analytics_outlined,
                              title: 'My Analytics',
                              color: Colors.purple,
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        const BusinessAnalyticsScreen(
                                          isBoss: false,
                                        ),
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          SizedBox(
                            width: 130,
                            child: BusinessActionButton(
                              icon: Icons.receipt_long_rounded,
                              title: 'My Sales',
                              color: Colors.orange,
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const BusinessSalesScreen(
                                      isBoss: false,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 28),

                    const BusinessRecentTransactions(isBoss: false),
                  ],
                ),
              ),
      ),
    );
  }
}
