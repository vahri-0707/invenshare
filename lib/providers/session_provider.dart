import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:invenshare/services/session_manager.dart';

class SessionProvider extends StatelessWidget {
  final Widget child;

  const SessionProvider({Key? key, required this.child}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => SessionManager(),
      child: child,
    );
  }
}
