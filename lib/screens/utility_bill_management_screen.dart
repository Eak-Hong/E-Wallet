import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../services/language_service.dart';
import '../services/utility_bill_service.dart';

class UtilityBillManagementScreen extends StatefulWidget {
  const UtilityBillManagementScreen({super.key});

  @override
  State<UtilityBillManagementScreen> createState() =>
      _UtilityBillManagementScreenState();
}

class _UtilityBillManagementScreenState
    extends State<UtilityBillManagementScreen> {
  final _customerIdController = TextEditingController();
  final _amountController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  String _selectedUtilityType = 'electricity';
  bool _isCreating = false;

  final List<Map<String, dynamic>> _services = [
    {
      'id': 'electricity',
      'name': 'Electricity',
      'km': 'អគ្គិសនី',
      'zh': '电费',
      'icon': Icons.bolt_rounded,
      'color': const Color(0xFF2563EB),
      'light': const Color(0xFFDBEAFE),
    },
    {
      'id': 'water',
      'name': 'Water',
      'km': 'ទឹក',
      'zh': '水费',
      'icon': Icons.water_drop_rounded,
      'color': const Color(0xFF0891B2),
      'light': const Color(0xFFCFFAFE),
    },
    {
      'id': 'garbage',
      'name': 'Garbage',
      'km': 'សំរាម',
      'zh': '垃圾处理费',
      'icon': Icons.delete_sweep_rounded,
      'color': const Color(0xFF7C3AED),
      'light': const Color(0xFFEDE9FE),
    },
  ];

  String _text(String en, String km, String zh) {
    switch (LanguageService.languageNotifier.value) {
      case 'Khmer':
        return km;
      case 'Chinese':
        return zh;
      default:
        return en;
    }
  }

  Map<String, dynamic> _serviceFor(String? id) {
    return _services.firstWhere(
      (service) => service['id'] == id,
      orElse: () => _services.first,
    );
  }

  String _serviceName(String? id) {
    final service = _serviceFor(id);
    switch (LanguageService.languageNotifier.value) {
      case 'Khmer':
        return service['km'] as String;
      case 'Chinese':
        return service['zh'] as String;
      default:
        return service['name'] as String;
    }
  }

  @override
  void dispose() {
    _customerIdController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;

    final scheme = Theme.of(context).colorScheme;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: isError ? scheme.error : const Color(0xFF15803D),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
  }

  Future<void> _createBill() async {
    if (!_formKey.currentState!.validate()) return;

    final customerId = _customerIdController.text.trim();
    final amount = double.tryParse(_amountController.text.trim());

    if (amount == null || amount <= 0 || amount > 50000) {
      _showMessage(
        _text(
          'Enter an amount between \$0.01 and \$50,000.',
          'សូមបញ្ចូលចំនួនទឹកប្រាក់ចាប់ពី \$0.01 ដល់ \$50,000។',
          '请输入 \$0.01 至 \$50,000 之间的金额。',
        ),
        isError: true,
      );
      return;
    }

    setState(() => _isCreating = true);

    try {
      await UtilityBillService.createBill(
        customerId: customerId,
        utilityType: _selectedUtilityType,
        amount: amount,
      );

      if (!mounted) return;

      _customerIdController.clear();
      _amountController.clear();
      FocusScope.of(context).unfocus();

      _showMessage(
        _text(
          'Bill created successfully.',
          'បានបង្កើតវិក្កយបត្រដោយជោគជ័យ។',
          '账单创建成功。',
        ),
      );
    } catch (e) {
      if (!mounted) return;

      _showMessage(
        e.toString().replaceFirst('Exception: ', ''),
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _isCreating = false);
      }
    }
  }

  Future<void> _editBill(
    String billId,
    Map<String, dynamic> bill,
  ) async {
    final amountController = TextEditingController(
      text: (bill['amount'] as num?)?.toString() ?? '',
    );

    String status = (bill['status'] ?? 'unpaid').toString().toLowerCase();
    if (status != 'paid') status = 'unpaid';

    final formKey = GlobalKey<FormState>();

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final scheme = Theme.of(dialogContext).colorScheme;

        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: scheme.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              title: Text(
                _text('Edit bill', 'កែប្រែវិក្កយបត្រ', '编辑账单'),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              content: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${_text('Customer ID', 'លេខសម្គាល់អតិថិជន', '客户编号')}: '
                      '${bill['customerId'] ?? '-'}',
                    ),
                    const SizedBox(height: 18),
                    TextFormField(
                      controller: amountController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: _text(
                          'Bill amount (USD)',
                          'ចំនួនទឹកប្រាក់ (ដុល្លារ)',
                          '账单金额（美元）',
                        ),
                        prefixText: '\$ ',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      validator: (value) {
                        final amount = double.tryParse(value?.trim() ?? '');
                        if (amount == null ||
                            amount <= 0 ||
                            amount > 50000) {
                          return _text(
                            'Enter an amount up to \$50,000.',
                            'សូមបញ្ចូលចំនួនមិនលើស \$50,000។',
                            '请输入不超过 \$50,000 的金额。',
                          );
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      initialValue: status,
                      decoration: InputDecoration(
                        labelText: _text(
                          'Payment status',
                          'ស្ថានភាពបង់ប្រាក់',
                          '付款状态',
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      items: [
                        DropdownMenuItem(
                          value: 'unpaid',
                          child: Text(
                            _text('Unpaid', 'មិនទាន់បង់', '未付款'),
                          ),
                        ),
                        DropdownMenuItem(
                          value: 'paid',
                          child: Text(
                            _text('Paid', 'បានបង់', '已付款'),
                          ),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() => status = value);
                        }
                      },
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _text(
                        'Changing a bill to Paid manually does not create a wallet payment transaction.',
                        'ការប្តូរទៅជាបានបង់ដោយដៃ មិនបង្កើតប្រតិបត្តិការទូទាត់ពីកាបូបឡើយ។',
                        '手动将账单改为已付款不会创建钱包付款交易。',
                      ),
                      style: TextStyle(
                        color: scheme.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () =>
                      Navigator.of(dialogContext).pop(false),
                  child: Text(
                    _text('Cancel', 'បោះបង់', '取消'),
                  ),
                ),
                FilledButton.icon(
                  onPressed: () {
                    if (formKey.currentState!.validate()) {
                      Navigator.of(dialogContext).pop(true);
                    }
                  },
                  icon: const Icon(Icons.save_rounded, size: 18),
                  label: Text(
                    _text('Save changes', 'រក្សាទុក', '保存更改'),
                  ),
                ),
              ],
            );
          },
        );
      },
    );

    if (result != true) {
      amountController.dispose();
      return;
    }

    final amount = double.parse(amountController.text.trim());
    amountController.dispose();

    try {
      await UtilityBillService.updateBill(
        billId: billId,
        amount: amount,
        status: status,
      );

      _showMessage(
        _text(
          'Bill updated successfully.',
          'បានកែប្រែវិក្កយបត្រដោយជោគជ័យ។',
          '账单更新成功。',
        ),
      );
    } catch (e) {
      _showMessage(
        e.toString().replaceFirst('Exception: ', ''),
        isError: true,
      );
    }
  }


    Future<void> _deleteBill(
      String billId,
      Map<String, dynamic> bill,
    ) async {
      final status =
          (bill['status'] ?? 'unpaid').toString().toLowerCase();

      if (status != 'unpaid') {
        _showMessage(
          _text(
            'Paid bills cannot be deleted.',
            'មិនអាចលុបវិក្កយបត្រដែលបានបង់រួចទេ។',
            '已付款的账单不能删除。',
          ),
          isError: true,
        );
        return;
      }

      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: Text(
              _text(
                'Delete this bill?',
                'លុបវិក្កយបត្រនេះ?',
                '删除此账单？',
              ),
            ),
            content: Text(
              _text(
                'Delete the unpaid bill for customer '
                    '${bill['customerId'] ?? '-'} '
                    '(${_serviceName(bill['utilityType']?.toString())}) '
                    'for \$${((bill['amount'] as num?)?.toDouble() ?? 0).toStringAsFixed(2)}? '
                    'This action cannot be undone.',
                'តើអ្នកចង់លុបវិក្កយបត្រដែលមិនទាន់បង់របស់អតិថិជន '
                    '${bill['customerId'] ?? '-'} ដែរឬទេ? '
                    'សកម្មភាពនេះមិនអាចត្រឡប់វិញបានទេ។',
                '确定删除客户 ${bill['customerId'] ?? '-'} 的未付款账单吗？此操作无法撤销。',
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: Text(
                  _text('Cancel', 'បោះបង់', '取消'),
                ),
              ),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: Theme.of(dialogContext).colorScheme.error,
                  foregroundColor: Theme.of(dialogContext).colorScheme.onError,
                ),
                onPressed: () => Navigator.of(dialogContext).pop(true),
                icon: const Icon(Icons.delete_outline_rounded),
                label: Text(
                  _text('Delete', 'លុប', '删除'),
                ),
              ),
            ],
          );
        },
      );

      if (confirmed != true || !mounted) return;

      try {
        await UtilityBillService.deleteBill(billId: billId);

        if (!mounted) return;

        _showMessage(
          _text(
            'Bill deleted successfully.',
            'បានលុបវិក្កយបត្រដោយជោគជ័យ។',
            '账单删除成功。',
          ),
        );
      } catch (e) {
        if (!mounted) return;

        _showMessage(
          e.toString().replaceFirst('Exception: ', ''),
          isError: true,
        );
      }
    }


  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return ValueListenableBuilder(
      valueListenable: LanguageService.languageNotifier,
      builder: (context, language, child) {
        return Scaffold(
          backgroundColor: scheme.surfaceContainerLowest,
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 900;

                return SingleChildScrollView(
                  padding: EdgeInsets.all(wide ? 28 : 16),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1200),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildHeader(context),
                          const SizedBox(height: 24),
                          _buildServiceCards(context),
                          const SizedBox(height: 28),
                          if (wide)
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  flex: 4,
                                  child: _buildCreateForm(context),
                                ),
                                const SizedBox(width: 22),
                                Expanded(
                                  flex: 6,
                                  child: _buildBillList(context),
                                ),
                              ],
                            )
                          else ...[
                            _buildCreateForm(context),
                            const SizedBox(height: 24),
                            _buildBillList(context),
                          ],
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1D4ED8), Color(0xFF7C3AED)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF4F46E5).withValues(alpha: 0.22),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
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
                  ),
                  child: Text(
                    _text('ADMINISTRATION', 'ការគ្រប់គ្រង', '管理中心'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  _text(
                    'Utility Bills',
                    'វិក្កយបត្រសេវាកម្ម',
                    '公用事业账单',
                  ),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 27,
                    fontWeight: FontWeight.w800,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _text(
                    'Create, manage and track customer bills.',
                    'បង្កើត គ្រប់គ្រង និងតាមដានវិក្កយបត្រអតិថិជន។',
                    '创建、管理和跟踪客户账单。',
                  ),
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.88),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.25),
              ),
            ),
            child: const Icon(
              Icons.receipt_long_rounded,
              color: Colors.white,
              size: 38,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildServiceCards(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('utilityBills')
          .snapshots(),
      builder: (context, snapshot) {
        final bills = snapshot.data?.docs ?? [];
        final unpaid = bills.where((doc) {
          return (doc.data()['status'] ?? 'unpaid')
                  .toString()
                  .toLowerCase() ==
              'unpaid';
        }).length;
        final paid = bills.where((doc) {
          return (doc.data()['status'] ?? '')
                  .toString()
                  .toLowerCase() ==
              'paid';
        }).length;

        final summary = [
          {
            'title': _text('Total bills', 'វិក្កយបត្រសរុប', '账单总数'),
            'count': bills.length,
            'icon': Icons.receipt_rounded,
            'color': const Color(0xFF2563EB),
            'light': const Color(0xFFDBEAFE),
          },
          {
            'title': _text('Unpaid', 'មិនទាន់បង់', '未付款'),
            'count': unpaid,
            'icon': Icons.pending_actions_rounded,
            'color': const Color(0xFFEA580C),
            'light': const Color(0xFFFFEDD5),
          },
          {
            'title': _text('Paid', 'បានបង់', '已付款'),
            'count': paid,
            'icon': Icons.check_circle_rounded,
            'color': const Color(0xFF16A34A),
            'light': const Color(0xFFDCFCE7),
          },
        ];

        return LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxWidth < 500;

            return GridView.builder(
              itemCount: summary.length,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: compact ? 1 : 3,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                mainAxisExtent: 94,
              ),
              itemBuilder: (context, index) {
                final item = summary[index];

                return _buildSummaryCard(
                  context,
                  title: item['title'] as String,
                  count: item['count'] as int,
                  icon: item['icon'] as IconData,
                  color: item['color'] as Color,
                  light: item['light'] as Color,
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildSummaryCard(
    BuildContext context, {
    required String title,
    required int count,
    required IconData icon,
    required Color color,
    required Color light,
  }) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: light,
              borderRadius: BorderRadius.circular(17),
            ),
            child: Icon(icon, color: color, size: 27),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: scheme.onSurfaceVariant,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$count',
                  style: TextStyle(
                    color: scheme.onSurface,
                    fontSize: 23,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCreateForm(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.55),
        ),
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF2563EB), Color(0xFF06B6D4)],
                    ),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: const Icon(
                    Icons.add_card_rounded,
                    color: Colors.white,
                    size: 25,
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _text(
                          'Create a bill',
                          'បង្កើតវិក្កយបត្រ',
                          '创建账单',
                        ),
                        style: TextStyle(
                          color: scheme.onSurface,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        _text(
                          'Add a new customer bill',
                          'បន្ថែមវិក្កយបត្រអតិថិជនថ្មី',
                          '添加新的客户账单',
                        ),
                        style: TextStyle(
                          color: scheme.onSurfaceVariant,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Text(
              _text('Utility service', 'ប្រភេទសេវាកម្ម', '公用事业类型'),
              style: TextStyle(
                color: scheme.onSurface,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 10),
            LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxWidth < 390;

                return GridView.builder(
                  itemCount: _services.length,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: compact ? 1 : 3,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                    mainAxisExtent: 92,
                  ),
                  itemBuilder: (context, index) {
                    final service = _services[index];
                    final selected =
                        _selectedUtilityType == service['id'];
                    final color = service['color'] as Color;
                    final light = service['light'] as Color;

                    return Material(
                      color: selected
                          ? light
                          : scheme.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(17),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(17),
                        onTap: () => setState(
                          () => _selectedUtilityType =
                              service['id'] as String,
                        ),
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(17),
                            border: Border.all(
                              color: selected
                                  ? color
                                  : scheme.outlineVariant
                                      .withValues(alpha: 0.5),
                              width: selected ? 2 : 1,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                service['icon'] as IconData,
                                color: color,
                                size: 25,
                              ),
                              const SizedBox(height: 7),
                              Text(
                                _serviceName(service['id'] as String),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: selected
                                      ? color
                                      : scheme.onSurface,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: _customerIdController,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: _text(
                  'Customer ID',
                  'លេខសម្គាល់អតិថិជន',
                  '客户编号',
                ),
                hintText: _text(
                  'Enter customer ID',
                  'បញ្ចូលលេខសម្គាល់អតិថិជន',
                  '输入客户编号',
                ),
                prefixIcon: const Icon(Icons.badge_outlined),
                filled: true,
                fillColor: scheme.surfaceContainerLow,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return _text(
                    'Customer ID is required.',
                    'ត្រូវបញ្ចូលលេខសម្គាល់អតិថិជន។',
                    '请输入客户编号。',
                  );
                }
                return null;
              },
            ),
            const SizedBox(height: 15),
            TextFormField(
              controller: _amountController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(
                labelText: _text(
                  'Bill amount',
                  'ចំនួនទឹកប្រាក់',
                  '账单金额',
                ),
                hintText: '0.00',
                prefixText: '\$ ',
                prefixIcon: const Icon(Icons.attach_money_rounded),
                filled: true,
                fillColor: scheme.surfaceContainerLow,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
              validator: (value) {
                final amount = double.tryParse(value?.trim() ?? '');
                if (amount == null || amount <= 0 || amount > 50000) {
                  return _text(
                    'Enter an amount up to \$50,000.',
                    'សូមបញ្ចូលចំនួនមិនលើស \$50,000។',
                    '请输入不超过 \$50,000 的金额。',
                  );
                }
                return null;
              },
            ),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton.icon(
                onPressed: _isCreating ? null : _createBill,
                icon: _isCreating
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.add_rounded),
                label: Text(
                  _isCreating
                      ? _text('Creating...', 'កំពុងបង្កើត...', '正在创建...')
                      : _text(
                          'Create bill',
                          'បង្កើតវិក្កយបត្រ',
                          '创建账单',
                        ),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF2563EB),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBillList(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.55),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFEDD5),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.receipt_long_rounded,
                  color: Color(0xFFEA580C),
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _text('All bills', 'វិក្កយបត្រទាំងអស់', '全部账单'),
                      style: TextStyle(
                        color: scheme.onSurface,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _text(
                        'Manage customer bill records',
                        'គ្រប់គ្រងទិន្នន័យវិក្កយបត្រអតិថិជន',
                        '管理客户账单记录',
                      ),
                      style: TextStyle(
                        color: scheme.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('utilityBills')
                .orderBy('createdAt', descending: true)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return _buildEmptyState(
                  context,
                  icon: Icons.cloud_off_rounded,
                  title: _text(
                    'Could not load bills',
                    'មិនអាចផ្ទុកវិក្កយបត្របានទេ',
                    '无法加载账单',
                  ),
                  subtitle: snapshot.error.toString(),
                );
              }

              if (snapshot.connectionState == ConnectionState.waiting &&
                  !snapshot.hasData) {
                return const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: CircularProgressIndicator()),
                );
              }

              final bills = snapshot.data?.docs ?? [];

              if (bills.isEmpty) {
                return _buildEmptyState(
                  context,
                  icon: Icons.receipt_long_outlined,
                  title: _text(
                    'No bills yet',
                    'មិនទាន់មានវិក្កយបត្រទេ',
                    '暂无账单',
                  ),
                  subtitle: _text(
                    'Create a bill using the form.',
                    'បង្កើតវិក្កយបត្រដោយប្រើទម្រង់ខាងលើ។',
                    '使用上方表单创建账单。',
                  ),
                );
              }

              return Column(
                children: [
                  for (final doc in bills)
                    _buildBillCard(
                      context,
                      billId: doc.id,
                      bill: doc.data(),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildBillCard(
    BuildContext context, {
    required String billId,
    required Map<String, dynamic> bill,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final type = (bill['utilityType'] ?? 'electricity').toString();
    final service = _serviceFor(type);
    final color = service['color'] as Color;
    final light = service['light'] as Color;
    final isPaid =
        (bill['status'] ?? 'unpaid').toString().toLowerCase() == 'paid';
    final amount = (bill['amount'] as num?)?.toDouble() ?? 0;
    final customerId = (bill['customerId'] ?? '-').toString();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.6),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: light,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(
                  service['icon'] as IconData,
                  color: color,
                  size: 26,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _serviceName(type),
                      style: TextStyle(
                        color: scheme.onSurface,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${_text('Customer', 'អតិថិជន', '客户')}: $customerId',
                      style: TextStyle(
                        color: scheme.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: isPaid
                      ? const Color(0xFFDCFCE7)
                      : const Color(0xFFFFEDD5),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Text(
                  isPaid
                      ? _text('PAID', 'បានបង់', '已付款')
                      : _text('UNPAID', 'មិនទាន់បង់', '未付款'),
                  style: TextStyle(
                    color: isPaid
                        ? const Color(0xFF15803D)
                        : const Color(0xFFC2410C),
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Divider(color: scheme.outlineVariant.withValues(alpha: 0.6)),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _text('Amount due', 'ចំនួនត្រូវបង់', '应付金额'),
                      style: TextStyle(
                        color: scheme.onSurfaceVariant,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '\$${amount.toStringAsFixed(2)}',
                      style: TextStyle(
                        color: color,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
              OutlinedButton.icon(
                onPressed: () => _editBill(billId, bill),
                icon: const Icon(Icons.edit_rounded, size: 17),
                label: Text(
                  _text('Edit', 'កែប្រែ', '编辑'),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: color,
                  side: BorderSide(color: color.withValues(alpha: 0.6)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                ),
              ),
              
                if (!isPaid)
                  IconButton(
                    tooltip: _text(
                      'Delete unpaid bill',
                      'លុបវិក្កយបត្រដែលមិនទាន់បង់',
                      '删除未付款账单',
                    ),
                    onPressed: () => _deleteBill(billId, bill),
                    icon: const Icon(Icons.delete_outline_rounded),
                    color: scheme.error,
                  ),

            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 18,
        vertical: 30,
      ),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Icon(icon, size: 42, color: scheme.onSurfaceVariant),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: scheme.onSurface,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: scheme.onSurfaceVariant,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}