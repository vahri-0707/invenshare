import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:invenshare/services/notification_service.dart';
import 'package:invenshare/models/notification_model.dart';

class NotificationTestScreen extends StatefulWidget {
  const NotificationTestScreen({Key? key}) : super(key: key);

  @override
  State<NotificationTestScreen> createState() => _NotificationTestScreenState();
}

class _NotificationTestScreenState extends State<NotificationTestScreen> {
  final FirebaseDatabase _database = FirebaseDatabase.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  
  // Text controllers for the cross-device notification test
  final TextEditingController _targetUserIdController = TextEditingController();
  final TextEditingController _notificationTitleController = TextEditingController(text: 'Return Reminder');
  final TextEditingController _notificationBodyController = TextEditingController(text: 'Please return your items soon.');
  
  bool _isLoading = false;
  String? _currentUserId;
  String? _errorMessage;
  String? _successMessage;
  
  @override
  void initState() {
    super.initState();
    _currentUserId = _auth.currentUser?.uid;
    
    // Load default values
    _notificationTitleController.text = 'Return Reminder';
    _notificationBodyController.text = 'Please return your items soon.';
  }
  
  @override
  void dispose() {
    _targetUserIdController.dispose();
    _notificationTitleController.dispose();
    _notificationBodyController.dispose();
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notification Tester'),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Current device notifications section
              const Text(
                'Local Device Notifications',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'These notifications will appear only on this device',
                style: TextStyle(fontSize: 14, color: Colors.grey),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _testBasicNotification(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      icon: const Icon(Icons.notifications_outlined, size: 18),
                      label: const Text('Basic'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _testImportantNotification(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      icon: const Icon(Icons.warning_amber_outlined, size: 18),
                      label: const Text('Important'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _testCriticalNotification(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      icon: const Icon(Icons.priority_high, size: 18),
                      label: const Text('Critical'),
                    ),
                  ),
                ],
              ),
              
              const Divider(height: 40),
              
              // Cross-device notifications section
              const Text(
                'Cross-Device Notifications',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'Send notifications to other devices directly using the stockNotifications path',
                style: TextStyle(fontSize: 14, color: Colors.grey),
              ),
              const SizedBox(height: 16),
              
              // Current user ID display
              Text(
                'Your User ID: ${_currentUserId ?? "Not logged in"}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              
              // Target user ID input
              TextField(
                controller: _targetUserIdController,
                decoration: const InputDecoration(
                  labelText: 'Target User ID',
                  hintText: 'Enter user ID to receive notification',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              
              // Notification title input
              TextField(
                controller: _notificationTitleController,
                decoration: const InputDecoration(
                  labelText: 'Notification Title',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              
              // Notification body input
              TextField(
                controller: _notificationBodyController,
                decoration: const InputDecoration(
                  labelText: 'Notification Body',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 16),
              
              // Send cross-device notification button
              ElevatedButton.icon(
                onPressed: _isLoading ? null : () => _sendCrossDeviceNotification(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                icon: _isLoading 
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Icon(Icons.send),
                label: Text(_isLoading ? 'Sending...' : 'Send to Other Device'),
              ),
              
              // Error/success messages
              if (_errorMessage != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    _errorMessage!,
                    style: const TextStyle(color: Colors.red),
                  ),
                ),
                
              if (_successMessage != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    _successMessage!,
                    style: const TextStyle(color: Colors.green),
                  ),
                ),
                
              const SizedBox(height: 30),
              const Divider(),
              
              // Notification troubleshooting tips
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Troubleshooting Tips:',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    SizedBox(height: 8),
                    Text('• Check Settings → Notifications → InvenShare'),
                    Text('• Ensure "Allow Notifications" is enabled'),
                    Text('• Verify Focus/Do Not Disturb is not blocking'),
                    Text('• Try restarting the app completely'),
                    Text('• Make sure device is not in silent mode'),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Send notification directly to stockNotifications collection for the target user
  Future<void> _sendCrossDeviceNotification(BuildContext context) async {
    final targetUserId = _targetUserIdController.text.trim();
    final title = _notificationTitleController.text.trim();
    final body = _notificationBodyController.text.trim();
    
    // Validate inputs
    if (targetUserId.isEmpty) {
      setState(() {
        _errorMessage = 'Please enter a target user ID';
        _successMessage = null;
      });
      return;
    }
    
    if (title.isEmpty || body.isEmpty) {
      setState(() {
        _errorMessage = 'Title and message are required';
        _successMessage = null;
      });
      return;
    }
    
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _successMessage = null;
    });
    
    try {
      // Create a unique notification ID
      final notificationId = 'direct_${DateTime.now().millisecondsSinceEpoch}';
      final currentUser = _auth.currentUser;
      
      if (currentUser == null) {
        setState(() {
          _errorMessage = 'You must be logged in to send notifications';
          _isLoading = false;
        });
        return;
      }
      
      // Create the notification in stockNotifications collection
      // This will be visible to the target user and uses the existing security rules
      await _database.ref('stockNotifications/$notificationId').set({
        'userId': targetUserId,
        'senderId': currentUser.uid,
        'title': title,
        'message': body,
        'type': NotificationType.returnReminder.index,
        'isRead': false,
        'createdAt': DateTime.now().toIso8601String(),
      });
      
      // Also try to show the notification locally if the user is on this device
      if (targetUserId == currentUser.uid) {
        await LocalNotificationService.instance.showReturnReminderNotification(
          title: title,
          body: body,
          transactionId: notificationId,
        );
      }
      
      setState(() {
        _successMessage = 'Notification sent successfully!\nCheck the other device for the notification.';
        _isLoading = false;
      });
      
      // Clear form
      _targetUserIdController.clear();
      
    } catch (e) {
      setState(() {
        _errorMessage = 'Error sending notification: $e';
        _isLoading = false;
      });
    }
  }

  // Test local notifications
  Future<void> _testBasicNotification(BuildContext context) async {
    try {
      await LocalNotificationService.instance.showReturnReminderNotification(
        title: 'Basic Test Notification',
        body: 'This is a test notification. If you see this, notifications are working!',
        transactionId: 'test-${DateTime.now().millisecondsSinceEpoch}',
      );
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Basic notification sent successfully - check your notification center'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _testImportantNotification(BuildContext context) async {
    try {
      await LocalNotificationService.instance.showReturnReminderNotification(
        title: '⚠️ IMPORTANT: Test Notification',
        body: 'This is an important test notification with higher priority!',
        transactionId: 'important-${DateTime.now().millisecondsSinceEpoch}',
      );
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Important notification sent successfully'),
          backgroundColor: Colors.orange,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _testCriticalNotification(BuildContext context) async {
    try {
      await LocalNotificationService.instance.showLateNotification(
        title: '🚨 CRITICAL: Test Notification',
        body: 'This is a critical test notification with highest priority!',
        transactionId: 'critical-${DateTime.now().millisecondsSinceEpoch}',
      );
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Critical notification sent successfully'),
          backgroundColor: Colors.red,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}
