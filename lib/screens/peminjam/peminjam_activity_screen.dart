import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart' hide Transaction;
import 'package:invenshare/models/transaction_model.dart';
import 'package:invenshare/widgets/loading_indicator.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';

class PeminjamActivityScreen extends StatefulWidget {
  const PeminjamActivityScreen({Key? key}) : super(key: key);

  @override
  State<PeminjamActivityScreen> createState() => _PeminjamActivityScreenState();
}

class _PeminjamActivityScreenState extends State<PeminjamActivityScreen> {
  String _selectedFilter = 'All';
  final List<String> _filters = [
    'All',
    'Waiting',
    'Ongoing',
    'Completed',
    'Rejected',
    'Late',
  ];

  // State variables for transaction data
  bool _isLoading = true;
  String? _error;
  List<Transaction> _transactions = [];

  // Search functionality
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  // List to track dismissed transaction IDs
  final List<String> _dismissedTransactionIds = [];

  @override
  void initState() {
    super.initState();

    // Load user transactions directly from Firebase
    _loadUserTransactions();

    // Add listener to search controller
    _searchController.addListener(() {
      if (_searchController.text != _searchQuery) {
        setState(() {
          _searchQuery = _searchController.text.trim();
        });
      }
    });
  }

  Future<void> _loadUserTransactions() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception('User not logged in');
      }

      final userId = user.uid;
      print('Loading transactions for user: $userId');

      // Reference to the transactions in Firebase
      final transactionsRef = FirebaseDatabase.instance.ref('transactions');

      // Get all transactions and filter client-side
      final snapshot = await transactionsRef.get();

      if (!snapshot.exists || snapshot.value == null) {
        setState(() {
          _isLoading = false;
          _transactions = [];
        });
        return;
      }

      final transactionsData = snapshot.value as Map<dynamic, dynamic>;
      List<Transaction> userTransactions = [];

      // Filter transactions for the current user
      transactionsData.forEach((key, value) {
        if (value is Map && value['userId'] == userId) {
          try {
            userTransactions.add(Transaction.fromJson(key.toString(), value));
          } catch (e) {
            print('Error parsing transaction $key: $e');
          }
        }
      });

      // Sort by request date (newest first)
      userTransactions.sort((a, b) => b.requestDate.compareTo(a.requestDate));

      setState(() {
        _transactions = userTransactions;
        _isLoading = false;
      });

      print('Loaded ${_transactions.length} user transactions');
    } catch (e) {
      print('Error loading transactions: $e');
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    // Clean up the controller when the widget is disposed
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Order Activity',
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
          // Search bar
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 12.0,
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    onChanged: (value) {
                      setState(() {
                        _searchQuery = value.trim();
                      });
                    },
                    textInputAction: TextInputAction.search,
                    autofocus: false,
                    decoration: InputDecoration(
                      prefixIcon: const Padding(
                        padding: EdgeInsets.all(12),
                        child: Icon(
                          Icons.search,
                          size: 20,
                          color: Colors.black38,
                        ),
                      ),
                      hintText: 'Search orders...',
                      hintStyle: const TextStyle(fontSize: 14),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(
                        vertical: 0,
                        horizontal: 16,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: Colors.grey.shade300),
                      ),
                    ),
                  ),
                ),
                if (_searchQuery.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(left: 8.0),
                    child: IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        setState(() {
                          _searchController.clear();
                          _searchQuery = '';
                        });
                      },
                    ),
                  ),
              ],
            ),
          ),
          // Filter tabs
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 12.0,
            ),
            child: SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _filters.length,
                separatorBuilder: (context, i) => const SizedBox(width: 12),
                itemBuilder: (context, i) {
                  final filter = _filters[i];
                  final isSelected = _selectedFilter == filter;
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedFilter = filter;
                      });
                    },
                    child: Container(
                      height: 40,
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 28,
                        vertical: 0,
                      ),
                      decoration: BoxDecoration(
                        color:
                            isSelected
                                ? const Color(
                                  0xFF1976D2,
                                ) // Primary blue when selected
                                : Colors
                                    .blue[100], // Light blue when not selected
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
                  );
                },
              ),
            ),
          ),
          Expanded(
            child: Builder(
              builder: (context) {
                if (_isLoading) {
                  return const Center(child: LoadingIndicator());
                }

                if (_error != null) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          size: 48,
                          color: Colors.red,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Error loading transactions',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _error!,
                          style: const TextStyle(color: Colors.red),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: _loadUserTransactions,
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  );
                }

                // First filter by selected tab
                List<Transaction> tabFilteredTransactions =
                    _getFilteredTransactions(_transactions, _selectedFilter);

                // Then filter by search query if present
                final List<Transaction> filteredTransactions =
                    _searchQuery.isEmpty
                        ? tabFilteredTransactions
                        : _filterBySearchQuery(
                          tabFilteredTransactions,
                          _searchQuery,
                        );

                if (filteredTransactions.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.history, size: 64, color: Colors.grey),
                        const SizedBox(height: 16),
                        Text(
                          'No $_selectedFilter Transactions',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Your transaction history will appear here',
                          style: TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: _loadUserTransactions,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: filteredTransactions.length,
                    itemBuilder: (context, index) {
                      final transaction = filteredTransactions[index];

                      // Skip if this transaction has been dismissed
                      if (_dismissedTransactionIds.contains(transaction.id)) {
                        return const SizedBox.shrink();
                      }

                      return TransactionCard(
                        transaction: transaction,
                        activeTab: _selectedFilter,
                        onDismiss: () => _dismissTransaction(transaction.id),
                        onCancel: () => _cancelTransaction(transaction),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // Method to dismiss a transaction from the UI (doesn't affect database)
  void _dismissTransaction(String transactionId) {
    setState(() {
      _dismissedTransactionIds.add(transactionId);
    });
  }

  // Method to cancel a transaction (updates database)
  Future<void> _cancelTransaction(Transaction transaction) async {
    // Show loading indicator
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    try {
      // Update the transaction status to rejected
      await FirebaseDatabase.instance
          .ref('transactions/${transaction.id}')
          .update({
            'status': TransactionStatus.rejected.index,
            'canceledByUser': true,
            'canceledAt': DateTime.now().toIso8601String(),
          });

      // Return borrowed items to inventory (same logic as in TransactionViewModel)
      final transactionRef = FirebaseDatabase.instance.ref(
        'transactions/${transaction.id}',
      );

      // Get transaction data to find the items we need to restore
      final snapshot = await transactionRef.get();
      if (snapshot.exists) {
        final transactionData = snapshot.value as Map<dynamic, dynamic>;

        // Check for items key
        if (transactionData.containsKey('items')) {
          // Parse items from transaction
          final items = transactionData['items'] as Map<dynamic, dynamic>;

          // Get all items data at once for efficient updates
          final allItemsRef = FirebaseDatabase.instance.ref('items');
          final allItemsSnapshot = await allItemsRef.get();

          if (allItemsSnapshot.exists) {
            final allItemsData =
                allItemsSnapshot.value as Map<dynamic, dynamic>;

            // Process each item in the transaction
            for (var entry in items.entries) {
              final String itemId = entry.key.toString();
              final dynamic itemData = entry.value;

              // Find the matching item ID in inventory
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
              }
            }
          }
        }
      }

      // Close loading dialog
      Navigator.of(context).pop();

      // Show success message
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Transaction successfully canceled'),
          backgroundColor: Colors.green,
        ),
      );

      // Refresh transactions
      await _loadUserTransactions();
    } catch (e) {
      // Close loading dialog
      Navigator.of(context).pop();

      // Show error message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error canceling transaction: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  List<Transaction> _getFilteredTransactions(
    List<Transaction> transactions,
    String filter,
  ) {
    final now = DateTime.now();

    // First, identify transactions that should be considered 'late'
    // regardless of their current database status
    List<Transaction> processedTransactions =
        transactions.map((t) {
          // If transaction is ongoing but past due date, treat as late
          if (t.status == TransactionStatus.ongoing && now.isAfter(t.endDate)) {
            // Create a copy with late status for UI purposes only
            return t.copyWith(status: TransactionStatus.late);
          }
          return t;
        }).toList();

    // Now filter based on the selected tab
    switch (filter) {
      case 'Waiting':
        return processedTransactions
            .where((t) => t.status == TransactionStatus.pending)
            .toList();
      case 'Ongoing':
        return processedTransactions
            .where((t) => t.status == TransactionStatus.ongoing)
            .toList();
      case 'Completed':
        return processedTransactions
            .where((t) => t.status == TransactionStatus.completed)
            .toList();
      case 'Rejected':
        return processedTransactions
            .where((t) => t.status == TransactionStatus.rejected)
            .toList();
      case 'Late':
        return processedTransactions
            .where((t) => t.status == TransactionStatus.late)
            .toList();
      case 'All':
      default:
        return processedTransactions;
    }
  }

  // Filter transactions by search query
  List<Transaction> _filterBySearchQuery(
    List<Transaction> transactions,
    String query,
  ) {
    if (query.isEmpty) {
      return transactions;
    }

    final lowercaseQuery = query.toLowerCase();

    return transactions.where((transaction) {
      // Search in transaction properties
      final requestDate =
          DateFormat(
            'MMMM d, yyyy',
          ).format(transaction.requestDate).toLowerCase();
      final endDate =
          DateFormat('MMMM d, yyyy').format(transaction.endDate).toLowerCase();
      final category = transaction.category.toLowerCase();
      final nim = transaction.nim.toLowerCase();
      final phone = transaction.phoneNumber.toLowerCase();
      final reason = transaction.reason.toLowerCase();

      // Check if any item name matches the search query
      bool itemMatches = false;
      for (var item in transaction.items) {
        if (item.item.name.toLowerCase().contains(lowercaseQuery)) {
          itemMatches = true;
          break;
        }
      }

      // Return true if any of the fields match the query
      return requestDate.contains(lowercaseQuery) ||
          endDate.contains(lowercaseQuery) ||
          category.contains(lowercaseQuery) ||
          nim.contains(lowercaseQuery) ||
          phone.contains(lowercaseQuery) ||
          reason.contains(lowercaseQuery) ||
          itemMatches;
    }).toList();
  }
}

class TransactionCard extends StatelessWidget {
  final Transaction transaction;
  final String activeTab;
  final Function? onDismiss;
  final Function? onCancel;

  const TransactionCard({
    Key? key,
    required this.transaction,
    this.activeTab = 'All',
    this.onDismiss,
    this.onCancel,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // We don't need to extract just the first item since we show all items now

    // Format dates with time
    final DateFormat requestFormatter = DateFormat('MMMM d, yyyy');
    final DateFormat returnFormatter = DateFormat('MMMM d, yyyy - HH:mm');
    final String requestDateStr = requestFormatter.format(
      transaction.requestDate,
    );
    final String returnDateStr = returnFormatter.format(transaction.endDate);

    // Check if this is an overdue transaction in the Late tab
    final bool isOverdue =
        activeTab == 'Late' &&
        transaction.status == TransactionStatus.ongoing &&
        DateTime.now().isAfter(transaction.endDate);

    // Check if status is pending (WAITING)
    final bool isPending = transaction.status == TransactionStatus.pending;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Keep header empty for APPROVED, WAITING, and LATE statuses

          // Remove Cancel button from here - it will be moved below
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Show all items in the transaction
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header row with status
                    // Inside TransactionCard build method, update the header section:

                    // Header row with status
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Transaction date
                        Text(
                          requestDateStr,
                          style: TextStyle(color: Colors.black, fontSize: 14),
                        ),
                        // Status Tag
                        _buildStatusTag(
                          isOverdue
                              ? TransactionStatus.late
                              : transaction.status,
                        ),
                      ],
                    ),
                    // Add divider after the header
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 16.0,
                        horizontal: 0,
                      ),
                      child: Divider(height: 1, color: Colors.grey.shade200),
                    ),
                    const SizedBox(height: 16),

                    // List all items in the transaction
                    ...transaction.items.map((cartItem) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12.0),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Item Image
                            Container(
                              width: 50,
                              height: 50,
                              decoration: BoxDecoration(
                                color: Colors.grey.shade200,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child:
                                  cartItem.item.imageUrl.isNotEmpty
                                      ? ClipRRect(
                                        borderRadius: BorderRadius.circular(4),
                                        child: Image.network(
                                          cartItem.item.imageUrl,
                                          fit: BoxFit.cover,
                                          errorBuilder:
                                              (context, error, stackTrace) =>
                                                  const Icon(
                                                    Icons.image_not_supported,
                                                    color: Colors.grey,
                                                  ),
                                        ),
                                      )
                                      : const Icon(
                                        Icons.inventory,
                                        color: Colors.grey,
                                      ),
                            ),
                            const SizedBox(width: 12),

                            // Item Details with quantity
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    cartItem.item.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w500,
                                      fontSize: 15,
                                      color: Colors.black,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  // Show quantity
                                  Text(
                                    'Quantity: ${cartItem.quantity}',
                                    style: TextStyle(
                                      color: Colors.grey.shade700,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ],
                ),
                const SizedBox(height: 16),
                Divider(height: 1, color: Colors.grey.shade200),
                const SizedBox(height: 16),

                // Show different information based on transaction status
                if (transaction.status == TransactionStatus.pending ||
                    transaction.status == TransactionStatus.late)
                  // Return Before date for pending and late statuses
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Return Before',
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        returnDateStr,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: Colors.black,
                        ),
                      ),
                    ],
                  )
                else if (transaction.status == TransactionStatus.rejected ||
                    transaction.status == TransactionStatus.completed ||
                    transaction.status == TransactionStatus.ongoing)
                  // Admin notes and Return Before date for approved transactions
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Admin notes
                      Text(
                        'Admin Notes : ',
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        transaction.adminMessage ??
                            'No additional notes provided.',
                        style: TextStyle(fontSize: 14, color: Colors.black),
                      ),

                      // Add Return Before date for approved/ongoing transactions only
                      if (transaction.status == TransactionStatus.ongoing) ...[
                        const SizedBox(height: 16),
                        Divider(height: 1, color: Colors.grey.shade200),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Return Before',
                              style: TextStyle(
                                color: Colors.grey.shade600,
                                fontSize: 14,
                              ),
                            ),
                            Text(
                              returnDateStr,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: Colors.black,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),

                // Cancel button for pending transactions - moved below the card
                if (isPending)
                  Padding(
                    padding: const EdgeInsets.only(top: 16.0),
                    child: Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 43,
                            child: OutlinedButton.icon(
                              label: const Text('Cancel Transaction'),
                              onPressed: () {
                                // Show warning dialog
                                showDialog(
                                  context: context,
                                  builder:
                                      (context) => Dialog(
                                        insetPadding:
                                            const EdgeInsets.symmetric(
                                              horizontal: 16,
                                            ),
                                        child: Container(
                                          width: double.infinity,
                                          padding: const EdgeInsets.all(24),
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius: BorderRadius.circular(
                                              5,
                                            ),
                                          ),
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              const Text(
                                                'Cancel Transaction?',
                                                style: TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 22,
                                                  color: Colors.black,
                                                ),
                                                textAlign: TextAlign.left,
                                              ),
                                              const SizedBox(height: 16),
                                              const Text(
                                                'Are you sure you want to cancel this transaction? This action cannot be undone and will return the borrowed items to inventory.',
                                                textAlign: TextAlign.left,
                                                style: TextStyle(
                                                  fontSize: 15,
                                                  color: Colors.black87,
                                                ),
                                              ),
                                              const SizedBox(height: 24),
                                              Row(
                                                mainAxisAlignment:
                                                    MainAxisAlignment.end,
                                                children: [
                                                  TextButton(
                                                    onPressed:
                                                        () => Navigator.pop(
                                                          context,
                                                        ),
                                                    child: const Text(
                                                      'Keep Transaction',
                                                    ),
                                                  ),
                                                  const SizedBox(width: 8),
                                                  ElevatedButton(
                                                    onPressed: () {
                                                      Navigator.pop(context);
                                                      if (onCancel != null) {
                                                        onCancel!();
                                                      }
                                                    },
                                                    style:
                                                        ElevatedButton.styleFrom(
                                                          backgroundColor:
                                                              Colors.red,
                                                          foregroundColor:
                                                              Colors.white,
                                                        ),
                                                    child: const Text(
                                                      'Yes, Cancel',
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                );
                              },
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.red,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                side: const BorderSide(color: Colors.red),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                // Add "Remove History" button for COMPLETED and REJECTED statuses
                if (transaction.status == TransactionStatus.completed ||
                    transaction.status == TransactionStatus.rejected)
                  Padding(
                    padding: const EdgeInsets.only(top: 16.0),
                    child: Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 43,
                            child: OutlinedButton.icon(
                              label: const Text('Remove History'),
                              onPressed: () {
                                // Show warning dialog
                                showDialog(
                                  context: context,
                                  builder:
                                      (context) => Dialog(
                                        insetPadding:
                                            const EdgeInsets.symmetric(
                                              horizontal: 16,
                                            ),
                                        child: Container(
                                          width: double.infinity,
                                          padding: const EdgeInsets.all(24),
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius: BorderRadius.circular(
                                              5,
                                            ),
                                          ),
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              const Text(
                                                'Remove from History?',
                                                style: TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 22,
                                                  color: Colors.black,
                                                ),
                                                textAlign: TextAlign.left,
                                              ),
                                              const SizedBox(height: 16),
                                              const Text(
                                                'Are you sure you want to remove this transaction from your history? This action only hides it from your view and does not delete the actual transaction record.',
                                                textAlign: TextAlign.left,
                                                style: TextStyle(
                                                  fontSize: 15,
                                                  color: Colors.black87,
                                                ),
                                              ),
                                              const SizedBox(height: 24),
                                              Row(
                                                mainAxisAlignment:
                                                    MainAxisAlignment.end,
                                                children: [
                                                  TextButton(
                                                    onPressed:
                                                        () => Navigator.pop(
                                                          context,
                                                        ),
                                                    child: const Text('Cancel'),
                                                  ),
                                                  const SizedBox(width: 8),
                                                  ElevatedButton(
                                                    onPressed: () {
                                                      Navigator.pop(context);
                                                      if (onDismiss != null) {
                                                        onDismiss!();
                                                      }
                                                    },
                                                    style:
                                                        ElevatedButton.styleFrom(
                                                          backgroundColor:
                                                              Colors.red,
                                                          foregroundColor:
                                                              Colors.white,
                                                        ),
                                                    child: const Text('Remove'),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                );
                              },
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.red,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                side: const BorderSide(color: Colors.red),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                // Late status UI indicator - removed the Send Late Notification button as this is admin-only functionality
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusTag(TransactionStatus status) {
    Color backgroundColor;
    Color textColor;
    String text;

    switch (status) {
      case TransactionStatus.pending:
        backgroundColor = const Color(0xFFFFF8E1); // Light Yellow
        textColor = const Color(0xFFFFB300); // Amber
        text = 'WAITING';
        break;
      case TransactionStatus.ongoing:
        backgroundColor = const Color(0xFFE1F5FE); // Light Blue
        textColor = const Color(0xFF29B6F6); // Light Blue
        text = 'APPROVED';
        break;
      case TransactionStatus.completed:
        backgroundColor = const Color(0xFFE8F5E9); // Light Green
        textColor = const Color(0xFF66BB6A); // Green
        text = 'COMPLETED';
        break;
      case TransactionStatus.rejected:
        backgroundColor = const Color(0xFFFFEBEE); // Light Red
        textColor = const Color(0xFFEF5350); // Red
        text = 'REJECTED';
        break;
      case TransactionStatus.late:
        backgroundColor = const Color(0xFFEFEBE9); // Light Brown
        textColor = const Color(0xFF8D6E63); // Brown
        text = 'LATE';
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(4),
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
}

// Adding a Math utility class since Dart doesn't have one built-in
class Math {
  static int min(int a, int b) => a < b ? a : b;
}
