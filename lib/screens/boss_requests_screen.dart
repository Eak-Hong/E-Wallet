import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../services/boss_request_service.dart';

class BossRequestsScreen extends StatefulWidget {
  const BossRequestsScreen({super.key});

  @override
  State<BossRequestsScreen> createState() => _BossRequestsScreenState();
}

class _BossRequestsScreenState extends State<BossRequestsScreen> {
  final Set<String> _processingRequests = {};

  Future<void> _reviewRequest({
    required String requestId,
    required String decision,
    required String email,
  }) async {
    final action = decision == 'approved' ? 'approve' : 'reject';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          '${action[0].toUpperCase()}${action.substring(1)} request?',
        ),
        content: Text(
          'Are you sure you want to $action the Boss access request from $email?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(action[0].toUpperCase() + action.substring(1)),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _processingRequests.add(requestId));

    try {
      await BossRequestService.reviewBossRequest(
        requestId: requestId,
        decision: decision,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Boss request $decision successfully.'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _processingRequests.remove(requestId));
      }
    }
  }

  String _formatDate(dynamic value) {
    if (value is Timestamp) {
      final date = value.toDate();
      return '${date.day}/${date.month}/${date.year} '
          '${date.hour.toString().padLeft(2, '0')}:'
          '${date.minute.toString().padLeft(2, '0')}';
    }

    return 'Not available';
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Boss Access Requests',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'Review and approve or reject requests for Boss access.',
            style: TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 24),
          Expanded(
            child: StreamBuilder<List<Map<String, dynamic>>>(
              stream: BossRequestService.getPendingRequests(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Text(
                      'Unable to load requests: ${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                  );
                }

                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final requests = snapshot.data ?? [];

                if (requests.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.inbox_outlined,
                          size: 56,
                          color: Colors.grey,
                        ),
                        SizedBox(height: 12),
                        Text(
                          'No pending Boss requests.',
                          style: TextStyle(color: Colors.grey, fontSize: 16),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.separated(
                  itemCount: requests.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final request = requests[index];
                    final requestId = request['requestId'] as String;
                    final email =
                        request['email']?.toString() ?? 'No email available';
                    final isProcessing = _processingRequests.contains(
                      requestId,
                    );

                    return Card(
                      elevation: 1,
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.business_center_rounded,
                                  color: Color(0xFF7047EB),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    email,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                ),
                                Chip(
                                  label: Text(
                                    request['status']?.toString() ?? 'pending',
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text('User ID: $requestId'),
                            const SizedBox(height: 4),
                            Text(
                              'Requested: ${_formatDate(request['requestedAt'])}',
                            ),
                            const SizedBox(height: 16),
                            if (isProcessing)
                              const Center(child: CircularProgressIndicator())
                            else
                              Wrap(
                                spacing: 12,
                                runSpacing: 8,
                                children: [
                                  FilledButton.icon(
                                    onPressed: () => _reviewRequest(
                                      requestId: requestId,
                                      decision: 'approved',
                                      email: email,
                                    ),
                                    icon: const Icon(Icons.check),
                                    label: const Text('Approve'),
                                    style: FilledButton.styleFrom(
                                      backgroundColor: Colors.green,
                                    ),
                                  ),
                                  OutlinedButton.icon(
                                    onPressed: () => _reviewRequest(
                                      requestId: requestId,
                                      decision: 'rejected',
                                      email: email,
                                    ),
                                    icon: const Icon(Icons.close),
                                    label: const Text('Reject'),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: Colors.red,
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
