import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:invenshare/models/notification_model.dart';
import 'package:firebase_auth/firebase_auth.dart';

class NotificationViewModel extends ChangeNotifier {
  final FirebaseDatabase _database = FirebaseDatabase.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  
  List<NotificationModel> _notifications = [];
  bool _isLoading = false;
  StreamSubscription? _notificationSubscription;
  String? _error;

  // Getters
  List<NotificationModel> get notifications => _notifications;
  bool get isLoading => _isLoading;
  String? get error => _error;
  
  List<NotificationModel> get unreadNotifications => 
      _notifications.where((notification) => !notification.isRead).toList();
  
  List<NotificationModel> get readNotifications => 
      _notifications.where((notification) => notification.isRead).toList();
      
  // Fetch admin message from transaction if not available in notification
  Future<String?> getAdminMessageForNotification(NotificationModel notification) async {
    // If notification already has admin message, return it
    if (notification.adminMessage != null) {
      return notification.adminMessage;
    }
    
    // Check if notification has transactionId
    if (notification.title.contains('Order Accept') || notification.title.contains('Order Reject')) {
      // Try to extract transactionId from notification data
      try {
        final notificationRef = _database.ref('stockNotifications/${notification.id}');
        final snapshot = await notificationRef.get();
        
        if (snapshot.exists && snapshot.value != null) {
          final data = snapshot.value as Map<dynamic, dynamic>;
          final transactionId = data['transactionId'];
          
          if (transactionId != null) {
            // Fetch transaction to get admin message
            final transactionRef = _database.ref('transactions/$transactionId');
            final transactionSnapshot = await transactionRef.get();
            
            if (transactionSnapshot.exists && transactionSnapshot.value != null) {
              final transactionData = transactionSnapshot.value as Map<dynamic, dynamic>;
              return transactionData['adminMessage'];
            }
          }
        }
      } catch (e) {
        print('DEBUG: Error fetching admin message: $e');
      }
    }
    
    return null;
  }
  
  int get unreadCount => unreadNotifications.length;

  // Constructor
  NotificationViewModel() {
    loadNotifications();
  }
  
  @override
  void dispose() {
    _notificationSubscription?.cancel();
    super.dispose();
  }

  // Load notifications from Firebase
  Future<void> loadNotifications() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    
    try {
      final User? currentUser = _auth.currentUser;
      
      if (currentUser == null) {
        _error = 'User not authenticated';
        _isLoading = false;
        notifyListeners();
        return;
      }

      final userId = currentUser.uid;
    
    // Use the central notifications collection but query for the current user's notifications
    final notificationsRef = _database.ref('stockNotifications');
    
    print('DEBUG: Loading notifications from central path and filtering for user: $userId');
    
    // Use orderByChild to filter notifications by userId
    _notificationSubscription = notificationsRef
        .orderByChild('userId')
        .equalTo(userId)
        .onValue
        .listen((event) {
      _notifications = [];
      
      if (event.snapshot.value != null) {
        final data = event.snapshot.value as Map<dynamic, dynamic>;
        
        data.forEach((key, value) {
          // Debug: print notification data from Firebase
          final Map<String, dynamic> notificationData = Map<String, dynamic>.from(value);
          print('DEBUG: Notification data for $key:');
          print('DEBUG: Title: ${notificationData['title']}');
          print('DEBUG: Message: ${notificationData['message']}');
          print('DEBUG: Admin Message: ${notificationData['adminMessage']}');
          print('DEBUG: Type: ${notificationData['type']}');
          
          final notification = NotificationModel.fromMap(
            key.toString(), 
            notificationData,
          );
          
          // Debug: print the parsed notification object
          print('DEBUG: Parsed notification:');
          print('DEBUG: Title: ${notification.title}');
          print('DEBUG: Message: ${notification.message}');
          print('DEBUG: Admin Message: ${notification.adminMessage}');
          print('DEBUG: Type: ${notification.type}');
          
          _notifications.add(notification);
        });
          
        // Sort by creation time, newest first
        _notifications.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      }
      
      _isLoading = false;
      notifyListeners();
    }, onError: (error) {
      _error = error.toString();
      print('DEBUG: Error loading notifications: $error');
      _isLoading = false;
      notifyListeners();
    });
    } catch (e) {
      _error = e.toString();
      print('DEBUG: Error loading user notifications: $e');
      _isLoading = false;
      notifyListeners();
    }
  }

  // Mark notification as read
  Future<void> markAsRead(String notificationId) async {
    try {
      final index = _notifications.indexWhere((n) => n.id == notificationId);
      if (index != -1) {
        // Update locally
        _notifications[index] = _notifications[index].copyWith(isRead: true);
        notifyListeners();
        
        // Get current user (just to verify authentication)
        final User? currentUser = _auth.currentUser;
        
        if (currentUser == null) {
          throw Exception('User not authenticated');
        }
        
        // Update in Firebase central notifications collection
        await _database.ref('stockNotifications/$notificationId').update({
          'isRead': true,
        });
      }
    } catch (e) {
      _error = e.toString();
      print('DEBUG: Error marking notification as read: $e');
      notifyListeners();
    }
  }

  // Mark all notifications as read
  Future<void> markAllAsRead() async {
    try {
      // Verify user is authenticated
      final User? currentUser = _auth.currentUser;
      if (currentUser == null) {
        throw Exception('User not authenticated');
      }
      
      // Get all unread notification IDs
      final unreadIds = unreadNotifications.map((n) => n.id).toList();
      
      // Update locally
      for (final id in unreadIds) {
        final index = _notifications.indexWhere((n) => n.id == id);
        if (index != -1) {
          _notifications[index] = _notifications[index].copyWith(isRead: true);
        }
      }
      notifyListeners();
      
      // Update in Firebase central notifications collection
      final updates = <String, dynamic>{};
      for (final id in unreadIds) {
        updates['stockNotifications/$id/isRead'] = true;
      }
      
      if (updates.isNotEmpty) {
        await _database.ref().update(updates);
      }
    } catch (e) {
      _error = e.toString();
      print('DEBUG: Error marking all notifications as read: $e');
      notifyListeners();
    }
  }

  // Delete notification
  Future<void> deleteNotification(String notificationId) async {
    try {
      // Get current user ID
      final User? currentUser = _auth.currentUser;
      if (currentUser == null) {
        throw Exception('User not authenticated');
      }
      
      // Remove locally
      _notifications.removeWhere((n) => n.id == notificationId);
      notifyListeners();
      
      // FIXED: Remove from the correct stockNotifications path
      print('DEBUG: Deleting notification with ID: $notificationId');
      await _database.ref('stockNotifications/$notificationId').remove();
      print('DEBUG: Notification successfully deleted from stockNotifications');
    } catch (e) {
      _error = e.toString();
      print('DEBUG: Error deleting notification: $e');
      notifyListeners();
    }
  }

  // Create a notification with custom title and message
  Future<void> createNotification({
    required NotificationType type,
    required String title,
    required String message,
    String? targetUserId,
  }) async {
    try {
      // Get user ID - either the specified target user or the current authenticated user
      String userId;
      
      if (targetUserId != null && targetUserId.isNotEmpty) {
        // Use the provided target user ID (for admin sending notifications to borrowers)
        userId = targetUserId;
        print('DEBUG: Using provided target user ID: $userId');
      } else {
        // Fallback to current user (for self-notifications)
        final User? currentUser = _auth.currentUser;
        
        if (currentUser == null) {
          _error = 'User not authenticated';
          notifyListeners();
          return;
        }
        
        userId = currentUser.uid;
        print('DEBUG: Using current authenticated user ID: $userId');
      }
      
      // Create notification in the central notifications collection
      // This avoids permission issues when an admin creates a notification for another user
      final notificationsRef = _database.ref('stockNotifications').push();
      
      print('DEBUG: Creating notification - Type: $type, Title: $title, For User: $userId');
      
      await notificationsRef.set({
        'userId': userId,
        'title': title,
        'message': message,
        'type': type.index,
        'createdAt': DateTime.now().toIso8601String(),
        'isRead': false,
      });
    } catch (e) {
      _error = e.toString();
      print('DEBUG: Error creating notification: $e');
      notifyListeners();
    }
  }
  
  // Create a notification for testing with predefined messages
  Future<void> createTestNotification(NotificationType type) async {
    String title = '';
    String message = '';
    
    switch (type) {
      case NotificationType.lateReturn:
        title = 'Late Return Notice!';
        message = 'You\'ve missed the return deadline. Please return the item immediately to avoid any issues.';
        break;
      case NotificationType.returnReminder:
        title = 'Return Reminder!';
        message = 'You need to return the borrowed items within 3 days. Don\'t forget to bring them back on time!';
        break;
      case NotificationType.orderAccepted:
        title = 'Order Accepted!';
        message = 'The admin has reviewed and approved your order. Thank you for waiting!';
        break;
      case NotificationType.orderCompleted:
        title = 'Order Completed!';
        message = 'Your order has been completed. Please wait for the admin to review and approve it.';
        break;
      case NotificationType.orderRejected:
        title = 'Order Rejected!';
        message = 'Your order has been rejected. Reason: The requested items are currently not available.';
        break;
    }
    
    return createNotification(type: type, title: title, message: message);
  }

  // Show local push notification
  Future<void> showPushNotification(NotificationModel notification) async {
    // This is just a placeholder - in a real implementation, 
    // you would use flutter_local_notifications or similar package
    // to show a real push notification
    print('Showing push notification: ${notification.title}');
  }
}
