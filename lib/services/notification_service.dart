import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class LocalNotificationService {
  static final LocalNotificationService _instance = LocalNotificationService._();
  static LocalNotificationService get instance => _instance;
  
  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin = 
      FlutterLocalNotificationsPlugin();
  
  // Debug method to force a notification to appear
  Future<void> showDebugNotification() async {
    try {
      print('DEBUG: 🔍 SHOWING DIRECT DEBUG NOTIFICATION');
      
      // Platform-specific notification details
      const androidDetails = AndroidNotificationDetails(
        'debug_channel',
        'Debug Notifications',
        channelDescription: 'Used for testing notifications',
        importance: Importance.max,
        priority: Priority.high,
        visibility: NotificationVisibility.public,
        playSound: true,
        enableVibration: true,
      );
      
      const iosDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
        sound: 'default',
        interruptionLevel: InterruptionLevel.active,
      );
      
      final notificationDetails = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );
      
      // Generate a random ID to avoid conflicts
      final randomId = DateTime.now().millisecondsSinceEpoch.remainder(100000);
      
      print('DEBUG: 📲 Sending debug notification with ID: $randomId');
      await flutterLocalNotificationsPlugin.show(
        randomId,
        '🔔 Debug Notification',
        'This is a test notification. If you see this, notifications are working!',
        notificationDetails,
      );
      
      print('DEBUG: ✅ Debug notification sent successfully');
    } catch (e) {
      print('ERROR: Failed to show debug notification: $e');
      print(StackTrace.current);
    }
  }
  
  LocalNotificationService._();
  
  Future<void> init() async {
    print('DEBUG: Starting notification service initialization');
    print('DEBUG: Running on platform: ${Platform.operatingSystem}');
    
    try {
      // Define platform-specific settings
      const AndroidInitializationSettings androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');
      
      print('DEBUG: Configuring iOS notification settings');
      const DarwinInitializationSettings iosSettings = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
        // Add this for more verbose logging
        notificationCategories: <DarwinNotificationCategory>[],
      );
      
      const InitializationSettings initSettings = InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      );
      
      // Initialize the plugin
      print('DEBUG: Initializing notification plugin');
      await flutterLocalNotificationsPlugin.initialize(
        initSettings,
        onDidReceiveNotificationResponse: (details) {
          print('DEBUG: 🔔 Notification clicked: ${details.payload}');
        },
      );
      print('DEBUG: Notification plugin initialized successfully');
      
      // Request permission (iOS)
      if (Platform.isIOS) {
        print('DEBUG: 📱 iOS device detected - requesting notification permissions');
        final IOSFlutterLocalNotificationsPlugin? iosPlugin = 
            flutterLocalNotificationsPlugin.resolvePlatformSpecificImplementation<
                IOSFlutterLocalNotificationsPlugin>();
                
        if (iosPlugin != null) {
          print('DEBUG: iOS plugin implementation found');
          final bool? permissionResult = await iosPlugin.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          );
          print('DEBUG: iOS permission request result: $permissionResult');
        } else {
          print('ERROR: Could not resolve iOS notification plugin');
        }
      }
      
      // Request permission (Android 13+)
      if (Platform.isAndroid) {
        print('DEBUG: 🤖 Android device detected - requesting notification permissions');
        final AndroidFlutterLocalNotificationsPlugin? androidImplementation =
            flutterLocalNotificationsPlugin.resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin>();
                
        if (androidImplementation != null) {
          print('DEBUG: Android plugin implementation found');
          // Check if the method exists (depends on plugin version)
          try {
            await androidImplementation.requestNotificationsPermission();
            print('DEBUG: Android notification permissions requested successfully');
          } catch (e) {
            print('DEBUG: Android permission request not supported: $e');
            print('DEBUG: Attempting legacy permission method');
            // Don't try legacy method as it's not available
            print('DEBUG: Skipping fallback, Android permissions may not be fully configured');
            print('DEBUG: This may be fine for many devices, as notifications often work without explicit permission');
            print('DEBUG: App will attempt to show notifications anyway');
          }
        } else {
          print('ERROR: Could not resolve Android notification plugin');
        }
      }
      
      print('DEBUG: ✅ Notification service initialization completed');
    } catch (e) {
      print('ERROR: Failed to initialize notification service: $e');
      // Print stack trace for better debugging
      print(StackTrace.current);
    }
  }
  
  // Show a notification for loan return reminder
  Future<void> showReturnReminderNotification({
    required String title,
    required String body,
    required String transactionId,
  }) async {
    try {
      print('DEBUG: 🔔 === RETURN REMINDER NOTIFICATION START ===');
      print('DEBUG: Platform: ${Platform.operatingSystem}');
      print('DEBUG: Title: $title');
      print('DEBUG: Body: $body');
      print('DEBUG: Transaction ID: $transactionId');
      print('DEBUG: Hash code used as notification ID: ${transactionId.hashCode}');
      
      print('DEBUG: Setting up Android notification details');
      const androidDetails = AndroidNotificationDetails(
        'return_reminders',
        'Return Reminders',
        channelDescription: 'Notifications for item return reminders',
        importance: Importance.high,
        priority: Priority.high,
        visibility: NotificationVisibility.public,
        playSound: true,
        enableVibration: true,
      );
      
      print('DEBUG: Setting up iOS notification details with critical settings');
      // Use more aggressive iOS notification settings
      const iosDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
        sound: 'default',
        badgeNumber: 1,
        // Use highest interruption level to increase chances of notification appearing
        interruptionLevel: InterruptionLevel.critical,
      );
      
      final notificationDetails = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );
      
      print('DEBUG: Attempting to show notification');
      await flutterLocalNotificationsPlugin.show(
        transactionId.hashCode,
        title,
        body,
        notificationDetails,
        payload: 'transaction:$transactionId',
      );
      
      print('DEBUG: ✅ Return reminder notification sent successfully');
      print('DEBUG: === RETURN REMINDER NOTIFICATION END ===');
    } catch (e) {
      print('ERROR: Failed to show return reminder notification: $e');
      print(StackTrace.current);
    }
  }
  
  // Show a notification for loan late return
  Future<void> showLateNotification({
    required String title,
    required String body,
    required String transactionId,
  }) async {
    try {
      print('DEBUG: 🔔 === LATE RETURN NOTIFICATION START ===');
      print('DEBUG: Platform: ${Platform.operatingSystem}');
      print('DEBUG: Title: $title');
      print('DEBUG: Body: $body');
      print('DEBUG: Transaction ID: $transactionId');
      print('DEBUG: Hash code used as notification ID: ${transactionId.hashCode}');
      
      // Use a different channel for late notifications to make them more noticeable
      print('DEBUG: Setting up Android notification details with high urgency');
      const androidDetails = AndroidNotificationDetails(
        'late_returns',
        'Late Returns',
        channelDescription: 'High priority notifications for overdue items',
        importance: Importance.max,  // Maximum importance
        priority: Priority.max,      // Maximum priority
        visibility: NotificationVisibility.public,
        playSound: true,
        enableVibration: true,
        // Add a critical sound/alert pattern for late returns
        sound: RawResourceAndroidNotificationSound('alert'),
        category: AndroidNotificationCategory.alarm,
      );
      
      // Use critical iOS settings for late notifications
      const iosDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
        sound: 'alert.aiff',  // Use a more attention-grabbing sound
        badgeNumber: 1,
        // Critical interruption for late notifications
        interruptionLevel: InterruptionLevel.critical,
      );
      
      final notificationDetails = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );
      
      print('DEBUG: Attempting to show URGENT late notification');
      await flutterLocalNotificationsPlugin.show(
        // Use a different ID space to avoid conflicts with regular reminders
        (transactionId + '_late').hashCode,
        title,
        body,
        notificationDetails,
        payload: 'transaction_late:$transactionId',
      );
      
      print('DEBUG: ✅ Late return notification sent successfully');
    } catch (e) {
      print('ERROR: Failed to show late notification: $e');
      print(StackTrace.current);
    }
  }
  
  // Show a notification for order accepted
  Future<void> showOrderAcceptedNotification({
    required String title,
    required String body,
    required String transactionId,
  }) async {
    try {
      print('DEBUG: 🔔 === ORDER ACCEPTED NOTIFICATION START ===');
      print('DEBUG: Platform: ${Platform.operatingSystem}');
      print('DEBUG: Title: $title');
      print('DEBUG: Body: $body');
      print('DEBUG: Transaction ID: $transactionId');
      print('DEBUG: Hash code used as notification ID: ${transactionId.hashCode}');
      
      // Standard notification settings for order acceptance
      const androidDetails = AndroidNotificationDetails(
        'order_accepted',
        'Order Accepted',
        channelDescription: 'Notifications for accepted orders',
        importance: Importance.high,
        priority: Priority.high,
        visibility: NotificationVisibility.public,
        playSound: true,
        enableVibration: true,
      );
      
      const iosDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
        sound: 'default',
        badgeNumber: 1,
        interruptionLevel: InterruptionLevel.active,
      );
      
      final notificationDetails = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );
      
      print('DEBUG: Attempting to show order accepted notification');
      await flutterLocalNotificationsPlugin.show(
        transactionId.hashCode,
        title,
        body,
        notificationDetails,
        payload: 'transaction_accepted:$transactionId',
      );
      
      print('DEBUG: ✅ Order accepted notification sent successfully');
    } catch (e) {
      print('ERROR: Failed to show order accepted notification: $e');
      print(StackTrace.current);
    }
  }
  
  // Show a notification for order rejected
  Future<void> showOrderRejectedNotification({
    required String title,
    required String body,
    required String transactionId,
  }) async {
    try {
      print('DEBUG: 🔔 === ORDER REJECTED NOTIFICATION START ===');
      print('DEBUG: Platform: ${Platform.operatingSystem}');
      print('DEBUG: Title: $title');
      print('DEBUG: Body: $body');
      print('DEBUG: Transaction ID: $transactionId');
      print('DEBUG: Hash code used as notification ID: ${transactionId.hashCode}');
      
      // Use slightly more noticeable settings for rejections
      const androidDetails = AndroidNotificationDetails(
        'order_rejected',
        'Order Rejected',
        channelDescription: 'Notifications for rejected orders',
        importance: Importance.high,
        priority: Priority.high,
        visibility: NotificationVisibility.public,
        playSound: true,
        enableVibration: true,
      );
      
      const iosDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
        sound: 'default',
        badgeNumber: 1,
        interruptionLevel: InterruptionLevel.active,
      );
      
      final notificationDetails = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );
      
      print('DEBUG: Attempting to show order rejected notification');
      await flutterLocalNotificationsPlugin.show(
        transactionId.hashCode,
        title,
        body,
        notificationDetails,
        payload: 'transaction_rejected:$transactionId',
      );
      
      print('DEBUG: ✅ Order rejected notification sent successfully');
    } catch (e) {
      print('ERROR: Failed to show order rejected notification: $e');
      print(StackTrace.current);
    }
  }
  
  // Show a general notification for any other type
  Future<void> showGeneralNotification({
    required String title,
    required String body,
    required int id,
  }) async {
    try {
      print('DEBUG: 🔔 === GENERAL NOTIFICATION START ===');
      print('DEBUG: Platform: ${Platform.operatingSystem}');
      print('DEBUG: Title: $title');
      print('DEBUG: Body: $body');
      print('DEBUG: ID: $id');
      
      // Standard notification settings
      const androidDetails = AndroidNotificationDetails(
        'general_notifications',
        'General Notifications',
        channelDescription: 'General application notifications',
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
        visibility: NotificationVisibility.public,
        playSound: true,
      );
      
      const iosDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
        sound: 'default',
        interruptionLevel: InterruptionLevel.active,
      );
      
      final notificationDetails = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );
      
      print('DEBUG: Attempting to show general notification');
      await flutterLocalNotificationsPlugin.show(
        id,
        title,
        body,
        notificationDetails,
      );
      
      print('DEBUG: ✅ General notification sent successfully');
    } catch (e) {
      print('ERROR: Failed to show general notification: $e');
      print(StackTrace.current);
    }
  }
}