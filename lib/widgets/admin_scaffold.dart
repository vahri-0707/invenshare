import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:invenshare/theme/app_theme.dart';
import 'package:invenshare/screens/admin/admin_menu.dart';
import 'package:invenshare/screens/auth/login_screen.dart';
import 'package:provider/provider.dart';
import 'package:invenshare/services/session_manager.dart';

class AdminScaffold extends StatelessWidget {
  final String title;
  final Widget child;
  final Widget? leading;
  final List<Widget>? actions; // Added actions parameter

  const AdminScaffold({
    Key? key,
    required this.title,
    required this.child,
    this.leading,
    this.actions,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final dateString = DateFormat('MMMM d, yyyy').format(now);

    return Scaffold(
      backgroundColor: const Color(0xFFF9F9F9),
      drawer: SizedBox(
        width: 330,
        child: Drawer(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                children: [
                  // Custom DrawerHeader
                  Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Color(0xFF1976D2), Color(0xFF42A5F5)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    padding: const EdgeInsets.symmetric(
                      vertical: 32,
                      horizontal: 24,
                    ),
                    height: 150, // Set a fixed height for the header
                    child: Align(
                      alignment: Alignment.bottomLeft,
                      child: Row(
                        children: [
                          const CircleAvatar(
                            radius: 32,
                            backgroundImage: AssetImage(
                              'assets/images/admin_profile.jpg',
                            ),
                          ),
                          const SizedBox(width: 24),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: const [
                              Text(
                                'Admin',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Inventory Manager',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    padding: EdgeInsets.zero,
                    itemCount: adminMenuItems.length,
                    itemBuilder: (context, index) {
                      final item = adminMenuItems[index];
                      return ListTile(
                        leading: Icon(item.icon),
                        title: Text(item.title),
                        trailing:
                            item.badge != null
                                ? Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.blue.shade100,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    item.badge!,
                                    style: const TextStyle(
                                      color: Colors.blue,
                                      fontSize: 12,
                                    ),
                                  ),
                                )
                                : null,
                        onTap: () {
                          Navigator.pushReplacementNamed(context, item.route);
                        },
                      );
                    },
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(
                  bottom: 26.0,
                  left: 24.0,
                  right: 24.0,
                ),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      elevation: 0,
                    ),
                    icon: const Icon(Icons.logout, color: Colors.white),
                    label: const Text(
                      'Logout',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    onPressed: () async {
                      await context.read<SessionManager>().signOut();
                      Navigator.pushAndRemoveUntil(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const LoginScreen(),
                        ),
                        (route) => false,
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        shadowColor: Colors.black12,
        elevation: 2,
        iconTheme: IconThemeData(color: AppTheme.textPrimaryColor),
        title: Column(
          children: [
            Text(
              dateString,
              style: const TextStyle(
                color: Colors.black54,
                fontSize: 12,
                fontWeight: FontWeight.w400,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: const TextStyle(
                color: Colors.black,
                fontWeight: FontWeight.w700,
                fontSize: 16,
              ),
            ),
          ],
        ),
        centerTitle: true,
        actions: actions, // Add actions parameter
        toolbarHeight: 80,
        leading: leading,
      ),
      body: child,
    );
  }
}
