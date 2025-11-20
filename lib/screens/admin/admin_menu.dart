import 'package:flutter/material.dart';

class AdminMenuItem {
  final String title;
  final IconData icon;
  final String route;
  final String? badge;

  const AdminMenuItem({
    required this.title,
    required this.icon,
    required this.route,
    this.badge,
  });
}

const List<AdminMenuItem> adminMenuItems = [
  AdminMenuItem(
    title: 'Dashboard',
    icon: Icons.dashboard,
    route: '/admin/dashboard',
  ),
  AdminMenuItem(
    title: 'Manage Items',
    icon: Icons.inventory,
    route: '/admin/items',
  ),
  AdminMenuItem(
    title: 'Loans Requested',
    icon: Icons.assignment,
    route: '/admin/loans-requested',
  ),
  AdminMenuItem(
    title: 'Loans Activity',
    icon: Icons.list_alt,
    route: '/admin/loans-activity',
  ),
];
