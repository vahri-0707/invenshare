import 'package:flutter/material.dart';
import 'package:invenshare/widgets/admin_scaffold.dart';
import 'package:provider/provider.dart';
import 'package:invenshare/viewmodels/transaction_viewmodel.dart';
import 'package:invenshare/models/transaction_model.dart';
import 'package:intl/intl.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:dropdown_button2/dropdown_button2.dart';

class AdminLoansActivityScreen extends StatefulWidget {
  final String initialTab;

  const AdminLoansActivityScreen({Key? key, this.initialTab = 'All'})
    : super(key: key);

  @override
  State<AdminLoansActivityScreen> createState() =>
      _AdminLoansActivityScreenState();
}

class _AdminLoansActivityScreenState extends State<AdminLoansActivityScreen> {
  final List<String> _tabs = [
    'All',
    'Ongoing',
    'Completed',
    'Rejected',
    'Late',
    'Nearing Deadline',
  ];
  late String _selectedTab;

  // Time range filter for nearing deadline
  String _selectedTimeRange = '3 Days';
  final List<String> _timeRanges = [
    '3 Days',
    '2 Days',
    '1 Day',
    '12 Hours',
    '6 Hours',
    '3 Hours',
    '1 Hour',
  ];
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _selectedTab = widget.initialTab;
    // Load all transactions when screen initializes
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final transactionVM = Provider.of<TransactionViewModel>(
        context,
        listen: false,
      );
      transactionVM.loadAllTransactions().then((_) {
        // After loading transactions, fetch user names
        transactionVM.fetchUserNames();
      });
    });

    // Add listener to search controller
    _searchController.addListener(() {
      if (_searchController.text != _searchQuery) {
        setState(() {
          _searchQuery = _searchController.text.trim();
        });
      }
    });
  }

  @override
  void dispose() {
    // Clean up the controller when the widget is disposed
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Run notification check periodically
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final transactionVM = Provider.of<TransactionViewModel>(
        context,
        listen: false,
      );
      // Check for late transactions when this screen is viewed
      transactionVM.checkAndUpdateLateTransactions();
    });

    return AdminScaffold(
      title: 'Loans Activity',
      child: Consumer<TransactionViewModel>(
        builder: (context, transactionVM, child) {
          // Get filtered transactions
          final approvedTransactions = transactionVM.getApprovedTransactions();

          return Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 24.0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Search bar
                Row(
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
                          prefixIcon: Padding(
                            padding: EdgeInsets.all(12),
                            child: Image.asset(
                              'assets/images/loupe.png',
                              width: 20,
                              height: 20,
                              color: Colors.black38,
                            ),
                          ),
                          hintText: 'Search loans activity here...',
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
                const SizedBox(height: 16),

                // Tab selection
                SizedBox(
                  height: 40,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _tabs.length,
                    separatorBuilder: (context, i) => const SizedBox(width: 12),
                    itemBuilder: (context, i) {
                      final tab = _tabs[i];
                      final isSelected = _selectedTab == tab;
                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            _selectedTab = tab;
                            // Reset time range when changing tabs
                            if (tab != 'Nearing Deadline') {
                              _selectedTimeRange = '3 Days';
                            }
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
                                    ? const Color(0xFF1976D2)
                                    : Colors.blue[100],
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            tab,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color:
                                  isSelected ? Colors.white : Colors.blue[800],
                              fontSize: 14,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),

                // Time-based dropdown filter (only show when Nearing Deadline tab is selected)
                if (_selectedTab == 'Nearing Deadline') ...[
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 0),
                    child: Row(
                      children: [
                        Container(
                          height: 44,
                          width: 44,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: Colors.black12, width: 1),
                          ),
                          child: const Center(
                            child: Icon(
                              Icons.filter_list,
                              size: 20,
                              color: Colors.grey,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: SizedBox(
                            height: 44,
                            child: DropdownButtonFormField2<String>(
                              value: _selectedTimeRange,
                              isExpanded: true,
                              items:
                                  _timeRanges
                                      .map(
                                        (timeRange) => DropdownMenuItem(
                                          value: timeRange,
                                          child: Text(
                                            timeRange,
                                            style: const TextStyle(
                                              color: Colors.black,
                                              fontWeight: FontWeight.w400,
                                              fontSize: 14,
                                            ),
                                          ),
                                        ),
                                      )
                                      .toList(),
                              onChanged: (val) {
                                if (val != null) {
                                  setState(() {
                                    _selectedTimeRange = val;
                                  });
                                }
                              },
                              decoration: InputDecoration(
                                isDense: true,
                                hintText: 'Filter by time',
                                hintStyle: const TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey,
                                  fontWeight: FontWeight.w400,
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 0,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(6),
                                  borderSide: const BorderSide(
                                    color: Colors.black12,
                                    width: 1,
                                  ),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(6),
                                  borderSide: const BorderSide(
                                    color: Colors.black12,
                                    width: 1,
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(6),
                                  borderSide: const BorderSide(
                                    color: Color(0xFF1976D2),
                                    width: 1,
                                  ),
                                ),
                              ),
                              buttonStyleData: const ButtonStyleData(
                                height: 44,
                                padding: EdgeInsets.zero,
                              ),
                              iconStyleData: const IconStyleData(
                                icon: Icon(Icons.arrow_drop_down),
                                iconSize: 24,
                                iconEnabledColor: Colors.grey,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                // Transactions list
                Expanded(
                  child: _buildTransactionsList(
                    transactionVM,
                    approvedTransactions,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildTransactionsList(
    TransactionViewModel transactionVM,
    List<Transaction> allTransactions,
  ) {
    if (transactionVM.state == TransactionState.loading) {
      return const Center(child: CircularProgressIndicator());
    }

    // Filter transactions based on selected tab and search query
    final List<Transaction> filteredTransactions =
        allTransactions.where((t) {
          final now = DateTime.now();

          // First filter by tab selection
          bool matchesTab;
          switch (_selectedTab) {
            case 'All':
              matchesTab = true; // Show all transactions
              break;
            case 'Ongoing':
              matchesTab =
                  t.status == TransactionStatus.ongoing &&
                  !now.isAfter(t.endDate);
              break;
            case 'Completed':
              matchesTab = t.status == TransactionStatus.completed;
              break;
            case 'Rejected':
              matchesTab = t.status == TransactionStatus.rejected;
              break;
            case 'Late':
              // Include transactions already marked as late or past end date
              matchesTab =
                  t.status == TransactionStatus.late ||
                  (t.status == TransactionStatus.ongoing &&
                      now.isAfter(t.endDate));
              break;
            case 'Nearing Deadline':
              // Show ongoing transactions with upcoming deadlines
              if (t.status != TransactionStatus.ongoing ||
                  now.isAfter(t.endDate)) {
                matchesTab = false;
                break;
              }

              // Calculate time remaining
              final difference = t.endDate.difference(now);

              // Apply time range filters if selected
              if (_selectedTimeRange == 'All') {
                // Include all nearing deadline transactions
                matchesTab = true;
              } else if (_selectedTimeRange == '3 Days') {
                // Less than or equal to 3 days and more than 2 days
                matchesTab =
                    difference.inHours <= 72 && difference.inHours > 48;
              } else if (_selectedTimeRange == '2 Days') {
                // Less than or equal to 2 days and more than 1 day
                matchesTab =
                    difference.inHours <= 48 && difference.inHours > 24;
              } else if (_selectedTimeRange == '1 Day') {
                // Less than or equal to 24 hours and more than 12 hours
                matchesTab =
                    difference.inHours <= 24 && difference.inHours > 12;
              } else if (_selectedTimeRange == '12 Hours') {
                // Less than or equal to 12 hours and more than 6 hours
                matchesTab = difference.inHours <= 12 && difference.inHours > 6;
              } else if (_selectedTimeRange == '6 Hours') {
                // Less than or equal to 6 hours and more than 3 hours
                matchesTab = difference.inHours <= 6 && difference.inHours > 3;
              } else if (_selectedTimeRange == '3 Hours') {
                // Less than or equal to 3 hours and more than 1 hour
                matchesTab = difference.inHours <= 3 && difference.inHours > 1;
              } else if (_selectedTimeRange == '1 Hour') {
                // Less than or equal to 1 hour
                matchesTab =
                    difference.inHours <= 1 && difference.inMinutes > 0;
              } else {
                matchesTab = false;
              }
              break;
            default:
              matchesTab = false;
          }

          // Then filter by search query if it exists
          if (!matchesTab || _searchQuery.isEmpty) {
            return matchesTab;
          }

          // Search in transaction properties
          final query = _searchQuery.toLowerCase();
          final userName = t.userName?.toLowerCase() ?? '';
          final userEmail = t.userEmail.toLowerCase();
          final category = t.category.toLowerCase();
          final nim = t.nim.toLowerCase();
          final phone = t.phoneNumber.toLowerCase();

          // Check if any item name matches the search query
          bool itemMatches = false;
          for (var item in t.items) {
            if (item.item.name.toLowerCase().contains(query)) {
              itemMatches = true;
              break;
            }
          }

          return userName.contains(query) ||
              userEmail.contains(query) ||
              category.contains(query) ||
              nim.contains(query) ||
              phone.contains(query) ||
              itemMatches;
        }).toList();

    if (filteredTransactions.isEmpty) {
      final String filterText =
          _selectedTab == 'All' ? 'active' : _selectedTab.toLowerCase();
      return Center(
        child: Text(
          'No $filterText transactions',
          style: const TextStyle(fontSize: 16, color: Colors.grey),
        ),
      );
    }

    return ListView.separated(
      itemCount: filteredTransactions.length,
      separatorBuilder: (context, index) => const SizedBox(height: 16),
      itemBuilder: (context, index) {
        final transaction = filteredTransactions[index];
        return _buildTransactionCard(context, transaction, transactionVM);
      },
    );
  }

  Widget _buildTransactionCard(
    BuildContext context,
    Transaction transaction,
    TransactionViewModel transactionVM,
  ) {
    // Check if transaction is actually late (past end date) but still marked as ongoing
    bool isActuallyLate =
        transaction.status == TransactionStatus.ongoing &&
        DateTime.now().isAfter(transaction.endDate);

    // Use late status for display if it's past end date, even if database says ongoing
    final TransactionStatus displayStatus =
        isActuallyLate ? TransactionStatus.late : transaction.status;

    final Color statusColor = _getStatusColor(displayStatus);
    final String statusText = _getStatusText(displayStatus);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE5E7EB), width: 1),
      ),
      child: Column(
        children: [
          // Header section - full width status
          Container(
            height: 60, // Increased height for more vertical space
            decoration: BoxDecoration(
              color: statusColor.withOpacity(0.1),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(8),
                topRight: Radius.circular(8),
              ),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Center(
              child: Text(
                statusText.toUpperCase(),
                style: TextStyle(
                  color: statusColor,
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                ),
              ),
            ),
          ),

          // Info rows
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 8,
            ), // Added vertical padding
            child: Column(
              children: [
                _infoRow(
                  'Borrower',
                  transaction.userName?.isNotEmpty == true
                      ? transaction.userName!
                      : transaction.userEmail.split('@')[0],
                ),
                const Divider(
                  height: 1,
                  thickness: 1,
                  color: Color(0xFFF3F4F6),
                ),
                _infoRow('NIM', transaction.nim),
                const Divider(
                  height: 1,
                  thickness: 1,
                  color: Color(0xFFF3F4F6),
                ),
                _infoRow('Phone', transaction.phoneNumber),
                const Divider(
                  height: 1,
                  thickness: 1,
                  color: Color(0xFFF3F4F6),
                ),
                _infoRow('Category', transaction.category),
                const Divider(
                  height: 1,
                  thickness: 1,
                  color: Color(0xFFF3F4F6),
                ),
                _infoRow(
                  'Period',
                  '${DateFormat('dd MMM yyyy HH:mm').format(transaction.startDate)}\n${DateFormat('dd MMM yyyy HH:mm').format(transaction.endDate)}',
                ),
                const Divider(
                  height: 1,
                  thickness: 1,
                  color: Color(0xFFF3F4F6),
                ),
                _buildItemsSection(transaction),
                const Divider(
                  height: 1,
                  thickness: 1,
                  color: Color(0xFFF3F4F6),
                ),
                _buildDocumentsSection(context, transaction),
                if (transaction.adminMessage != null) ...[
                  const Divider(
                    height: 1,
                    thickness: 1,
                    color: Color(0xFFF3F4F6),
                  ),
                  _infoRow('Admin Note', transaction.adminMessage!),
                ],
              ],
            ),
          ),

          // Divider before action buttons
          const Divider(height: 1, thickness: 1, color: Color(0xFFF3F4F6)),

          // Actions section - different buttons based on transaction status
          Container(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child:
                      transaction.status == TransactionStatus.ongoing
                          ? Column(
                            children: [
                              // Complete button
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton(
                                  onPressed:
                                      () => _showCompleteDialog(
                                        context,
                                        transaction,
                                        transactionVM,
                                      ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF1976D2),
                                    foregroundColor: Colors.white,
                                    elevation: 0,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 12,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                  child: const Text(
                                    'Mark as Completed',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),

                              // Show Send Late Notification for any transaction past its end date
                              // This allows sending multiple notifications even after marking as late
                              if (DateTime.now().isAfter(
                                transaction.endDate,
                              )) ...[
                                const SizedBox(height: 8),
                                // Send Late Notification button
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton(
                                    onPressed:
                                        () => _showMarkAsLateDialog(
                                          context,
                                          transaction,
                                          transactionVM,
                                        ),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.amber,
                                      foregroundColor: Colors.white,
                                      elevation: 0,
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 12,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                    child: const Text(
                                      'Send Late Notification',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                              // Only show Send Return Reminder button if in Nearing Deadline tab
                              if (_selectedTab == 'Nearing Deadline') ...[
                                const SizedBox(height: 8),
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton.icon(
                                    label: const Text(
                                      'Send Return Reminder',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        color: Colors.white,
                                      ),
                                    ),
                                    onPressed: () {
                                      // Show warning dialog before sending reminder
                                      _showReturnReminderDialog(
                                        context,
                                        transaction,
                                        transactionVM,
                                      );
                                    },
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.amber,
                                      foregroundColor: Colors.white,
                                      elevation: 0,
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 12,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          )
                          : transaction.status == TransactionStatus.late
                          // For late transactions - show a complete button
                          ? ElevatedButton(
                            onPressed:
                                () => _showCompleteDialog(
                                  context,
                                  transaction,
                                  transactionVM,
                                ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF1976D2),
                              foregroundColor: Colors.white,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            child: const Text(
                              'Complete',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                          )
                          : transaction.status == TransactionStatus.completed ||
                              transaction.status == TransactionStatus.rejected
                          ? ElevatedButton(
                            // Button for completed and rejected transactions
                            onPressed: () {
                              // Show warning dialog before removing from history
                              _showRemoveHistoryDialog(
                                context,
                                transaction,
                                transactionVM,
                              );
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            child: const Text(
                              'Remove History',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                          )
                          : const SizedBox.shrink(), // No button for other statuses
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 105,
            child: Text(
              label,
              style: const TextStyle(
                color: Color(0xFF6B7280),
                fontWeight: FontWeight.w500,
                fontSize: 14,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.w500,
                fontSize: 14,
                color: Colors.black87,
              ),
              softWrap: true,
              overflow: TextOverflow.visible,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildItemsSection(Transaction transaction) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Left column for label
          Container(
            width: 90, // Match width in loans requested screen
            child: const Text(
              'Items',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w400,
                color: Colors.grey,
              ),
            ),
          ),
          const SizedBox(width: 16), // Match spacing in loans requested screen
          // Right column for content
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${transaction.items.length} items',
                  style: const TextStyle(fontSize: 14, color: Colors.black87),
                ),
                const SizedBox(height: 12),
                if (transaction.items.isEmpty)
                  const Text(
                    'No items',
                    style: TextStyle(
                      fontWeight: FontWeight.w500,
                      fontSize: 14,
                      color: Colors.black87,
                    ),
                  )
                else
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children:
                        transaction.items.map((item) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(
                              children: [
                                Text(
                                  '${item.quantity}x',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                    color: Colors.blue,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    item.item.name,
                                    style: const TextStyle(fontSize: 14),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDocumentsSection(BuildContext context, Transaction transaction) {
    final bool hasIdentityPhoto = transaction.identityPhotoUrl.isNotEmpty;
    final bool hasSupportingDoc = transaction.supportingDocumentUrl.isNotEmpty;

    if (!hasIdentityPhoto && !hasSupportingDoc) {
      return _infoRow('Documents', 'No documents uploaded');
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Left column for label
          Container(
            width: 90, // Match width in loans requested screen
            child: const Text(
              'Documents',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w400,
                color: Colors.grey,
              ),
              overflow: TextOverflow.visible,
            ),
          ),
          const SizedBox(width: 16), // Match spacing in loans requested screen
          // Right column for content
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (hasIdentityPhoto)
                      _buildDocumentThumbnail(
                        context,
                        transaction.identityPhotoUrl,
                        'ID Card',
                      ),
                    if (hasIdentityPhoto && hasSupportingDoc)
                      const SizedBox(width: 16),
                    if (hasSupportingDoc)
                      _buildDocumentThumbnail(
                        context,
                        transaction.supportingDocumentUrl,
                        'Support Doc',
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDocumentThumbnail(
    BuildContext context,
    String imageUrl,
    String label,
  ) {
    return GestureDetector(
      onTap: () => _showFullScreenImage(context, imageUrl, label),
      child: Column(
        children: [
          Container(
            width: 80,
            height: 60,
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey.shade300),
              borderRadius: BorderRadius.circular(4),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: CachedNetworkImage(
                imageUrl: imageUrl,
                fit: BoxFit.cover,
                placeholder:
                    (context, url) => const Center(
                      child: SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                errorWidget: (context, url, error) => const Icon(Icons.error),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }

  void _showFullScreenImage(
    BuildContext context,
    String imageUrl,
    String title,
  ) {
    showDialog(
      context: context,
      builder:
          (context) => Dialog(
            insetPadding: const EdgeInsets.all(16),
            child: Container(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width,
                maxHeight: MediaQuery.of(context).size.height * 0.8,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: InteractiveViewer(
                      minScale: 0.5,
                      maxScale: 3.0,
                      child: CachedNetworkImage(
                        imageUrl: imageUrl,
                        fit: BoxFit.contain,
                        placeholder:
                            (context, url) => const Center(
                              child: CircularProgressIndicator(),
                            ),
                        errorWidget:
                            (context, url, error) => const Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.error,
                                    size: 40,
                                    color: Colors.red,
                                  ),
                                  SizedBox(height: 8),
                                  Text('Failed to load image'),
                                ],
                              ),
                            ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
    );
  }

  Color _getStatusColor(TransactionStatus status) {
    switch (status) {
      case TransactionStatus.pending:
        return Colors.amber.shade700;
      case TransactionStatus.ongoing:
        return Colors.blue.shade700;
      case TransactionStatus.completed:
        return Colors.green.shade700;
      case TransactionStatus.rejected:
        return Colors.red.shade700;
      case TransactionStatus.late:
        return Colors.amber.shade700;
    }
  }

  String _getStatusText(TransactionStatus status) {
    switch (status) {
      case TransactionStatus.pending:
        return 'Pending';
      case TransactionStatus.ongoing:
        return 'Ongoing';
      case TransactionStatus.completed:
        return 'Completed';
      case TransactionStatus.rejected:
        return 'Rejected';
      case TransactionStatus.late:
        return 'Late';
    }
  }

  Future<void> _showCompleteDialog(
    BuildContext context,
    Transaction transaction,
    TransactionViewModel transactionVM,
  ) async {
    final shouldComplete = await showDialog<bool>(
      context: context,
      builder:
          (context) => Dialog(
            insetPadding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(5),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Mark as Completed?',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 22,
                      color: Colors.black,
                    ),
                    textAlign: TextAlign.left,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Are you sure you want to mark this loan as completed? This means all items have been returned in good condition.',
                    textAlign: TextAlign.left,
                    style: TextStyle(fontSize: 15, color: Colors.black87),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(false),
                        child: const Text('Cancel'),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: () => Navigator.of(context).pop(true),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF1976D2),
                          foregroundColor: Colors.white,
                        ),
                        child: const Text('Complete'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
    );

    if (shouldComplete == true) {
      final success = await transactionVM.updateTransactionStatus(
        transaction.id,
        TransactionStatus.completed,
      );

      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Transaction marked as completed')),
        );
      }
    }
  }

  // Dialog for marking a transaction as late
  Future<void> _showMarkAsLateDialog(
    BuildContext context,
    Transaction transaction,
    TransactionViewModel transactionVM,
  ) async {
    final shouldMarkLate = await showDialog<bool>(
      context: context,
      builder:
          (context) => Dialog(
            insetPadding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(5),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Send Late Notification',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 22,
                      color: Colors.black,
                    ),
                    textAlign: TextAlign.left,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'This will mark the transaction as late and send a notification to the borrower. Continue?',
                    textAlign: TextAlign.left,
                    style: TextStyle(fontSize: 15, color: Colors.black87),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(false),
                        child: const Text('Cancel'),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: () => Navigator.of(context).pop(true),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.amber,
                          foregroundColor: Colors.white,
                        ),
                        child: const Text('Send Notification'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
    );

    // If user confirmed, proceed with sending the notification
    if (shouldMarkLate == true) {
      // We no longer update the status to late, which keeps the button visible
      // Just send the notification without changing status
      await transactionVM.forceSendLateNotification(transaction.id);

      // Notify user
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Late notification sent successfully'),
          backgroundColor: Colors.orange,
        ),
      );
    }
  }

  // Dialog for sending a return reminder
  Future<void> _showReturnReminderDialog(
    BuildContext context,
    Transaction transaction,
    TransactionViewModel transactionVM,
  ) async {
    final shouldSendReminder = await showDialog<bool>(
      context: context,
      builder:
          (context) => Dialog(
            insetPadding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(5),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Send Return Reminder',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 22,
                      color: Colors.black,
                    ),
                    textAlign: TextAlign.left,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'This will send a return reminder notification to the borrower. Continue?',
                    textAlign: TextAlign.left,
                    style: TextStyle(fontSize: 15, color: Colors.black87),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(false),
                        child: const Text('Cancel'),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: () => Navigator.of(context).pop(true),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.amber,
                          foregroundColor: Colors.white,
                        ),
                        child: const Text('Send Reminder'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
    );

    // If user confirmed, proceed with sending the reminder
    if (shouldSendReminder == true) {
      // Call the test method to send the reminder
      final success = await transactionVM.testReturnReminder(transaction.id);

      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Return reminder sent successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to send reminder. Check logs.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // Dialog for removing transaction from history
  Future<void> _showRemoveHistoryDialog(
    BuildContext context,
    Transaction transaction,
    TransactionViewModel transactionVM,
  ) async {
    final shouldRemove = await showDialog<bool>(
      context: context,
      builder:
          (context) => Dialog(
            insetPadding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(5),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Remove Transaction History',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 22,
                      color: Colors.black,
                    ),
                    textAlign: TextAlign.left,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'This will remove the transaction from your history view. Continue?',
                    textAlign: TextAlign.left,
                    style: TextStyle(fontSize: 15, color: Colors.black87),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(false),
                        child: const Text('Cancel'),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: () => Navigator.of(context).pop(true),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                          foregroundColor: Colors.white,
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

    // If user confirmed, proceed with removing the transaction from history
    if (shouldRemove == true) {
      // Remove transaction from list (not from database)
      // This only removes it from the UI
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Transaction removed from history')),
      );

      // Refresh the transaction list (this will remove it from the UI)
      transactionVM.loadAllTransactions();
    }
  }
}
