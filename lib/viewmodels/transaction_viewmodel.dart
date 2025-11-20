import 'dart:io';
import 'dart:convert';
import 'dart:async';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:invenshare/models/transaction_model.dart' as app_transaction;
import 'package:invenshare/viewmodels/cart_viewmodel.dart';
import 'package:invenshare/services/notification_service.dart';
import 'package:invenshare/viewmodels/notification_viewmodel.dart';
import 'package:invenshare/models/notification_model.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';

// Helper class for stock validation results
class StockValidationResult {
  final bool success;
  final String errorMessage;
  
  StockValidationResult(this.success, this.errorMessage);
}

enum TransactionState { idle, loading, error, success }

class TransactionViewModel extends ChangeNotifier {
  final FirebaseDatabase _database = FirebaseDatabase.instance;
  List<app_transaction.Transaction> _userTransactions = [];
  List<app_transaction.Transaction> _allTransactions = [];
  TransactionState _state = TransactionState.idle;
  String? _errorMessage;
  
  // Notification viewmodel
  final NotificationViewModel _notificationViewModel = NotificationViewModel();

  // Timer for periodic notification checks
  Timer? _notificationCheckTimer;

  // Constructor with auto-start for notification checks
  TransactionViewModel() {
    // Start periodic notification checks every 15 minutes
    _startNotificationChecks();
  }
  
  void _startNotificationChecks() {
    // Run an immediate check
    checkAndUpdateLateTransactions();
    
    // Then set a timer to check every 15 minutes
    _notificationCheckTimer = Timer.periodic(
      const Duration(minutes: 15),
      (_) => checkAndUpdateLateTransactions()
    );
  }
  
  @override
  void dispose() {
    _notificationCheckTimer?.cancel();
    super.dispose();
  }

  // Getters
  List<app_transaction.Transaction> get userTransactions => _userTransactions;
  List<app_transaction.Transaction> get allTransactions => _allTransactions;
  TransactionState get state => _state;
  String? get errorMessage => _errorMessage;

  // Filtered transactions for admin
  List<app_transaction.Transaction> getPendingTransactions() {
    return _allTransactions
        .where((t) => t.status == app_transaction.TransactionStatus.pending)
        .toList();
  }

  List<app_transaction.Transaction> getApprovedTransactions() {
    return _allTransactions
        .where(
          (t) =>
              t.status == app_transaction.TransactionStatus.ongoing ||
              t.status == app_transaction.TransactionStatus.completed ||
              t.status == app_transaction.TransactionStatus.late ||
              t.status == app_transaction.TransactionStatus.rejected,
        )
        .toList();
  }

  // Method to create a new transaction
  Future<bool> createTransaction({
    required String category,
    required String nim,
    required String phoneNumber,
    required String reason,
    required DateTime startDate,
    required DateTime endDate,
    required String identityPhotoUrl,
    required String supportingDocumentUrl,
    required CartViewModel cartViewModel,
  }) async {
    _state = TransactionState.loading;
    notifyListeners();

    try {
      // Get current user from FirebaseAuth via the cart ViewModel
      final userId = cartViewModel.getCurrentUserId() ?? '';
      final userEmail = FirebaseAuth.instance.currentUser?.email ?? '';

      if (userId.isEmpty) {
        throw Exception('User not logged in');
      }

      // Get the items from the cart for the selected category
      final items = cartViewModel.getItemsByCategory(category);

      if (items.isEmpty) {
        _errorMessage = 'No items found in the selected category';
        _state = TransactionState.error;
        notifyListeners();
        return false;
      }

      // First, get all items data to validate availability
      final DatabaseReference allItemsRef = FirebaseDatabase.instance.ref('items');
      final snapshot = await allItemsRef.get();

      if (!snapshot.exists || snapshot.value == null) {
        print('STOCK_FLOW: Error - Items data not found in Firebase');
        _errorMessage = 'Error: Item data could not be loaded';
        _state = TransactionState.error;
        notifyListeners();
        return false;
      }

      // Parse the entire items data
      final Map<dynamic, dynamic> allItemsData = snapshot.value as Map<dynamic, dynamic>;
      
      // Validate stock availability for all items before creating the transaction
      print('STOCK_FLOW: --- Validating stock for ${items.length} items ---');
      Map<String, dynamic> stockAdjustments = {};
      
      for (var item in items) {
        final String itemId = item.item.id;
        print('STOCK_FLOW: Checking item ID: $itemId, Name: "${item.item.name}"');
        
        // Check if this item exists in the database
        if (!allItemsData.containsKey(itemId)) {
          print('STOCK_FLOW: Error - Item $itemId not found in database');
          _errorMessage = 'Error: Item "${item.item.name}" not found in inventory';
          _state = TransactionState.error;
          notifyListeners();
          return false;
        }
        
        // Get current stock
        final Map<dynamic, dynamic> itemData = allItemsData[itemId];
        int currentStock = 0;
        
        try {
          String stockStr = itemData['stock'].toString();
          currentStock = int.parse(stockStr);
          print('STOCK_FLOW: Current stock for item $itemId: $currentStock');
        } catch (e) {
          print('STOCK_FLOW: Error parsing stock for item $itemId: $e');
          _errorMessage = 'Error: Invalid stock data for "${item.item.name}"';
          _state = TransactionState.error;
          notifyListeners();
          return false;
        }
        
        // Check if enough stock is available
        int requestedQuantity = item.quantity;
        if (requestedQuantity <= 0) {
          requestedQuantity = 1;
          // Update the item quantity
          item.quantity = 1;
        }
        
        if (currentStock < requestedQuantity) {
          print('STOCK_FLOW: Insufficient stock - Requested: $requestedQuantity, Available: $currentStock');
          _errorMessage = 'Error: Insufficient stock for "${item.item.name}"';
          _state = TransactionState.error;
          notifyListeners();
          return false;
        }
        
        // Calculate new stock
        int newStock = currentStock - requestedQuantity;
        
        stockAdjustments[itemId] = {
          'originalStock': currentStock.toString(),
          'adjustedStock': newStock.toString(),
          'quantity': requestedQuantity,
        };
        
        print('STOCK_FLOW: Reserved for item $itemId → Current: $currentStock - Borrowing: $requestedQuantity = New stock: $newStock');
      }
      
      // Create transaction with stockAdjustments field to track stock changes
      final transactionRef = FirebaseDatabase.instance.ref('transactions').push();
      final transactionId = transactionRef.key!;
      
      // Create the transaction object with stock adjustments
      final transaction = app_transaction.Transaction(
        id: transactionId,
        userId: userId,
        userEmail: userEmail,
        nim: nim,
        phoneNumber: phoneNumber,
        reason: reason,
        startDate: startDate,
        endDate: endDate,
        identityPhotoUrl: identityPhotoUrl,
        supportingDocumentUrl: supportingDocumentUrl,
        category: category,
        items: items,
        requestDate: DateTime.now(),
        status: app_transaction.TransactionStatus.pending,
      );
      
      // Prepare transaction data with stockAdjustments
      Map<String, dynamic> transactionData = transaction.toJson();
      transactionData['stockAdjustments'] = stockAdjustments;
      transactionData['pendingStockUpdate'] = true; // Flag for admin to process
      
      // Save the transaction to Firebase
      await transactionRef.set(transactionData);
      print('STOCK_FLOW: Transaction created with stock adjustment data and stock updated');

      // Remove items of this category from the cart
      print('DEBUG: Removing ${items.length} items from cart, category: $category');

      // Try to clear the entire category
      try {
        print('DEBUG: Attempting to clear entire category: $category');
        await cartViewModel.clearCategory(category);
        print('DEBUG: Category cleared successfully');

        // Make a direct Firebase call to ensure the category is completely removed
        final userId = cartViewModel.getCurrentUserId();
        if (userId != null && userId.isNotEmpty) {
          print('DEBUG: Verifying category removal directly in Firebase');
          final cartRef = FirebaseDatabase.instance.ref('carts/$userId');
          await cartRef.child('categories/$category').remove();
          print('DEBUG: Direct removal of category $category from Firebase complete');

          // Verify if this was selected category, update if needed
          final selectedSnapshot = await cartRef.child('selectedCategory').get();
          if (selectedSnapshot.exists && selectedSnapshot.value == category) {
            print('DEBUG: Cleaning up selected category in Firebase');
            await cartRef.child('selectedCategory').remove();
          }
        }
      } catch (e) {
        // If that fails, fallback to removing items individually
        print('DEBUG: Failed to clear category, falling back to individual removal: $e');
        for (var item in items) {
          print('DEBUG: Removing item ${item.item.id} (${item.item.name}) from cart');
          await cartViewModel.removeItem(item.item.id, category);
        }
      }

      // Success - notify listeners and refresh transactions
      _state = TransactionState.success;
      notifyListeners();
      loadUserTransactions();
      return true;
    } catch (e) {
      _errorMessage = 'Error creating transaction: $e';
      _state = TransactionState.error;
      notifyListeners();
      return false;
    }
  }

  // Load transactions for the current user
  Future<void> loadUserTransactions() async {
    _state = TransactionState.loading;
    notifyListeners();

    try {
      print('DEBUG: Loading user transactions');
      // Clear existing transactions first to prevent duplicates
      _userTransactions = [];

      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception('User not logged in');
      }
      final String userId = user.uid;
      print('DEBUG: Loading transactions for user: $userId');

      final transactionsRef = FirebaseDatabase.instance.ref('transactions');
      final snapshot =
          await transactionsRef.orderByChild('userId').equalTo(userId).get();

      _userTransactions = _parseTransactions(snapshot);
      print('DEBUG: Loaded ${_userTransactions.length} user transactions');

      _state = TransactionState.idle;
      notifyListeners();
    } catch (e) {
      print('DEBUG: Error loading user transactions: $e');
      _errorMessage = 'Error loading transactions: $e';
      _state = TransactionState.error;
      notifyListeners();
    }
  }

  // Load all transactions (for admin)
  Future<void> loadAllTransactions() async {
    _state = TransactionState.loading;
    notifyListeners();

    try {
      print('DEBUG: Loading all transactions for admin');
      final transactionsRef = FirebaseDatabase.instance.ref('transactions');
      final snapshot = await transactionsRef.get();

      _allTransactions = _parseTransactions(snapshot);
      print('DEBUG: Loaded ${_allTransactions.length} total transactions');

      _state = TransactionState.idle;
      notifyListeners();
    } catch (e) {
      print('DEBUG: Error loading all transactions: $e');
      _errorMessage = 'Error loading transactions: $e';
      _state = TransactionState.error;
      notifyListeners();
    }
  }

  List<app_transaction.Transaction> _parseTransactions(DataSnapshot snapshot) {
    List<app_transaction.Transaction> result = [];

    if (snapshot.exists && snapshot.value != null) {
      final transactionsData = snapshot.value as Map<dynamic, dynamic>;

      transactionsData.forEach((key, value) {
        try {
          final transaction = app_transaction.Transaction.fromJson(key.toString(), value);
          result.add(transaction);
        } catch (e) {
          print('DEBUG: Error parsing transaction $key: $e');
        }
      });

      // Sort by request date (newest first)
      result.sort((a, b) => b.requestDate.compareTo(a.requestDate));
    }

    return result;
  }

  // Update transaction status and handle stock updates (admin only)
  Future<bool> updateTransactionStatus(
    String transactionId,
    app_transaction.TransactionStatus newStatus, {
    String? adminMessage,
  }) async {
    _state = TransactionState.loading;
    notifyListeners();

    try {
      // Special check for approvals - validate stock immediately
      final isApproval = newStatus == app_transaction.TransactionStatus.ongoing;
      
      if (isApproval) {
        print('STOCK_FLOW: Pre-approval stock validation for transaction $transactionId');
        
        // CRITICAL CHECK: Verify that all items have stock before approval
        final hasStockCheck = await _checkItemStockBeforeApproval(transactionId);
        if (!hasStockCheck) {
          _errorMessage = 'Cannot approve: One or more items are out of stock';
          _state = TransactionState.error;
          notifyListeners();
          return false;
        }
        
        // Full validation with detailed messages
        final checkStockResult = await _validateApprovalStock(transactionId);
        if (!checkStockResult.success) {
          _errorMessage = checkStockResult.errorMessage;
          _state = TransactionState.error;
          notifyListeners();
          return false;
        }
      }
      
      final transactionRef = FirebaseDatabase.instance.ref('transactions/$transactionId');

      // Get current transaction data
      final snapshot = await transactionRef.get();
      if (!snapshot.exists) {
        print('STOCK_FLOW: Error - Transaction $transactionId not found');
        _errorMessage = 'Transaction not found';
        _state = TransactionState.error;
        notifyListeners();
        return false;
      }
      
      final transactionData = snapshot.value as Map<dynamic, dynamic>;
      final currentStatus = app_transaction.TransactionStatus.values[
        int.parse(transactionData['status'].toString())
      ];

      // Create basic updates
      Map<String, dynamic> updates = {
        'status': newStatus.index,
        'updatedAt': DateTime.now().toIso8601String(),
      };

      if (adminMessage != null) {
        updates['adminMessage'] = adminMessage;
      }

      // Handle stock updates based on status change
      final bool isApprovalAction = 
          currentStatus == app_transaction.TransactionStatus.pending &&
          newStatus == app_transaction.TransactionStatus.ongoing;
      
      // When should we restore stock?
      // 1. Ongoing -> Completed: When item is returned after being borrowed
      // 2. Ongoing -> Rejected: When admin returns a borrowed item early
      // Note: We do NOT restore stock when rejecting a pending request (nothing was borrowed yet)
      final bool shouldRestoreStock =
          (currentStatus == app_transaction.TransactionStatus.ongoing &&
              newStatus == app_transaction.TransactionStatus.completed) ||
          (currentStatus == app_transaction.TransactionStatus.ongoing &&
           newStatus == app_transaction.TransactionStatus.rejected);
      
      // Process stock updates 
      if (isApprovalAction || shouldRestoreStock) {
        try {
          print('STOCK_FLOW: Processing stock updates for transaction $transactionId');
          
          // Check if the transaction has stock adjustment data
          if (transactionData.containsKey('stockAdjustments')) {
            final stockAdjustments = transactionData['stockAdjustments'] as Map<dynamic, dynamic>;
            
            // Add information about this stock action to the transaction updates
            if (isApproval) {
              // When approving, stock needs to be decreased
              updates['stockAction'] = 'decrease';
              updates['stockActionTime'] = DateTime.now().toIso8601String();
              print('STOCK_FLOW: Processing stock decrease for ${stockAdjustments.length} items');
            } else if (shouldRestoreStock) {
              // When rejecting/completing, stock needs to be restored
              updates['stockAction'] = 'restore';
              updates['stockActionTime'] = DateTime.now().toIso8601String();
              print('STOCK_FLOW: Processing stock restoration for ${stockAdjustments.length} items');
            }
            
            // Set the stock updated flag - we'll try the updates after updating the transaction status
            updates['stockUpdateProcessed'] = false;
          } else {
            // Legacy transactions (without stockAdjustments)
            if (shouldRestoreStock && transactionData.containsKey('items')) {
              final items = transactionData['items'] as Map<dynamic, dynamic>;
              print('STOCK_FLOW: Processing legacy transaction with ${items.length} items');
              
              // Get all items data at once
              final allItemsRef = FirebaseDatabase.instance.ref('items');
              final allItemsSnapshot = await allItemsRef.get();
              
              if (allItemsSnapshot.exists) {
                final allItemsData = allItemsSnapshot.value as Map<dynamic, dynamic>;
                
                // Process each item in the transaction
                for (var entry in items.entries) {
                  try {
                    final String itemId = entry.key.toString();
                    final dynamic itemData = entry.value;
                    
                    // Find the item in inventory
                    if (allItemsData.containsKey(itemId)) {
                      // Get current stock
                      final data = allItemsData[itemId];
                      int currentStock = int.parse(data['stock'].toString());
                      
                      // Get quantity to return
                      int quantity = int.parse(itemData['quantity'].toString());
                      
                      // Calculate new stock
                      int newStock = currentStock + quantity;
                      
                      // Update stock in Firebase
                      await FirebaseDatabase.instance
                          .ref('items/$itemId/stock')
                          .set(newStock.toString());
                      
                      print('STOCK_FLOW: Legacy - Returned $quantity units to item $itemId');
                    }
                  } catch (e) {
                    print('STOCK_FLOW: Error processing legacy item: $e');
                  }
                }
              }
            }
          }
        } catch (e) {
          print('STOCK_FLOW: Error processing stock updates: $e');
          // Continue with status update even if stock update fails
        }
      }

      // Update the transaction status first
      await transactionRef.update(updates);
      print('STOCK_FLOW: Updated transaction $transactionId status to $newStatus');
      
      // Get userId for notifications
      final userId = transactionData['userId'] as String? ?? '';
      if (userId.isNotEmpty) {
        // Send appropriate notification based on the new status
        if (newStatus == app_transaction.TransactionStatus.ongoing) {
          print('DEBUG: Sending Order Accepted notification to user $userId');
          
          // ONLY use the Firebase approach to ensure no duplicate cards
          // We are skipping the NotificationViewModel.createNotification here
          // because it creates permanent cards in the notification list
          print('DEBUG: 📝 Skipping NotificationViewModel to prevent duplicate cards');
          
          // Create a notification - we'll set the forPopupOnly flag for accept/reject since these should just be alerts
          // Only if the target user is different from the current user (admin)
          final currentUser = FirebaseAuth.instance.currentUser;
          if (currentUser?.uid != userId) {
            final notificationId = 'accepted_${transactionId}_${DateTime.now().millisecondsSinceEpoch}';
            await _database.ref('stockNotifications/$notificationId').set({
              'userId': userId,               // Target borrower only
              'forPopupOnly': true,           // This makes it a popup only, no persistent card
              'title': '✅ Order Accepted!',
              'message': 'The admin has reviewed and approved your order. Thank you for waiting!',
              'adminMessage': adminMessage,   // Include admin message in the notification
              'transactionId': transactionId,
              'type': 'orderAccepted',
              'timestamp': DateTime.now().toIso8601String(),
              'createdAt': DateTime.now().toIso8601String(),  // Add this field which the notification list uses
              'isRead': false
            });
            print('DEBUG: 📲 Cross-device notification triggered for borrower device');
          }
          
          print('DEBUG: 📲 Order Accepted notification sent to borrower device');
        } else if (newStatus == app_transaction.TransactionStatus.rejected) {
          print('DEBUG: Sending Order Rejected notification to user $userId');
          
          // ONLY use the Firebase approach to ensure no duplicate cards
          // We are skipping the NotificationViewModel.createNotification here
          // because it creates permanent cards in the notification list
          print('DEBUG: 📝 Skipping NotificationViewModel to prevent duplicate cards');
          
          // Create a notification that will show as both popup and card
          // Only if the target user is different from the current user (admin)
          final currentUser = FirebaseAuth.instance.currentUser;
          if (currentUser?.uid != userId) {
            final notificationId = 'rejected_${transactionId}_${DateTime.now().millisecondsSinceEpoch}';
            await _database.ref('stockNotifications/$notificationId').set({
              'userId': userId,              // Target borrower only
              'forPopupOnly': false,         // Set to false to make this appear as a persistent card
              'title': '❌ Order Rejected',
              'message': 'The admin has rejected your order. Please check the details or contact support.',
              'adminMessage': adminMessage,  // Include admin message in the notification
              'transactionId': transactionId,
              'type': 'orderRejected',
              'timestamp': DateTime.now().toIso8601String(),
              'createdAt': DateTime.now().toIso8601String(),  // Add this field which the notification list uses
              'isRead': false
            });
            print('DEBUG: 📲 Cross-device notification triggered for borrower device - will show in notification list');
          }
          
          print('DEBUG: 📲 Order Rejected notification sent to borrower device');
        }
      } else {
        print('DEBUG: Cannot send notification - userId not found in transaction data');
      }
      
      // Directly update stock in Firebase
      if ((isApproval || shouldRestoreStock) && transactionData.containsKey('stockAdjustments')) {
        try {
          final stockAdjustments = transactionData['stockAdjustments'] as Map<dynamic, dynamic>;
          
          // Get the current stock values from Firebase
          final allItemsSnapshot = await FirebaseDatabase.instance.ref('items').get();
          if (allItemsSnapshot.exists) {
            final itemsData = allItemsSnapshot.value as Map<dynamic, dynamic>;
            
            // Check stock availability if approving
            if (isApproval) {
              bool insufficientStock = false;
              String outOfStockItemName = '';
              int outOfStockItemCurrentStock = 0;
              int outOfStockItemRequested = 0;
              
              // First pass: validation
              for (var entry in stockAdjustments.entries) {
                final String itemId = entry.key.toString();
                final adjustmentData = entry.value as Map<dynamic, dynamic>;
                
                if (itemsData.containsKey(itemId)) {
                  final itemData = itemsData[itemId] as Map<dynamic, dynamic>;
                  final int currentStock = int.parse(itemData['stock'].toString());
                  final int requestedQuantity = int.parse(adjustmentData['quantity'].toString());
                  
                  print('STOCK_FLOW: VALIDATION - Item $itemId current stock: $currentStock, requested: $requestedQuantity');
                  
                  // Check if current stock is less than or equal to 0, or less than requested quantity
                  if (currentStock <= 0 || currentStock < requestedQuantity) {
                    insufficientStock = true;
                    outOfStockItemName = itemData['name'].toString();
                    outOfStockItemCurrentStock = currentStock;
                    outOfStockItemRequested = requestedQuantity;
                    print('STOCK_FLOW: VALIDATION FAILED - Insufficient stock for item $itemId');
                    break;
                  }
                }
              }
              
              // If any item is out of stock, abort and show error
              if (insufficientStock) {
                _errorMessage = 'Cannot approve: Item "$outOfStockItemName" has insufficient stock (Current: $outOfStockItemCurrentStock, Requested: $outOfStockItemRequested)';
                _state = TransactionState.error;
                notifyListeners();
                return false;
              }
            }
            
            // Update stock for each item in the transaction
            for (var entry in stockAdjustments.entries) {
              final String itemId = entry.key.toString();
              final adjustmentData = entry.value as Map<dynamic, dynamic>;
              
              if (itemsData.containsKey(itemId)) {
                final itemData = itemsData[itemId] as Map<dynamic, dynamic>;
                final int currentStock = int.parse(itemData['stock'].toString());
                
                try {
                  if (isApprovalAction) {
                    // Validate stock again just before update
                    if (currentStock <= 0 || currentStock < int.parse(adjustmentData['quantity'].toString())) {
                      print('STOCK_FLOW: ERROR - Cannot approve: Item ${itemData['name']} has insufficient stock');
                      throw Exception('Insufficient stock for ${itemData['name']}');
                    }
                    
                    // When approving, decrease stock per adjustment data
                    final int adjustedStock = int.parse(adjustmentData['adjustedStock'].toString());
                    
                    print('STOCK_FLOW: APPROVED - Updating item $itemId stock from $currentStock to $adjustedStock');
                    await FirebaseDatabase.instance
                        .ref('items/$itemId')
                        .update({'stock': adjustedStock.toString()});
                  } 
                  else if (shouldRestoreStock) {
                    // SPECIAL CASE: When rejecting a transaction, don't modify stock
                    // Note: We check this here separately in case it wasn't caught in the earlier shouldRestoreStock logic
                    if (newStatus == app_transaction.TransactionStatus.rejected) {
                      print('STOCK_FLOW: Rejection detected - No stock changes will be made for item $itemId');
                      // Skip stock update - no changes to stock on rejection
                    } 
                    else {
                      // When completing a loan (item returned), restore the stock
                      int quantity = int.parse(adjustmentData['quantity'].toString());
                      int newStock = currentStock + quantity;
                      
                      // Validate the stock restoration logic
                      if (newStock < 0) {
                        print('STOCK_FLOW: Warning - Restoration would cause negative stock');
                        newStock = 0; // Ensure we don't go below zero
                      }
                      
                      print('STOCK_FLOW: COMPLETED - Returning $quantity units to item $itemId (from $currentStock to $newStock)');
                      await FirebaseDatabase.instance
                          .ref('items/$itemId')
                          .update({'stock': newStock.toString()});
                    }
                  }
                } catch (e) {
                  print('STOCK_FLOW: ERROR processing item $itemId: $e');
                  _errorMessage = 'Error updating stock: $e';
                  _state = TransactionState.error;
                  notifyListeners();
                  return false;
                }
              } else {
                print('STOCK_FLOW: Warning - Item $itemId not found in database');
              }
            }
            
            // Mark that stock has been processed
            await transactionRef.update({
              'stockProcessed': true,
              'stockProcessedAt': DateTime.now().toIso8601String()
            });
            
            print('STOCK_FLOW: Stock updates completed successfully');
          } else {
            print('STOCK_FLOW: Error - Could not fetch items data');
          }
        } catch (e) {
          print('STOCK_FLOW: Error updating stock: $e');
        }
      }
      
      // After updating transaction and stock, reload the transactions list
      // to refresh the UI and remove approved items from the pending list
      _state = TransactionState.idle;
      notifyListeners();
      
      // Reload transactions to update the UI
      await loadAllTransactions();
      return true;
    } catch (e) {
      _errorMessage = 'Error updating transaction: $e';
      _state = TransactionState.error;
      notifyListeners();
      return false;
    }
  }
  
  // Helper method to validate stock before approval
  Future<StockValidationResult> _validateApprovalStock(String transactionId) async {
    try {
      // Get transaction data
      final transactionSnapshot = await FirebaseDatabase.instance
          .ref('transactions/$transactionId')
          .get();
      
      if (!transactionSnapshot.exists) {
        return StockValidationResult(false, 'Transaction not found');
      }
      
      final transactionData = transactionSnapshot.value as Map<dynamic, dynamic>;
      
      // Skip validation if there are no stock adjustments
      if (!transactionData.containsKey('stockAdjustments')) {
        return StockValidationResult(true, '');
      }
      
      final stockAdjustments = transactionData['stockAdjustments'] as Map<dynamic, dynamic>;
      
      // Get all items data
      final itemsSnapshot = await FirebaseDatabase.instance.ref('items').get();
      if (!itemsSnapshot.exists) {
        return StockValidationResult(false, 'Items database not accessible');
      }
      
      final itemsData = itemsSnapshot.value as Map<dynamic, dynamic>;
      
      // Check each item for sufficient stock
      for (var entry in stockAdjustments.entries) {
        final String itemId = entry.key.toString();
        final adjustmentData = entry.value as Map<dynamic, dynamic>;
        
        if (itemsData.containsKey(itemId)) {
          final itemData = itemsData[itemId] as Map<dynamic, dynamic>;
          final String itemName = itemData['name'].toString();
          final int currentStock = int.parse(itemData['stock'].toString());
          final int requestedQuantity = int.parse(adjustmentData['quantity'].toString());
          
          print('STOCK_FLOW: Validating item $itemName (ID: $itemId) - Current stock: $currentStock, Requested: $requestedQuantity');
          
          if (currentStock <= 0) {
            return StockValidationResult(
              false, 
              'Cannot approve: Item "$itemName" is out of stock (Current: $currentStock)'
            );
          }
          
          if (currentStock < requestedQuantity) {
            return StockValidationResult(
              false, 
              'Cannot approve: Item "$itemName" has insufficient stock (Current: $currentStock, Requested: $requestedQuantity)'
            );
          }
        } else {
          return StockValidationResult(false, 'Item with ID $itemId not found in database');
        }
      }
      
      // All items have sufficient stock
      return StockValidationResult(true, '');
    } catch (e) {
      print('STOCK_FLOW: Error validating stock: $e');
      return StockValidationResult(false, 'Error validating stock: $e');
    }
  }
  
  // Direct check if all items in a transaction have at least 1 stock available
  Future<bool> _checkItemStockBeforeApproval(String transactionId) async {
    try {
      // Get transaction data
      final transactionSnapshot = await FirebaseDatabase.instance
          .ref('transactions/$transactionId')
          .get();
      
      if (!transactionSnapshot.exists) {
        print('STOCK_FLOW: ERROR - Cannot find transaction $transactionId');
        return false;
      }
      
      final transactionData = transactionSnapshot.value as Map<dynamic, dynamic>;
      
      // Skip check if there are no stock adjustments
      if (!transactionData.containsKey('stockAdjustments')) {
        return true;
      }
      
      final stockAdjustments = transactionData['stockAdjustments'] as Map<dynamic, dynamic>;
      
      // Get all items data in one call
      final itemsSnapshot = await FirebaseDatabase.instance.ref('items').get();
      if (!itemsSnapshot.exists) {
        print('STOCK_FLOW: ERROR - Cannot access items database');
        return false;
      }
      
      final itemsData = itemsSnapshot.value as Map<dynamic, dynamic>;
      
      // Fast check - any item with zero stock fails approval
      for (var entry in stockAdjustments.entries) {
        final String itemId = entry.key.toString();
        
        if (itemsData.containsKey(itemId)) {
          final itemData = itemsData[itemId] as Map<dynamic, dynamic>;
          final int currentStock = int.parse(itemData['stock'].toString());
          final String itemName = itemData['name'].toString();
          
          print('STOCK_FLOW: CRITICAL CHECK - Item $itemName (ID: $itemId) has stock: $currentStock');
          
          // If stock is zero or negative, fail immediately
          if (currentStock <= 0) {
            print('STOCK_FLOW: APPROVAL BLOCKED - Item $itemName is out of stock');
            return false;
          }
        } else {
          print('STOCK_FLOW: ERROR - Item $itemId not found in database');
          return false;
        }
      }
      
      return true;
    } catch (e) {
      print('STOCK_FLOW: ERROR checking stock before approval: $e');
      return false;
    }
  }
  
  // Stock validation helper was moved to top-level class

  // Upload an image to Imgur and get the URL
  Future<String?> uploadImageToImgur(String imagePath) async {
    _state = TransactionState.loading;
    notifyListeners();

    try {
      print('DEBUG: Uploading image to Imgur: $imagePath');
      
      // Use the same client ID that works in ItemViewModel
      const String clientId = '638a76269d7ea09';
      
      // Prepare the file
      final file = File(imagePath);
      if (!await file.exists()) {
        print('DEBUG: Image file not found: $imagePath');
        _errorMessage = 'Image file not found';
        _state = TransactionState.error;
        notifyListeners();
        return null;
      }
      
      // Read and encode file contents
      final bytes = await file.readAsBytes();
      final base64Image = base64Encode(bytes);
      
      // Use direct POST method with simpler params (like ItemViewModel)
      final response = await http.post(
        Uri.parse('https://api.imgur.com/3/image'),
        headers: {'Authorization': 'Client-ID $clientId'},
        body: {'image': base64Image, 'type': 'base64'},
      );
      
      print('DEBUG: Imgur response status: ${response.statusCode}');
      
      if (response.statusCode == 200) {
        // Parse response
        final data = jsonDecode(response.body);
        final imageUrl = data['data']['link']; 
        
        print('DEBUG: Upload successful, image URL: $imageUrl');
        _state = TransactionState.idle;
        notifyListeners();
        return imageUrl;
      } else {
        print('DEBUG: Upload failed: ${response.body}');
        _errorMessage = 'Failed to upload image: Status ${response.statusCode}';
        _state = TransactionState.error;
        notifyListeners();
        return null;
      }
    } catch (e) {
      print('DEBUG: Exception during image upload: $e');
      _errorMessage = 'Failed to upload image. Please try again.';
      _state = TransactionState.error;
      notifyListeners();
      return null;
    }
  }

  // Mark a transaction as late and send appropriate notifications (called periodically)
  Future<void> checkAndUpdateLateTransactions() async {
    try {
      final now = DateTime.now();
      final transactionsRef = FirebaseDatabase.instance.ref('transactions');
      
      print('DEBUG: Running notification check at ${now.toString()}');
      
      // Check for ongoing transactions that might be late
      final lateSnapshot = await transactionsRef
          .orderByChild('status')
          .equalTo(app_transaction.TransactionStatus.ongoing.index)
          .get();

      if (lateSnapshot.exists && lateSnapshot.value != null) {
        final transactionData = lateSnapshot.value as Map<dynamic, dynamic>;
        print('DEBUG: Found ${transactionData.length} ongoing transactions to check for late status');

        transactionData.forEach((key, value) async {
          final endDate = DateTime.parse(value['endDate']);
          final userId = value['userId'] as String;

          // Check if transaction is late (past end date)
          if (now.isAfter(endDate)) {
            print('DEBUG: Transaction $key is LATE - end date was $endDate');
            
            // Mark transaction as late
            await updateTransactionStatus(
              key,
              app_transaction.TransactionStatus.late,
            );
            
            // Send late return notification
            await _sendLateReturnNotification(userId, key, endDate);
          } else {
            // Transaction is not late yet - check if we need to send reminders
            final difference = endDate.difference(now);
            final hoursLeft = difference.inHours;
            final minutesLeft = difference.inMinutes;
            
            // Create a more descriptive variable name to determine if we should send a reminder
            bool shouldSendReminder = false;
            String reminderReason = '';
            
            // Simplified logic - only one notification based on the precise time remaining
            String timeLeftMessage = '';
            
            // Determine the most precise time remaining description
            if (difference.inDays > 0) {
              shouldSendReminder = true;
              timeLeftMessage = '${difference.inDays} ${difference.inDays == 1 ? "day" : "days"}';
              reminderReason = '$timeLeftMessage remaining';
            } else if (hoursLeft > 0) {
              shouldSendReminder = true;
              timeLeftMessage = '${hoursLeft} ${hoursLeft == 1 ? "hour" : "hours"}';
              reminderReason = '$timeLeftMessage remaining';
            } else if (minutesLeft > 0) {
              shouldSendReminder = true;
              timeLeftMessage = '${minutesLeft} ${minutesLeft == 1 ? "minute" : "minutes"}';
              reminderReason = '$timeLeftMessage remaining';
            }
            
            if (shouldSendReminder) {
              print('DEBUG: Sending reminder for transaction $key: $reminderReason');
              await _sendReturnReminder(userId, key, endDate, difference);
            }
          }
        });
      } else {
        print('DEBUG: No ongoing transactions found to check');
      }
      
      // Also check for already late transactions that might need follow-up reminders
      final alreadyLateSnapshot = await transactionsRef
          .orderByChild('status')
          .equalTo(app_transaction.TransactionStatus.late.index)
          .get();

      if (alreadyLateSnapshot.exists && alreadyLateSnapshot.value != null) {
        final lateData = alreadyLateSnapshot.value as Map<dynamic, dynamic>;
        print('DEBUG: Found ${lateData.length} transactions already marked as late');
        
        // Process each late transaction
        lateData.forEach((key, value) async {
          final userId = value['userId'] as String;
          final endDate = DateTime.parse(value['endDate']);
          final daysSinceEndDate = now.difference(endDate).inDays;
          
          // For transactions that are more than a day late, send daily reminders
          if (daysSinceEndDate > 0) {
            await _sendLateReturnNotification(userId, key, endDate);
          }
        });
      }
    } catch (e) {
      print('ERROR checking transactions for notifications: $e');
    }
  }

  // Force send a late notification for a specific transaction
  Future<bool> forceSendLateNotification(String transactionId) async {
    try {
      print('DEBUG: Manually forcing late notification for transaction $transactionId');
      
      // Get transaction data
      final transactionRef = FirebaseDatabase.instance.ref('transactions/$transactionId');
      final snapshot = await transactionRef.get();
      
      if (!snapshot.exists) {
        print('DEBUG: Transaction not found: $transactionId');
        return false;
      }
      
      final transactionData = snapshot.value as Map<dynamic, dynamic>;
      final userId = transactionData['userId'] as String?;
      final endDateString = transactionData['endDate'] as String?;
      final statusIndex = int.tryParse(transactionData['status'].toString());
      
      // We no longer check the transaction status
      // This allows sending late notifications regardless of transaction status
      print('DEBUG: Current transaction status: $statusIndex, proceeding anyway');
      
      if (userId == null || endDateString == null) {
        print('DEBUG: Missing userId or endDate in transaction data');
        return false;
      }
      
      final endDate = DateTime.parse(endDateString);
      
      // Force send the notification (bypass the usual check for duplicate notifications)
      await _sendLateReturnNotification(userId, transactionId, endDate, true);
      
      print('DEBUG: Successfully sent forced notification');
      return true;
    } catch (e) {
      print('ERROR forcing late notification: $e');
      return false;
    }
  }
  
  // This is a test method to verify return reminder notifications
  // Use this to quickly test if return reminders are working
  Future<bool> testReturnReminder(String transactionId) async {
    try {
      print('\n==== TESTING RETURN REMINDER ====');
      
      // Get transaction data
      final transactionRef = FirebaseDatabase.instance.ref('transactions/$transactionId');
      final snapshot = await transactionRef.get();
      
      if (!snapshot.exists) {
        print('DEBUG: Transaction not found: $transactionId');
        return false;
      }
      
      final transactionData = snapshot.value as Map<dynamic, dynamic>;
      final userId = transactionData['userId'] as String?;
      final endDateString = transactionData['endDate'] as String?;
      
      if (userId == null || endDateString == null) {
        print('DEBUG: Missing userId or endDate in transaction data');
        return false;
      }
      
      final endDate = DateTime.parse(endDateString);
      final now = DateTime.now();
      final difference = endDate.difference(now);
      
      // Calculate the precise time remaining
      String timeLeftMessage = '';
      if (difference.inDays > 0) {
        timeLeftMessage = '${difference.inDays} ${difference.inDays == 1 ? "day" : "days"}';
      } else if (difference.inHours > 0) {
        timeLeftMessage = '${difference.inHours} ${difference.inHours == 1 ? "hour" : "hours"}';
      } else if (difference.inMinutes > 0) {
        timeLeftMessage = '${difference.inMinutes} ${difference.inMinutes == 1 ? "minute" : "minutes"}';
      } else {
        timeLeftMessage = 'less than a minute';
      }
      
      print('\n📣 Testing return reminder with $timeLeftMessage remaining:');
      await _sendReturnReminder(userId, transactionId, endDate, difference);
      
      print('\n✅ Test completed - check your notifications!');
      return true;
    } catch (e) {
      print('ERROR in testReturnReminder: $e');
      return false;
    }
  }

  // Fetch and update user names for all transactions
  Future<void> fetchUserNames() async {
    try {
      for (var i = 0; i < _allTransactions.length; i++) {
        final transaction = _allTransactions[i];
        if (transaction.userName == null || transaction.userName!.isEmpty) {
          final userDoc = await FirebaseFirestore.instance
              .collection('users')
              .doc(transaction.userId)
              .get();

          if (userDoc.exists && userDoc.data() != null) {
            final data = userDoc.data()!;
            final name = data['name'] ?? '';
            if (name.isNotEmpty) {
              // Update the transaction's userName field
              _allTransactions[i] = transaction.copyWith(userName: name);
            }
          }
        }
      }
      notifyListeners();
    } catch (e) {
      print('Error fetching user names: $e');
    }
  }
  
  // Send a return reminder notification to a user
  Future<void> _sendReturnReminder(String userId, String transactionId, DateTime endDate, [Duration? timeLeft]) async {
    try {
      // Generate a unique reminder key using timestamp to allow for multiple notifications
      final now = DateTime.now();
      final reminderKey = 'reminder_${transactionId}_${now.millisecondsSinceEpoch}';
      final reminderRef = FirebaseDatabase.instance.ref('reminders/$reminderKey');
      
      // Format date for the message
      final DateFormat formatter = DateFormat('MMMM d, yyyy HH:mm');
      final String formattedDate = formatter.format(endDate);
      
      // Format time left message
      String timeLeftMessage = '';
      if (timeLeft != null) {
        if (timeLeft.inDays > 0) {
          timeLeftMessage = '${timeLeft.inDays} ${timeLeft.inDays == 1 ? "day" : "days"} remaining';
        } else if (timeLeft.inHours > 0) {
          timeLeftMessage = '${timeLeft.inHours} ${timeLeft.inHours == 1 ? "hour" : "hours"} remaining';
        } else {
          timeLeftMessage = '${timeLeft.inMinutes} ${timeLeft.inMinutes == 1 ? "minute" : "minutes"} remaining';
        }
      }
      
      // We now allow sending multiple reminders without checking previous ones
      print('DEBUG: Sending return reminder notification to user $userId for transaction $transactionId with $timeLeftMessage');
      
      // Create the notification message
      final String title = 'Return Reminder';
      final String message = 'You have items due for return on $formattedDate. ($timeLeftMessage)';
      
      // First check if current user is the borrower - only show popup if it's for this user
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser?.uid == userId) {
        // Only show the notification on the borrower's device
        await LocalNotificationService.instance.showReturnReminderNotification(
          title: title,
          body: message,
          transactionId: transactionId
        );
        print('DEBUG: 📱 Local reminder notification sent to borrower device');
      } else {
        print('DEBUG: Skipping local notification on admin device');
      }
      
      // Use the hybrid approach for reliable cross-device notifications
      try {
        // Check if this is intended for another user (not the admin)
        final currentUser = FirebaseAuth.instance.currentUser;
        if (currentUser?.uid != userId) {
          // ONLY use the Firebase approach to ensure no duplicate cards
          // We are skipping the NotificationViewModel.createNotification here
          // because it creates permanent cards in the notification list
          print('DEBUG: 📝 Skipping NotificationViewModel to prevent duplicate cards');
          
          // Create a notification that will show as both popup and persistent card
          final notificationId = 'reminder_${transactionId}_${DateTime.now().millisecondsSinceEpoch}';
          await FirebaseDatabase.instance.ref('stockNotifications/$notificationId').set({
            'userId': userId,              // Target borrower only
            'forPopupOnly': false,         // Set to false to make this appear as a persistent card
            'title': title,
            'message': message,
            'transactionId': transactionId,
            'type': 'reminder',
            'timestamp': DateTime.now().toIso8601String(),
            'createdAt': DateTime.now().toIso8601String(),  // Add this field which the notification list uses
            'isRead': false
          });
          
          print('DEBUG: 📲 Cross-device return reminder notification triggered for borrower device');
        } else {
          print('DEBUG: Skipping reminder notification to admin to avoid duplicates');
        }
      } catch (e) {
        print('ERROR: Failed to send cross-device notification: $e');
      }
      
      // Mark that we sent a reminder
      await reminderRef.set({
        'userId': userId,
        'transactionId': transactionId,
        'sentAt': DateTime.now().toIso8601String(),
      });
      
      print('DEBUG: Return reminder notification sent successfully');
    } catch (e) {
      print('Error sending return reminder notification: $e');
    }
  }
  
  // Send a late return notification to a user
  Future<void> _sendLateReturnNotification(String userId, String transactionId, DateTime endDate, [bool force = false]) async {
    try {
      // Generate a unique key using timestamp to allow for multiple notifications
      final now = DateTime.now();
      final lateKey = 'late_notice_${transactionId}_${now.millisecondsSinceEpoch}';
      final lateRef = FirebaseDatabase.instance.ref('late_notices/$lateKey');
      
      // Format date for the message
      final DateFormat formatter = DateFormat('MMMM d, yyyy HH:mm');
      final String formattedDate = formatter.format(endDate);
      
      // Calculate days overdue for message
      final int daysOverdue = now.difference(endDate).inDays;
      final String overdueText = daysOverdue > 0 
          ? ' Items are $daysOverdue ${daysOverdue == 1 ? "day" : "days"} overdue.'
          : ' Items are now overdue.';
      
      // Allow sending notifications multiple times regardless of previous notifications
      // We're no longer checking if a notification was already sent
      print('DEBUG: Sending late return notification to user $userId for transaction $transactionId');
      
      // Create notification message
      final String title = 'Late Return Notice';
      final String message = 'Your loan period ended on $formattedDate.$overdueText Please return them immediately.';
      
      // First check if current user is the borrower - only show popup if it's for this user
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser?.uid == userId) {
        // Only show the notification on the borrower's device
        await LocalNotificationService.instance.showLateNotification(
          title: title, 
          body: message,
          transactionId: transactionId
        );
        print('DEBUG: 📱 Local late notification sent to borrower device');
      } else {
        print('DEBUG: Skipping local notification on admin device');
      }
      
      // Use the hybrid approach for reliable cross-device notifications
      try {
        // Check if this is intended for another user (not the admin)
        final currentUser = FirebaseAuth.instance.currentUser;
        if (currentUser?.uid != userId) {
          // ONLY use the Firebase approach to ensure no duplicate cards
          // We are skipping the NotificationViewModel.createNotification here
          // because it creates permanent cards in the notification list
          print('DEBUG: 📝 Skipping NotificationViewModel to prevent duplicate cards');
          
          // Create a notification that will show as both popup and persistent card
          final notificationId = 'late_${transactionId}_${DateTime.now().millisecondsSinceEpoch}';
          await _database.ref('stockNotifications/$notificationId').set({
            'userId': userId,              // Target borrower only
            'forPopupOnly': false,         // Set to false to make this appear as a persistent card
            'title': title,
            'message': message,
            'transactionId': transactionId,
            'type': 'late',
            'timestamp': DateTime.now().toIso8601String(),
            'createdAt': DateTime.now().toIso8601String(),  // Add this field which the notification list uses
            'isRead': false,
            'priority': 'high'
          });
          
          print('DEBUG: 📲 Cross-device late return notification triggered for borrower device');
        } else {
          print('DEBUG: Skipping late notification to admin to avoid duplicates');
        }
      } catch (e) {
        print('ERROR: Failed to send cross-device late notification: $e');
      }
      
      // Mark that we sent a late notice
      await lateRef.set({
        'userId': userId,
        'transactionId': transactionId,
        'sentAt': DateTime.now().toIso8601String(),
      });
      
      print('DEBUG: Late return notification sent successfully');
    } catch (e) {
      print('Error sending late return notification: $e');
    }
  }
}
