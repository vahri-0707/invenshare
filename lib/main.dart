import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:invenshare/firebase_options.dart';
import 'package:invenshare/theme/app_theme.dart';
import 'screens/auth/login_screen.dart';
import 'screens/peminjam/peminjam_main_screen.dart';
import 'screens/admin/admin_dashboard_screen.dart';
import 'screens/admin/admin_manage_item_screen.dart';
import 'screens/admin/admin_loans_requested_screen.dart';
import 'screens/admin/admin_loans_activity_screen.dart';
import 'screens/peminjam/peminjam_cart_screen.dart';
import 'screens/splash_screen.dart';
import 'package:provider/provider.dart';
import 'package:invenshare/services/session_manager.dart';
import 'package:invenshare/services/notification_service.dart';
import 'package:invenshare/services/notification_polling_service.dart';
// Cross-device notifications now handled by NotificationPollingService
import 'package:invenshare/utils/notification_test_screen.dart';
import 'viewmodels/auth_viewmodel.dart';
import 'viewmodels/item_viewmodel.dart';
import 'viewmodels/cart_viewmodel.dart';
import 'viewmodels/transaction_viewmodel.dart';
import 'viewmodels/notification_viewmodel.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:sqflite/sqflite.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize sqflite_ffi for cached_network_image
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Enable Firebase persistence for offline capability
  FirebaseDatabase.instance.setPersistenceEnabled(true);
  
  // Initialize local notification service
  await LocalNotificationService.instance.init();
  print('DEBUG: LocalNotificationService initialized in main.dart');
  
  // Initialize notification polling service for cross-device notifications
  await NotificationPollingService.instance.init();
  print('DEBUG: NotificationPollingService initialized in main.dart');
  
  // Cross-device notifications are now handled directly by the NotificationPollingService
  print('DEBUG: Cross-device notification system active through polling');

  // Create a single SessionManager instance to share across the app
  final sessionManager = SessionManager();

  // Create view model instances
  final cartViewModel = CartViewModel();
  final transactionViewModel = TransactionViewModel();
  final notificationViewModel = NotificationViewModel();

  // Ensure SessionManager is initialized before using it
  await Future.delayed(Duration(milliseconds: 100));

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: sessionManager),
        ChangeNotifierProvider(create: (_) => AuthViewModel()),
        ChangeNotifierProvider(create: (_) => ItemViewModel()),
        ChangeNotifierProvider.value(value: cartViewModel),
        ChangeNotifierProvider.value(value: transactionViewModel),
        ChangeNotifierProvider.value(value: notificationViewModel),
      ],
      child: CartInitializer(child: MyApp()),
    ),
  );
}

// A widget that initializes the CartViewModel with the user ID
class CartInitializer extends StatefulWidget {
  final Widget child;

  const CartInitializer({Key? key, required this.child}) : super(key: key);

  @override
  State<CartInitializer> createState() => _CartInitializerState();
}

class _CartInitializerState extends State<CartInitializer> {
  String? _lastUserId;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      _checkUserState();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _checkUserState();
  }

  void _checkUserState() {
    final sessionManager = Provider.of<SessionManager>(context, listen: false);
    final cartViewModel = Provider.of<CartViewModel>(context, listen: false);

    final currentUserId = sessionManager.user?.uid;

    print('CHECKING USER STATE:');
    print('- Last User ID: $_lastUserId');
    print('- Current User ID: $currentUserId');
    print('- Is Logged In: ${sessionManager.isLoggedIn}');
    print('- Is Loading: ${sessionManager.isLoading}');
    print('- Current Cart User ID: ${cartViewModel.getCurrentUserId()}');

    // Wait until session manager is not loading to ensure we have final user state
    if (!sessionManager.isLoading) {
      // If user is logged in and we need to initialize or user changed
      if (sessionManager.isLoggedIn &&
          currentUserId != null &&
          (_lastUserId != currentUserId || !_initialized)) {
        print('INITIALIZING CART FOR USER: $currentUserId');

        // Force reset and then set the user ID
        // This ensures we don't have stale cart data when switching users
        print('DEBUG: Forcing cart reset before setting userId');
        cartViewModel.forceReset();
        
        // Set the user ID which will trigger loading from Firebase
        print('DEBUG: Setting cart userId to: $currentUserId');
        cartViewModel.setUserId(currentUserId);
        
        // Add a brief delay to ensure Firebase operations complete
        Future.delayed(Duration(milliseconds: 500), () {
          print('DEBUG: After delay, checking if cart loaded properly');
          print('DEBUG: Cart is empty? ${cartViewModel.isEmpty}');
          print('DEBUG: Cart categories: ${cartViewModel.categories}');
        });

        // Update tracking variables
        _lastUserId = currentUserId;
        _initialized = true;
        print('DEBUG: Cart initialization complete');
      }
      // If user is logged out and either we've already initialized or the user changed
      else if (!sessionManager.isLoggedIn &&
          (_initialized || _lastUserId != null)) {
        print('USER LOGGED OUT - DETACHING CART');
        cartViewModel.detachUser();
        _lastUserId = null;
        _initialized = false;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Add listener for auth state changes
    final sessionManager = Provider.of<SessionManager>(context);
    final cartViewModel = Provider.of<CartViewModel>(context, listen: false);
    final user = sessionManager.user;

    // Debug output
    print('Current auth state:');
    print('- User: ${user?.email ?? "None"}');
    print('- User ID: ${user?.uid ?? "None"}');
    print('- Is Logged In: ${sessionManager.isLoggedIn}');
    print('- Cart User ID: ${cartViewModel.getCurrentUserId()}');

    return widget.child;
  }
}

class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'InvenShare',
      theme: AppTheme.lightTheme,
      home: const SplashScreen(),
      routes: {
        // Main route for post-splash navigation
        '/main': (context) => Consumer<SessionManager>(
          builder: (context, sessionManager, _) {
            print('SessionManager userRole: ${sessionManager.userRole}');
            print('USER UID: ${sessionManager.user?.uid ?? "No User ID"}');

            if (sessionManager.isLoading) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }

            if (!sessionManager.isLoggedIn) {
              return const LoginScreen();
            }

            // Role-based routing
            if (sessionManager.isAdmin) {
              return const AdminDashboardScreen();
            } else {
              return const PeminjamMainScreen();
            }
          }),
        // Add notification test screen
        '/notification_test': (context) => const NotificationTestScreen(),
        
        // Existing routes
        '/admin/dashboard': (context) => const AdminDashboardScreen(),
        '/admin/items': (context) => const AdminManageItemScreen(),
        '/admin/loans-requested':
            (context) => const AdminLoansRequestedScreen(),
        '/admin/loans-activity': (context) => const AdminLoansActivityScreen(),
        '/peminjam/home': (context) => const PeminjamMainScreen(),
        '/peminjam/cart': (context) => const PeminjamCartScreen(),
        // Removed direct checkout route as it requires category parameter
        // Use Navigator.push with MaterialPageRoute instead
      },
    );
  }
}
