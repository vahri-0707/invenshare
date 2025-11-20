import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:invenshare/viewmodels/cart_viewmodel.dart';
import 'package:invenshare/viewmodels/transaction_viewmodel.dart';
import 'package:invenshare/viewmodels/notification_viewmodel.dart';
import 'package:invenshare/models/notification_model.dart';
import 'package:invenshare/widgets/bottom_action_button.dart';
import 'package:dotted_border/dotted_border.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:invenshare/screens/peminjam/peminjam_main_screen.dart';
import 'package:invenshare/services/session_manager.dart';

class PeminjamCheckoutScreen extends StatefulWidget {
  final String category;

  const PeminjamCheckoutScreen({Key? key, required this.category})
    : super(key: key);

  @override
  State<PeminjamCheckoutScreen> createState() => _PeminjamCheckoutScreenState();
}

class _PeminjamCheckoutScreenState extends State<PeminjamCheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _reasonController = TextEditingController();

  // Date and time for borrow period
  DateTime _startDate = DateTime.now();
  DateTime _endDate = DateTime.now().add(const Duration(days: 7));
  TimeOfDay _startTime = TimeOfDay.now();
  TimeOfDay _endTime = TimeOfDay.now();

  // Supporting document variables
  File? _supportingDocFile;
  String? _supportingDocPath;

  bool _isSubmitting = false;
  String _progressMessage = '';

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  // Helper method to format date and time
  String _formatDateTime(DateTime date, TimeOfDay time) {
    final formatter = DateFormat('dd MMM yyyy');
    final formattedDate = formatter.format(date);
    final period = time.period == DayPeriod.am ? 'AM' : 'PM';
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final minute = time.minute.toString().padLeft(2, '0');
    return '$formattedDate - $hour:$minute $period';
  }

  // Date and time picker
  Future<void> _selectDate(BuildContext context, bool isStartDate) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: isStartDate ? _startDate : _endDate,
      firstDate: isStartDate ? DateTime.now() : _startDate,
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (picked != null) {
      // After selecting date, show time picker
      final TimeOfDay? timePicked = await showTimePicker(
        context: context,
        initialTime: isStartDate ? _startTime : _endTime,
      );

      if (timePicked != null) {
        setState(() {
          if (isStartDate) {
            _startDate = picked;
            _startTime = timePicked;

            // Ensure end date/time is not before start date/time
            final startDateTime = DateTime(
              _startDate.year,
              _startDate.month,
              _startDate.day,
              _startTime.hour,
              _startTime.minute,
            );

            final endDateTime = DateTime(
              _endDate.year,
              _endDate.month,
              _endDate.day,
              _endTime.hour,
              _endTime.minute,
            );

            if (endDateTime.isBefore(startDateTime)) {
              _endDate = _startDate;
              _endTime = TimeOfDay(
                hour: _startTime.hour + 1,
                minute: _startTime.minute,
              );
            }
          } else {
            _endDate = picked;
            _endTime = timePicked;
          }
        });
      }
    }
  }

  // Build form label with consistent style
  Widget _buildLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: RichText(
        text: TextSpan(
          text: label,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w500,
            fontSize: 15,
            color: Colors.black87,
          ),
          children: const [
            TextSpan(
              text: ' *',
              style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }

  // Build text form field with consistent style
  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel(label),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          maxLines: maxLines,
          validator:
              validator ??
              (value) =>
                  value == null || value.trim().isEmpty
                      ? 'This field is required'
                      : null,
          style: const TextStyle(
            fontSize: 14,
            color: Colors.black87,
            fontWeight: FontWeight.w500,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(
              fontSize: 14,
              color: Colors.grey,
              fontWeight: FontWeight.w400,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(6),
              borderSide: const BorderSide(color: Colors.black12),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(6),
              borderSide: const BorderSide(color: Colors.black12),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(6),
              borderSide: const BorderSide(
                color: Color(0xFF1976D2),
                width: 1.5,
              ),
            ),
          ),
        ),
      ],
    );
  }

  // Build date picker with consistent style
  Widget _buildDatePicker(bool isStartDate) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel(isStartDate ? 'Start Date & Time' : 'End Date & Time'),
        GestureDetector(
          onTap: () => _selectDate(context, isStartDate),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.black12),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.calendar_today,
                  size: 20,
                  color: Colors.grey.shade600,
                ),
                const SizedBox(width: 10),
                Text(
                  _formatDateTime(
                    isStartDate ? _startDate : _endDate,
                    isStartDate ? _startTime : _endTime,
                  ),
                  style: const TextStyle(
                    color: Colors.black87,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // Image picker widget for supporting document
  Widget _buildImagePicker(bool isOptional) {
    final hasImage = _supportingDocFile != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel('Supporting Document (Optional)'),
        GestureDetector(
          onTap: () => _showImagePicker(context, false),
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
                        _supportingDocFile!,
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
                          'Upload Supporting Document',
                          style: TextStyle(
                            fontWeight: FontWeight.w500,
                            color: Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Optional',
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

  // Direct access to gallery for image picking
  void _showImagePicker(BuildContext context, bool unused) {
    // Skip the bottom sheet and directly open gallery
    _pickImage(ImageSource.gallery);
  }

  // Pick image from gallery
  Future<void> _pickImage(ImageSource source) async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? pickedFile = await picker.pickImage(
        source: source,
        imageQuality: 70,
      );

      if (pickedFile != null) {
        final File file = File(pickedFile.path);

        setState(() {
          _supportingDocFile = file;
          _supportingDocPath = pickedFile.path;
        });
      }
    } catch (e) {
      print('Error picking image: $e');
    }
  }

  void _showLoadingDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );
  }

  // Main checkout submission method
  Future<void> _submitCheckout(
    BuildContext context,
    TransactionViewModel transactionViewModel,
    CartViewModel cartViewModel,
  ) async {
    // Get the notification viewmodel
    final notificationViewModel = Provider.of<NotificationViewModel>(
      context,
      listen: false,
    );
    print('DEBUG: Starting checkout submission');

    // Validate form and images
    if (!_formKey.currentState!.validate()) {
      print('DEBUG: Form validation failed');
      return;
    }

    print('DEBUG: Photo validation - Supporting: ${_supportingDocFile != null}');

    try {
      setState(() {
        _isSubmitting = true;
        _progressMessage = 'Preparing submission...';
      });

      String? supportingDocUrl;

      // Upload supporting document (if provided) or use empty string
      if (_supportingDocFile != null && _supportingDocPath != null) {
        print('DEBUG: About to upload supporting document');
        setState(() {
          _progressMessage = 'Uploading supporting document...';
        });
        supportingDocUrl = await transactionViewModel.uploadImageToImgur(
          _supportingDocPath!,
        );

        if (supportingDocUrl == null) {
          throw Exception('Failed to upload supporting document');
        }
      } else {
        print('DEBUG: No supporting document provided - using empty string');
        supportingDocUrl = ''; // Use empty string instead of null
      }

      // Create transaction
      print('DEBUG: Both uploads successful, creating transaction');
      print('DEBUG: Category: ${widget.category}');
      print('DEBUG: Reason length: ${_reasonController.text.length}');
      print(
        'DEBUG: Date range: ${_startDate.toString()} to ${_endDate.toString()}',
      );

      // Combine date and time for more precise borrow period
      final startDateTime = DateTime(
        _startDate.year,
        _startDate.month,
        _startDate.day,
        _startTime.hour,
        _startTime.minute,
      );

      final endDateTime = DateTime(
        _endDate.year,
        _endDate.month,
        _endDate.day,
        _endTime.hour,
        _endTime.minute,
      );

      print(
        'DEBUG: Transaction with precise start time: ${_formatDateTime(_startDate, _startTime)}',
      );
      print(
        'DEBUG: Transaction with precise end time: ${_formatDateTime(_endDate, _endTime)}',
      );

      // Get user data from SessionManager
      final sessionManager = Provider.of<SessionManager>(context, listen: false);
      final String? nim = sessionManager.userNim;
      final String? phoneNumber = sessionManager.userPhoneNumber;
      final String? identityPhotoUrl = sessionManager.userPhotoIdUrl;
      
      if (nim == null || phoneNumber == null || identityPhotoUrl == null) {
        throw Exception('User profile is incomplete. Please update your profile with NIM, phone number, and photo ID.');
      }
      
      final success = await transactionViewModel.createTransaction(
        category: widget.category,
        nim: nim,
        phoneNumber: phoneNumber,
        reason: _reasonController.text,
        startDate: startDateTime, // Now includes time
        endDate: endDateTime, // Now includes time
        identityPhotoUrl: identityPhotoUrl, // Identity photo URL from user profile
        supportingDocumentUrl: supportingDocUrl, // Supporting document URL
        cartViewModel: cartViewModel,
      );

      print('DEBUG: Transaction creation result: $success');
      if (!success) {
        print(
          'DEBUG: Transaction creation failed: ${transactionViewModel.errorMessage}',
        );
      }

      if (success) {
        if (!mounted) return;
        print('DEBUG: Showing success dialog');

        // Only create Order Completed notification when user completes checkout
        await notificationViewModel.createNotification(
          type: NotificationType.orderCompleted,
          title: 'Order Completed!',
          message:
              'Your order has been completed. Please wait for the admin to review and approve it.',
        );
        print('DEBUG: Created Order Completed notification for transaction');

        // Show success dialog
        await showDialog(
          context: context,
          barrierDismissible: false,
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
                        'Checkout Successful',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 22,
                          color: Colors.black,
                        ),
                        textAlign: TextAlign.left,
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Your transaction has been submitted successfully. You can check the status in the Activity tab.',
                        textAlign: TextAlign.left,
                        style: TextStyle(fontSize: 15, color: Colors.black87),
                      ),
                      const SizedBox(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          ElevatedButton(
                            onPressed: () {
                              Navigator.pop(context); // Close dialog

                              // Navigate to main screen
                              Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(
                                  builder:
                                      (context) => const PeminjamMainScreen(),
                                ),
                              );
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF1976D2),
                              foregroundColor: Colors.white,
                            ),
                            child: const Text('OK'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
        );
      } else {
        if (!mounted) return;
        // Show error dialog
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Error: ${transactionViewModel.errorMessage ?? 'Unknown error'}',
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      print('DEBUG: Outer exception: $e');

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final transactionViewModel = Provider.of<TransactionViewModel>(context);
    final cartViewModel = Provider.of<CartViewModel>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Checkout',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 2,
        shadowColor: Colors.black.withOpacity(0.1),
        scrolledUnderElevation: 2,
        surfaceTintColor: Colors.transparent,
        centerTitle: true,
        toolbarHeight: 75,
        leading: IconButton(
          icon: Image.asset(
            'assets/images/icon_chevron_left.png',
            width: 24,
            height: 24,
            color: Colors.black,
          ),
          onPressed: () {
            // Show warning dialog before navigating back
            showDialog(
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
                            'Discard Checkout?',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 22,
                              color: Colors.black,
                            ),
                            textAlign: TextAlign.left,
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Any information you have entered will be lost. Do you want to continue?',
                            textAlign: TextAlign.left,
                            style: TextStyle(
                              fontSize: 15,
                              color: Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 24),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              TextButton(
                                onPressed: () => Navigator.of(context).pop(),
                                child: const Text('Stay'),
                              ),
                              const SizedBox(width: 8),
                              ElevatedButton(
                                onPressed: () {
                                  Navigator.of(context).pop();
                                  Navigator.of(context).pop();
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.red,
                                  foregroundColor: Colors.white,
                                ),
                                child: const Text('Discard'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
            );
          },
        ),
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: 100),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    decoration: const BoxDecoration(color: Colors.white),
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [

                          _buildTextField(
                            controller: _reasonController,
                            label: 'Reason for Borrowing',
                            hint: 'Enter your reason for borrowing',
                            maxLines: 3,
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Please enter your reason for borrowing';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 18),
                          _buildDatePicker(true), // Start date
                          const SizedBox(height: 18),
                          _buildDatePicker(false), // End date
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    color: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildImagePicker(false), // Supporting document (optional)
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
          if (_isSubmitting)
            Container(
              color: Colors.black.withOpacity(0.5),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: BottomActionButton(
              buttonText: 'Submit Checkout',
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 40),
              onPressed:
                  _isSubmitting
                      ? null
                      : () => _submitCheckout(
                        context,
                        transactionViewModel,
                        cartViewModel,
                      ),
            ),
          ),
        ],
      ),
    );
  }
}
