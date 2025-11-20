import 'package:invenshare/models/cart_item_model.dart';

enum TransactionStatus {
  pending,    // Waiting for admin approval
  ongoing,    // Approved and items are loaned out
  completed,  // Items returned on time
  rejected,   // Admin rejected the request
  late        // Items not returned by due date
}

class Transaction {
  final String id;
  final String userId;
  final String userEmail;
  final String? userName; // User's display name - nullable for backward compatibility
  final String nim;
  final String phoneNumber;
  final String reason;
  final DateTime startDate;
  final DateTime endDate;
  final String identityPhotoUrl;
  final String supportingDocumentUrl;
  final String category;
  final List<CartItem> items;
  final DateTime requestDate;
  final TransactionStatus status;
  final String? adminMessage;

  Transaction({
    required this.id,
    required this.userId,
    required this.userEmail,
    this.userName,
    required this.nim,
    required this.phoneNumber,
    required this.reason,
    required this.startDate,
    required this.endDate,
    required this.identityPhotoUrl,
    required this.supportingDocumentUrl,
    required this.category,
    required this.items,
    required this.requestDate,
    required this.status,
    this.adminMessage,
  });

  factory Transaction.fromJson(String id, Map<dynamic, dynamic> json) {
    // Parse items from the items map
    List<CartItem> itemsList = [];
    if (json['items'] != null) {
      final items = json['items'] as Map<dynamic, dynamic>;
      items.forEach((key, value) {
        final item = CartItem.fromJson(key, value);
        itemsList.add(item);
      });
    }

    return Transaction(
      id: id,
      userId: json['userId'] ?? '',
      userEmail: json['userEmail'] ?? '',
      userName: json['userName'] ?? '',
      nim: json['nim'] ?? '',
      phoneNumber: json['phoneNumber'] ?? '',
      reason: json['reason'] ?? '',
      startDate: DateTime.parse(json['startDate']),
      endDate: DateTime.parse(json['endDate']),
      identityPhotoUrl: json['identityPhotoUrl'] ?? '',
      supportingDocumentUrl: json['supportingDocumentUrl'] ?? '',
      category: json['category'] ?? '',
      items: itemsList,
      requestDate: DateTime.parse(json['requestDate']),
      status: TransactionStatus.values[json['status'] ?? 0],
      adminMessage: json['adminMessage'],
    );
  }

  Map<String, dynamic> toJson() {
    // Convert items to a map
    Map<String, dynamic> itemsMap = {};
    for (var item in items) {
      itemsMap[item.id] = item.toJson();
    }

    return {
      'userId': userId,
      'userEmail': userEmail,
      'userName': userName,
      'nim': nim,
      'phoneNumber': phoneNumber,
      'reason': reason,
      'startDate': startDate.toIso8601String(),
      'endDate': endDate.toIso8601String(),
      'identityPhotoUrl': identityPhotoUrl,
      'supportingDocumentUrl': supportingDocumentUrl,
      'category': category,
      'items': itemsMap,
      'requestDate': requestDate.toIso8601String(),
      'status': status.index,
      'adminMessage': adminMessage,
    };
  }

  Transaction copyWith({
    String? id,
    String? userId,
    String? userEmail,
    String? userName,
    String? nim,
    String? phoneNumber,
    String? reason,
    DateTime? startDate,
    DateTime? endDate,
    String? identityPhotoUrl,
    String? supportingDocumentUrl,
    String? category,
    List<CartItem>? items,
    DateTime? requestDate,
    TransactionStatus? status,
    String? adminMessage,
  }) {
    return Transaction(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      userEmail: userEmail ?? this.userEmail,
      userName: userName ?? this.userName,
      nim: nim ?? this.nim,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      reason: reason ?? this.reason,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      identityPhotoUrl: identityPhotoUrl ?? this.identityPhotoUrl,
      supportingDocumentUrl: supportingDocumentUrl ?? this.supportingDocumentUrl,
      category: category ?? this.category,
      items: items ?? this.items,
      requestDate: requestDate ?? this.requestDate,
      status: status ?? this.status,
      adminMessage: adminMessage ?? this.adminMessage,
    );
  }
}
