import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'dart:async';

class NotificationService {
  static StreamSubscription<QuerySnapshot<Map<String, dynamic>>>?
  _notificationSubscription;
  static String? _listeningUserId;

  // ============================================================
  // LOCAL NOTIFICATION CACHE
  // ============================================================

  static final List<Map<String, dynamic>> notifications = [];

  // ============================================================
  // FIRESTORE
  // ============================================================

  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ============================================================
  // NOTIFICATION LISTENER
  // ============================================================

  static final ValueNotifier<int> notificationNotifier = ValueNotifier<int>(0);

  // ============================================================
  // NOTIFICATION COLLECTION
  // ============================================================

  static CollectionReference<Map<String, dynamic>> _notificationCollection(
    String userId,
  ) {
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('notifications');
  }

  // ============================================================
  // ADD NOTIFICATION
  // ============================================================

  static Future<void> addNotification({
    required String userId,
    required String type,
    required double amount,
    String? personName,
    String? notificationId,
  }) async {
    String title;
    String message;

    switch (type) {
      case 'received':
        title = 'Money Received';
        message =
            'You received \$${amount.toStringAsFixed(2)} from ${personName ?? 'Unknown'}.';
        break;

      case 'sent':
        title = 'Money Sent';
        message =
            'You sent \$${amount.toStringAsFixed(2)} to ${personName ?? 'Unknown'}.';
        break;

      case 'added':
        title = 'Money Added';
        message =
            'You added \$${amount.toStringAsFixed(2)} to your wallet via ${personName ?? 'Unknown'}.';
        break;

      case 'withdrawn':
        title = 'Money Withdrawn';
        message =
            'You withdrew \$${amount.toStringAsFixed(2)} from your wallet to ${personName ?? 'Unknown'}.';
        break;

      case 'utility_payment':
        title = 'Utility Bill Payment Successful';
        message =
            '${personName ?? 'Utility'} payment of '
            '\$${amount.toStringAsFixed(2)} was successful.';
        break;

      case 'phone_topup':
      case 'phone_top_up':
      case 'phone-top-up':
        title = 'Phone Top-Up Successful';
        message =
            'Phone top-up of \$${amount.toStringAsFixed(2)} '
            'for ${personName ?? 'your phone'} was recorded successfully.';
        break;

      case 'add_money_pending':
        title = 'Add Money Pending';
        message =
            'Your Add Money request for \$${amount.toStringAsFixed(2)} '
            'is pending admin approval.';
        break;

      case 'add_money_approved':
        title = 'Add Money Approved';
        message =
            'Your Add Money request for \$${amount.toStringAsFixed(2)} '
            'was approved.';
        break;

      case 'add_money_rejected':
        title = 'Add Money Rejected';
        message =
            'Your Add Money request for \$${amount.toStringAsFixed(2)} '
            'was rejected.';
        break;

      case 'withdraw_money_pending':
        title = 'Withdrawal Pending';
        message =
            'Your withdrawal request for \$${amount.toStringAsFixed(2)} '
            'is pending admin approval.';
        break;

      case 'withdraw_money_approved':
        title = 'Withdrawal Approved';
        message =
            'Your withdrawal request for \$${amount.toStringAsFixed(2)} '
            'was approved.';
        break;

      case 'withdraw_money_rejected':
        title = 'Withdrawal Rejected';
        message =
            'Your withdrawal request for \$${amount.toStringAsFixed(2)} '
            'was rejected.';
        break;

      default:
        title = 'Transaction';
        message =
            'Your transaction of \$${amount.toStringAsFixed(2)} was completed.';
    }

    final notification = {
      'userId': userId,
      'type': type,
      'amount': amount,
      'personName': personName,
      'title': title,
      'message': message,
      'date': FieldValue.serverTimestamp(),
      'isRead': false,
    };

    try {
      final docRef = notificationId == null
          ? await _notificationCollection(userId).add(notification)
          : _notificationCollection(userId).doc(notificationId);

      if (notificationId != null) {
        await docRef.set(notification);
      }

      notifications.removeWhere((item) => item['id'] == docRef.id);

      notifications.insert(0, {
        ...notification,
        'id': docRef.id,
        'date': DateTime.now(),
      });

      notificationNotifier.value++;
    } catch (e) {
      debugPrint('Error adding notification: $e');
    }
  }

  // ============================================================
  // LOAD USER NOTIFICATIONS
  // ============================================================

  static Future<void> loadNotifications(String userId) async {
    try {
      final snapshot = await _notificationCollection(
        userId,
      ).orderBy('date', descending: true).get();

      notifications.clear();

      for (final doc in snapshot.docs) {
        final data = doc.data();

        DateTime date;

        final timestamp = data['date'];

        if (timestamp is Timestamp) {
          date = timestamp.toDate();
        } else {
          date = DateTime.now();
        }

        notifications.add({...data, 'id': doc.id, 'date': date});
      }

      notificationNotifier.value++;
    } catch (e) {
      debugPrint('Error loading notifications: $e');
    }
  }

  // ============================================================
  // UNREAD COUNT
  // ============================================================

  static int unreadCount(String userId) {
    return notifications.where((notification) {
      return notification['userId'] == userId &&
          notification['isRead'] == false;
    }).length;
  }

  // ============================================================
  // MARK ONE NOTIFICATION AS READ
  // ============================================================

  static Future<void> markNotificationAsRead(
    Map<String, dynamic> notification,
  ) async {
    if (notification['isRead'] == true) {
      return;
    }

    notification['isRead'] = true;

    final String userId = notification['userId']?.toString() ?? '';

    final String notificationId = notification['id']?.toString() ?? '';

    if (userId.isEmpty || notificationId.isEmpty) {
      notificationNotifier.value++;
      return;
    }

    try {
      await _notificationCollection(
        userId,
      ).doc(notificationId).update({'isRead': true});

      notificationNotifier.value++;
    } catch (e) {
      debugPrint('Error marking notification as read: $e');
    }
  }

  // ============================================================
  // MARK ALL AS READ
  // ============================================================

  static Future<void> markAsRead(String userId) async {
    final unreadNotifications = notifications.where((notification) {
      return notification['userId'] == userId &&
          notification['isRead'] == false;
    }).toList();

    if (unreadNotifications.isEmpty) {
      return;
    }

    try {
      final batch = _firestore.batch();

      for (final notification in unreadNotifications) {
        final String notificationId = notification['id']?.toString() ?? '';

        if (notificationId.isEmpty) {
          continue;
        }

        final docRef = _notificationCollection(userId).doc(notificationId);

        batch.update(docRef, {'isRead': true});

        notification['isRead'] = true;
      }

      await batch.commit();

      notificationNotifier.value++;
    } catch (e) {
      debugPrint('Error marking all notifications as read: $e');
    }
  }

  // ============================================================
  // CLEAR USER NOTIFICATIONS
  // ============================================================

  static Future<void> clearUserNotifications(String userId) async {
    try {
      final snapshot = await _notificationCollection(userId).get();

      final batch = _firestore.batch();

      for (final doc in snapshot.docs) {
        batch.delete(doc.reference);
      }

      await batch.commit();

      notifications.removeWhere(
        (notification) => notification['userId'] == userId,
      );

      notificationNotifier.value++;
    } catch (e) {
      debugPrint('Error clearing notifications: $e');
    }
  }

  static void startListeningToNotifications(String userId) {
    if (userId.isEmpty) return;

    if (_listeningUserId == userId && _notificationSubscription != null) {
      return;
    }

    _notificationSubscription?.cancel();
    _listeningUserId = userId;

    _notificationSubscription = _notificationCollection(userId)
        .orderBy('date', descending: true)
        .snapshots()
        .listen(
          (snapshot) {
            final updatedNotifications = snapshot.docs.map((doc) {
              final data = doc.data();
              final timestamp = data['date'];

              return <String, dynamic>{
                ...data,
                'id': doc.id,
                'date': timestamp is Timestamp
                    ? timestamp.toDate()
                    : DateTime.now(),
              };
            }).toList();

            notifications.removeWhere((item) => item['userId'] == userId);
            notifications.addAll(updatedNotifications);

            notifications.sort((a, b) {
              final aDate = a['date'];
              final bDate = b['date'];

              if (aDate is DateTime && bDate is DateTime) {
                return bDate.compareTo(aDate);
              }
              return 0;
            });

            notificationNotifier.value++;
          },
          onError: (Object error) {
            debugPrint('Error listening to notifications: $error');
          },
        );
  }

  static Future<void> stopListeningToNotifications(String userId) async {
    if (_listeningUserId != userId) return;

    await _notificationSubscription?.cancel();
    _notificationSubscription = null;
    _listeningUserId = null;
  }
}
