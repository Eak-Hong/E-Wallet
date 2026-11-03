import 'dart:convert';
import 'dart:ui';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:e_wallet/screens/profile_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'login_screen.dart';
import 'qr_code_screen.dart';
import 'scan_qr_screen.dart';
import 'send_money_screen.dart';
import 'add_money_screen.dart';
import 'setting_screen.dart';
import 'transaction_screen.dart';
import 'notification_screen.dart';
import 'withdraw_money_screen.dart';
import 'bill_payment_screen.dart';
import 'business_payment_screen.dart';

import '../services/boss_request_service.dart';
import '../services/wallet_service.dart';
import '../services/transaction_service.dart';
import '../services/user_service.dart';
import '../services/notification_service.dart';
import '../services/account_service.dart';
import '../services/app_notification.dart';
import '../services/settings_service.dart';
import '../services/app_text.dart';
import '../services/language_service.dart';

import 'package:flutter/foundation.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';

import '../services/onesignal_web_service.dart';
import 'boss_dashboard_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  // ============================================================
  // BALANCE
  // ============================================================
  String? _lastShownNotificationId;
  bool _isBalanceVisible = true;
  bool _hasApprovedBusiness = false;
  double _firebaseBalance = 0.0;

  // ============================================================
  // ANALYTICS
  // ============================================================
  DateTime _selectedAnalyticsDate = DateTime.now();
  String _analyticsMode = 'Month';

  // ============================================================
  // FONT
  // ============================================================
  TextStyle get appFont {
    final language = LanguageService.languageNotifier.value;

    switch (language) {
      case 'Khmer':
        return GoogleFonts.notoSansKhmer();
      case 'Chinese':
        return GoogleFonts.notoSansSc();
      default:
        return GoogleFonts.notoSans();
    }
  }

  // ============================================================
  // THEME
  // ============================================================
  bool get isDarkMode => Theme.of(context).brightness == Brightness.dark;

  Color get primaryTextColor => Theme.of(context).colorScheme.onSurface;
  Color get secondaryTextColor =>
      Theme.of(context).colorScheme.onSurfaceVariant;
  Color get cardColor => Theme.of(context).colorScheme.surfaceContainer;
  Color get pageBackgroundColor =>
      isDarkMode ? const Color(0xFF0F172A) : const Color(0xFFF5F7FB);
  Color get incomeColor =>
      isDarkMode ? Colors.greenAccent : Colors.green.shade600;
  Color get expenseColor => isDarkMode ? Colors.redAccent : Colors.red.shade600;
  Color get blueColor =>
      isDarkMode ? Colors.lightBlueAccent : Colors.blue.shade600;
  Color get purpleColor =>
      isDarkMode ? Colors.purpleAccent : Colors.deepPurple.shade600;
  Color get orangeColor =>
      isDarkMode ? Colors.orangeAccent : Colors.orange.shade700;
  Color get tealColor => isDarkMode ? Colors.tealAccent : Colors.teal.shade600;
  Color get pinkColor => isDarkMode ? Colors.pinkAccent : Colors.pink.shade600;
  Color get indigoColor =>
      isDarkMode ? Colors.indigoAccent : Colors.indigo.shade600;

  // ============================================================
  // INIT
  // ============================================================
  @override
  void initState() {
    super.initState();

    _isBalanceVisible = SettingsService.isBalanceVisible(
      UserService.currentUserId,
    );

    _loadBalance();
    _loadBossBusinessAccess();

    NotificationService.notificationNotifier.addListener(
      _onNotificationChanged,
    );

    NotificationService.startListeningToNotifications(
      UserService.currentUserId,
    );

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await TransactionService.loadTransactions(UserService.currentUserId);

      if (!mounted) return;

      setState(() {});
      _showUnreadNotification();
    });
  }

  // ============================================================
  // LOAD FIREBASE BALANCE
  // ============================================================
  Future<void> _loadBalance() async {
    final balance = await WalletService.getBalance(UserService.currentUserId);

    if (!mounted) return;

    setState(() {
      _firebaseBalance = balance;
    });
  }

  Future<void> _loadBossBusinessAccess() async {
    try {
      final result = await BossRequestService.getMyBusiness();

      if (!mounted) return;

      setState(() {
        _hasApprovedBusiness =
            result['success'] == true &&
            result['approved'] == true &&
            result['exists'] == true;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _hasApprovedBusiness = false;
      });
    }
  }

  // ============================================================
  // NOTIFICATION LISTENER
  // ============================================================
  void _onNotificationChanged() {
    if (!mounted) return;

    _showUnreadNotification();
    setState(() {});
  }

  // ============================================================
  // DISPOSE
  // ============================================================
  @override
  void dispose() {
    NotificationService.notificationNotifier.removeListener(
      _onNotificationChanged,
    );

    NotificationService.stopListeningToNotifications(UserService.currentUserId);

    super.dispose();
  }

  // ============================================================
  // SHOW RECEIVED NOTIFICATION
  // ============================================================
  void _showUnreadNotification() {
    if (!mounted) return;

    final String userId = UserService.currentUserId;

    final notifications = NotificationService.notifications
        .where(
          (notification) =>
              notification['userId'] == userId &&
              notification['isRead'] == false,
        )
        .toList();

    if (notifications.isEmpty) return;

    final notification = notifications.first;
    final String notificationId = notification['id']?.toString() ?? '';

    if (notificationId.isNotEmpty &&
        notificationId == _lastShownNotificationId) {
      return;
    }

    final String type = notification['type']?.toString() ?? '';
    final String personName =
        notification['personName']?.toString() ?? 'Unknown';
    final double amount = (notification['amount'] as num?)?.toDouble() ?? 0;

    if (type == 'received' && SettingsService.areNotificationsEnabled(userId)) {
      _lastShownNotificationId = notificationId;

      AppNotification.show(
        context: context,
        title: AppText.get('money_received'),
        message: AppText.get('received_notification_message')
            .replaceAll('{amount}', '\$${amount.toStringAsFixed(2)}')
            .replaceAll('{name}', personName),
        icon: Icons.arrow_downward,
      );
    }
  }

  // ============================================================
  // TRANSACTION DATE
  // ============================================================
  String _formatTransactionDate(dynamic date) {
    if (date is DateTime) {
      return '${date.day}/${date.month}/${date.year} '
          '${date.hour.toString().padLeft(2, '0')}:'
          '${date.minute.toString().padLeft(2, '0')}';
    }

    if (date is String) return date;

    return '';
  }

  // ============================================================
  // TRANSACTION TYPE HELPERS
  // ============================================================
  String _normalizedTransactionType(Map<String, dynamic> transaction) {
    return (transaction['type']?.toString() ?? '')
        .trim()
        .toLowerCase()
        .replaceAll('-', '_')
        .replaceAll(' ', '_');
  }

  String _normalizedTransactionTitle(Map<String, dynamic> transaction) {
    return (transaction['title']?.toString() ?? '').trim().toLowerCase();
  }

  bool _isPhoneTopUpTransaction(Map<String, dynamic> transaction) {
    final String type = _normalizedTransactionType(transaction);
    final String title = _normalizedTransactionTitle(transaction);

    return type.contains('phone_top') ||
        type.contains('phone_topup') ||
        type.contains('phone_recharge') ||
        type == 'top_up' ||
        type == 'topup' ||
        title.contains('phone top') ||
        title.contains('phone_top') ||
        title.contains('phone recharge') ||
        title.contains('mobile top-up') ||
        title.contains('mobile top up');
  }

  bool _isUtilityBillTransaction(Map<String, dynamic> transaction) {
    final String type = _normalizedTransactionType(transaction);
    final String title = _normalizedTransactionTitle(transaction);

    return type.contains('utility') ||
        type.contains('bill_payment') ||
        type.contains('bill') ||
        title.contains('utility bill') ||
        title.contains('utility payment') ||
        title.contains('bill payment');
  }

  bool _isWithdrawalTransaction(Map<String, dynamic> transaction) {
    final String type = _normalizedTransactionType(transaction);
    final String title = _normalizedTransactionTitle(transaction);

    return type.contains('withdraw') ||
        title.startsWith('withdraw money') ||
        title.startsWith('withdrawal');
  }

  bool _isAddMoneyTransaction(Map<String, dynamic> transaction) {
    final String type = _normalizedTransactionType(transaction);
    final String title = _normalizedTransactionTitle(transaction);

    return type == 'added' ||
        type == 'add_money' ||
        type == 'add_money_success' ||
        type == 'deposit' ||
        type == 'money_added' ||
        title.startsWith('add money via ') ||
        title == 'money added';
  }

  bool _isReceivedTransaction(Map<String, dynamic> transaction) {
    final String type = _normalizedTransactionType(transaction);
    final String title = _normalizedTransactionTitle(transaction);

    return type == 'received' ||
        type == 'received_money' ||
        type == 'money_received' ||
        title.startsWith('received from ') ||
        title == 'money received';
  }

  bool _isSendTransaction(Map<String, dynamic> transaction) {
    final String type = _normalizedTransactionType(transaction);
    final String title = _normalizedTransactionTitle(transaction);

    return type == 'sent' ||
        type == 'send' ||
        type == 'transfer_out' ||
        title.startsWith('sent to ');
  }

  bool _isExpenseTransaction(Map<String, dynamic> transaction) {
    // Specific transaction categories must be checked before generic types.
    if (_isPhoneTopUpTransaction(transaction) ||
        _isUtilityBillTransaction(transaction) ||
        _isWithdrawalTransaction(transaction) ||
        _isSendTransaction(transaction)) {
      return true;
    }

    final String type = _normalizedTransactionType(transaction);
    final String title = _normalizedTransactionTitle(transaction);

    const expenseTypes = {
      'expense',
      'payment',
      'withdrawn',
      'withdraw_money',
      'utility_payment',
      'utility_bill',
      'bill_payment',
      'phone_topup',
      'phone_top_up',
      'top_up',
      'topup',
      'phone_recharge',
    };

    if (expenseTypes.contains(type)) return true;

    if (_isReceivedTransaction(transaction) ||
        _isAddMoneyTransaction(transaction)) {
      return false;
    }

    return title.startsWith('sent to ') ||
        title.startsWith('withdraw money') ||
        title.startsWith('withdrawal') ||
        title.contains('utility bill') ||
        title.contains('utility payment') ||
        title.contains('bill payment') ||
        title.contains('phone top-up') ||
        title.contains('phone topup') ||
        title.contains('phone top_up') ||
        title.contains('phone recharge') ||
        title.contains('phone top up');
  }

  bool _isIncomeTransaction(Map<String, dynamic> transaction) {
    if (_isExpenseTransaction(transaction)) return false;

    if (_isReceivedTransaction(transaction) ||
        _isAddMoneyTransaction(transaction)) {
      return true;
    }

    final String type = _normalizedTransactionType(transaction);

    return type == 'income' ||
        type == 'added' ||
        type == 'deposit' ||
        type == 'money_added';
  }

  IconData _getTransactionIcon(Map<String, dynamic> transaction) {
    if (_isPhoneTopUpTransaction(transaction)) {
      return Icons.phone_android_rounded;
    }

    if (_isUtilityBillTransaction(transaction)) {
      return Icons.receipt_long_rounded;
    }

    if (_isWithdrawalTransaction(transaction)) {
      return Icons.account_balance_wallet_rounded;
    }

    if (_isReceivedTransaction(transaction)) {
      return Icons.call_received_rounded;
    }

    if (_isAddMoneyTransaction(transaction)) {
      return Icons.add_circle_rounded;
    }

    if (_isSendTransaction(transaction)) {
      return Icons.call_made_rounded;
    }

    return Icons.swap_horiz_rounded;
  }

  double _getTransactionAmount(Map<String, dynamic> transaction) {
    final dynamic value = transaction['amount'];

    if (value is num) return value.toDouble().abs();

    if (value is String) {
      return (double.tryParse(value.trim()) ?? 0.0).abs();
    }

    return 0.0;
  }

  // ============================================================
  // TRANSLATE PAYMENT METHOD
  // ============================================================
  String _translatePaymentMethod(String method) {
    switch (method) {
      case 'Bank Account':
        return AppText.get('bank_account');
      case 'Debit Card':
        return AppText.get('debit_card');
      case 'Credit Card':
        return AppText.get('credit_card');
      default:
        return method;
    }
  }

  // ============================================================
  // TRANSLATE TRANSACTION TITLE
  // ============================================================
  String _translateTransactionTitle(String title) {
    if (title.startsWith('Sent to ')) {
      final name = title.substring('Sent to '.length);
      return AppText.get('sent_to_person').replaceAll('{name}', name);
    }

    if (title.startsWith('Received from ')) {
      final name = title.substring('Received from '.length);
      return AppText.get('received_from_person').replaceAll('{name}', name);
    }

    if (title.startsWith('Add Money via ')) {
      final method = title.substring('Add Money via '.length);
      final translatedMethod = _translatePaymentMethod(method);

      return AppText.get(
        'added_money_via',
      ).replaceAll('{method}', translatedMethod);
    }

    if (title == 'Money Added') {
      return AppText.get('money_added');
    }

    if (title.startsWith('Withdraw Money to ')) {
      final String bank = title.substring('Withdraw Money to '.length);
      return AppText.get('withdrawn_money_to').replaceAll('{bank}', bank);
    }

    final String normalizedTitle = title.toLowerCase();

    // Utility Bill: Electricity
    if (normalizedTitle.contains('electricity bill payment')) {
      return title.replaceFirst(
        RegExp('Electricity Bill Payment', caseSensitive: false),
        AppText.get('electricity_bill_payment_title'),
      );
    }

    // Utility Bill: Water
    if (normalizedTitle.contains('water bill payment')) {
      return title.replaceFirst(
        RegExp('Water Bill Payment', caseSensitive: false),
        AppText.get('water_bill_payment_title'),
      );
    }

    // Utility Bill: Garbage
    if (normalizedTitle.contains('garbage bill payment')) {
      return title.replaceFirst(
        RegExp('Garbage Bill Payment', caseSensitive: false),
        AppText.get('garbage_bill_payment_title'),
      );
    }

    // Other Utility Bill Payment titles
    if (normalizedTitle.contains('utility bill payment') ||
        normalizedTitle.contains('utility payment')) {
      return title.replaceFirst(
        RegExp('Utility Bill Payment|Utility Payment', caseSensitive: false),
        AppText.get('utility_bill_payment_title'),
      );
    }

    // Phone Top-Up: preserve provider and phone number
    if (normalizedTitle.contains('phone top-up') ||
        normalizedTitle.contains('phone top up')) {
      return title.replaceFirst(
        RegExp('Phone Top-Up|Phone Top Up', caseSensitive: false),
        AppText.get('phone_top_up_title'),
      );
    }

    return title;
  }

  // ============================================================
  // REFRESH BALANCE
  // ============================================================
  Future<void> _refreshDashboard() async {
    if (!mounted) return;

    await _loadBalance();
    await TransactionService.loadTransactions(UserService.currentUserId);

    if (!mounted) return;

    setState(() {});
  }

  // ============================================================
  // TOTAL INCOME
  // ============================================================
  double _getTotalIncome() {
    double total = 0.0;

    for (final transaction in TransactionService.transactions) {
      if (transaction['userId'] == UserService.currentUserId &&
          _isIncomeTransaction(transaction)) {
        total += _getTransactionAmount(transaction);
      }
    }

    return total;
  }

  // ============================================================
  // TOTAL EXPENSES
  // ============================================================
  double _getTotalExpenses() {
    double total = 0.0;

    for (final transaction in TransactionService.transactions) {
      if (transaction['userId'] == UserService.currentUserId &&
          _isExpenseTransaction(transaction)) {
        total += _getTransactionAmount(transaction);
      }
    }

    return total;
  }

  // ============================================================
  // ANALYTICS TOTALS
  // ============================================================
  double _getAnalyticsTotal({
    required DateTime date,
    required bool monthly,
    required bool income,
  }) {
    double total = 0.0;
    final String currentUserId = UserService.currentUserId;

    for (final transaction in TransactionService.transactions) {
      if (transaction['userId'] != currentUserId) continue;

      final dynamic rawDate = transaction['date'];
      DateTime? transactionDate;

      if (rawDate is DateTime) {
        transactionDate = rawDate;
      } else if (rawDate is String) {
        transactionDate = DateTime.tryParse(rawDate);
      }

      if (transactionDate == null) continue;

      final bool matchesPeriod = monthly
          ? transactionDate.year == date.year &&
                transactionDate.month == date.month
          : transactionDate.year == date.year &&
                transactionDate.month == date.month &&
                transactionDate.day == date.day;

      if (!matchesPeriod) continue;

      final bool matchesType = income
          ? _isIncomeTransaction(transaction)
          : _isExpenseTransaction(transaction);

      if (matchesType) {
        total += _getTransactionAmount(transaction);
      }
    }

    return total;
  }

  double _getDailyIncome(DateTime date) =>
      _getAnalyticsTotal(date: date, monthly: false, income: true);

  double _getDailyExpenses(DateTime date) =>
      _getAnalyticsTotal(date: date, monthly: false, income: false);

  double _getMonthlyIncome(DateTime month) =>
      _getAnalyticsTotal(date: month, monthly: true, income: true);

  double _getMonthlyExpenses(DateTime month) =>
      _getAnalyticsTotal(date: month, monthly: true, income: false);

  // ============================================================
  // SELECT DATE
  // ============================================================
  Future<void> _selectAnalyticsDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedAnalyticsDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );

    if (picked == null || !mounted) return;

    setState(() {
      _selectedAnalyticsDate = picked;
    });
  }

  // ============================================================
  // PREVIOUS PERIOD
  // ============================================================
  void _goToPreviousAnalyticsPeriod() {
    setState(() {
      if (_analyticsMode == 'Month') {
        _selectedAnalyticsDate = DateTime(
          _selectedAnalyticsDate.year,
          _selectedAnalyticsDate.month - 1,
          1,
        );
      } else {
        _selectedAnalyticsDate = _selectedAnalyticsDate.subtract(
          const Duration(days: 1),
        );
      }
    });
  }

  // ============================================================
  // NEXT PERIOD
  // ============================================================
  void _goToNextAnalyticsPeriod() {
    final DateTime today = DateTime.now();

    setState(() {
      if (_analyticsMode == 'Month') {
        final DateTime nextMonth = DateTime(
          _selectedAnalyticsDate.year,
          _selectedAnalyticsDate.month + 1,
          1,
        );

        if (nextMonth.year < today.year ||
            (nextMonth.year == today.year && nextMonth.month <= today.month)) {
          _selectedAnalyticsDate = nextMonth;
        }
      } else {
        final DateTime nextDay = _selectedAnalyticsDate.add(
          const Duration(days: 1),
        );

        if (!nextDay.isAfter(today)) {
          _selectedAnalyticsDate = nextDay;
        }
      }
    });
  }

  // ============================================================
  // MONTH NAME
  // ============================================================
  String _getMonthName(int month, String language) {
    const english = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];

    const khmer = [
      'មករា',
      'កុម្ភៈ',
      'មីនា',
      'មេសា',
      'ឧសភា',
      'មិថុនា',
      'កក្កដា',
      'សីហា',
      'កញ្ញា',
      'តុលា',
      'វិច្ឆិកា',
      'ធ្នូ',
    ];

    const chinese = [
      '一月',
      '二月',
      '三月',
      '四月',
      '五月',
      '六月',
      '七月',
      '八月',
      '九月',
      '十月',
      '十一月',
      '十二月',
    ];

    switch (language) {
      case 'Khmer':
        return khmer[month - 1];
      case 'Chinese':
        return chinese[month - 1];
      default:
        return english[month - 1];
    }
  }

  // ============================================================
  // FORMAT MONTH
  // ============================================================
  String _formatAnalyticsMonth(DateTime month, String language) {
    if (language == 'Chinese') {
      return '${month.year}年${month.month}月';
    }

    return '${_getMonthName(month.month, language)} ${month.year}';
  }

  // ============================================================
  // FORMAT DATE
  // ============================================================
  String _formatAnalyticsDate(DateTime date, String language) {
    if (language == 'Chinese') {
      return '${date.year}年${date.month}月${date.day}日';
    }

    if (language == 'Khmer') {
      return '${date.day} ${_getMonthName(date.month, language)} ${date.year}';
    }

    return '${_getMonthName(date.month, language)} ${date.day}, ${date.year}';
  }

  // ============================================================
  // ANALYTICS MODE SELECTOR
  // ============================================================
  Widget _analyticsModeSelector() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: isDarkMode
            ? Colors.white.withValues(alpha: 0.06)
            : Colors.grey.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: _analyticsModeButton(
              title: AppText.get('day'),
              selected: _analyticsMode == 'Day',
              onTap: () {
                setState(() => _analyticsMode = 'Day');
              },
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: _analyticsModeButton(
              title: AppText.get('month'),
              selected: _analyticsMode == 'Month',
              onTap: () {
                setState(() => _analyticsMode = 'Month');
              },
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // ANALYTICS MODE BUTTON
  // ============================================================
  Widget _analyticsModeButton({
    required String title,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          gradient: selected
              ? LinearGradient(colors: [blueColor, purpleColor])
              : null,
          borderRadius: BorderRadius.circular(11),
        ),
        child: Text(
          title,
          textAlign: TextAlign.center,
          style: appFont.copyWith(
            color: selected ? Colors.white : secondaryTextColor,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  // ============================================================
  // ANALYTICS CARD
  // ============================================================
  Widget _analyticsCard(String language) {
    final double income = _analyticsMode == 'Day'
        ? _getDailyIncome(_selectedAnalyticsDate)
        : _getMonthlyIncome(_selectedAnalyticsDate);

    final double expenses = _analyticsMode == 'Day'
        ? _getDailyExpenses(_selectedAnalyticsDate)
        : _getMonthlyExpenses(_selectedAnalyticsDate);

    final double total = income + expenses;
    final double netBalance = income - expenses;
    final bool hasData = total > 0;

    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDarkMode ? 0.15 : 0.05),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            _analyticsModeSelector(),
            const SizedBox(height: 18),
            Row(
              children: [
                _circleIconButton(
                  icon: Icons.chevron_left,
                  color: blueColor,
                  onTap: _goToPreviousAnalyticsPeriod,
                  tooltip: _analyticsMode == 'Month'
                      ? AppText.get('previous_month')
                      : AppText.get('previous_day'),
                ),
                Expanded(
                  child: InkWell(
                    onTap: _selectAnalyticsDate,
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 13,
                      ),
                      decoration: BoxDecoration(
                        color: blueColor.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.calendar_month,
                            size: 19,
                            color: blueColor,
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              _analyticsMode == 'Month'
                                  ? _formatAnalyticsMonth(
                                      _selectedAnalyticsDate,
                                      language,
                                    )
                                  : _formatAnalyticsDate(
                                      _selectedAnalyticsDate,
                                      language,
                                    ),
                              textAlign: TextAlign.center,
                              style: appFont.copyWith(
                                color: primaryTextColor,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                _circleIconButton(
                  icon: Icons.chevron_right,
                  color: purpleColor,
                  onTap: _goToNextAnalyticsPeriod,
                  tooltip: _analyticsMode == 'Month'
                      ? AppText.get('next_month')
                      : AppText.get('next_day'),
                ),
              ],
            ),
            const SizedBox(height: 20),
            if (!hasData)
              SizedBox(
                height: 220,
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: secondaryTextColor.withValues(alpha: 0.08),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.pie_chart_outline,
                          size: 48,
                          color: secondaryTextColor,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        AppText.get('no_analytics_transactions'),
                        textAlign: TextAlign.center,
                        style: appFont.copyWith(
                          color: secondaryTextColor,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              SizedBox(
                height: 240,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    PieChart(
                      PieChartData(
                        sectionsSpace: 5,
                        centerSpaceRadius: 58,
                        sections: [
                          if (income > 0)
                            PieChartSectionData(
                              value: income,
                              title: '${(income / total * 100).round()}%',
                              radius: 82,
                              titleStyle: appFont.copyWith(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                              color: incomeColor,
                              borderSide: BorderSide.none,
                            ),
                          if (expenses > 0)
                            PieChartSectionData(
                              value: expenses,
                              title: '${(expenses / total * 100).round()}%',
                              radius: 82,
                              titleStyle: appFont.copyWith(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                              color: expenseColor,
                              borderSide: BorderSide.none,
                            ),
                        ],
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          AppText.get('net_balance'),
                          style: appFont.copyWith(
                            color: secondaryTextColor,
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${netBalance >= 0 ? '+' : '-'}'
                          '\$${netBalance.abs().toStringAsFixed(2)}',
                          style: appFont.copyWith(
                            color: netBalance >= 0 ? incomeColor : expenseColor,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _analyticsLegend(
                    color: incomeColor,
                    title: AppText.get('income'),
                    amount: income,
                  ),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: _analyticsLegend(
                    color: expenseColor,
                    title: AppText.get('expenses'),
                    amount: expenses,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Divider(color: secondaryTextColor.withValues(alpha: 0.15)),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  AppText.get('net_balance'),
                  style: appFont.copyWith(
                    color: primaryTextColor,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  '${netBalance >= 0 ? '+' : '-'}'
                  '\$${netBalance.abs().toStringAsFixed(2)}',
                  style: appFont.copyWith(
                    color: netBalance >= 0 ? incomeColor : expenseColor,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // ANALYTICS LEGEND
  // ============================================================
  Widget _analyticsLegend({
    required Color color,
    required String title,
    required double amount,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            width: 11,
            height: 11,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  overflow: TextOverflow.ellipsis,
                  style: appFont.copyWith(
                    color: secondaryTextColor,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '\$${amount.toStringAsFixed(2)}',
                  overflow: TextOverflow.ellipsis,
                  style: appFont.copyWith(
                    color: color,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // CIRCLE ICON BUTTON
  // ============================================================
  Widget _circleIconButton({
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
    required String tooltip,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: color.withValues(alpha: 0.10),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(7),
            child: Icon(icon, color: color, size: 27),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // SIGN OUT
  // ============================================================
  void _showSignOutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        final theme = Theme.of(dialogContext);
        final colorScheme = theme.colorScheme;

        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: Text(
            AppText.get('sign_out'),
            style: appFont.copyWith(
              color: colorScheme.onSurface,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Text(
            AppText.get('confirm_sign_out'),
            style: appFont.copyWith(color: colorScheme.onSurface),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(AppText.get('cancel'), style: appFont),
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

                if (!dialogContext.mounted) return;

                Navigator.of(dialogContext).pop();
                Navigator.of(dialogContext).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (context) => const LoginScreen()),
                  (route) => false,
                );
              },
              child: Text(AppText.get('sign_out'), style: appFont),
            ),
          ],
        );
      },
    );
  }

  // ============================================================
  // MAIN BUILD
  // ============================================================
  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: LanguageService.languageNotifier,
      builder: (context, language, child) {
        final recentTransactions = TransactionService.transactions
            .where(
              (transaction) =>
                  transaction['userId'] == UserService.currentUserId,
            )
            .take(5)
            .toList();

        return Scaffold(
          backgroundColor: pageBackgroundColor,
          appBar: AppBar(
            elevation: 0,
            backgroundColor: pageBackgroundColor,
            surfaceTintColor: Colors.transparent,
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [blueColor, purpleColor]),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.account_balance_wallet,
                    color: Colors.white,
                    size: 21,
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  AppText.get('e_wallet'),
                  style: appFont.copyWith(
                    color: primaryTextColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 20,
                  ),
                ),
              ],
            ),
            actions: [
              if (_hasApprovedBusiness)
                IconButton(
                  icon: Icon(
                    Icons.storefront_outlined,
                    color: primaryTextColor,
                  ),
                  tooltip: 'Business Wallet',
                  onPressed: () {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const BossDashboardScreen(),
                      ),
                    );
                  },
                ),
              ValueListenableBuilder<int>(
                valueListenable: NotificationService.notificationNotifier,
                builder: (context, _, child) {
                  final int unreadCount = NotificationService.unreadCount(
                    UserService.currentUserId,
                  );

                  return Stack(
                    children: [
                      IconButton(
                        icon: Icon(
                          unreadCount > 0
                              ? Icons.notifications
                              : Icons.notifications_none,
                          color: primaryTextColor,
                        ),
                        tooltip: AppText.get('notifications'),
                        onPressed: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const NotificationScreen(),
                            ),
                          );

                          if (!mounted) return;

                          setState(() {});
                        },
                      ),
                      if (unreadCount > 0)
                        Positioned(
                          right: 4,
                          top: 3,
                          child: Container(
                            padding: const EdgeInsets.all(3),
                            decoration: const BoxDecoration(
                              color: Colors.red,
                              shape: BoxShape.circle,
                            ),
                            constraints: const BoxConstraints(
                              minWidth: 18,
                              minHeight: 18,
                            ),
                            child: Text(
                              unreadCount > 99 ? '99+' : '$unreadCount',
                              textAlign: TextAlign.center,
                              style: appFont.copyWith(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
              IconButton(
                icon: Icon(Icons.person_outline, color: primaryTextColor),
                tooltip: AppText.get('profile'),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const ProfileScreen(),
                    ),
                  );
                },
              ),
              IconButton(
                icon: Icon(Icons.settings_outlined, color: primaryTextColor),
                tooltip: AppText.get('settings'),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const SettingScreen(),
                    ),
                  );
                },
              ),
              IconButton(
                icon: Icon(Icons.logout, color: expenseColor),
                tooltip: AppText.get('sign_out'),
                onPressed: () => _showSignOutDialog(context),
              ),
            ],
          ),
          body: RefreshIndicator(
            onRefresh: () async {
              await Future.delayed(const Duration(milliseconds: 400));
              await _refreshDashboard();
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 30),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${AppText.get('welcome')} '
                    '${UserService.currentUserName}!',
                    style: appFont.copyWith(
                      color: primaryTextColor,
                      fontSize: 27,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    AppText.get('manage_money'),
                    style: appFont.copyWith(
                      color: secondaryTextColor,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 24),
                  _balanceCard(),
                  const SizedBox(height: 30),
                  _sectionTitle(AppText.get('quick_actions'), blueColor),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _actionButton(
                          icon: Icons.add_circle_outline,
                          title: AppText.get('add_money'),
                          color: incomeColor,
                          onTap: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const AddMoneyScreen(),
                              ),
                            );

                            if (!mounted) return;

                            await _refreshDashboard();
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _actionButton(
                          icon: Icons.send_rounded,
                          title: AppText.get('send_money'),
                          color: blueColor,
                          onTap: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const SendMoneyScreen(),
                              ),
                            );

                            if (!mounted) return;

                            await _refreshDashboard();
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _actionButton(
                          icon: Icons.account_balance_wallet_rounded,
                          title: AppText.get('withdraw_money_button'),
                          color: expenseColor,
                          onTap: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    const WithdrawMoneyScreen(),
                              ),
                            );

                            if (!mounted) return;

                            await _refreshDashboard();
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _actionButton(
                          icon: Icons.qr_code_scanner,
                          title: AppText.get('scan_qr'),
                          color: orangeColor,
                          onTap: () async {
                            final messenger = ScaffoldMessenger.of(context);

                            final String? qrData = await Navigator.push<String>(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const ScanQrScreen(),
                              ),
                            );

                            if (!context.mounted) return;
                            if (qrData == null || qrData.isEmpty) return;

                            try {
                              final Map<String, dynamic> data = jsonDecode(
                                qrData,
                              );

                              if (data['type'] == 'business_payment') {
                                final businessId =
                                    data['businessId']?.toString().trim() ?? '';
                                final staffId =
                                    data['staffId']?.toString().trim() ?? '';

                                if (businessId.isEmpty || staffId.isEmpty) {
                                  messenger.showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        AppText.get('invalid_qr'),
                                        style: appFont,
                                      ),
                                    ),
                                  );
                                  return;
                                }

                                final details =
                                    await BossRequestService.getBusinessPaymentDetails(
                                      businessId: businessId,
                                      staffId: staffId,
                                    );

                                if (!context.mounted) return;

                                final business =
                                    details['business']
                                        as Map<String, dynamic>?;
                                final staff =
                                    details['staff'] as Map<String, dynamic>?;

                                final verifiedBusinessName =
                                    business?['businessName']?.toString() ?? '';
                                final verifiedStaffName =
                                    staff?['staffName']?.toString() ?? '';
                                final currency =
                                    business?['currency']?.toString() ?? '';

                                if (verifiedBusinessName.isEmpty ||
                                    verifiedStaffName.isEmpty ||
                                    currency.toUpperCase() != 'USD') {
                                  throw Exception(
                                    'Business payment details could not be verified.',
                                  );
                                }

                                await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => BusinessPaymentScreen(
                                      businessId: businessId,
                                      staffId: staffId,
                                      businessName: verifiedBusinessName,
                                      staffName: verifiedStaffName,
                                    ),
                                  ),
                                );

                                if (!context.mounted) return;

                                await _refreshDashboard();
                                return;
                              }

                              if (data['type'] != 'ewallet') {
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      AppText.get('invalid_ewallet_qr'),
                                      style: appFont,
                                    ),
                                  ),
                                );
                                return;
                              }

                              final String? userId = data['userId']?.toString();

                              if (userId == null || userId.isEmpty) {
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      AppText.get('invalid_ewallet_qr'),
                                      style: appFont,
                                    ),
                                  ),
                                );
                                return;
                              }

                              final account =
                                  await AccountService.findAccountByUserId(
                                    userId,
                                  );

                              if (!context.mounted) return;

                              if (account == null) {
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      AppText.get('client_not_registered'),
                                      style: appFont,
                                    ),
                                  ),
                                );
                                return;
                              }

                              if (userId == UserService.currentUserId) {
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      AppText.get('cannot_send_self'),
                                      style: appFont,
                                    ),
                                  ),
                                );
                                return;
                              }

                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => SendMoneyScreen(
                                    initialRecipientId: account['userId'],
                                    initialRecipientName: account['name'],
                                    initialAccountNumber:
                                        account['accountNumber'],
                                  ),
                                ),
                              );

                              if (!context.mounted) return;

                              await _refreshDashboard();
                            } catch (_) {
                              if (!context.mounted) return;

                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text(
                                    AppText.get('invalid_qr'),
                                    style: appFont,
                                  ),
                                ),
                              );
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _actionButton(
                          icon: Icons.receipt_long_rounded,
                          title: AppText.get('payment'),
                          color: orangeColor,
                          onTap: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const BillPaymentScreen(),
                              ),
                            );

                            if (!mounted) return;

                            await _refreshDashboard();
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _actionButton(
                          icon: Icons.receipt_long,
                          title: AppText.get('transactions'),
                          color: indigoColor,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const TransactionScreen(),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 30),
                  _sectionTitle(AppText.get('financial_overview'), purpleColor),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _financialCard(
                          icon: Icons.arrow_downward_rounded,
                          title: AppText.get('income'),
                          amount: '\$${_getTotalIncome().toStringAsFixed(2)}',
                          amountColor: incomeColor,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _financialCard(
                          icon: Icons.arrow_upward_rounded,
                          title: AppText.get('expenses'),
                          amount: '\$${_getTotalExpenses().toStringAsFixed(2)}',
                          amountColor: expenseColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 30),
                  _sectionTitle(
                    AppText.get('transaction_analytics'),
                    orangeColor,
                  ),
                  const SizedBox(height: 14),
                  _analyticsCard(language),
                  const SizedBox(height: 30),
                  Row(
                    children: [
                      Expanded(
                        child: _sectionTitle(
                          AppText.get('recent_transactions'),
                          tealColor,
                        ),
                      ),
                      TextButton(
                        onPressed: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const TransactionScreen(),
                            ),
                          );

                          if (!mounted) return;

                          setState(() {});
                        },
                        child: Text(
                          AppText.get('view_all'),
                          style: appFont.copyWith(
                            color: blueColor,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (recentTransactions.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        vertical: 35,
                        horizontal: 20,
                      ),
                      decoration: BoxDecoration(
                        color: cardColor,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: blueColor.withValues(alpha: 0.08),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.receipt_long_outlined,
                              size: 38,
                              color: blueColor,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            AppText.get('no_transactions'),
                            textAlign: TextAlign.center,
                            style: appFont.copyWith(
                              color: secondaryTextColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    ...recentTransactions.map((transaction) {
                      final String originalTitle =
                          transaction['title']?.toString() ?? '';
                      final String displayTitle = _translateTransactionTitle(
                        originalTitle,
                      );
                      final bool isIncome = _isIncomeTransaction(transaction);
                      final bool isExpense = _isExpenseTransaction(transaction);
                      final double displayAmount = _getTransactionAmount(
                        transaction,
                      );

                      final String formattedAmount = isIncome
                          ? '+\$${displayAmount.toStringAsFixed(2)}'
                          : isExpense
                          ? '-\$${displayAmount.toStringAsFixed(2)}'
                          : '\$${displayAmount.toStringAsFixed(2)}';

                      return _transactionItem(
                        icon: _getTransactionIcon(transaction),
                        title: displayTitle,
                        date: _formatTransactionDate(transaction['date']),
                        amount: formattedAmount,
                      );
                    }),
                  const SizedBox(height: 10),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // ============================================================
  // SECTION TITLE
  // ============================================================
  Widget _sectionTitle(String title, Color color) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 23,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(5),
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            title,
            style: appFont.copyWith(
              color: primaryTextColor,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // BALANCE CARD
  // ============================================================
  Widget _balanceCard() {
    final double balance = _firebaseBalance;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDarkMode
              ? const [Color(0xFF1E40AF), Color(0xFF5B21B6), Color(0xFF7C3AED)]
              : const [Color(0xFF2563EB), Color(0xFF4F46E5), Color(0xFF7C3AED)],
        ),
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: purpleColor.withValues(alpha: 0.25),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -35,
            top: -45,
            child: Container(
              width: 130,
              height: 130,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            right: 30,
            bottom: -70,
            child: Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.06),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.account_balance_wallet_rounded,
                      color: Colors.white,
                      size: 23,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      AppText.get('total_balance'),
                      style: appFont.copyWith(
                        color: Colors.white.withValues(alpha: 0.88),
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const QrCodeScreen(),
                            ),
                          );
                        },
                        icon: const Icon(Icons.qr_code_2, color: Colors.white),
                        tooltip: AppText.get('my_qr'),
                      ),
                      IconButton(
                        onPressed: () async {
                          final bool newValue = !_isBalanceVisible;

                          setState(() {
                            _isBalanceVisible = newValue;
                          });

                          await SettingsService.setBalanceVisible(
                            UserService.currentUserId,
                            newValue,
                          );
                        },
                        icon: Icon(
                          _isBalanceVisible
                              ? Icons.visibility
                              : Icons.visibility_off,
                          color: Colors.white,
                        ),
                        tooltip: _isBalanceVisible
                            ? AppText.get('hide_balance')
                            : AppText.get('show_balance'),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Text(
                AppText.get('available_balance'),
                style: appFont.copyWith(
                  color: Colors.white.withValues(alpha: 0.78),
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 5),
              ImageFiltered(
                imageFilter: _isBalanceVisible
                    ? ImageFilter.blur(sigmaX: 0, sigmaY: 0)
                    : ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                child: Text(
                  '\$${balance.toStringAsFixed(2)}',
                  style: appFont.copyWith(
                    color: Colors.white,
                    fontSize: 36,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Container(height: 1, color: Colors.white.withValues(alpha: 0.15)),
              const SizedBox(height: 14),
              Row(
                children: [
                  const Icon(Icons.lock_outline, color: Colors.white, size: 16),
                  const SizedBox(width: 7),
                  Text(
                    'Secure E-Wallet',
                    style: appFont.copyWith(
                      color: Colors.white.withValues(alpha: 0.78),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ============================================================
  // ACTION BUTTON
  // ============================================================
  Widget _actionButton({
    required IconData icon,
    required String title,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: cardColor,
      borderRadius: BorderRadius.circular(20),
      elevation: 0,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 17, horizontal: 5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: color.withValues(alpha: 0.12)),
          ),
          child: Column(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(17),
                ),
                child: Icon(icon, size: 27, color: color),
              ),
              const SizedBox(height: 9),
              Text(
                title,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: appFont.copyWith(
                  color: primaryTextColor,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // FINANCIAL CARD
  // ============================================================
  Widget _financialCard({
    required IconData icon,
    required String title,
    required String amount,
    required Color amountColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: amountColor.withValues(alpha: 0.12)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: amountColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 22, color: amountColor),
              ),
              const Spacer(),
              Icon(
                Icons.trending_up,
                size: 18,
                color: amountColor.withValues(alpha: 0.65),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            title,
            style: appFont.copyWith(color: secondaryTextColor, fontSize: 13),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              amount,
              style: appFont.copyWith(
                color: amountColor,
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // TRANSACTION ITEM
  // ============================================================
  Widget _transactionItem({
    required IconData icon,
    required String title,
    required String date,
    required String amount,
  }) {
    final bool isIncome = amount.startsWith('+');
    final bool isExpense = amount.startsWith('-');

    final Color transactionColor = isIncome
        ? (Theme.of(context).brightness == Brightness.dark
              ? Colors.greenAccent
              : Colors.green)
        : isExpense
        ? (Theme.of(context).brightness == Brightness.dark
              ? Colors.redAccent
              : Colors.red)
        : Theme.of(context).colorScheme.primary;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Theme.of(context).dividerColor.withValues(alpha: 0.08),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: transactionColor.withValues(alpha: 0.13),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: transactionColor, size: 27),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: appFont.copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  date,
                  style: appFont.copyWith(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            amount,
            style: appFont.copyWith(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: transactionColor,
            ),
          ),
        ],
      ),
    );
  }
}
