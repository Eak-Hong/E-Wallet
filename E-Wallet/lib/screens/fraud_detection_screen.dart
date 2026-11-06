import 'package:flutter/material.dart';

import '../services/fraud_alert_service.dart';

class FraudDetectionScreen extends StatefulWidget {
  const FraudDetectionScreen({super.key});

  @override
  State<FraudDetectionScreen> createState() => _FraudDetectionScreenState();
}

class _FraudDetectionScreenState extends State<FraudDetectionScreen> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _alerts = [];

  String _riskLevel = 'all';
  String _reviewStatus = 'all';

  @override
  void initState() {
    super.initState();
    _loadAlerts();
  }

  Future<void> _loadAlerts() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final result = await FraudAlertService.getAlerts(
        riskLevel: _riskLevel,
        reviewStatus: _reviewStatus,
      );

      final rawAlerts = result['alerts'] as List? ?? [];

      final alerts = rawAlerts
          .whereType<Map>()
          .map((alert) => Map<String, dynamic>.from(alert))
          .toList();

      if (!mounted) return;

      setState(() {
        _alerts = alerts;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  Future<void> _reviewAlert(Map<String, dynamic> alert, String status) async {
    final alertId =
        (alert['transactionId'] ?? alert['alertId'] ?? alert['id'] ?? '')
            .toString();

    if (alertId.isEmpty) {
      _showMessage('This alert has no identifiable ID.');
      return;
    }

    final notesController = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(_statusLabel(status)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Alert ID: $alertId'),
            const SizedBox(height: 12),
            TextField(
              controller: notesController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Review notes',
                hintText: 'Enter your findings...',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );

    if (confirmed != true) {
      notesController.dispose();
      return;
    }

    try {
      await FraudAlertService.reviewAlert(
        alertId: alertId,
        reviewStatus: status,
        reviewNotes: notesController.text.trim(),
      );

      if (!mounted) return;

      _showMessage('Fraud alert updated successfully.');
      await _loadAlerts();
    } catch (e) {
      if (!mounted) return;

      _showMessage(
        'Unable to update alert: '
        '${e.toString().replaceFirst('Exception: ', '')}',
      );
    } finally {
      notesController.dispose();
    }
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'reviewed':
        return 'Mark as Reviewed';
      case 'dismissed':
        return 'Dismiss Alert';
      case 'confirmed_fraud':
        return 'Confirm Fraud';
      default:
        return 'Review Alert';
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Color _riskColor(String risk) {
    switch (risk.toLowerCase()) {
      case 'high':
        return Colors.red;
      case 'medium':
        return Colors.orange;
      case 'low':
        return Colors.green;
      default:
        return Colors.blueGrey;
    }
  }

  Widget _buildFilters() {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        SizedBox(
          width: 160,
          child: DropdownButtonFormField<String>(
            initialValue: _riskLevel,
            decoration: const InputDecoration(
              labelText: 'Risk level',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: 'all', child: Text('All risks')),
              DropdownMenuItem(value: 'high', child: Text('High')),
              DropdownMenuItem(value: 'medium', child: Text('Medium')),
              DropdownMenuItem(value: 'low', child: Text('Low')),
            ],
            onChanged: (value) {
              if (value == null) return;
              setState(() => _riskLevel = value);
              _loadAlerts();
            },
          ),
        ),
        SizedBox(
          width: 180,
          child: DropdownButtonFormField<String>(
            initialValue: _reviewStatus,
            decoration: const InputDecoration(
              labelText: 'Review status',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: 'all', child: Text('All statuses')),
              DropdownMenuItem(value: 'pending', child: Text('Pending')),
              DropdownMenuItem(value: 'reviewed', child: Text('Reviewed')),
              DropdownMenuItem(value: 'dismissed', child: Text('Dismissed')),
              DropdownMenuItem(
                value: 'confirmed_fraud',
                child: Text('Confirmed fraud'),
              ),
            ],
            onChanged: (value) {
              if (value == null) return;
              setState(() => _reviewStatus = value);
              _loadAlerts();
            },
          ),
        ),
        OutlinedButton.icon(
          onPressed: _loading ? null : _loadAlerts,
          icon: const Icon(Icons.refresh),
          label: const Text('Refresh'),
        ),
      ],
    );
  }

  Widget _buildAlertCard(Map<String, dynamic> alert) {
    final risk = (alert['riskLevel'] ?? 'unknown').toString();
    final status = (alert['reviewStatus'] ?? 'pending').toString();
    final amount = alert['amount'];
    final currency = (alert['currency'] ?? 'USD').toString();
    final reasons = alert['reasons'];

    final alertId =
        (alert['transactionId'] ?? alert['alertId'] ?? alert['id'] ?? 'Unknown')
            .toString();

    final isPending = status == 'pending';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'Alert: $alertId',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Chip(
                  label: Text(risk.toUpperCase()),
                  backgroundColor: _riskColor(risk).withAlpha(35),
                  side: BorderSide(color: _riskColor(risk)),
                ),
                Chip(label: Text(status.replaceAll('_', ' '))),
              ],
            ),
            const SizedBox(height: 8),
            Text('User ID: ${alert['userId'] ?? 'Unknown'}'),
            Text('Amount: ${amount ?? 'N/A'} $currency'),
            Text(
              'Transaction type: '
              '${alert['transactionType'] ?? 'Unknown'}',
            ),
            if (alert['method'] != null) Text('Method: ${alert['method']}'),
            if (alert['riskScore'] != null)
              Text('Risk score: ${alert['riskScore']}'),
            if (reasons is List && reasons.isNotEmpty) ...[
              const SizedBox(height: 8),
              const Text(
                'Detection reasons:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              ...reasons.map(
                (reason) => Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text('• $reason'),
                ),
              ),
            ],
            if (alert['reviewNotes'] != null &&
                alert['reviewNotes'].toString().isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('Review notes: ${alert['reviewNotes']}'),
            ],
            if (isPending) ...[
              const Divider(height: 24),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton(
                    onPressed: () => _reviewAlert(alert, 'reviewed'),
                    child: const Text('Reviewed'),
                  ),
                  OutlinedButton(
                    onPressed: () => _reviewAlert(alert, 'dismissed'),
                    child: const Text('Dismiss'),
                  ),
                  FilledButton(
                    onPressed: () => _reviewAlert(alert, 'confirmed_fraud'),
                    child: const Text('Confirm Fraud'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Fraud Detection',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          const Text('Review suspicious transactions and record findings.'),
          const SizedBox(height: 20),
          _buildFilters(),
          const SizedBox(height: 16),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.error_outline, size: 40),
                        const SizedBox(height: 8),
                        Text(_error!, textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          onPressed: _loadAlerts,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Try Again'),
                        ),
                      ],
                    ),
                  )
                : _alerts.isEmpty
                ? const Center(child: Text('No fraud alerts found.'))
                : ListView.builder(
                    itemCount: _alerts.length,
                    itemBuilder: (context, index) =>
                        _buildAlertCard(_alerts[index]),
                  ),
          ),
        ],
      ),
    );
  }
}
