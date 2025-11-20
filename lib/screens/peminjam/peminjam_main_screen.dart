import 'package:flutter/material.dart';
import 'package:invenshare/widgets/peminjam_scaffold.dart';
import 'peminjam_home_screen.dart';
import 'peminjam_cart_screen.dart';
import 'peminjam_activity_screen.dart';
import 'peminjam_notification_screen.dart';
import 'peminjam_profile_screen.dart';

class PeminjamMainScreen extends StatefulWidget {
  const PeminjamMainScreen({Key? key}) : super(key: key);

  @override
  State<PeminjamMainScreen> createState() => _PeminjamMainScreenState();
}

class _PeminjamMainScreenState extends State<PeminjamMainScreen> {
  int _selectedIndex = 0;

  final List<Widget> _pages = const [
    PeminjamHomeScreen(),
    PeminjamActivityScreen(),
    PeminjamNotificationScreen(),
    PeminjamProfileScreen(),
  ];

  void _onTabSelected(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return PeminjamScaffold(
      currentIndex: _selectedIndex,
      onTabSelected: _onTabSelected,
      child: _pages[_selectedIndex],
    );
  }
}
