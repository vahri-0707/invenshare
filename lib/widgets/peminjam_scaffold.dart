import 'package:flutter/material.dart';

class PeminjamScaffold extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTabSelected;
  final Widget child;

  const PeminjamScaffold({
    Key? key,
    required this.currentIndex,
    required this.onTabSelected,
    required this.child,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: child,
      bottomNavigationBar: Container(
        height: 110, // Set a taller height for more space
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.1),
              blurRadius: 5,
              offset: const Offset(0, -1),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: currentIndex,
          onTap: onTabSelected,
          selectedItemColor: Colors.black,
          unselectedItemColor: Colors.grey,
          items: const [
            BottomNavigationBarItem(
              icon: Padding(
                padding: EdgeInsets.only(bottom: 4),
                child: ImageIcon(
                  AssetImage('assets/images/icon_home.png'),
                  size: 23,
                ),
              ),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Padding(
                padding: EdgeInsets.only(bottom: 4),
                child: ImageIcon(
                  AssetImage('assets/images/icon_activity.png'),
                  size: 23,
                ),
              ),
              label: 'Activity',
            ),
            BottomNavigationBarItem(
              icon: Padding(
                padding: EdgeInsets.only(bottom: 4),
                child: ImageIcon(
                  AssetImage('assets/images/icon_notification.png'),
                  size: 23,
                ),
              ),
              label: 'Notification',
            ),
            BottomNavigationBarItem(
              icon: Padding(
                padding: EdgeInsets.only(bottom: 4),
                child: ImageIcon(
                  AssetImage('assets/images/icon_profile.png'),
                  size: 23,
                ),
              ),
              label: 'Profile',
            ),
          ],
          type: BottomNavigationBarType.fixed,
          showSelectedLabels: true,
          showUnselectedLabels: true,
          backgroundColor: Colors.white,
          elevation: 0,
          iconSize: 25, // Slightly larger icons
          selectedFontSize: 12,
          unselectedFontSize: 12,
          // Increase space between icon and text
          selectedLabelStyle: const TextStyle(height: 1.5),
          unselectedLabelStyle: const TextStyle(height: 1.5),
        ),
      ),
    );
  }
}
