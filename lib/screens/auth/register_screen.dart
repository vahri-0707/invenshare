import 'package:flutter/material.dart';
import 'package:invenshare/screens/auth/login_screen.dart';
import 'package:provider/provider.dart';
import 'package:invenshare/viewmodels/auth_viewmodel.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:invenshare/services/imgur_service.dart';
import 'package:dotted_border/dotted_border.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({Key? key}) : super(key: key);

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _nimController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  File? _photoIdFile;
  String? _photoIdUrl;
  bool _isUploadingImage = false;
  final ImgurService _imgurService = ImgurService();

  static const String adminEmail = 'admin@gmail.com';

  Future<void> _pickImage() async {
    final ImagePicker picker = ImagePicker();
    try {
      final XFile? pickedFile = await picker.pickImage(source: ImageSource.gallery);
      if (pickedFile != null) {
        setState(() {
          _photoIdFile = File(pickedFile.path);
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error picking image: $e')),
      );
    }
  }

  Future<String?> _uploadPhotoId() async {
    if (_photoIdFile == null) return null;
    
    setState(() {
      _isUploadingImage = true;
    });
    
    try {
      final url = await _imgurService.uploadImage(_photoIdFile!);
      return url;
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error uploading image: $e')),
      );
      return null;
    } finally {
      setState(() {
        _isUploadingImage = false;
      });
    }
  }

  Widget _buildPhotoIdPicker() {
    final hasImage = _photoIdFile != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Photo Identity',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: _pickImage,
          child: DottedBorder(
            color: const Color(0xFF1976D2),
            strokeWidth: 1.2,
            borderType: BorderType.RRect,
            radius: const Radius.circular(8),
            dashPattern: const [6, 4],
            child: Container(
              width: double.infinity,
              height: 150,
              color: const Color(0xFFD1E4F6),
              child: hasImage
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.file(
                        _photoIdFile!,
                        fit: BoxFit.cover,
                        width: double.infinity,
                        height: 150,
                      ),
                    )
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.insert_drive_file,
                          size: 26,
                          color: Color(0xFF1976D2),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Upload Photo Identity',
                          style: TextStyle(
                            fontWeight: FontWeight.w500,
                            color: Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Required',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.black54,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ],
    );
  }

  void _register() async {
    final authVM = Provider.of<AuthViewModel>(context, listen: false);
    if (_formKey.currentState?.validate() ?? false) {
      if (_photoIdFile == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please upload your photo identity')),
        );
        return;
      }
      
      if (_emailController.text.trim().toLowerCase() == 'admin@gmail.com') {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('You cannot register as admin.')),
        );
        return;
      }
      
      setState(() {
        _isLoading = true;
      });
      
      // Upload photo ID first
      final photoIdUrl = await _uploadPhotoId();
      
      final success = await authVM.register(
        _nameController.text.trim(),
        _emailController.text.trim(),
        _passwordController.text,
        _nimController.text.trim(),
        _phoneController.text.trim(),
        photoIdUrl: photoIdUrl,
      );
      
      setState(() {
        _isLoading = false;
      });
      if (success) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const LoginScreen()),
        );
      } else if (authVM.status == AuthStatus.error) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(authVM.errorMessage ?? 'Registration failed')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final size = MediaQuery.of(context).size;
    final imageHeight = size.height * 0.22;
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
                  const SizedBox(height: 8),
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
                  // Headline
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          'Create Account',
                          style: theme.textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w900,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Text('📝', style: TextStyle(fontSize: 28)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    "Sign up to get started and take control of your loan and inventory system.",
                    style: theme.textTheme.bodyMedium,
                  ),
                  SizedBox(height: size.height * 0.025),
                  // Name field
                  Text(
                    'Name',
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _nameController,
                    style: theme.textTheme.bodyMedium,
                    decoration: const InputDecoration(hintText: 'Your name'),
                    validator:
                        (value) =>
                            value == null || value.trim().isEmpty
                                ? 'Enter your name'
                                : null,
                  ),
                  const SizedBox(height: 16),
                  // Email field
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
                    decoration: const InputDecoration(
                      hintText: 'Example@email.com',
                    ),
                    keyboardType: TextInputType.emailAddress,
                    validator:
                        (value) =>
                            value == null || !value.contains('@')
                                ? 'Enter a valid email'
                                : null,
                  ),
                  const SizedBox(height: 16),
                  // NIM field
                  Text(
                    'NIM (Student ID)',
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _nimController,
                    style: theme.textTheme.bodyMedium,
                    decoration: const InputDecoration(
                      hintText: 'Enter your student ID',
                    ),
                    keyboardType: TextInputType.text,
                    validator:
                        (value) =>
                            value == null || value.trim().isEmpty
                                ? 'Enter your student ID'
                                : null,
                  ),
                  const SizedBox(height: 16),
                  // Phone Number field
                  Text(
                    'Phone Number',
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _phoneController,
                    style: theme.textTheme.bodyMedium,
                    decoration: const InputDecoration(
                      hintText: 'Enter your phone number',
                    ),
                    keyboardType: TextInputType.phone,
                    validator:
                        (value) =>
                            value == null || value.trim().isEmpty
                                ? 'Enter your phone number'
                                : null,
                  ),
                  const SizedBox(height: 16),
                  // Photo Identity field
                  _buildPhotoIdPicker(),
                  const SizedBox(height: 16),
                  // Password field
                  Text(
                    'Password',
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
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
                  const SizedBox(height: 16),
                  // Confirm Password field
                  Text(
                    'Confirm Password',
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _confirmPasswordController,
                    style: theme.textTheme.bodyMedium,
                    decoration: InputDecoration(
                      hintText: 'Re-enter your password',
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscureConfirmPassword
                              ? Icons.visibility_off
                              : Icons.visibility,
                        ),
                        onPressed: () {
                          setState(() {
                            _obscureConfirmPassword = !_obscureConfirmPassword;
                          });
                        },
                      ),
                    ),
                    obscureText: _obscureConfirmPassword,
                    validator:
                        (value) =>
                            value != _passwordController.text
                                ? 'Passwords do not match'
                                : null,
                  ),
                  const SizedBox(height: 26),
                  // Register button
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
                              onPressed: _register,
                              child: Text(
                                'Register',
                                style: theme.textTheme.labelLarge?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                  ),
                  SizedBox(height: size.height * 0.03),

                  SizedBox(height: size.height * 0.04),
                  // Sign In link
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        "Already have an account? ",
                        style: theme.textTheme.bodyMedium,
                      ),
                      GestureDetector(
                        onTap: () {
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const LoginScreen(),
                            ),
                          );
                        },
                        child: Text(
                          'Sign In',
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
