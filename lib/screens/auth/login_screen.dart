import 'package:flutter/material.dart';
import 'package:invenshare/screens/auth/register_screen.dart';
import 'package:invenshare/screens/admin/admin_dashboard_screen.dart';
import 'package:invenshare/screens/peminjam/peminjam_main_screen.dart';
import 'package:provider/provider.dart';
import 'package:invenshare/viewmodels/auth_viewmodel.dart';
import 'package:firebase_auth/firebase_auth.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({Key? key}) : super(key: key);

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _isLoading = false;
  bool _obscurePassword = true;

  static const String adminEmail = 'admin@gmail.com';
  static const String adminPassword = 'adminnyainvenshare';

  @override
  void initState() {
    super.initState();
    // Force sign out to ensure user is logged out when on login screen
    Future.microtask(() => FirebaseAuth.instance.signOut());
  }

  void _login() async {
    final authVM = Provider.of<AuthViewModel>(context, listen: false);
    if (_formKey.currentState?.validate() ?? false) {
      final result = await authVM.login(
        _emailController.text.trim(),
        _passwordController.text,
      );
      if (authVM.status == AuthStatus.success && result != null) {
        final role = result['role'];
        if (role == 'admin') {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => const AdminDashboardScreen(),
            ),
          );
        } else {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const PeminjamMainScreen()),
          );
        }
      } else if (authVM.status == AuthStatus.error) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(authVM.errorMessage ?? 'Login failed')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final size = MediaQuery.of(context).size;
    final imageHeight = size.height * 0.22; // Responsive image height
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: 24.0,
              vertical: size.height * 0.01,
            ),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 4),
                  // Top rounded image
                  ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: Image.asset(
                      'assets/images/login_banner.jpg',
                      width: double.infinity,
                      height: imageHeight.clamp(120, 220),
                      fit: BoxFit.cover,
                    ),
                  ),
                  SizedBox(height: size.height * 0.03),
                  // Welcome Back headline
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          'Welcome Back',
                          style: theme.textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Text('👋', style: TextStyle(fontSize: 28)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    "Today is a new day. It's your day. Sign in and take control of your loan and inventory system.",
                    style: theme.textTheme.bodyMedium,
                  ),
                  SizedBox(height: size.height * 0.025),
                  // Email field
                  const SizedBox(height: 2),
                  Text(
                    'Email',
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _emailController,
                    style: theme.textTheme.bodyMedium,
                    decoration: InputDecoration(hintText: 'Example@email.com'),
                    keyboardType: TextInputType.emailAddress,
                    validator:
                        (value) =>
                            value == null || !value.contains('@')
                                ? 'Enter a valid email'
                                : null,
                  ),
                  const SizedBox(height: 16),
                  // Password field
                  Text(
                    'Password',
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  TextFormField(
                    controller: _passwordController,
                    style: theme.textTheme.bodyMedium,
                    decoration: InputDecoration(
                      hintText: 'At least 8 characters',
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_off
                              : Icons.visibility,
                        ),
                        onPressed: () {
                          setState(() {
                            _obscurePassword = !_obscurePassword;
                          });
                        },
                      ),
                    ),
                    obscureText: _obscurePassword,
                    validator:
                        (value) =>
                            value == null || value.length < 8
                                ? 'Password must be at least 8 characters'
                                : null,
                  ),
                  const SizedBox(height: 0),
                  // Forgot Password
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () {},
                        child: Text(
                          'Forgot Password?',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: theme.primaryColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 0),
                  // Sign In button
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child:
                        Provider.of<AuthViewModel>(context).status ==
                                AuthStatus.loading
                            ? const Center(
                              child: CircularProgressIndicator(
                                color: Colors.white,
                              ),
                            )
                            : ElevatedButton(
                              onPressed: _login,
                              child: Text(
                                'Sign In',
                                style: theme.textTheme.labelLarge?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14.0,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                  ),
                  SizedBox(height: 125),

                  // Sign Up link
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        "Don't you have an account? ",
                        style: theme.textTheme.bodyMedium,
                      ),
                      GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const RegisterScreen(),
                            ),
                          );
                        },
                        child: Text(
                          'Sign Up',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.primaryColor,
                            fontWeight: FontWeight.w600,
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
      ),
    );
  }
}
