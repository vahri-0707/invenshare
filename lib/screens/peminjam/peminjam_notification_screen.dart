import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:invenshare/models/notification_model.dart';
import 'package:invenshare/viewmodels/notification_viewmodel.dart';
import 'package:invenshare/widgets/loading_indicator.dart';
import 'package:intl/intl.dart';

class PeminjamNotificationScreen extends StatefulWidget {
  const PeminjamNotificationScreen({Key? key}) : super(key: key);

  @override
  State<PeminjamNotificationScreen> createState() =>
      _PeminjamNotificationScreenState();
}

class _PeminjamNotificationScreenState extends State<PeminjamNotificationScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);

    // Load notifications when screen is opened
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<NotificationViewModel>(
        context,
        listen: false,
      ).loadNotifications();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Notifications',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 2,
        shadowColor: Colors.black.withOpacity(0.1),
        scrolledUnderElevation: 2,
        surfaceTintColor: Colors.transparent,
        centerTitle: true,
        toolbarHeight: 75,
      ),
      body: Column(
        children: [
          _buildFilterTabs(),
          Expanded(
            child: Consumer<NotificationViewModel>(
              builder: (context, notificationViewModel, _) {
                if (notificationViewModel.isLoading) {
                  return const Center(child: LoadingIndicator());
                }

                if (notificationViewModel.error != null) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Text(
                        'Error: ${notificationViewModel.error}',
                        style: const TextStyle(color: Colors.red),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }

                final selectedIndex = _tabController.index;
                return selectedIndex == 0
                    ? _buildNotificationList(
                      notificationViewModel.unreadNotifications,
                      notificationViewModel,
                      'No unread notifications',
                    )
                    : _buildNotificationList(
                      notificationViewModel.readNotifications,
                      notificationViewModel,
                      'No read notifications',
                    );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterTabs() {
    final filters = ['Unread', 'Read'];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
      child: SizedBox(
        height: 40,
        child: Row(
          children: [
            for (int i = 0; i < filters.length; i++)
              _buildTabItem(filters[i], i),
          ],
        ),
      ),
    );
  }

  Widget _buildTabItem(String filter, int index) {
    final isSelected = _tabController.index == index;

    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _tabController.animateTo(index);
          });
        },
        child: Container(
          height: 40,
          alignment: Alignment.center,
          margin: EdgeInsets.only(
            right: index == 0 ? 6.0 : 0,
            left: index == 1 ? 6.0 : 0,
          ),
          decoration: BoxDecoration(
            color:
                isSelected
                    ? const Color(0xFF1976D2) // Primary blue when selected
                    : Colors.blue[100], // Light blue when not selected
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            filter,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: isSelected ? Colors.white : Colors.blue[800],
              fontSize: 14,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNotificationList(
    List<NotificationModel> notifications,
    NotificationViewModel viewModel,
    String emptyMessage,
  ) {
    if (notifications.isEmpty) {
      return Center(
        child: Text(
          emptyMessage,
          style: TextStyle(color: Colors.grey.shade600, fontSize: 16),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
      itemCount: notifications.length,
      itemBuilder: (context, index) {
        final notification = notifications[index];
        return Dismissible(
          key: Key(notification.id),
          background: Container(
            color: Colors.red,
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 20.0),
            child: const Icon(Icons.delete, color: Colors.white),
          ),
          direction: DismissDirection.endToStart,
          onDismissed: (_) {
            viewModel.deleteNotification(notification.id);
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text('Notification deleted')));
          },
          child: _buildNotificationCard(notification, viewModel),
        );
      },
    );
  }

  // Helper method to get the type from string
  NotificationType _getTypeFromString(String typeStr) {
    switch (typeStr.toLowerCase()) {
      case 'orderaccepted':
        return NotificationType.orderAccepted;
      case 'orderrejected':
        return NotificationType.orderRejected;
      case 'ordercompleted':
        return NotificationType.orderCompleted;
      case 'latereturn':
        return NotificationType.lateReturn;
      case 'returnreminder':
        return NotificationType.returnReminder;
      default:
        return NotificationType.orderAccepted;
    }
  }

  Widget _buildNotificationCard(
    NotificationModel notification,
    NotificationViewModel viewModel,
  ) {
    // Remove unused method
    _getTypeFromString(String typeStr) {
      // This method is no longer used but we keep it to avoid
      // a rebuild error during development
      return null;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top date and status section
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Date
                  Text(
                    _getFormattedDate(notification.createdAt, showTime: false),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w100,
                      color: Colors.black,
                    ),
                  ),
                  // Status tag - based on notification title instead of type
                  _buildNotificationTagFromTitle(notification.title),
                ],
              ),
            ),

            // Separator line
            const Divider(height: 1, color: Color(0xFFEEEEEE)),

            // Item details section
            Padding(
              padding: const EdgeInsets.only(
                left: 16.0,
                top: 20.0,
                right: 16.0,
                bottom: 12.0,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Inside _buildNotificationCard method, update the icon container:

                  // Icon container that looks like an image
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color:
                          notification.title.toLowerCase().contains('rejected')
                              ? Colors.red.withOpacity(0.1)
                              : const Color(0xFFF5F5F5),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: _getNotificationIconFromTitle(notification.title),
                  ),
                  const SizedBox(width: 16),
                  // Notification title and content
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _cleanNotificationTitle(notification.title),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: Colors.black,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          notification.message,
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.black,
                            fontWeight: FontWeight.w300,
                          ),
                          textAlign: TextAlign.justify,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Admin notes section for ACCEPTED and REJECTED notifications
            // Check for both emojis and text status in title to be more comprehensive
            if (notification.title.contains('Accepted') ||
                notification.title.contains('accepted') ||
                notification.title.contains('Rejected') ||
                notification.title.contains('rejected') ||
                notification.title.contains('✅') ||
                notification.title.contains('❌'))
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: Divider(height: 1, color: Colors.grey.shade200),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Admin Notes',
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 8),
                        // Use FutureBuilder to fetch admin message from transaction if needed
                        FutureBuilder<String?>(
                          future: viewModel.getAdminMessageForNotification(
                            notification,
                          ),
                          builder: (context, snapshot) {
                            if (snapshot.connectionState ==
                                ConnectionState.waiting) {
                              return const Text(
                                'Loading admin notes...',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontStyle: FontStyle.italic,
                                ),
                              );
                            } else {
                              final adminMessage =
                                  snapshot.data ?? notification.adminMessage;
                              return Text(
                                adminMessage ?? 'No additional notes provided.',
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: Colors.black,
                                ),
                              );
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),

            // Button section
            Padding(
              padding: const EdgeInsets.only(
                top: 6.0,
                left: 16.0,
                right: 16.0,
                bottom: 16.0,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 43,
                      child:
                          !notification.isRead
                              ? OutlinedButton(
                                onPressed: () {
                                  viewModel.markAsRead(notification.id);
                                },
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.blue,
                                  side: const BorderSide(color: Colors.blue),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                                child: const Text('Mark as Read'),
                              )
                              : OutlinedButton(
                                onPressed: () {
                                  viewModel.deleteNotification(notification.id);
                                },
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.red,
                                  side: const BorderSide(color: Colors.red),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                                child: const Text('Remove Notification'),
                              ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Determine status tag based on title instead of type enum
  Widget _buildNotificationTagFromTitle(String title) {
    Color backgroundColor;
    Color textColor;
    String text;

    // Check for specific title content
    if (title.contains('✅') ||
        title.contains('Accepted') ||
        title.contains('accepted')) {
      backgroundColor = const Color(0xFFE6F7EB);
      textColor = Colors.green;
      text = 'ACCEPTED';
    } else if (title.contains('❌') ||
        title.contains('Rejected') ||
        title.contains('rejected')) {
      backgroundColor = const Color(0xFFFEE8E8);
      textColor = Colors.red;
      text = 'REJECTED';
    } else if (title.contains('Completed') || title.contains('completed')) {
      backgroundColor = const Color(0xFFE6F7EB);
      textColor = Colors.green;
      text = 'COMPLETED';
    } else if (title.contains('Late') || title.contains('late')) {
      backgroundColor = const Color(0xFFFEE8E8);
      textColor = Colors.red;
      text = 'LATE';
    } else if (title.contains('Reminder') || title.contains('reminder')) {
      backgroundColor = const Color(0xFFFFF9E6);
      textColor = const Color(0xFFFFB300);
      text = 'REMINDER';
    } else {
      // Default case
      backgroundColor = Colors.grey.shade200;
      textColor = Colors.grey.shade700;
      text = 'NOTIFICATION';
    }

    // Keep the original method for backward compatibility
    return _buildTagContainer(backgroundColor, textColor, text);
  }

  // Original method kept for backward compatibility but no longer directly used
  Widget _buildNotificationTag(NotificationType type) {
    Color backgroundColor;
    Color textColor;
    String text;

    switch (type) {
      case NotificationType.lateReturn:
        backgroundColor = const Color(0xFFFEE8E8);
        textColor = Colors.red;
        text = 'LATE';
        break;
      case NotificationType.returnReminder:
        backgroundColor = const Color(0xFFFFF9E6);
        textColor = const Color(0xFFFFB300);
        text = 'REMINDER';
        break;
      case NotificationType.orderAccepted:
        backgroundColor = const Color(0xFFE6F7EB);
        textColor = Colors.green;
        text = 'ACCEPTED';
        break;
      case NotificationType.orderCompleted:
        backgroundColor = const Color(0xFFE6F7EB);
        textColor = Colors.green;
        text = 'COMPLETED';
        break;
      case NotificationType.orderRejected:
        backgroundColor = const Color(0xFFFEE8E8);
        textColor = Colors.red;
        text = 'REJECTED';
        break;
    }

    return _buildTagContainer(backgroundColor, textColor, text);
  }

  // Helper method to build a consistently styled tag container
  // Determine the appropriate icon based on notification title
  Widget _getNotificationIconFromTitle(String title) {
    // Special case for rejected orders with custom icon from assets
    if (title.contains('❌') ||
        title.contains('Rejected') ||
        title.contains('rejected')) {
      return Padding(
        padding: const EdgeInsets.all(15.0),
        child: Image.asset(
          'assets/images/icon_rejected.png',
          width: 30,
          height: 30,
          fit: BoxFit.contain,
        ),
      );
    }

    // Handle other notification types
    IconData iconData;
    Color iconColor;

    if (title.contains('✅') ||
        title.contains('Accepted') ||
        title.contains('accepted')) {
      // Use check icon for accepted orders
      iconData = Icons.check_circle;
      iconColor = Colors.green;
    } else if (title.contains('Completed') || title.contains('completed')) {
      // Use inventory icon for completed orders
      iconData = Icons.inventory_2;
      iconColor = Colors.amber;
    } else if (title.contains('Late') || title.contains('late')) {
      // Use warning icon for late returns
      iconData = Icons.warning_rounded;
      iconColor = Colors.red;
    } else if (title.contains('Reminder') || title.contains('reminder')) {
      // Use time icon for reminders
      iconData = Icons.access_time;
      iconColor = Colors.amber;
    } else {
      // Default icon
      iconData = Icons.notifications;
      iconColor = Colors.blue;
    }

    // Inside _getNotificationIconFromTitle method, replace the image asset section with:

    if (title.contains('❌') ||
        title.contains('Rejected') ||
        title.contains('rejected')) {
      return Container(
        padding: const EdgeInsets.all(15.0),
        decoration: BoxDecoration(
          color: Colors.red.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Icon(Icons.close, color: Colors.red, size: 30),
      );
    }

    // Inside _getNotificationIconFromTitle method, wrap the Icon widget with a Container:

    return Container(
      padding: const EdgeInsets.all(15.0),
      decoration: BoxDecoration(
        color: iconColor.withOpacity(0.07),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(iconData, color: iconColor, size: 30),
    );
  }

  Widget _buildTagContainer(
    Color backgroundColor,
    Color textColor,
    String text,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: textColor,
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      ),
    );
  }

  // Remove emojis and clean up notification title text
  String _cleanNotificationTitle(String title) {
    // Remove common emojis used in notification titles
    String cleanTitle = title
        .replaceAll('✅', '')
        .replaceAll('❌', '')
        .replaceAll('⏰', '')
        .replaceAll('⚠️', '')
        .replaceAll('🔔', '');

    // Trim extra spaces that might be left after emoji removal
    cleanTitle = cleanTitle.trim();

    // Handle specific notification types to ensure proper formatting
    if (cleanTitle.contains('Order Accepted')) {
      return 'Order Accepted';
    } else if (cleanTitle.contains('Order Rejected')) {
      return 'Order Rejected';
    } else if (cleanTitle.contains('Reminder')) {
      return 'Return Reminder';
    } else if (cleanTitle.contains('Late')) {
      return 'Late Return';
    } else if (cleanTitle.contains('Completed')) {
      return 'Order Completed';
    }

    // Return the cleaned title if none of the specific cases match
    return cleanTitle;
  }

  String _getFormattedDate(DateTime date, {bool showTime = true}) {
    // If today, just show time or date based on parameter
    final now = DateTime.now();
    if (date.year == now.year &&
        date.month == now.month &&
        date.day == now.day) {
      return showTime
          ? 'Today at ${DateFormat('HH:mm').format(date)}'
          : DateFormat('MMM d, yyyy').format(date);
    }
    // If yesterday
    final yesterday = now.subtract(const Duration(days: 1));
    if (date.year == yesterday.year &&
        date.month == yesterday.month &&
        date.day == yesterday.day) {
      return showTime
          ? 'Yesterday at ${DateFormat('HH:mm').format(date)}'
          : DateFormat('MMM d, yyyy').format(date);
    }
    // Otherwise show date
    return showTime
        ? DateFormat('MMM d, yyyy HH:mm').format(date)
        : DateFormat('MMM d, yyyy').format(date);
  }
}
