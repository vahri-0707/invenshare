import 'package:flutter/material.dart';

enum NotificationType {
  lateReturn,
  returnReminder,
  orderAccepted,
  orderCompleted,
  orderRejected,
}

class NotificationModel {
  final String id;
  final String userId;
  final String title;
  final String message;
  final String? adminMessage; // Admin notes for accepted/rejected orders
  final NotificationType type;
  final DateTime createdAt;
  bool isRead;

  NotificationModel({
    required this.id,
    required this.userId,
    required this.title,
    required this.message,
    this.adminMessage,
    required this.type,
    required this.createdAt,
    this.isRead = false,
  });

  // Get color based on notification type
  Color getColor() {
    switch (type) {
      case NotificationType.lateReturn:
        return Color(0xFFFEE8E8); // Light red
      case NotificationType.returnReminder:
        return Color(0xFFFFF9E6); // Light yellow
      case NotificationType.orderAccepted:
        return Color(0xFFE6F7EB); // Light green
      case NotificationType.orderCompleted:
        return Color(0xFFFFF9E6); // Light yellow
      case NotificationType.orderRejected:
        return Color(0xFFFEE8E8); // Light red
    }
  }

  // Get icon based on notification type
  IconData getIcon() {
    switch (type) {
      case NotificationType.lateReturn:
        return Icons.warning_rounded;
      case NotificationType.returnReminder:
        return Icons.access_time;
      case NotificationType.orderAccepted:
        return Icons.check_circle;
      case NotificationType.orderCompleted:
        return Icons.inventory_2;
      case NotificationType.orderRejected:
        return Icons.cancel;
    }
  }

  // Get icon color based on notification type
  Color getIconColor() {
    switch (type) {
      case NotificationType.lateReturn:
        return Colors.red;
      case NotificationType.returnReminder:
        return Colors.amber;
      case NotificationType.orderAccepted:
        return Colors.green;
      case NotificationType.orderCompleted:
        return Colors.amber;
      case NotificationType.orderRejected:
        return Colors.red;
    }
  }

  // Convert to map for Firebase
  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'title': title,
      'message': message,
      'adminMessage': adminMessage,
      'type': type.index,
      'createdAt': createdAt.toIso8601String(),
      'isRead': isRead,
    };
  }

  // Create notification from map (Firebase)
  factory NotificationModel.fromMap(String id, Map<String, dynamic> map) {
    return NotificationModel(
      id: id,
      userId: map['userId'] ?? '',
      title: map['title'] ?? '',
      message: map['message'] ?? '',
      adminMessage: map['adminMessage'],
      type: map['type'] is int
          ? NotificationType.values[map['type'] ?? 0]
          : map['type'] is String && map['type'] == 'reminder'
              ? NotificationType.returnReminder
              : map['type'] is String && map['type'] == 'late'
                  ? NotificationType.lateReturn
                  : NotificationType.orderAccepted, // Default to a safe value
      createdAt: map['createdAt'] != null 
          ? DateTime.parse(map['createdAt']) 
          : DateTime.now(),
      isRead: map['isRead'] ?? false,
    );
  }

  // Copy with method
  NotificationModel copyWith({
    String? id,
    String? userId,
    String? title,
    String? message,
    String? adminMessage,
    NotificationType? type,
    DateTime? createdAt,
    bool? isRead,
  }) {
    return NotificationModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      message: message ?? this.message,
      adminMessage: adminMessage ?? this.adminMessage,
      type: type ?? this.type,
      createdAt: createdAt ?? this.createdAt,
      isRead: isRead ?? this.isRead,
    );
  }
}
