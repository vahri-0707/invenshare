import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:invenshare/widgets/admin_scaffold.dart';
import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:invenshare/screens/admin/admin_loans_activity_screen.dart';
import 'package:invenshare/screens/admin/admin_loans_requested_screen.dart';

// Class to store forecast data points
class ForecastPoint {
  final DateTime date;
  final double value;
  final String label;

  ForecastPoint({required this.date, required this.value, required this.label});
}

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({Key? key}) : super(key: key);

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final DatabaseReference _transactionsRef = FirebaseDatabase.instance
      .ref()
      .child('transactions');
  // Using Firestore collection for users instead of Realtime Database
  final CollectionReference _usersFirestore = FirebaseFirestore.instance
      .collection('users');

  // Stats values
  int approvedLoans = 0;
  int unapprovedLoans = 0;
  int completedLoans = 0;
  int rejectedLoans = 0;

  // Chart data
  List<FlSpot> chartData = [];
  String selectedTimeFilter = 'This Year';
  int totalShownLoans = 0;

  // Category and product chart data
  Map<String, int> categoryData = {};
  Map<String, int> productData = {};
  String categoryTimeFilter = 'This Month';
  String productTimeFilter = 'This Month';

  // User activity metrics
  List<FlSpot> userActivityData = [];
  int totalActiveUsers = 0;
  int newUsersThisMonth = 0;
  String userActivityTimeFilter = 'This Month';

  // Forecast data
  Map<String, List<ForecastPoint>> categoryForecastData = {};
  String forecastTimeFilter = 'Next Month';

  // Time filter options
  final List<String> timeFilters = ['This Month', 'This Year', 'All Time'];

  // Firebase database listeners
  StreamSubscription? _transactionsListener;
  StreamSubscription? _usersListener;
  StreamSubscription? _userStreamSubscription;
  StreamSubscription? _firestoreUsersListener;

  @override
  void initState() {
    super.initState();

    // Initialize charts
    userActivityData = [FlSpot(0, 0), FlSpot(1, 0)];

    // Check different possible database paths for users
    _checkUserDatabasePaths();

    // Initial data load
    _fetchLoanData();
    _fetchCategoryAndProductData();
    _fetchUserActivityData();
    _generateForecastData();

    // Set up real-time listeners
    _setupRealtimeListeners();
    _setupUserListener();

    // Add a delayed second load to ensure we capture any Firebase data
    Future.delayed(Duration(seconds: 1), () {
      _fetchLoanData();
      _fetchCategoryAndProductData();
      _fetchUserActivityData();
      _generateForecastData();
    });
  }

  @override
  void dispose() {
    // Clean up listeners when widget is disposed
    _transactionsListener?.cancel();
    _usersListener?.cancel();
    _userStreamSubscription?.cancel();
    _firestoreUsersListener?.cancel();
    super.dispose();
  }

  // Set up real-time listeners for Firebase data
  void _setupRealtimeListeners() {
    print('REALTIME DEBUG: Setting up Firebase real-time listeners');

    // Listen for transaction changes
    _transactionsListener = _transactionsRef.onValue.listen((event) {
      print('REALTIME DEBUG: Received transaction update from Firebase');
      _fetchLoanData();
      _fetchCategoryAndProductData();
      _generateForecastData();
    });

    // Listen for user changes in Firestore instead of Realtime Database
    _firestoreUsersListener = _usersFirestore.snapshots().listen((snapshot) {
      print('REALTIME DEBUG: 🔔 RECEIVED USER UPDATE FROM FIRESTORE!');
      // Update user metrics when Firestore data changes
      _fetchUserActivityData(forceRefresh: true);
    });

    print('REALTIME DEBUG: Firebase listeners initialized successfully');
  }

  // Check Firestore for user accounts
  Future<void> _checkUserDatabasePaths() async {
    print(
      'DATABASE DEBUG: 🔍 DIAGNOSTIC - Checking Firestore for user accounts...',
    );

    try {
      // Get users from Firestore
      QuerySnapshot userSnapshot = await _usersFirestore.get();

      print(
        'DATABASE DEBUG: ✅ Found ${userSnapshot.docs.length} user documents in Firestore',
      );

      // Check how many peminjam users we have
      int peminjamCount = 0;
      for (var doc in userSnapshot.docs) {
        Map<String, dynamic> userData = doc.data() as Map<String, dynamic>;
        String role = '';

        if (userData.containsKey('role')) {
          role = userData['role']?.toString() ?? '';
        } else if (userData.containsKey('userType')) {
          role = userData['userType']?.toString() ?? '';
        } else if (userData.containsKey('type')) {
          role = userData['type']?.toString() ?? '';
        }

        if (role.toLowerCase() == 'peminjam' ||
            role.toLowerCase() == 'borrower' ||
            role.toLowerCase() == 'user') {
          peminjamCount++;
          print('DATABASE DEBUG: Found peminjam user with ID: ${doc.id}');
        }
      }

      print(
        'DATABASE DEBUG: 🔴 Found $peminjamCount total peminjam users in Firestore',
      );

      // Refresh data immediately
      _fetchUserActivityData();
    } catch (e) {
      print('DATABASE DEBUG: Error checking Firestore for users: $e');
    }

    print('DATABASE DEBUG: ✅ Firestore check complete');
  }

  // Set up dedicated listener for user data changes
  void _setupUserListener() {
    print('USERBASE: Setting up Firestore user listener');

    // Immediately fetch user data once to ensure we have the current state
    _fetchUserActivityData();

    // Listen to changes on the Firestore users collection
    _userStreamSubscription = _usersFirestore.snapshots().listen((snapshot) {
      print('USERBASE: Firestore user data changed, updating dashboard');
      int userCount = snapshot.docs.length;
      print(
        'USER ACTIVITY DEBUG: User listener found $userCount users in Firestore',
      );

      // Update user metrics when Firestore data changes
      _fetchUserActivityData();
    });

    print('USER ACTIVITY DEBUG: ✅ User listener setup complete');
  }

  Future<void> _fetchLoanData() async {
    try {
      // Print debug statement to show we're fetching data
      print('DASHBOARD DEBUG: Fetching loan data from Firebase...');

      // Dump all transaction data for debugging
      DataSnapshot snapshot = await _transactionsRef.get();
      print('DASHBOARD DEBUG: Raw transactions data: ${snapshot.value}');

      // Debug the raw data from Firebase
      print('DASHBOARD DEBUG: Transaction data exists: ${snapshot.exists}');
      if (snapshot.exists) {
        print(
          'DASHBOARD DEBUG: Transaction data type: ${snapshot.value.runtimeType}',
        );
      } else {
        print('DASHBOARD DEBUG: ⚠️ NO TRANSACTION DATA FOUND');
      }

      if (snapshot.exists && snapshot.value != null) {
        // Reset counters
        approvedLoans = 0;
        unapprovedLoans = 0;
        completedLoans = 0;
        rejectedLoans = 0;

        // Handle different possible data structures
        if (snapshot.value is Map) {
          Map<dynamic, dynamic> transactions = Map<dynamic, dynamic>.from(
            snapshot.value as Map,
          );
          print(
            'DASHBOARD DEBUG: Number of transactions: ${transactions.length}',
          );

          // Debug all transactions
          print('DASHBOARD DEBUG: ===== TRANSACTION DATA DUMP =====');
          transactions.forEach((key, value) {
            print('DASHBOARD DEBUG: Transaction ID: $key');
            print('DASHBOARD DEBUG: Transaction data: $value');
          });
          print('DASHBOARD DEBUG: ===== END TRANSACTION DATA DUMP =====');

          transactions.forEach((key, value) {
            try {
              if (value is Map) {
                Map<dynamic, dynamic> transaction = Map<dynamic, dynamic>.from(
                  value,
                );

                // Debug transaction structure
                print(
                  'DASHBOARD DEBUG: Transaction $key fields: ${transaction.keys.join(', ')}',
                );

                // Debug all fields in the transaction
                transaction.forEach((fieldKey, fieldValue) {
                  print(
                    'DASHBOARD DEBUG: Transaction $key - $fieldKey = $fieldValue',
                  );
                });

                // Get status and handle potential int/String variations
                String status = '';
                var rawStatus = transaction['status'];
                if (rawStatus != null) {
                  status = rawStatus.toString().toLowerCase();
                  print('DASHBOARD DEBUG: Transaction $key status: $status');
                }

                // Based on the actual numeric status codes in the transaction data:
                // 1: Approved loans (admin approved a request)
                // 2: Completed loans (transaction has been completed/returned)
                // 0: Pending/unapproved (default when no status or unknown)
                // 3: Rejected loans (admin rejected the request)

                if (status == '1') {
                  approvedLoans++;
                  print(
                    'DASHBOARD DEBUG: ✅ Found approved loan: $key (status=1)',
                  );
                } else if (status == '0' || status == '') {
                  unapprovedLoans++;
                  print(
                    'DASHBOARD DEBUG: ⏳ Found pending loan: $key (status=0 or empty)',
                  );
                } else if (status == '2') {
                  completedLoans++;
                  print(
                    'DASHBOARD DEBUG: 🏁 Found completed loan: $key (status=2)',
                  );
                } else if (status == '3') {
                  rejectedLoans++;
                  print(
                    'DASHBOARD DEBUG: ❌ Found rejected loan: $key (status=3)',
                  );
                } else {
                  print(
                    'DASHBOARD DEBUG: ⚠️ Unknown status: "$status" for transaction: $key',
                  );
                  // Try parsing the status as a number if possible
                  try {
                    int statusCode = int.parse(status);
                    switch (statusCode) {
                      case 1:
                        approvedLoans++;
                        print(
                          'DASHBOARD DEBUG: ✅ Parsed as approved loan (status=1)',
                        );
                        break;
                      case 2:
                        completedLoans++;
                        print(
                          'DASHBOARD DEBUG: 🏁 Parsed as completed loan (status=2)',
                        );
                        break;
                      case 3:
                        rejectedLoans++;
                        print(
                          'DASHBOARD DEBUG: ❌ Parsed as rejected loan (status=3)',
                        );
                        break;
                      default:
                        unapprovedLoans++;
                        print(
                          'DASHBOARD DEBUG: ⏳ Adding as pending (unrecognized status code: $statusCode)',
                        );
                    }
                  } catch (e) {
                    // Not a valid number, defaulting to pending
                    unapprovedLoans++;
                    print(
                      'DASHBOARD DEBUG: ⏳ Adding as pending (could not parse status)',
                    );
                  }
                }
              } else {
                print(
                  'DASHBOARD DEBUG: ⚠️ Transaction value is not a Map: $value',
                );
              }
            } catch (e) {
              print('DASHBOARD DEBUG: ❌ Error processing transaction $key: $e');
            }
          });

          print(
            'DASHBOARD DEBUG: FINAL COUNTS - Approved: $approvedLoans, Unapproved: $unapprovedLoans, Completed: $completedLoans, Rejected: $rejectedLoans',
          );

          _generateChartData(transactions);
        } else {
          print(
            'DASHBOARD DEBUG: ⚠️ Transaction data is not a Map: ${snapshot.value}',
          );
        }

        setState(() {});
      } else {
        print('DASHBOARD DEBUG: ⚠️ No transaction data found or data is null');

        // Reset all counters to zero when no data exists
        approvedLoans = 0;
        unapprovedLoans = 0;
        completedLoans = 0;
        rejectedLoans = 0;

        // Ensure the UI updates with zero counts
        setState(() {});
      }
    } catch (e) {
      print('DASHBOARD DEBUG: ❌ Error fetching loan data: $e');
      print('DASHBOARD DEBUG: Stack trace: ${StackTrace.current}');
      // Ensure the UI updates even with an error
      setState(() {});
    }
  }

  void _generateChartData(Map<dynamic, dynamic> transactions) {
    // Clear existing data
    chartData = [];
    Map<String, int> dateTotals = {};
    totalShownLoans = 0;

    // Get current date for filtering
    DateTime now = DateTime.now();
    DateTime startDate;
    int daysInMonth = DateTime(now.year, now.month + 1, 0).day;

    // Log chart data generation
    print('CHART DEBUG: Generating chart data for filter: $selectedTimeFilter');
    print('CHART DEBUG: Transaction count: ${transactions.length}');

    // Determine start date based on filter
    switch (selectedTimeFilter) {
      case 'This Month':
        startDate = DateTime(now.year, now.month, 1);
        break;
      case 'This Year':
        startDate = DateTime(now.year, 1, 1);
        break;
      case 'All Time':
      default:
        startDate = DateTime(2020, 1, 1); // Arbitrary start date for 'All Time'
        break;
    }

    print('CHART DEBUG: Start date for filter: $startDate');

    // Create mock data for chart testing if needed
    if (transactions.isEmpty) {
      print('CHART DEBUG: No transactions found, creating test data for chart');

      // Add mock data based on the selected filter
      if (selectedTimeFilter == 'This Month') {
        // Create random data points for the current month
        for (int i = 1; i <= 28; i += 3) {
          dateTotals[i.toString()] = i % 5 + 1; // Random value between 1-5
          totalShownLoans += dateTotals[i.toString()] ?? 0;
        }
      } else if (selectedTimeFilter == 'This Year') {
        // Create data for each month
        List<String> months = [
          'Jan',
          'Feb',
          'Mar',
          'Apr',
          'May',
          'Jun',
          'Jul',
          'Aug',
          'Sep',
          'Oct',
          'Nov',
          'Dec',
        ];
        for (int i = 0; i < months.length; i++) {
          dateTotals[months[i]] = (i % 4) + 1;
          totalShownLoans += dateTotals[months[i]] ?? 0;
        }
      } else {
        // Create yearly data
        for (int year = 2023; year <= 2025; year++) {
          for (int month = 1; month <= 12; month += 2) {
            String key = '$year-${month.toString().padLeft(2, '0')}';
            dateTotals[key] = (year - 2020) + (month % 5);
            totalShownLoans += dateTotals[key] ?? 0;
          }
        }
      }
    } else {
      // Process actual transactions
      int processedCount = 0;
      int skippedCount = 0;
      int errorCount = 0;

      transactions.forEach((key, value) {
        try {
          String transactionId = key.toString();

          if (value is! Map) {
            print('CHART DEBUG: Skipping non-map transaction value: $value');
            skippedCount++;
            return;
          }

          Map<dynamic, dynamic> transaction = Map<dynamic, dynamic>.from(value);

          // Get proper date field - using requestDate or updatedAt or stockActionTime
          var rawDate =
              transaction['requestDate'] ??
              transaction['updatedAt'] ??
              transaction['stockActionTime'];
          print(
            'CHART DEBUG: Transaction ID $transactionId - using date: $rawDate',
          );

          if (rawDate == null) {
            print(
              'CHART DEBUG: Transaction ID $transactionId - no usable date field found',
            );
            skippedCount++;
            return;
          }

          String dateStr = rawDate.toString();
          DateTime date;

          try {
            // Try to parse as ISO date string
            date = DateTime.parse(dateStr);
            print('CHART DEBUG: Successfully parsed date as ISO: $date');
          } catch (e) {
            try {
              // If it's a timestamp (in milliseconds)
              if (dateStr.contains('.')) {
                dateStr = dateStr.split('.').first;
              }
              date = DateTime.fromMillisecondsSinceEpoch(int.parse(dateStr));
              print(
                'CHART DEBUG: Successfully parsed date as timestamp: $date',
              );
            } catch (e2) {
              print('CHART DEBUG: Error parsing date: $dateStr - $e2');
              errorCount++;
              return;
            }
          }

          // Skip if before filter start date
          if (date.isBefore(startDate)) {
            print(
              'CHART DEBUG: Skipping date $date - before filter start date $startDate',
            );
            skippedCount++;
            return;
          }

          // Format key based on filter
          String dateKey = '';

          if (selectedTimeFilter == 'This Month') {
            // For This Month, use day of month (1-31)
            dateKey = date.day.toString();
          } else if (selectedTimeFilter == 'This Year') {
            // For This Year, use month (0-11)
            dateKey = DateFormat('MMM').format(date);
          } else {
            // For All Time, use year-month
            dateKey = '${date.year}-${date.month.toString().padLeft(2, '0')}';
          }

          // Increment count
          dateTotals[dateKey] = (dateTotals[dateKey] ?? 0) + 1;
          totalShownLoans++;
          processedCount++;
          print(
            'CHART DEBUG: Added transaction to $dateKey, new count: ${dateTotals[dateKey]}',
          );
        } catch (e) {
          print('CHART DEBUG: Error processing transaction for chart: $e');
          errorCount++;
        }
      });

      print(
        'CHART DEBUG: Processed $processedCount transactions, skipped $skippedCount, errors $errorCount',
      );
    }

    // Log the data totals
    print('CHART DEBUG: Date totals for chart: $dateTotals');
    print('CHART DEBUG: Total shown loans: $totalShownLoans');

    // Generate chart spots based on filter
    if (selectedTimeFilter == 'This Month') {
      // For This Month: Generate spots for each day (1-31)
      for (int day = 1; day <= daysInMonth; day++) {
        String dayKey = day.toString();
        double value = dateTotals[dayKey]?.toDouble() ?? 0;
        chartData.add(FlSpot((day - 1).toDouble(), value));
      }
    } else if (selectedTimeFilter == 'This Year') {
      // For This Year: Generate spots for each month (Jan-Dec)
      for (int month = 0; month < 12; month++) {
        String monthKey = DateFormat(
          'MMM',
        ).format(DateTime(now.year, month + 1));
        double value = dateTotals[monthKey]?.toDouble() ?? 0;
        chartData.add(FlSpot(month.toDouble(), value));
      }
    } else {
      // For All Time: Use the actual data points sorted by date
      List<MapEntry<String, int>> sortedEntries =
          dateTotals.entries.toList()..sort((a, b) => a.key.compareTo(b.key));

      for (int i = 0; i < sortedEntries.length; i++) {
        chartData.add(FlSpot(i.toDouble(), sortedEntries[i].value.toDouble()));
      }
    }

    // Log chart data points
    print('CHART DEBUG: Generated ${chartData.length} chart data points');
    if (chartData.isNotEmpty) {
      print('CHART DEBUG: Sample chart points: ${chartData.take(5).toList()}');
    }

    // Ensure chart has data points
    if (chartData.isEmpty) {
      print('CHART DEBUG: No chart data points generated, adding default data');
      if (selectedTimeFilter == 'This Month') {
        // Add beginning and end of month with 0 values
        chartData = [FlSpot(0, 0), FlSpot(daysInMonth - 1.0, 0)];
      } else {
        // Add beginning and end of year with 0 values
        chartData = [FlSpot(0, 0), FlSpot(11, 0)];
      }
      print('CHART DEBUG: Created default chart data points for empty dataset');
    } else if (chartData.length == 1) {
      // If only one point, add another to create a line
      double x = chartData[0].x;
      chartData.add(FlSpot(x + 1, 0));
      print('CHART DEBUG: Added second point to complete line chart');
    }
  }

  // Fetches user activity data from Firebase
  Future<void> _fetchUserActivityData({bool forceRefresh = false}) async {
    try {
      print('\n===== USER ACTIVITY DIAGNOSTICS START =====');
      print(
        'USER ACTIVITY DEBUG: 🔄 Fetching user activity data from Firestore...',
      );

      // Clear previous data
      userActivityData.clear();

      // Reset counters to 0 - we'll count actual users from Firestore
      totalActiveUsers = 0;
      newUsersThisMonth = 0;

      // Get current date for filtering
      DateTime now = DateTime.now();
      DateTime startDate;
      DateTime monthStart = DateTime(now.year, now.month, 1);
      print('USER ACTIVITY DEBUG: 📆 Current date: $now');
      print('USER ACTIVITY DEBUG: 📆 Month start: $monthStart');

      // Activity tracking by date
      Map<String, int> activityByDate = {};

      // Set start date based on filter
      switch (userActivityTimeFilter) {
        case 'This Month':
          startDate = monthStart;
          break;
        case 'This Year':
          startDate = DateTime(now.year, 1, 1);
          break;
        case 'All Time':
        default:
          startDate = DateTime(2020, 1, 1); // Arbitrary start date
          break;
      }

      print('USER ACTIVITY DEBUG: 📅 Filter start date: $startDate');

      // Get users from Firestore instead of Realtime Database
      print('USER ACTIVITY DEBUG: 🔍 QUERYING FIRESTORE FOR USERS');
      QuerySnapshot userSnapshot = await _usersFirestore.get();

      int totalUsers = userSnapshot.docs.length;
      print(
        'USER ACTIVITY DEBUG: ✓ Found ${userSnapshot.docs.length} TOTAL user documents in Firestore',
      );

      print('\n----- USER ROLE ANALYSIS -----');
      // Count all the different roles in the system
      Map<String, int> roleCount = {};

      if (userSnapshot.docs.isNotEmpty) {
        // We found users, process them

        // IMPORTANT: Make sure counters are reset to zero before counting
        totalActiveUsers = 0;
        newUsersThisMonth = 0;

        // Set to track user IDs we've already counted to prevent double-counting
        Set<String> countedUserIds = {};

        // Process each user document to count peminjam role users
        for (var doc in userSnapshot.docs) {
          try {
            // Convert Firestore document to Map
            Map<String, dynamic> userData = doc.data() as Map<String, dynamic>;
            String userId = doc.id;

            // Skip if we've already counted this user ID
            if (countedUserIds.contains(userId)) {
              print(
                'USER ACTIVITY DEBUG: ⚠️ Skipping duplicate user ID: $userId',
              );
              continue;
            }

            // Add to our tracking set
            countedUserIds.add(userId);

            // Find the role - check all possible field names
            String role = '';
            String roleSource = ''; // Keep track of where we found the role

            if (userData.containsKey('role')) {
              role = userData['role']?.toString() ?? '';
              roleSource = 'role field';
            } else if (userData.containsKey('userType')) {
              role = userData['userType']?.toString() ?? '';
              roleSource = 'userType field';
            } else if (userData.containsKey('type')) {
              role = userData['type']?.toString() ?? '';
              roleSource = 'type field';
            }

            // Count this role in our statistics
            String normalizedRole = role.toLowerCase();
            roleCount[normalizedRole] = (roleCount[normalizedRole] ?? 0) + 1;

            print(
              'USER ACTIVITY DEBUG: User $userId has role "$role" (from $roleSource)',
            );

            // Check if this is a peminjam/borrower account (using normalized role)
            bool isPeminjam =
                normalizedRole == 'peminjam' ||
                normalizedRole == 'borrower' ||
                normalizedRole == 'user';

            if (isPeminjam) {
              // Count as active user
              totalActiveUsers++;
              print(
                'USER ACTIVITY DEBUG: ✅ Counted as peminjam user: $userId (Active count: $totalActiveUsers)',
              );

              // Check if they are a new user this month by examining creation time
              // We'll track which field we found the timestamp in
              Timestamp? createdTimestamp;
              DateTime? createDate;
              String timestampSource = '';

              // Try to get the timestamp from different possible field names
              if (userData.containsKey('createdAt') &&
                  userData['createdAt'] is Timestamp) {
                createdTimestamp = userData['createdAt'] as Timestamp;
                createDate = createdTimestamp.toDate();
                timestampSource = 'createdAt (Timestamp)';
              } else if (userData.containsKey('creationTime') &&
                  userData['creationTime'] is Timestamp) {
                createdTimestamp = userData['creationTime'] as Timestamp;
                createDate = createdTimestamp.toDate();
                timestampSource = 'creationTime (Timestamp)';
              } else if (userData.containsKey('timestamp') &&
                  userData['timestamp'] is Timestamp) {
                createdTimestamp = userData['timestamp'] as Timestamp;
                createDate = createdTimestamp.toDate();
                timestampSource = 'timestamp (Timestamp)';
              } else {
                // Try parsing string timestamps
                var createdAtStr =
                    userData['createdAt'] ??
                    userData['creationTime'] ??
                    userData['timestamp'];
                if (createdAtStr != null) {
                  try {
                    createDate = DateTime.parse(createdAtStr.toString());
                    timestampSource = 'string date field';
                  } catch (e) {
                    print(
                      'USER ACTIVITY DEBUG: ⚠️ Couldn\'t parse date string for $userId: $e',
                    );
                  }
                }
              }

              // If we successfully got a create date
              if (createDate != null) {
                print(
                  'USER ACTIVITY DEBUG: 📅 User $userId created on $createDate (from $timestampSource)',
                );
                // Count as new user this month
                if (createDate.isAfter(monthStart)) {
                  newUsersThisMonth++;
                  print(
                    'USER ACTIVITY DEBUG: 🆕 This is a NEW USER this month (total new: $newUsersThisMonth)',
                  );
                } else {
                  print(
                    'USER ACTIVITY DEBUG: User was created before this month, not counted as new',
                  );
                }

                // Add to activity chart data
                if (createDate.isAfter(startDate)) {
                  // Get the chart key based on filter
                  String dateKey;
                  if (userActivityTimeFilter == 'This Month') {
                    dateKey = createDate.day.toString();
                  } else if (userActivityTimeFilter == 'This Year') {
                    dateKey = DateFormat('MMM').format(createDate);
                  } else {
                    // For all time view, use year-month format
                    dateKey = '${createDate.year}-${createDate.month}';
                  }

                  // Increment count for this date
                  activityByDate[dateKey] = (activityByDate[dateKey] ?? 0) + 1;
                  print(
                    'USER ACTIVITY DEBUG: Added user to chart for date $dateKey',
                  );
                }
              } else {
                print(
                  'USER ACTIVITY DEBUG: ⚠️ Could not determine creation date for user $userId',
                );
              }
            } else {
              print(
                'USER ACTIVITY DEBUG: User $userId has role "$role" - NOT counted as peminjam user',
              );
            }
          } catch (e) {
            print(
              'USER ACTIVITY DEBUG: ❌ Error processing Firestore document: $e',
            );
          }
        }

        // Display role count statistics
        print('\n----- ROLE COUNT SUMMARY -----');
        roleCount.forEach((role, count) {
          print('USER ACTIVITY DEBUG: Role "$role": $count users');
        });

        print('\n----- FINAL COUNTS -----');
        print('USER ACTIVITY DEBUG: 📊 TOTAL users in database: $totalUsers');
        print(
          'USER ACTIVITY DEBUG: 📊 ACTIVE peminjam users: $totalActiveUsers',
        );
        print(
          'USER ACTIVITY DEBUG: 📊 NEW users this month: $newUsersThisMonth',
        );

        // Generate chart data based on time filter
        int daysInMonth = DateTime(now.year, now.month + 1, 0).day;

        // Generate chart data based on filter
        if (userActivityTimeFilter == 'This Month') {
          // For month view: day 1-31
          for (int day = 1; day <= daysInMonth; day++) {
            String dayKey = day.toString();
            double value = activityByDate[dayKey]?.toDouble() ?? 0;
            userActivityData.add(FlSpot(day.toDouble(), value));
          }
        } else if (userActivityTimeFilter == 'This Year') {
          // For year view: Jan-Dec
          for (int month = 0; month < 12; month++) {
            String monthKey = DateFormat(
              'MMM',
            ).format(DateTime(now.year, month + 1));
            double value = activityByDate[monthKey]?.toDouble() ?? 0;
            userActivityData.add(FlSpot(month.toDouble(), value));
          }
        } else {
          // For all time: convert to ordered points
          List<MapEntry<String, int>> sortedEntries =
              activityByDate.entries.toList()
                ..sort((a, b) => a.key.compareTo(b.key));

          for (int i = 0; i < sortedEntries.length; i++) {
            userActivityData.add(
              FlSpot(i.toDouble(), sortedEntries[i].value.toDouble()),
            );
          }
        }
      } else {
        print('USER ACTIVITY DEBUG: ⚠️ No users found in Firestore!');
      }

      // Ensure chart has data points
      if (userActivityData.isEmpty) {
        print(
          'USER ACTIVITY DEBUG: No activity data found, creating default empty chart',
        );
        userActivityData = [FlSpot(0, 0), FlSpot(1, 0)];
      }

      print(
        'USER ACTIVITY DEBUG: Generated ${userActivityData.length} chart data points',
      );

      // Update the UI with real counts
      setState(() {
        print(
          'USER ACTIVITY DEBUG: ✅ UPDATING UI: Active=$totalActiveUsers, New=$newUsersThisMonth',
        );
      });

      print('===== USER ACTIVITY DIAGNOSTICS END =====\n');
    } catch (e) {
      print(
        'USER ACTIVITY DEBUG: ❌ Error fetching user activity from Firestore: $e',
      );
      print('USER ACTIVITY DEBUG: Stack trace: ${StackTrace.current}');

      // When there's an error, we still want to show zeros, not fall back to hardcoded values
      totalActiveUsers = 0;
      newUsersThisMonth = 0;

      if (userActivityData.isEmpty) {
        userActivityData = [FlSpot(0, 0), FlSpot(1, 0)];
      }

      // Let the UI refresh with zeros
      setState(() {
        print(
          'USER ACTIVITY DEBUG: ⚠️ UPDATING UI AFTER ERROR: Active=0, New=0',
        );
      });
    }
  }

  // Generate forecast data based on historical transactions
  Future<void> _generateForecastData() async {
    try {
      print('FORECAST DEBUG: Generating forecast data...');
      DataSnapshot snapshot = await _transactionsRef.get();

      categoryForecastData.clear();

      if (snapshot.exists && snapshot.value != null) {
        if (snapshot.value is Map) {
          Map<dynamic, dynamic> transactions = Map<dynamic, dynamic>.from(
            snapshot.value as Map,
          );
          print(
            'FORECAST DEBUG: Using ${transactions.length} transactions for forecasting',
          );

          // Process transaction data to find categories and their monthly volumes
          Map<String, Map<String, int>> categoryMonthlyVolumes = {};
          DateTime now = DateTime.now();

          transactions.forEach((key, value) {
            try {
              if (value is Map) {
                Map<dynamic, dynamic> transaction = Map<dynamic, dynamic>.from(
                  value,
                );

                // Get date
                var rawDate =
                    transaction['requestDate'] ??
                    transaction['updatedAt'] ??
                    transaction['stockActionTime'];
                if (rawDate != null) {
                  try {
                    DateTime date;
                    String dateStr = rawDate.toString();

                    try {
                      date = DateTime.parse(dateStr);
                    } catch (e) {
                      try {
                        if (dateStr.contains('.')) {
                          dateStr = dateStr.split('.').first;
                        }
                        date = DateTime.fromMillisecondsSinceEpoch(
                          int.parse(dateStr),
                        );
                      } catch (e2) {
                        print('FORECAST DEBUG: Error parsing date: $dateStr');
                        return; // Skip this transaction
                      }
                    }

                    // Only process recent transactions (last 6 months)
                    DateTime cutoffDate = DateTime(now.year, now.month - 6, 1);
                    if (date.isBefore(cutoffDate)) {
                      return; // Skip older transactions
                    }

                    // Get category with enhanced detection
                    String category = '';
                    String itemName = '';

                    // Try direct category fields first
                    if (transaction['category'] != null) {
                      category = transaction['category'].toString();
                      print(
                        'FORECAST DEBUG: Found category in transaction["category"]: $category',
                      );
                    } else if (transaction['itemCategory'] != null) {
                      category = transaction['itemCategory'].toString();
                      print(
                        'FORECAST DEBUG: Found category in transaction["itemCategory"]: $category',
                      );
                    }

                    // Check item/product name for sports keywords
                    if (transaction['itemName'] != null) {
                      itemName =
                          transaction['itemName'].toString().toLowerCase();
                      print('FORECAST DEBUG: Found itemName: $itemName');
                    } else if (transaction['name'] != null) {
                      itemName = transaction['name'].toString().toLowerCase();
                      print(
                        'FORECAST DEBUG: Found transaction["name"]: $itemName',
                      );
                    }

                    // Enhanced detection - look for sport keywords in the item name
                    if (category.isEmpty && itemName.isNotEmpty) {
                      List<String> sportsKeywords = [
                        'soccer',
                        'ball',
                        'sport',
                        'football',
                        'basketball',
                        'baseball',
                        'tennis',
                      ];
                      for (String keyword in sportsKeywords) {
                        if (itemName.contains(keyword)) {
                          category = 'Sports';
                          print(
                            'FORECAST DEBUG: Detected Sports category from keyword "$keyword" in "$itemName"',
                          );
                          break;
                        }
                      }
                    }

                    // Look in items collection if category still not found
                    if (category.isEmpty && transaction['items'] is Map) {
                      Map<dynamic, dynamic> items = Map<dynamic, dynamic>.from(
                        transaction['items'] as Map,
                      );
                      print(
                        'FORECAST DEBUG: Checking ${items.length} items for category',
                      );

                      for (var itemId in items.keys) {
                        var itemData = items[itemId];
                        if (itemData is Map) {
                          Map<dynamic, dynamic> item =
                              Map<dynamic, dynamic>.from(itemData);

                          // Try direct category in item
                          if (item['category'] != null) {
                            category = item['category'].toString();
                            print(
                              'FORECAST DEBUG: Found category in item[$itemId]["category"]: $category',
                            );
                            break;
                          }

                          // Check item name for sports keywords
                          String itemName = '';
                          if (item['name'] != null) {
                            itemName = item['name'].toString().toLowerCase();
                            print(
                              'FORECAST DEBUG: Found item[$itemId]["name"]: $itemName',
                            );

                            // Look for sports keywords
                            List<String> sportsKeywords = [
                              'soccer',
                              'ball',
                              'sport',
                              'football',
                              'basketball',
                              'baseball',
                              'tennis',
                            ];
                            for (String keyword in sportsKeywords) {
                              if (itemName.contains(keyword)) {
                                category = 'Sports';
                                print(
                                  'FORECAST DEBUG: Detected Sports category from keyword "$keyword" in item name "$itemName"',
                                );
                                break;
                              }
                            }

                            if (category.isNotEmpty) break;
                          }
                        }
                      }
                    }

                    // Default to Uncategorized if still not found
                    if (category.isEmpty) {
                      category = 'Uncategorized';
                      print(
                        'FORECAST DEBUG: No category found, using "Uncategorized"',
                      );
                    } else {
                      print('FORECAST DEBUG: Using category: "$category"');
                    }

                    // Add to category monthly volumes
                    String monthKey =
                        '${date.year}-${date.month.toString().padLeft(2, '0')}';
                    if (!categoryMonthlyVolumes.containsKey(category)) {
                      categoryMonthlyVolumes[category] = {};
                    }
                    categoryMonthlyVolumes[category]![monthKey] =
                        (categoryMonthlyVolumes[category]![monthKey] ?? 0) + 1;
                  } catch (e) {
                    print(
                      'FORECAST DEBUG: Error processing transaction date: $e',
                    );
                  }
                }
              }
            } catch (e) {
              print(
                'FORECAST DEBUG: Error processing transaction for forecast: $e',
              );
            }
          });

          print(
            'FORECAST DEBUG: Processed ${categoryMonthlyVolumes.length} categories for forecasting',
          );

          // Create forecasts for each category
          DateTime forecastStart = DateTime(
            now.year,
            now.month + 1,
            1,
          ); // Start of next month

          // Process each category for forecasting
          categoryMonthlyVolumes.forEach((category, monthlyData) {
            print(
              'FORECAST DEBUG: Processing category "$category" with ${monthlyData.length} data points',
            );

            // Sort monthly data by date
            List<MapEntry<String, int>> sortedData =
                monthlyData.entries.toList()
                  ..sort((a, b) => a.key.compareTo(b.key));

            // Modified algorithm to work with limited data
            List<int> recentValues = [];
            int dataPoints = sortedData.length;

            for (int i = 0; i < dataPoints; i++) {
              recentValues.add(sortedData[i].value);
              print(
                'FORECAST DEBUG: Month ${sortedData[i].key} has ${sortedData[i].value} transactions',
              );
            }

            // Calculate average monthly growth based on available data
            double avgChange = 0;
            if (recentValues.length > 1) {
              for (int i = 1; i < recentValues.length; i++) {
                avgChange += (recentValues[i] - recentValues[i - 1]);
              }
              avgChange /= (recentValues.length - 1);
              print(
                'FORECAST DEBUG: Calculated average monthly change: $avgChange',
              );
            } else {
              // For categories with only one data point, assume small positive growth
              avgChange = recentValues.first * 0.1; // 10% growth
              print(
                'FORECAST DEBUG: Using default growth rate (10%) for limited data: $avgChange',
              );
            }

            // Generate forecast for next 3 months
            List<ForecastPoint> forecast = [];
            // Use the last known value or the only value we have
            double baseValue = recentValues.last.toDouble();
            print(
              'FORECAST DEBUG: Starting forecast from base value: $baseValue',
            );

            for (int i = 0; i < 3; i++) {
              DateTime forecastDate = DateTime(
                forecastStart.year,
                forecastStart.month + i,
                1,
              );
              baseValue += avgChange;
              // Ensure forecast value is not negative
              double forecastValue = baseValue < 0 ? 0 : baseValue;

              String monthLabel = DateFormat('MMM yyyy').format(forecastDate);
              forecast.add(
                ForecastPoint(
                  date: forecastDate,
                  value: forecastValue,
                  label: monthLabel,
                ),
              );
              print(
                'FORECAST DEBUG: Forecasted ${forecastValue.toStringAsFixed(1)} for $category in $monthLabel',
              );
            }

            categoryForecastData[category] = forecast;
            print(
              'FORECAST DEBUG: Generated forecast for $category: ${forecast.length} points',
            );
          });

          print(
            'FORECAST DEBUG: Generated forecasts for ${categoryForecastData.length} categories',
          );

          // If no forecasts were generated, create sample data
          if (categoryForecastData.isEmpty) {
            print(
              'FORECAST DEBUG: No forecasts were generated, using sample data',
            );
            _createSampleForecastData();
          }
        } else {
          print('FORECAST DEBUG: Transaction data is not a Map');
          _createSampleForecastData();
        }
      } else {
        print('FORECAST DEBUG: No transaction data found for forecasting');
        _createSampleForecastData();
      }

      setState(() {});
    } catch (e) {
      print('FORECAST DEBUG: Error generating forecast data: $e');
      print('FORECAST DEBUG: Stack trace: ${StackTrace.current}');
      _createSampleForecastData();
      setState(() {});
    }
  }

  // Create sample forecast data for UI testing
  void _createSampleForecastData() {
    print('FORECAST DEBUG: Creating sample forecast data');
    DateTime now = DateTime.now();
    DateTime forecastStart = DateTime(now.year, now.month + 1, 1);

    // Sample categories
    List<String> sampleCategories = ['Electronics', 'Books', 'Lab Equipment'];

    for (String category in sampleCategories) {
      List<ForecastPoint> forecast = [];

      for (int i = 0; i < 3; i++) {
        DateTime forecastDate = DateTime(
          forecastStart.year,
          forecastStart.month + i,
          1,
        );
        double value =
            5 + i * 2 + (category.hashCode % 5); // Create some variation

        String monthLabel = DateFormat('MMM yyyy').format(forecastDate);
        forecast.add(
          ForecastPoint(date: forecastDate, value: value, label: monthLabel),
        );
      }

      categoryForecastData[category] = forecast;
    }
  }

  // Build user activity chart
  Widget _buildUserActivityChart() {
    double maxY = 10.0; // Default
    double yInterval = 2.0;

    if (userActivityData.isNotEmpty) {
      // Find max Y value
      double maxDataY = 0.0;
      for (var spot in userActivityData) {
        maxDataY = maxDataY < spot.y ? spot.y : maxDataY;
      }

      // Calculate appropriate max Y and interval
      if (maxDataY > 0) {
        maxY = (maxDataY * 1.2).ceilToDouble(); // Add 20% headroom
        if (maxY <= 5) {
          yInterval = 1.0;
        } else if (maxY <= 20) {
          yInterval = 5.0;
        } else {
          yInterval = 10.0;
        }
      }
    }

    // Set up bottom titles based on filter
    Widget Function(double, TitleMeta) bottomTitleBuilder;
    double bottomInterval;

    if (userActivityTimeFilter == 'This Month') {
      // For month view, show dates like 1, 5, 10, 15, 20, 25, 30
      bottomInterval = 5;
      bottomTitleBuilder = (value, meta) {
        if (value % 5 == 0 || value == 0) {
          final day = value.toInt() + 1;
          return Padding(
            padding: const EdgeInsets.only(top: 8.0),
            child: Text('$day', style: const TextStyle(fontSize: 10)),
          );
        }
        return const SizedBox.shrink();
      };
    } else if (userActivityTimeFilter == 'This Year') {
      // For year view, show month abbreviations
      bottomInterval = 1;
      final labels = [
        'J',
        'F',
        'M',
        'A',
        'M',
        'J',
        'J',
        'A',
        'S',
        'O',
        'N',
        'D',
      ];
      bottomTitleBuilder = (value, meta) {
        final index = value.toInt();
        if (index >= 0 && index < labels.length) {
          return Padding(
            padding: const EdgeInsets.only(top: 8.0),
            child: Text(labels[index], style: const TextStyle(fontSize: 10)),
          );
        }
        return const SizedBox.shrink();
      };
    } else {
      // For all time view
      bottomInterval = 1;
      bottomTitleBuilder = (value, meta) {
        if (value.toInt() == value) {
          return Padding(
            padding: const EdgeInsets.only(top: 8.0),
            child: Text(
              value.toInt().toString(),
              style: const TextStyle(fontSize: 10),
            ),
          );
        }
        return const SizedBox.shrink();
      };
    }

    return LineChart(
      LineChartData(
        gridData: FlGridData(
          show: true,
          drawVerticalLine: true,
          horizontalInterval: yInterval,
          verticalInterval: bottomInterval,
        ),
        titlesData: FlTitlesData(
          show: true,
          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: bottomInterval,
              getTitlesWidget: bottomTitleBuilder,
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: yInterval,
              getTitlesWidget: (value, meta) {
                if (value % yInterval == 0) {
                  return Text(
                    value.toInt().toString(),
                    style: const TextStyle(fontSize: 10),
                  );
                }
                return const SizedBox.shrink();
              },
              reservedSize: 35,
            ),
          ),
        ),
        borderData: FlBorderData(
          show: true,
          border: Border.all(color: const Color(0xFFEEEEEE), width: 1),
        ),
        minX: 0,
        maxX:
            userActivityData.isNotEmpty
                ? userActivityData
                    .map((spot) => spot.x)
                    .reduce((a, b) => a > b ? a : b)
                : 1,
        minY: 0,
        maxY: maxY,
        lineBarsData: [
          LineChartBarData(
            spots: userActivityData,
            isCurved: true,
            color: const Color(0xFF1976D2),
            barWidth: 3,
            isStrokeCapRound: true,
            dotData: FlDotData(show: true),
            belowBarData: BarAreaData(
              show: true,
              color: const Color(0xFF1976D2).withOpacity(0.1),
            ),
          ),
        ],
      ),
    );
  }

  // Build forecast section
  Widget _buildForecastSection() {
    if (categoryForecastData.isEmpty) {
      return Center(child: Text('No forecast data available'));
    }

    // Forecast color by trend (green for growth)
    Color getForecastColor(List<ForecastPoint> forecast) {
      if (forecast.length < 2) return Colors.grey;
      double firstValue = forecast.first.value;
      double lastValue = forecast.last.value;
      return lastValue >= firstValue ? const Color(0xFF4CAF50) : Colors.grey;
    }

    // Build cards for each category forecast
    List<Widget> forecastCards = [];

    categoryForecastData.forEach((category, forecast) {
      forecastCards.add(
        Container(
          margin: const EdgeInsets.only(bottom: 0),
          child: Card(
            elevation: 0,
            color: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(4),
            ),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        category,
                        style: const TextStyle(
                          fontSize: 16,
                          color: Colors.black,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Icon(
                        Icons.trending_up,
                        size: 16,
                        color: const Color(0xFF4CAF50),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      ...forecast.map(
                        (point) => Expanded(
                          child: Column(
                            children: [
                              Text(
                                point.value.toStringAsFixed(1),
                                style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w600,
                                  color:
                                      point == forecast.last
                                          ? const Color(0xFF4CAF50)
                                          : const Color(0xFF374151),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                point.label,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Color(0xFF6B7280),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    });

    return Column(children: forecastCards);
  }

  @override
  Widget build(BuildContext context) {
    return AdminScaffold(
      title: 'Dashboard',
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // First row - Approved and Unapproved Loans
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2.0),
              child: Row(
                children: [
                  Expanded(
                    child: _buildStatCard(
                      'Approved Loans',
                      approvedLoans.toString(),
                      Icons.check_circle_rounded,
                      const Color(0xFF4BB543),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildStatCard(
                      'Unapproved Loans',
                      unapprovedLoans.toString(),
                      Icons.access_time_rounded,
                      const Color(0xFFF4D160),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),

            // Second row - Completed and Rejected Loans
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2.0),
              child: Row(
                children: [
                  Expanded(
                    child: _buildStatCard(
                      'Completed Loans',
                      completedLoans.toString(),
                      Icons.play_arrow_rounded,
                      const Color(0xFF26C6DA),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildStatCard(
                      'Rejected Loans',
                      rejectedLoans.toString(),
                      Icons.close_rounded,
                      const Color(0xFFFF5252),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Loans chart section
            Card(
              elevation: 0,
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(4),
              ),
              child: Stack(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Total Loans',
                          style: TextStyle(
                            fontSize: 17,
                            color: Colors.black,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '$totalShownLoans Loans',
                          style: TextStyle(
                            fontSize: 15,
                            color: Colors.black,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Container(
                          height: 250,
                          width: double.infinity,
                          alignment: Alignment.centerLeft,
                          transform: Matrix4.translationValues(-14.0, 0.0, 0.0),
                          child: _buildLineChart(),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    top: 16,
                    right: 16,
                    child: _buildFilterDropdown(selectedTimeFilter, (newValue) {
                      setState(() {
                        selectedTimeFilter = newValue!;
                      });
                      _fetchLoanData();
                    }),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // Top Category chart section
            Card(
              elevation: 0,
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(4),
              ),
              child: Stack(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Top Category',
                          style: TextStyle(
                            fontSize: 17,
                            color: Colors.black,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 30),
                        Container(height: 220, child: _buildCategoryPieChart()),
                        const SizedBox(height: 16),
                        _buildCategoryLegend(),
                      ],
                    ),
                  ),
                  Positioned(
                    top: 16,
                    right: 16,
                    child: _buildFilterDropdown(categoryTimeFilter, (newValue) {
                      setState(() {
                        categoryTimeFilter = newValue!;
                      });
                      _fetchCategoryAndProductData();
                    }),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // Top Product chart section
            Card(
              elevation: 0,
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(4),
              ),
              child: Stack(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Top Product',
                          style: TextStyle(
                            fontSize: 17,
                            color: Colors.black,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 30),
                        Container(height: 220, child: _buildProductPieChart()),
                        const SizedBox(height: 16),
                        _buildProductLegend(),
                      ],
                    ),
                  ),
                  Positioned(
                    top: 16,
                    right: 16,
                    child: _buildFilterDropdown(productTimeFilter, (newValue) {
                      setState(() {
                        productTimeFilter = newValue!;
                      });
                      _fetchCategoryAndProductData();
                    }),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // User Activity Section
            Card(
              elevation: 0,
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(4),
              ),
              child: Stack(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'User Activity',
                          style: TextStyle(
                            fontSize: 17,
                            color: Colors.black,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Row(
                          children: [
                            Expanded(
                              child: _buildStatCard(
                                'Active Users',
                                totalActiveUsers.toString(),
                                Icons.person,
                                Colors.blue,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: _buildStatCard(
                                'New Users',
                                newUsersThisMonth.toString(),
                                Icons.person_add,
                                Colors.green,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        Container(
                          height: 220,
                          child: _buildUserActivityChart(),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    top: 16,
                    right: 16,
                    child: _buildFilterDropdown(userActivityTimeFilter, (
                      newValue,
                    ) {
                      setState(() {
                        userActivityTimeFilter = newValue!;
                      });
                      _fetchUserActivityData();
                    }),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // Forecast Section
            Card(
              elevation: 0,
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(4),
              ),
              child: Stack(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Demand Forecast',
                          style: TextStyle(
                            fontSize: 17,
                            color: Colors.black,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 26),
                        Text(
                          'Predicted category demand based on historical transactions',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[600],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Flexible(
                          child: SingleChildScrollView(
                            child: _buildForecastSection(),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    top: 16,
                    right: 16,
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border.all(
                          color: Colors.grey.shade300,
                          width: 1,
                        ),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        forecastTimeFilter,
                        style: TextStyle(fontSize: 14),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  // Helper method to determine the correct asset path based on loan type
  String _getIconAssetPath(String title) {
    if (title.contains('Approved')) {
      return 'assets/images/dash_approved.png';
    } else if (title.contains('Unapproved')) {
      return 'assets/images/dash_unapproved.png';
    } else if (title.contains('Completed')) {
      return 'assets/images/dash_completed.png';
    } else if (title.contains('Rejected')) {
      return 'assets/images/dash_rejected.png';
    }
    // Fallback to a default icon
    return 'assets/images/dash_approved.png';
  }

  Widget _buildStatCard(
    String title,
    String value,
    IconData icon,
    Color iconColor,
  ) {
    return GestureDetector(
      onTap: () {
        if (title == 'Approved Loans') {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder:
                  (context) =>
                      const AdminLoansActivityScreen(initialTab: 'Ongoing'),
            ),
          );
        } else if (title == 'Unapproved Loans') {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const AdminLoansRequestedScreen(),
            ),
          );
        } else if (title == 'Completed Loans') {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder:
                  (context) =>
                      const AdminLoansActivityScreen(initialTab: 'Completed'),
            ),
          );
        } else if (title == 'Rejected Loans') {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder:
                  (context) =>
                      const AdminLoansActivityScreen(initialTab: 'Rejected'),
            ),
          );
        }
      },
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF6E6E6E),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const Spacer(),
                SizedBox(
                  width: 22,
                  height: 22,
                  child: Image.asset(
                    _getIconAssetPath(title),
                    fit: BoxFit.contain,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              value,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: Color(0xFF232323),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterDropdown(
    String currentValue,
    Function(String?) onChanged,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.grey.shade300, width: 1),
        borderRadius: BorderRadius.circular(4),
      ),
      child: DropdownButton<String>(
        value: currentValue,
        icon: Padding(
          padding: const EdgeInsets.only(left: 0),
          child: const Icon(
            Icons.keyboard_arrow_down,
            size: 22,
            color: Colors.black54,
          ),
        ),
        elevation: 0,
        underline: Container(height: 0),
        isDense: true,
        onChanged: onChanged,
        items:
            timeFilters.map<DropdownMenuItem<String>>((String value) {
              return DropdownMenuItem<String>(
                value: value,
                child: Text(
                  value,
                  style: const TextStyle(
                    fontSize: 14,
                    color: Colors.black87,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              );
            }).toList(),
      ),
    );
  }

  Widget _buildLineChart() {
    // Determine chart configuration based on filter
    double maxY = 60.0; // Default
    double yInterval = 20.0;

    if (chartData.isNotEmpty) {
      // Find the max Y value in the chart data
      double maxDataY = 0.0;
      for (var spot in chartData) {
        maxDataY = maxDataY < spot.y ? spot.y : maxDataY;
      }

      // Calculate appropriate max Y and interval
      if (maxDataY > 0) {
        maxY = (maxDataY * 1.2).ceilToDouble(); // Add 20% headroom
        if (maxY <= 10) {
          yInterval = 2.0;
        } else if (maxY <= 30) {
          yInterval = 5.0;
        } else if (maxY <= 100) {
          yInterval = 20.0;
        } else {
          yInterval = 50.0;
        }
      }
    }

    // Set up bottom titles based on filter
    Widget Function(double, TitleMeta) bottomTitleBuilder;
    double bottomInterval;

    if (selectedTimeFilter == 'This Month') {
      // For month view, show dates with better spacing
      bottomInterval = 5;
      bottomTitleBuilder = (value, meta) {
        if (value % 5 == 0 || value == 1) {
          final day = value.toInt();
          return Padding(
            padding: const EdgeInsets.only(top: 10.0),
            child: Text(
              day.toString(),
              style: const TextStyle(
                fontSize: 12,
                color: Color(0xFF757575),
                fontWeight: FontWeight.w500,
              ),
            ),
          );
        }
        return const SizedBox.shrink();
      };
    } else if (selectedTimeFilter == 'This Year') {
      // For year view, show month abbreviations with full three letters
      bottomInterval = 1;
      final labels = [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'Mai',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec',
      ];
      bottomTitleBuilder = (value, meta) {
        final index = value.toInt();
        if (index >= 0 && index < labels.length) {
          return Padding(
            padding: const EdgeInsets.only(top: 10.0),
            child: Text(
              labels[index],
              style: const TextStyle(
                fontSize: 11,
                color: Color(0xFF757575),
                fontWeight: FontWeight.w500,
              ),
            ),
          );
        }
        return const SizedBox.shrink();
      };
    } else {
      // For all time view - improved styling
      bottomInterval = 1;
      bottomTitleBuilder = (value, meta) {
        if (value.toInt() == value) {
          return Padding(
            padding: const EdgeInsets.only(top: 10.0),
            child: Text(
              value.toInt().toString(),
              style: const TextStyle(
                fontSize: 12,
                color: Color(0xFF757575),
                fontWeight: FontWeight.w500,
              ),
            ),
          );
        }
        return const SizedBox.shrink();
      };
    }

    return LineChart(
      LineChartData(
        gridData: FlGridData(
          show: true,
          drawVerticalLine: true,
          horizontalInterval: yInterval,
          verticalInterval: 1,
          getDrawingHorizontalLine: (value) {
            return FlLine(color: const Color(0xFFEEEEEE), strokeWidth: 1);
          },
          getDrawingVerticalLine: (value) {
            return FlLine(color: const Color(0xFFEEEEEE), strokeWidth: 1);
          },
        ),
        titlesData: FlTitlesData(
          show: true,
          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 30,
              interval: bottomInterval,
              getTitlesWidget: bottomTitleBuilder,
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: yInterval,
              reservedSize: 40,
              getTitlesWidget: (value, meta) {
                if (value % yInterval == 0) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8.0),
                    child: Text(
                      value.toInt().toString(),
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF757575),
                        fontWeight: FontWeight.w500,
                      ),
                      textAlign: TextAlign.right,
                    ),
                  );
                }
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
        borderData: FlBorderData(show: false),
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            tooltipBgColor: Colors.blueGrey.shade800,
            tooltipRoundedRadius: 8,
          ),
        ),
        // Set chart bounds with extra padding
        minX: 0,
        maxX:
            chartData.isNotEmpty
                ? chartData
                    .map((spot) => spot.x)
                    .reduce((a, b) => a > b ? a : b)
                : 1,
        minY: -20, // Adding negative space at the bottom as shown in the image
        maxY: maxY,
        lineBarsData: [
          LineChartBarData(
            spots: chartData,
            isCurved: true,
            curveSmoothness: 0.4,
            color: const Color(0xFF1976D2),
            barWidth: 3,
            isStrokeCapRound: true,
            dotData: FlDotData(
              show: true,
              getDotPainter:
                  (spot, percent, barData, index) => FlDotCirclePainter(
                    radius: 5,
                    color: const Color(0xFF1976D2),
                    strokeWidth: 2,
                    strokeColor: Colors.white,
                  ),
            ),
            belowBarData: BarAreaData(
              show: true,
              color: const Color(0xFF1976D2).withOpacity(0.1),
            ),
          ),
        ],
      ),
    );
  }

  // Method to fetch category and product data from transactions
  Future<void> _fetchCategoryAndProductData() async {
    try {
      print(
        'CATEGORY DEBUG: Fetching category and product data from Firebase...',
      );
      DataSnapshot snapshot = await _transactionsRef.get();

      // Reset data
      categoryData.clear();
      productData.clear();

      if (snapshot.exists && snapshot.value != null) {
        print('CATEGORY DEBUG: Transaction data exists, processing...');

        if (snapshot.value is Map) {
          Map<dynamic, dynamic> transactions = Map<dynamic, dynamic>.from(
            snapshot.value as Map,
          );
          print(
            'CATEGORY DEBUG: Processing ${transactions.length} transactions for category data',
          );

          // Filter by date if needed
          DateTime now = DateTime.now();
          DateTime startDate;

          // Set start date for category filter
          switch (categoryTimeFilter) {
            case 'This Month':
              startDate = DateTime(now.year, now.month, 1);
              break;
            case 'This Year':
              startDate = DateTime(now.year, 1, 1);
              break;
            case 'All Time':
            default:
              startDate = DateTime(
                2020,
                1,
                1,
              ); // Arbitrary start date for 'All Time'
              break;
          }

          print('CATEGORY DEBUG: Using filter start date: $startDate');
          int processedCount = 0;
          int skippedCount = 0;

          transactions.forEach((key, value) {
            try {
              if (value is Map) {
                Map<dynamic, dynamic> transaction = Map<dynamic, dynamic>.from(
                  value,
                );

                // Get date for filtering
                var rawDate =
                    transaction['requestDate'] ??
                    transaction['updatedAt'] ??
                    transaction['stockActionTime'];
                bool includeInChart = true;

                if (rawDate != null) {
                  try {
                    DateTime date;
                    String dateStr = rawDate.toString();

                    try {
                      // Try to parse as ISO date string
                      date = DateTime.parse(dateStr);
                    } catch (e) {
                      try {
                        // If it's a timestamp (in milliseconds)
                        if (dateStr.contains('.')) {
                          dateStr = dateStr.split('.').first;
                        }
                        date = DateTime.fromMillisecondsSinceEpoch(
                          int.parse(dateStr),
                        );
                      } catch (e2) {
                        print(
                          'CATEGORY DEBUG: Error parsing date: $dateStr - $e2',
                        );
                        // Include by default if date can't be parsed
                        date = DateTime.now();
                      }
                    }

                    // Skip if before filter start date
                    if (date.isBefore(startDate)) {
                      includeInChart = false;
                      skippedCount++;
                    }
                  } catch (e) {
                    // Date parsing error, include by default
                    print(
                      'CATEGORY DEBUG: Date parsing error for transaction $key, including by default',
                    );
                  }
                }

                if (includeInChart) {
                  processedCount++;

                  // Process transaction for category data
                  String category = '';
                  if (transaction['category'] != null) {
                    category = transaction['category'].toString();
                    categoryData[category] = (categoryData[category] ?? 0) + 1;
                    print(
                      'CATEGORY DEBUG: Found category: "$category" in transaction $key',
                    );
                  } else if (transaction['itemCategory'] != null) {
                    category = transaction['itemCategory'].toString();
                    categoryData[category] = (categoryData[category] ?? 0) + 1;
                    print(
                      'CATEGORY DEBUG: Found itemCategory: "$category" in transaction $key',
                    );
                  }

                  // Process item/product data
                  if (transaction['itemName'] != null) {
                    String productName = transaction['itemName'].toString();
                    productData[productName] =
                        (productData[productName] ?? 0) + 1;
                    print(
                      'CATEGORY DEBUG: Found product: "$productName" in transaction $key',
                    );
                  }

                  // Also look in 'items' field if it exists
                  if (transaction['items'] is Map) {
                    Map<dynamic, dynamic> items = Map<dynamic, dynamic>.from(
                      transaction['items'] as Map,
                    );
                    print(
                      'CATEGORY DEBUG: Transaction $key has ${items.length} items',
                    );

                    items.forEach((itemId, itemData) {
                      if (itemData is Map) {
                        Map<dynamic, dynamic> item = Map<dynamic, dynamic>.from(
                          itemData,
                        );

                        // Get product name
                        if (item['name'] != null) {
                          String productName = item['name'].toString();
                          productData[productName] =
                              (productData[productName] ?? 0) + 1;
                          print(
                            'CATEGORY DEBUG: Found product name: "$productName" in items',
                          );
                        }

                        // Also get category if it exists in the item
                        if (item['category'] != null && category.isEmpty) {
                          category = item['category'].toString();
                          categoryData[category] =
                              (categoryData[category] ?? 0) + 1;
                          print(
                            'CATEGORY DEBUG: Found category: "$category" in item',
                          );
                        }
                      }
                    });
                  }

                  // If no category was found, add to 'Uncategorized'
                  if (category.isEmpty) {
                    String uncategorized = 'Uncategorized';
                    categoryData[uncategorized] =
                        (categoryData[uncategorized] ?? 0) + 1;
                    print(
                      'CATEGORY DEBUG: No category found, adding to "Uncategorized"',
                    );
                  }
                }
              }
            } catch (e) {
              print(
                'CATEGORY DEBUG: Error processing transaction $key for category data: $e',
              );
            }
          });

          print(
            'CATEGORY DEBUG: Processed $processedCount transactions, skipped $skippedCount',
          );
          print(
            'CATEGORY DEBUG: Found ${categoryData.length} categories: ${categoryData.keys.join(', ')}',
          );
          print(
            'CATEGORY DEBUG: Found ${productData.length} products: ${productData.keys.join(', ')}',
          );

          // If no data was found, create sample data
          if (categoryData.isEmpty) {
            print(
              'CATEGORY DEBUG: No category data found, creating sample data',
            );
            categoryData = {'Uncategorized': 5, 'Sample Category': 3};
          }

          if (productData.isEmpty) {
            print(
              'CATEGORY DEBUG: No product data found, creating sample data',
            );
            productData = {'Sample Product': 5, 'Unknown Item': 3};
          }

          // Limit to top 5 categories and top 6 products
          categoryData = _getTopItems(categoryData, limit: 5);
          productData = _getTopItems(productData, limit: 6);
        } else {
          print(
            'CATEGORY DEBUG: Transaction data is not a Map: ${snapshot.value}',
          );
        }
      } else {
        print('CATEGORY DEBUG: No transaction data found in Firebase');
        // Create sample data if nothing was found
        categoryData = {'No Data': 1};
        productData = {'No Data': 1};
      }

      setState(() {});
    } catch (e) {
      print('CATEGORY DEBUG: Error fetching category data: $e');
      print('CATEGORY DEBUG: Stack trace: ${StackTrace.current}');
      // Create empty data
      categoryData = {'Error': 1};
      productData = {'Error': 1};
      setState(() {});
    }
  }

  // Helper to get top items from a map
  Map<String, int> _getTopItems(Map<String, int> data, {int limit = 5}) {
    // Sort entries by value in descending order
    List<MapEntry<String, int>> sortedEntries =
        data.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

    // Take only top N items based on the limit parameter
    final topEntries = sortedEntries.take(limit).toList();

    // Convert back to Map
    return Map.fromEntries(topEntries);
  }

  // Category pie chart
  Widget _buildCategoryPieChart() {
    if (categoryData.isEmpty) {
      return Center(child: Text('No category data available'));
    }

    // Define colors for sections - matching the screenshot
    List<Color> sectionColors = [
      Color(0xFF30C6D5), // Teal
      Color(0xFFB974F2), // Purple
      Color(0xFFFF6B93), // Pink
      Color(0xFFFFA04E), // Orange
      Color(0xFFFFD166), // Yellow
    ];

    // Calculate total for percentage calculation
    final int totalItems = categoryData.values.reduce((a, b) => a + b);

    // Create pie chart sections
    List<PieChartSectionData> sections = [];
    int colorIndex = 0;

    categoryData.forEach((category, count) {
      // Calculate percentage for display
      double percentage = 100.0 * count / totalItems;

      sections.add(
        PieChartSectionData(
          color: sectionColors[colorIndex % sectionColors.length],
          value: count.toDouble(),
          title: '', // Remove percentage from title
          radius: 60,
          titleStyle: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
          badgeWidget: Text(
            '${percentage.toStringAsFixed(0)}%',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
          badgePositionPercentageOffset:
              0.5, // Changed from 0.8 to 0.5 to center the badge
        ),
      );

      colorIndex++;
    });

    return PieChart(
      PieChartData(
        sections: sections,
        centerSpaceRadius: 40,
        sectionsSpace: 0,
        pieTouchData: PieTouchData(
          touchCallback: (FlTouchEvent event, pieTouchResponse) {},
        ),
      ),
    );
  }

  // Product pie chart
  Widget _buildProductPieChart() {
    if (productData.isEmpty) {
      return Center(child: Text('No product data available'));
    }

    // Define colors for sections - matching the screenshot
    List<Color> sectionColors = [
      Color(0xFF30C6D5), // Teal
      Color(0xFFB974F2), // Purple
      Color(0xFFFF6B93), // Pink
      Color(0xFFFFA04E), // Orange
      Color(0xFFFFD166), // Yellow
      Color(0xFF81C784), // Green
    ];

    // Calculate total for percentage calculation
    final int totalItems = productData.values.reduce((a, b) => a + b);

    // Create pie chart sections
    List<PieChartSectionData> sections = [];
    int colorIndex = 0;

    productData.forEach((product, count) {
      // Calculate percentage for display
      double percentage = 100.0 * count / totalItems;

      sections.add(
        PieChartSectionData(
          color: sectionColors[colorIndex % sectionColors.length],
          value: count.toDouble(),
          title: '', // Remove percentage from title
          radius: 60,
          titleStyle: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
          badgeWidget: Text(
            '${percentage.toStringAsFixed(0)}%',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
          badgePositionPercentageOffset:
              0.5, // Changed from 0.8 to 0.5 to center the badge
        ),
      );

      colorIndex++;
    });

    return PieChart(
      PieChartData(
        sections: sections,
        centerSpaceRadius: 40,
        sectionsSpace: 0,
        pieTouchData: PieTouchData(
          touchCallback: (FlTouchEvent event, pieTouchResponse) {},
        ),
      ),
    );
  }

  // Category legend with colored circles
  Widget _buildCategoryLegend() {
    if (categoryData.isEmpty) {
      return SizedBox.shrink();
    }

    List<Color> sectionColors = [
      Color(0xFF30C6D5), // Teal
      Color(0xFFB974F2), // Purple
      Color(0xFFFF6B93), // Pink
      Color(0xFFFFA04E), // Orange
      Color(0xFFFFD166), // Yellow
    ];

    // Create rows with 2 legend items per row
    List<Widget> rows = [];
    List<Widget> currentRow = [];
    int colorIndex = 0;

    categoryData.forEach((category, count) {
      Widget legendItem = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.circle,
            color: sectionColors[colorIndex % sectionColors.length],
            size: 12,
          ),
          SizedBox(width: 8),
          Text(category, style: TextStyle(fontSize: 14)),
        ],
      );

      currentRow.add(Expanded(child: legendItem));

      if (currentRow.length == 2 || colorIndex == categoryData.length - 1) {
        // If we have 2 items or this is the last item, add the row
        if (currentRow.length == 1) {
          // Add an empty expanded widget to maintain alignment
          currentRow.add(Expanded(child: SizedBox()));
        }
        rows.add(Row(children: List.from(currentRow)));
        currentRow = [];
      }

      colorIndex++;
    });

    return Column(children: rows);
  }

  // Product legend with colored circles
  Widget _buildProductLegend() {
    if (productData.isEmpty) {
      return SizedBox.shrink();
    }

    List<Color> sectionColors = [
      Color(0xFF30C6D5), // Teal
      Color(0xFFB974F2), // Purple
      Color(0xFFFF6B93), // Pink
      Color(0xFFFFA04E), // Orange
      Color(0xFFFFD166), // Yellow
    ];

    // Create rows with 2 legend items per row
    List<Widget> rows = [];
    List<Widget> currentRow = [];
    int colorIndex = 0;

    productData.forEach((product, count) {
      Widget legendItem = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.circle,
            color: sectionColors[colorIndex % sectionColors.length],
            size: 12,
          ),
          SizedBox(width: 8),
          Text(product, style: TextStyle(fontSize: 14)),
        ],
      );

      currentRow.add(Expanded(child: legendItem));

      if (currentRow.length == 2 || colorIndex == productData.length - 1) {
        // If we have 2 items or this is the last item, add the row
        if (currentRow.length == 1) {
          // Add an empty expanded widget to maintain alignment
          currentRow.add(Expanded(child: SizedBox()));
        }
        rows.add(Row(children: List.from(currentRow)));
        currentRow = [];
      }

      colorIndex++;
    });

    return Column(children: rows);
  }
}
