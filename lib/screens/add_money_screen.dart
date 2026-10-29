import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:typed_data';
import '../services/notification_service.dart';
import '../services/wallet_service.dart';
import '../services/transaction_service.dart';
import '../services/user_service.dart';
import '../services/app_notification.dart';
import '../services/settings_service.dart';
import '../services/app_text.dart';
import '../services/language_service.dart';
import '../services/onesignal_payment_service.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import '../widgets/transaction_animation_dialog.dart';

class AddMoneyScreen extends StatefulWidget {
  const AddMoneyScreen({super.key});

  @override
  State<AddMoneyScreen> createState() => _AddMoneyScreenState();
}

class _AddMoneyScreenState extends State<AddMoneyScreen> {
  static const double _minimumAddMoney = 1.0;
  static const double _maximumAddMoney = 50000.0;
  static const double _dailyAddMoneyLimit = 50000.0;

  final TextEditingController amountController = TextEditingController();
  final TextEditingController bankNameController = TextEditingController();
  final TextEditingController accountNumberController = TextEditingController();
  final TextEditingController cardNumberController = TextEditingController();
  final TextEditingController cardHolderController = TextEditingController();
  final TextEditingController expiryController = TextEditingController();
  final TextEditingController cvvController = TextEditingController();

  String selectedMethod = 'Bank Account';
  bool _isProcessing = false;
  bool _isUploadingReceipt = false;

  final ImagePicker _imagePicker = ImagePicker();

  XFile? _selectedReceipt;
  Uint8List? _selectedReceiptBytes;
  String? _selectedReceiptMimeType;
  String? _receiptUrl;

  final List<String> paymentMethods = [
    'Bank Account',
    'Debit Card',
    'Credit Card',
    'QR Payment',
  ];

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
  // COLORS
  // ============================================================

  Color get backgroundColor {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return isDark ? const Color(0xFF0F172A) : const Color(0xFFF5F7FB);
  }

  Color get cardColor => Theme.of(context).colorScheme.surfaceContainer;

  Color get textColor => Theme.of(context).colorScheme.onSurface;

  Color get secondaryTextColor =>
      Theme.of(context).colorScheme.onSurfaceVariant;

  Color get primaryColor => Theme.of(context).colorScheme.primary;

  // ============================================================
  // PAYMENT METHODS
  // ============================================================

  String _getPaymentMethodText(String method) {
    switch (method) {
      case 'Bank Account':
        return AppText.get('bank_account');
      case 'Debit Card':
        return AppText.get('debit_card');
      case 'Credit Card':
        return AppText.get('credit_card');
      case 'QR Payment':
        return AppText.get('qr_payment');
      default:
        return method;
    }
  }

  IconData _getPaymentMethodIcon(String method) {
    switch (method) {
      case 'Bank Account':
        return Icons.account_balance_rounded;
      case 'Debit Card':
      case 'Credit Card':
        return Icons.credit_card_rounded;
      case 'QR Payment':
        return Icons.qr_code_2_rounded;
      default:
        return Icons.payment_rounded;
    }
  }

  Color _getPaymentMethodColor(String method) {
    switch (method) {
      case 'Bank Account':
        return Colors.blue;
      case 'Debit Card':
        return Colors.deepPurple;
      case 'Credit Card':
        return Colors.teal;
      case 'QR Payment':
        return Colors.blue;
      default:
        return primaryColor;
    }
  }

  // ============================================================
  // ERROR MESSAGE
  // ============================================================

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        content: Row(
          children: [
            const Icon(Icons.error_outline_rounded, color: Colors.white),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: appFont.copyWith(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // MASK CARD NUMBER
  // ============================================================

  String _maskCardNumber(String cardNumber) {
    final digits = cardNumber.replaceAll(RegExp(r'\s+'), '');

    if (digits.length <= 4) {
      return digits;
    }

    return '**** **** **** ${digits.substring(digits.length - 4)}';
  }

  // ============================================================
  // LOAD TRANSACTIONS
  // ============================================================

  @override
  void initState() {
    super.initState();
    _loadTransactions();
  }

  Future<void> _loadTransactions() async {
    await TransactionService.loadTransactions(UserService.currentUserId);

    if (!mounted) return;
    setState(() {});
  }

  // ============================================================
  // DISPOSE
  // ============================================================

  @override
  void dispose() {
    amountController.dispose();
    bankNameController.dispose();
    accountNumberController.dispose();
    cardNumberController.dispose();
    cardHolderController.dispose();
    expiryController.dispose();
    cvvController.dispose();
    super.dispose();
  }

  // ============================================================
  // CAMBODIA DATE HELPERS
  // ============================================================

  DateTime _cambodiaDate(DateTime date) {
    return date.toUtc().add(const Duration(hours: 7));
  }

  // ============================================================
  // GET TODAY'S ADD MONEY TOTAL
  // ============================================================

  double _getTodayAddedAmount() {
    double total = 0;

    final nowCambodia = _cambodiaDate(DateTime.now());

    for (final transaction in TransactionService.transactions) {
      if (transaction['userId'] != UserService.currentUserId) {
        continue;
      }

      if (transaction['type'] != 'Income') {
        continue;
      }

      if (!transaction['title'].toString().startsWith('Add Money')) {
        continue;
      }

      final status = transaction['status']?.toString().toLowerCase();

      if (status != null && status != 'completed') {
        continue;
      }

      final date = transaction['date'];

      if (date is! DateTime) {
        continue;
      }

      final transactionCambodia = _cambodiaDate(date);

      final sameDay =
          transactionCambodia.year == nowCambodia.year &&
          transactionCambodia.month == nowCambodia.month &&
          transactionCambodia.day == nowCambodia.day;

      if (!sameDay) {
        continue;
      }

      final value = transaction['amount'];

      if (value is num && value.isFinite && value > 0) {
        total += value.toDouble();
      }
    }

    return total;
  }

  String? _detectReceiptMimeType(Uint8List bytes) {
    // JPEG
    if (bytes.length >= 3 &&
        bytes[0] == 0xFF &&
        bytes[1] == 0xD8 &&
        bytes[2] == 0xFF) {
      return 'image/jpeg';
    }

    // PNG
    if (bytes.length >= 8 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47 &&
        bytes[4] == 0x0D &&
        bytes[5] == 0x0A &&
        bytes[6] == 0x1A &&
        bytes[7] == 0x0A) {
      return 'image/png';
    }

    // WebP
    if (bytes.length >= 12 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45 &&
        bytes[10] == 0x42 &&
        bytes[11] == 0x50) {
      return 'image/webp';
    }

    return null;
  }

  Future<void> _pickReceipt() async {
    try {
      final XFile? file = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 70,
        maxWidth: 1280,
        maxHeight: 1280,
      );

      if (file == null || !mounted) return;

      final Uint8List bytes = await file.readAsBytes();

      if (!mounted) return;

      final String? detectedMimeType = _detectReceiptMimeType(bytes);

      if (detectedMimeType == null ||
          bytes.isEmpty ||
          bytes.length > 400 * 1024) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppText.get('receipt_upload_failed'))),
        );
        return;
      }

      setState(() {
        _selectedReceipt = file;
        _selectedReceiptBytes = bytes;
        _selectedReceiptMimeType = detectedMimeType;
        _receiptUrl = null;
      });
    } catch (e, stackTrace) {
      debugPrint('Receipt selection failed: $e');
      debugPrint('$stackTrace');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppText.get('receipt_upload_failed'))),
      );
    }
  }

  void _showReceiptPreview() {
    final bytes = _selectedReceiptBytes;
    if (bytes == null) return;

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
                Align(
                  alignment: Alignment.centerRight,
                  child: IconButton(
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ),
                Flexible(
                  child: InteractiveViewer(
                    minScale: 0.5,
                    maxScale: 4,
                    child: Image.memory(bytes, fit: BoxFit.contain),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ============================================================
  // ADD MONEY VALIDATION
  // ============================================================

  void _addMoney() {
    final amount = double.tryParse(amountController.text.trim());

    if (amount == null || !amount.isFinite || amount <= 0) {
      _showError(AppText.get('invalid_amount'));
      return;
    }

    if (amount < _minimumAddMoney) {
      _showError(AppText.get('minimum_add_money'));
      return;
    }

    if (amount > _maximumAddMoney) {
      _showError(AppText.get('maximum_add_money'));
      return;
    }

    final todayAdded = _getTodayAddedAmount();

    final remaining = (_dailyAddMoneyLimit - todayAdded).clamp(
      0.0,
      _dailyAddMoneyLimit,
    );

    if (amount > remaining) {
      _showError(
        AppText.get(
          'daily_add_money_limit',
        ).replaceAll('{amount}', '\$${remaining.toStringAsFixed(2)}'),
      );
      return;
    }

    // BANK ACCOUNT VALIDATION
    if (selectedMethod == 'Bank Account') {
      if (bankNameController.text.trim().isEmpty) {
        _showError(AppText.get('enter_bank_name'));
        return;
      }

      if (accountNumberController.text.trim().isEmpty) {
        _showError(AppText.get('enter_bank_account_number'));
        return;
      }

      final accountNumber = accountNumberController.text.trim();

      if (!RegExp(r'^\d{8,20}$').hasMatch(accountNumber)) {
        _showError(AppText.get('invalid_bank_account_number'));
        return;
      }
    }

    // CARD VALIDATION
    if (selectedMethod == 'Debit Card' || selectedMethod == 'Credit Card') {
      if (cardNumberController.text.trim().isEmpty) {
        _showError(AppText.get('enter_card_number'));
        return;
      }

      final cardNumber = cardNumberController.text.replaceAll(
        RegExp(r'\s+'),
        '',
      );

      if (!RegExp(r'^\d{16}$').hasMatch(cardNumber)) {
        _showError(AppText.get('invalid_card_number'));
        return;
      }

      if (cardHolderController.text.trim().isEmpty) {
        _showError(AppText.get('enter_card_holder_name'));
        return;
      }

      if (expiryController.text.trim().isEmpty) {
        _showError(AppText.get('enter_expiry'));
        return;
      }

      final expiry = expiryController.text.trim();

      if (!RegExp(r'^(0[1-9]|1[0-2])\/\d{2}$').hasMatch(expiry)) {
        _showError(AppText.get('invalid_expiry'));
        return;
      }

      final parts = expiry.split('/');
      final month = int.parse(parts[0]);
      final year = 2000 + int.parse(parts[1]);
      final now = DateTime.now();
      final expiryDate = DateTime(year, month + 1, 0);

      if (expiryDate.isBefore(DateTime(now.year, now.month, 1))) {
        _showError(AppText.get('card_expired'));
        return;
      }

      if (cvvController.text.trim().isEmpty) {
        _showError(AppText.get('enter_cvv'));
        return;
      }

      final cvv = cvvController.text.trim();

      if (!RegExp(r'^\d{3}$').hasMatch(cvv)) {
        _showError(AppText.get('invalid_cvv'));
        return;
      }
    }

    // QR PAYMENT RECEIPT VALIDATION
    if (selectedMethod == 'QR Payment' &&
        (_selectedReceipt == null || _selectedReceiptBytes == null)) {
      _showError(AppText.get('receipt_required'));
      return;
    }

    _showReviewPaymentDialog(amount);
  }

  // ============================================================
  // REVIEW PAYMENT DIALOG
  // ============================================================

  void _showReviewPaymentDialog(double amount) {
    final methodColor = _getPaymentMethodColor(selectedMethod);

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: methodColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(Icons.receipt_long_rounded, color: methodColor),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  AppText.get('review_payment'),
                  style: appFont.copyWith(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppText.get('review_payment_details'),
                  style: appFont.copyWith(
                    color: secondaryTextColor,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 20),
                _reviewItem(
                  AppText.get('amount'),
                  '\$${amount.toStringAsFixed(2)}',
                  icon: Icons.attach_money_rounded,
                  color: Colors.green,
                ),
                const SizedBox(height: 12),
                _reviewItem(
                  AppText.get('payment_method'),
                  _getPaymentMethodText(selectedMethod),
                  icon: _getPaymentMethodIcon(selectedMethod),
                  color: methodColor,
                ),
                if (selectedMethod == 'Bank Account') ...[
                  const SizedBox(height: 12),
                  _reviewItem(
                    AppText.get('bank_name'),
                    bankNameController.text.trim(),
                    icon: Icons.account_balance_rounded,
                    color: Colors.blue,
                  ),
                  const SizedBox(height: 12),
                  _reviewItem(
                    AppText.get('bank_account_number'),
                    accountNumberController.text.trim(),
                    icon: Icons.numbers_rounded,
                    color: Colors.indigo,
                  ),
                ],
                if (selectedMethod == 'Debit Card' ||
                    selectedMethod == 'Credit Card') ...[
                  const SizedBox(height: 12),
                  _reviewItem(
                    AppText.get('card_holder_name'),
                    cardHolderController.text.trim(),
                    icon: Icons.person_rounded,
                    color: Colors.deepPurple,
                  ),
                  const SizedBox(height: 12),
                  _reviewItem(
                    AppText.get('card_number'),
                    _maskCardNumber(cardNumberController.text.trim()),
                    icon: Icons.credit_card_rounded,
                    color: Colors.teal,
                  ),
                  const SizedBox(height: 12),
                  _reviewItem(
                    AppText.get('expiry'),
                    expiryController.text.trim(),
                    icon: Icons.calendar_month_rounded,
                    color: Colors.orange,
                  ),
                ],
              ],
            ),
          ),
          actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(
                AppText.get('back'),
                style: appFont.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: _isProcessing
                  ? null
                  : () {
                      Navigator.of(dialogContext).pop();
                      _processAddMoney(amount);
                    },
              child: Text(
                AppText.get('confirm_payment'),
                style: appFont.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        );
      },
    );
  }

  // ============================================================
  // REVIEW ITEM
  // ============================================================

  Widget _reviewItem(
    String label,
    String value, {
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: appFont.copyWith(
                    fontSize: 11,
                    color: secondaryTextColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: appFont.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: textColor,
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
  // SIMULATE PAYMENT
  // ============================================================

  // ============================================================
  // PROCESS ADD MONEY
  // ============================================================

  Future<void> _processAddMoney(double amount) async {
    if (_isProcessing) return;

    setState(() {
      _isProcessing = true;
    });

    bool processingDialogShown = false;

    try {
      final userId = UserService.currentUserId;
      final method = selectedMethod;

      if (userId.isEmpty) {
        _showError(AppText.get('payment_failed'));
        return;
      }

      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
            ),
            content: Row(
              children: [
                SizedBox(
                  width: 25,
                  height: 25,
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    color: primaryColor,
                  ),
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Text(
                    AppText.get('processing_payment'),
                    style: appFont.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          );
        },
      );

      processingDialogShown = true;

      final requestId = await TransactionService.createPendingAddMoneyRequest(
        userId: userId,
        amount: amount,
        method: method,
        bankName: method == 'Bank Account'
            ? bankNameController.text.trim()
            : null,
        receiptImage: method == 'QR Payment' && _selectedReceiptBytes != null
            ? 'data:${_selectedReceiptMimeType ?? 'image/jpeg'};base64,'
                  '${base64Encode(_selectedReceiptBytes!)}'
            : null,
      );

      if (requestId != null) {
        await NotificationService.addNotification(
          userId: userId,
          type: 'add_money_pending',
          amount: amount.abs(),
          personName: method,
          notificationId: '${requestId}_add_money_pending',
        );

        final notificationSent =
            await OneSignalPaymentService.sendForPendingRequest(
              requestId: requestId,
              requestType: 'add_money',
            );

        debugPrint('Add Money submission push sent: $notificationSent');
      }

      if (!mounted) return;

      if (processingDialogShown) {
        Navigator.of(context, rootNavigator: true).pop();
        processingDialogShown = false;
      }

      if (requestId == null) {
        _showError(AppText.get('payment_failed'));
        return;
      }

      amountController.clear();
      bankNameController.clear();
      accountNumberController.clear();
      cardNumberController.clear();
      cardHolderController.clear();
      expiryController.clear();
      cvvController.clear();

      await TransactionService.loadTransactions(userId);

      if (!mounted) return;

      // This is a pending request, not a completed payment.
      // Do not credit the wallet or send a payment-success push.
      await showTransactionAnimationDialog(
        context: context,
        type: TransactionAnimationType.pending,
        title: AppText.get('pending'),
        message: AppText.get('add_money_request_submitted'),
        buttonText: AppText.get('done'),
      );
    } catch (error, stackTrace) {
      debugPrint('========== ADD MONEY REQUEST FAILED ==========');
      debugPrint('Error: $error');
      debugPrint('Stack trace: $stackTrace');

      if (mounted) {
        _showError(AppText.get('payment_failed'));
      }
    } finally {
      if (processingDialogShown && mounted) {
        Navigator.of(context, rootNavigator: true).pop();
      }

      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  // ============================================================
  // INPUT DECORATION
  // ============================================================

  InputDecoration _inputDecoration({
    required String label,
    required IconData icon,
    String? hint,
    Color? iconColor,
  }) {
    final color = iconColor ?? primaryColor;

    return InputDecoration(
      labelText: label,
      hintText: hint,
      labelStyle: appFont.copyWith(fontSize: 13),
      hintStyle: appFont.copyWith(fontSize: 13, color: secondaryTextColor),
      prefixIcon: Container(
        margin: const EdgeInsets.all(8),
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(11),
        ),
        child: Icon(icon, color: color, size: 20),
      ),
      filled: true,
      fillColor: cardColor,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(
          color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.10),
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(
          color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.10),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: color, width: 1.5),
      ),
    );
  }

  // ============================================================
  // SECTION TITLE
  // ============================================================

  Widget _sectionTitle(String title, IconData icon, Color color) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(icon, color: color, size: 19),
        ),
        const SizedBox(width: 10),
        Text(
          title,
          style: appFont.copyWith(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: textColor,
          ),
        ),
      ],
    );
  }

  // ============================================================
  // PAYMENT METHOD CARD
  // ============================================================

  Widget _paymentMethodCard(String method) {
    final selected = selectedMethod == method;
    final color = _getPaymentMethodColor(method);

    return GestureDetector(
      onTap: () {
        setState(() {
          selectedMethod = method;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.10) : cardColor,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected
                ? color
                : Theme.of(context).colorScheme.outline.withValues(alpha: 0.08),
            width: selected ? 1.5 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(
                alpha: Theme.of(context).brightness == Brightness.dark
                    ? 0.08
                    : 0.03,
              ),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                _getPaymentMethodIcon(method),
                color: color,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                _getPaymentMethodText(method),
                style: appFont.copyWith(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: textColor,
                ),
              ),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected ? color : Colors.transparent,
                border: Border.all(
                  color: selected
                      ? color
                      : secondaryTextColor.withValues(alpha: 0.4),
                  width: 2,
                ),
              ),
              child: selected
                  ? const Icon(Icons.check, size: 15, color: Colors.white)
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // DAILY LIMIT CARD
  // ============================================================

  Widget _dailyLimitCard() {
    final todayAdded = _getTodayAddedAmount();

    final remaining = (_dailyAddMoneyLimit - todayAdded).clamp(
      0.0,
      _dailyAddMoneyLimit,
    );

    final progress = (todayAdded / _dailyAddMoneyLimit).clamp(0.0, 1.0);

    final progressColor = progress >= 0.9
        ? Colors.red
        : progress >= 0.7
        ? Colors.orange
        : Colors.green;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: progressColor.withValues(alpha: 0.15)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: progressColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  Icons.speed_rounded,
                  color: progressColor,
                  size: 21,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppText.get('daily_limit'),
                      style: appFont.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: textColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '\$${remaining.toStringAsFixed(2)} '
                      '${AppText.get('remaining')}',
                      style: appFont.copyWith(
                        fontSize: 12,
                        color: secondaryTextColor,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '\$${todayAdded.toStringAsFixed(0)} / \$50,000',
                style: appFont.copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: progressColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 7,
              backgroundColor: progressColor.withValues(alpha: 0.10),
              valueColor: AlwaysStoppedAnimation<Color>(progressColor),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: LanguageService.languageNotifier,
      builder: (context, language, child) {
        return Scaffold(
          backgroundColor: backgroundColor,
          appBar: AppBar(
            backgroundColor: backgroundColor,
            elevation: 0,
            scrolledUnderElevation: 0,
            centerTitle: true,
            title: Text(
              AppText.get('add_money_title'),
              style: appFont.copyWith(
                fontWeight: FontWeight.bold,
                fontSize: 20,
                color: textColor,
              ),
            ),
          ),
          body: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 30),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // HEADER
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        primaryColor,
                        Theme.of(context).colorScheme.secondary,
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(26),
                    boxShadow: [
                      BoxShadow(
                        color: primaryColor.withValues(alpha: 0.22),
                        blurRadius: 18,
                        offset: const Offset(0, 9),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 58,
                        height: 58,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: const Icon(
                          Icons.account_balance_wallet_rounded,
                          color: Colors.white,
                          size: 30,
                        ),
                      ),
                      const SizedBox(width: 15),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              AppText.get('add_money_to_wallet'),
                              style: appFont.copyWith(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              AppText.get('choose_payment_method'),
                              style: appFont.copyWith(
                                color: Colors.white.withValues(alpha: 0.85),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),

                // DAILY LIMIT
                _dailyLimitCard(),
                const SizedBox(height: 24),

                // PAYMENT METHOD TITLE
                _sectionTitle(
                  AppText.get('payment_method'),
                  Icons.payment_rounded,
                  Colors.blue,
                ),
                const SizedBox(height: 12),

                // PAYMENT METHODS
                ...paymentMethods.map(
                  (method) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _paymentMethodCard(method),
                  ),
                ),
                const SizedBox(height: 14),

                // QR PAYMENT AND RECEIPT
                if (selectedMethod == 'QR Payment') ...[
                  _sectionTitle(
                    AppText.get('qr_payment'),
                    Icons.qr_code_2_rounded,
                    Colors.blue,
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Theme.of(context).cardColor,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Colors.blue.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Column(
                      children: [
                        GestureDetector(
                          onTap: () {
                            showDialog<void>(
                              context: context,
                              barrierDismissible: true,
                              builder: (dialogContext) {
                                return Dialog(
                                  backgroundColor: Colors.transparent,
                                  insetPadding: const EdgeInsets.all(16),
                                  child: Stack(
                                    alignment: Alignment.topRight,
                                    children: [
                                      InteractiveViewer(
                                        minScale: 1,
                                        maxScale: 4,
                                        child: Image.asset(
                                          'assets/images/qr_code.jpg',
                                          fit: BoxFit.contain,
                                          errorBuilder:
                                              (context, error, stackTrace) {
                                                return const Icon(
                                                  Icons.broken_image_outlined,
                                                  size: 80,
                                                  color: Colors.white,
                                                );
                                              },
                                        ),
                                      ),
                                      IconButton(
                                        onPressed: () =>
                                            Navigator.of(dialogContext).pop(),
                                        icon: const Icon(
                                          Icons.close_rounded,
                                          color: Colors.white,
                                        ),
                                        style: IconButton.styleFrom(
                                          backgroundColor: Colors.black54,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            );
                          },
                          child: Image.asset(
                            'assets/images/qr_code.jpg',
                            width: 240,
                            height: 240,
                            fit: BoxFit.contain,
                            errorBuilder: (context, error, stackTrace) {
                              return const Icon(
                                Icons.broken_image_outlined,
                                size: 80,
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          AppText.get('qr_payment_instructions'),
                          textAlign: TextAlign.center,
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            color: Theme.of(
                              context,
                            ).textTheme.bodyMedium?.color,
                          ),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: _isProcessing || _isUploadingReceipt
                                ? null
                                : _pickReceipt,
                            icon: const Icon(Icons.upload_file_rounded),
                            label: Text(
                              AppText.get(
                                _selectedReceipt == null
                                    ? 'choose_receipt'
                                    : 'replace_receipt',
                              ),
                            ),
                          ),
                        ),
                        if (_selectedReceiptBytes != null) ...[
                          const SizedBox(height: 12),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: _showReceiptPreview,
                                child: Image.memory(
                                  _selectedReceiptBytes!,
                                  height: 200,
                                  width: double.infinity,
                                  fit: BoxFit.contain,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${AppText.get('receipt_selected')}: '
                            '${_selectedReceipt!.name}',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.poppins(fontSize: 12),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                ],

                // BANK INFORMATION
                if (selectedMethod == 'Bank Account') ...[
                  _sectionTitle(
                    AppText.get('bank_information'),
                    Icons.account_balance_rounded,
                    Colors.indigo,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: bankNameController,
                    textInputAction: TextInputAction.next,
                    decoration: _inputDecoration(
                      label: AppText.get('bank_name'),
                      icon: Icons.account_balance_rounded,
                      iconColor: Colors.indigo,
                    ),
                  ),
                  const SizedBox(height: 13),
                  TextField(
                    controller: accountNumberController,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.done,
                    decoration: _inputDecoration(
                      label: AppText.get('bank_account_number'),
                      icon: Icons.numbers_rounded,
                      iconColor: Colors.blue,
                    ),
                  ),
                ],

                // CARD INFORMATION
                if (selectedMethod == 'Debit Card' ||
                    selectedMethod == 'Credit Card') ...[
                  _sectionTitle(
                    AppText.get('card_information'),
                    Icons.credit_card_rounded,
                    selectedMethod == 'Debit Card'
                        ? Colors.deepPurple
                        : Colors.teal,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: cardNumberController,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.next,
                    decoration: _inputDecoration(
                      label: AppText.get('card_number'),
                      hint: '1234 5678 9012 3456',
                      icon: Icons.credit_card_rounded,
                      iconColor: Colors.deepPurple,
                    ),
                  ),
                  const SizedBox(height: 13),
                  TextField(
                    controller: cardHolderController,
                    textInputAction: TextInputAction.next,
                    decoration: _inputDecoration(
                      label: AppText.get('card_holder_name'),
                      icon: Icons.person_rounded,
                      iconColor: Colors.purple,
                    ),
                  ),
                  const SizedBox(height: 13),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: expiryController,
                          keyboardType: TextInputType.number,
                          textInputAction: TextInputAction.next,
                          decoration: _inputDecoration(
                            label: AppText.get('expiry'),
                            hint: '12/29',
                            icon: Icons.calendar_month_rounded,
                            iconColor: Colors.orange,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: cvvController,
                          keyboardType: TextInputType.number,
                          obscureText: true,
                          decoration: _inputDecoration(
                            label: AppText.get('cvv'),
                            icon: Icons.lock_rounded,
                            iconColor: Colors.red,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],

                const SizedBox(height: 25),

                // AMOUNT
                _sectionTitle(
                  AppText.get('amount'),
                  Icons.attach_money_rounded,
                  Colors.green,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: amountController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  style: appFont.copyWith(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                  decoration:
                      _inputDecoration(
                        label: AppText.get('amount'),
                        hint: AppText.get('enter_amount'),
                        icon: Icons.attach_money_rounded,
                        iconColor: Colors.green,
                      ).copyWith(
                        prefixText: '\$ ',
                        prefixStyle: appFont.copyWith(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.green,
                        ),
                      ),
                ),
                const SizedBox(height: 28),

                // ADD MONEY BUTTON
                SizedBox(
                  width: double.infinity,
                  height: 58,
                  child: ElevatedButton(
                    onPressed: _isProcessing ? null : _addMoney,
                    style: ElevatedButton.styleFrom(
                      elevation: 0,
                      backgroundColor: primaryColor,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(17),
                      ),
                    ),
                    child: _isProcessing
                        ? const SizedBox(
                            width: 23,
                            height: 23,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.add_circle_outline_rounded,
                                size: 22,
                              ),
                              const SizedBox(width: 9),
                              Text(
                                AppText.get('add_money_button'),
                                style: appFont.copyWith(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
