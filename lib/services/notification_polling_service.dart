import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:invenshare/services/notification_service.dart';

class NotificationPollingService {
  static final NotificationPollingService instance = NotificationPollingService._();
  NotificationPollingService._();
  
  final FirebaseDatabase _database = FirebaseDatabase.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  
  Timer? _pollingTimer;
  Set<String> _processedNotifications = {};
  bool _isInitialized = false;
  
  // Initialize the polling service
  Future<void> init() async {
    if (_isInitialized) return;
    
    print('DEBUG: 🔄 Initializing notification polling service');
    
    try {
      // Check immediately on startup
      await _checkForNotifications();
      
      // Start periodic polling
      _startPolling();
      _isInitialized = true;
      print('DEBUG: ✅ Notification polling service initialized');
    } catch (e) {
      print('ERROR: Failed to initialize notification polling service: $e');
    }
  }
  
  // Start the polling timer
  void _startPolling() {
    // Cancel existing timer if any
    _pollingTimer?.cancel();
    
    // Poll for notifications every 30 seconds
    _pollingTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      _checkForNotifications();
    });
    
    print('DEBUG: 🔄 Notification polling started - checking every 30 seconds');
  }
  
  // Stop polling
  void dispose() {
    _pollingTimer?.cancel();
    _pollingTimer = null;
    _isInitialized = false;
    print('DEBUG: Notification polling stopped');
  }
  
  // Check for new notifications in Firebase
  Future<void> _checkForNotifications() async {
    final User? currentUser = _auth.currentUser;
    
    if (currentUser == null) {
      print('DEBUG: User not authenticated, skipping notification check');
      return;
    }
    
    final userId = currentUser.uid;
    
    try {
      print('DEBUG: 🔄 Checking for new notification events');
      print('DEBUG: Current user ID: $userId');
      
      // Send a debug notification on first check to verify notifications work
      if (!_isInitialized) {
        print('DEBUG: First-time check, sending debug notification to verify system');
        await LocalNotificationService.instance.showDebugNotification();
      }
      
      // Check for notifications in the stockNotifications path
      await _checkStockNotifications(userId);
    } catch (e) {
      print('ERROR: Failed to check for notifications: $e');
      print(StackTrace.current); // Print stack trace for better debugging
    }
  }
  
  // Check stockNotifications path for new notifications
  Future<void> _checkStockNotifications(String userId) async {
    try {
      print('DEBUG: 🔍 Checking stockNotifications for user: $userId');
      
      // Access stockNotifications
      final notificationsRef = _database.ref('stockNotifications');
      
      // Filter by user ID
      final query = notificationsRef.orderByChild('userId').equalTo(userId);
      final snapshot = await query.get();
      
      if (snapshot.exists && snapshot.value != null) {
        final notifications = snapshot.value as Map<dynamic, dynamic>;
        
        print('DEBUG: 📬 Found ${notifications.length} notifications for user $userId');
        
        // Process each notification
        for (var entry in notifications.entries) {
          final key = entry.key;
          final value = entry.value as Map<dynamic, dynamic>;
          
          // Skip if we've already processed this notification
          if (_processedNotifications.contains(key)) {
            print('DEBUG: Skipping already processed notification: $key');
            continue;
          }
          
          print('DEBUG: 📨 Processing notification: $key');
          
          try {
            // Extract notification data
            final title = value['title'] as String?;
            final message = value['message'] as String?;
            final type = value['type'] as String?;
            final transactionId = value['transactionId'] as String?;
            
            if (title != null && message != null) {
              print('DEBUG: 📱 Showing notification: "$title"');
              
              // Show the pop-up notification
              if (type == 'reminder') {
                await LocalNotificationService.instance.showReturnReminderNotification(
                  title: title,
                  body: message,
                  transactionId: transactionId ?? key,
                );
              } else if (type == 'late') {
                await LocalNotificationService.instance.showLateNotification(
                  title: title,
                  body: message,
                  transactionId: transactionId ?? key,
                );
              } else if (type == 'orderAccepted') {
                await LocalNotificationService.instance.showOrderAcceptedNotification(
                  title: title,
                  body: message,
                  transactionId: transactionId ?? key,
                );
              } else if (type == 'orderRejected') {
                await LocalNotificationService.instance.showOrderRejectedNotification(
                  title: title,
                  body: message,
                  transactionId: transactionId ?? key,
                );
              } else {
                // Default notification for any other type
                await LocalNotificationService.instance.showGeneralNotification(
                  title: title,
                  body: message,
                  id: key.hashCode,
                );
              }
              
              // Mark as processed to avoid showing again
              _processedNotifications.add(key);
              
              // Limit the size of the processed set to prevent memory issues
              if (_processedNotifications.length > 100) {
                _processedNotifications = _processedNotifications.skip(50).toSet();
              }
              
              print('DEBUG: ✅ Notification "$title" displayed successfully');
            }
          } catch (e) {
            print('ERROR: Failed to process notification $key: $e');
          }
        }
      } else {
        print('DEBUG: No notifications found for user: $userId');
      }
    } catch (e) {
      print('ERROR: Failed to check stock notifications: $e');
    }
  }
}
