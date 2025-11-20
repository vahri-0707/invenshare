// To use this screen, add intl: ^0.18.0 (or latest) to your pubspec.yaml dependencies for DateFormat support.
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:invenshare/theme/app_theme.dart';
import 'package:invenshare/widgets/admin_scaffold.dart';
import 'package:invenshare/widgets/bottom_action_button.dart';
import 'package:dotted_border/dotted_border.dart';
import 'package:provider/provider.dart';
import 'package:invenshare/viewmodels/item_viewmodel.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:dropdown_button2/dropdown_button2.dart';
import 'package:google_fonts/google_fonts.dart';

class AdminAddItemsScreen extends StatefulWidget {
  final String? itemId;
  final Map<String, dynamic>? initialData;

  const AdminAddItemsScreen({Key? key, this.itemId, this.initialData})
    : super(key: key);

  @override
  State<AdminAddItemsScreen> createState() => _AdminAddItemsScreenState();
}

class _AdminAddItemsScreenState extends State<AdminAddItemsScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _categoryController = TextEditingController();
  final TextEditingController _stockController = TextEditingController();
  final TextEditingController _descController = TextEditingController();
  String? _imagePath;
  File? _pickedImage;
  final List<String> _categories = [
    'Lab Stuffs',
    'Electronics',
    'Furniture',
    'Books',
    'Sport Stuffs',
  ];
  String? _selectedCategory;
  bool _imageError = false;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialData != null) {
      _nameController.text = widget.initialData!['name'] ?? '';
      final category = widget.initialData!['category'];
      if (_categories.contains(category)) {
        _selectedCategory = category;
      } else {
        _selectedCategory = null;
      }
      _stockController.text = widget.initialData!['stock'] ?? '';
      _descController.text = widget.initialData!['description'] ?? '';
      final imageUrl = widget.initialData!['imageUrl'];
      print(
        '[DEBUG] imageUrl from initialData: ' +
            (imageUrl?.toString() ?? 'null'),
      );
      if (imageUrl != null && imageUrl.toString().isNotEmpty) {
        _imagePath = imageUrl.toString();
      } else {
        _imagePath = null;
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _categoryController.dispose();
    _stockController.dispose();
    _descController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AdminScaffold(
      title: widget.itemId == null ? 'Add Item' : 'Edit Item',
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
                          'Discard Changes?',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 22,
                            color: Colors.black,
                          ),
                          textAlign: TextAlign.left,
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Any unsaved changes will be lost. Do you want to continue?',
                          textAlign: TextAlign.left,
                          style: TextStyle(fontSize: 15, color: Colors.black87),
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
      child: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.only(
              bottom: 100,
            ), // Padding to account for the bottom button
            child: Container(
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      decoration: BoxDecoration(color: Colors.white),
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildLabel('Product Name'),
                            _buildTextField(_nameController, 'Product Name'),
                            const SizedBox(height: 18),
                            _buildLabel('Category'),
                            DropdownButtonFormField2<String>(
                              value: _selectedCategory,
                              isExpanded: true,
                              items:
                                  _categories
                                      .map(
                                        (cat) => DropdownMenuItem(
                                          value: cat,
                                          child: Text(
                                            cat,
                                            style: TextStyle(
                                              color: Colors.black,
                                              fontWeight: FontWeight.w400,
                                              fontSize: 14,
                                            ),
                                            textAlign: TextAlign.center,
                                          ),
                                        ),
                                      )
                                      .toList(),
                              onChanged: (val) {
                                setState(() {
                                  _selectedCategory = val;
                                });
                              },
                              validator:
                                  (value) =>
                                      value == null || value.isEmpty
                                          ? 'This field is required'
                                          : null,
                              decoration: InputDecoration(
                                isDense: true,
                                hintText: 'Select Category',
                                hintStyle: Theme.of(
                                  context,
                                ).textTheme.bodyMedium?.copyWith(
                                  fontSize: 14,
                                  color: Colors.grey,
                                  fontWeight: FontWeight.w400,
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 0,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(6),
                                  borderSide: const BorderSide(
                                    color: Colors.black12,
                                    width: 1,
                                  ),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(6),
                                  borderSide: const BorderSide(
                                    color: Colors.black12,
                                    width: 1,
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(6),
                                  borderSide: const BorderSide(
                                    color: Color(0xFF1976D2),
                                    width: 1,
                                  ),
                                ),
                              ),
                              buttonStyleData: const ButtonStyleData(
                                height: 48,
                                padding: EdgeInsets.zero,
                              ),
                              iconStyleData: const IconStyleData(
                                icon: Icon(Icons.arrow_drop_down),
                                iconSize: 24,
                                iconEnabledColor: Colors.grey,
                              ),
                              dropdownStyleData: DropdownStyleData(
                                offset: const Offset(
                                  0,
                                  -5,
                                ), // Adjust dropdown positioning
                                width: MediaQuery.of(context).size.width - 32,
                                elevation: 0,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: Colors.black12,
                                    width: 1,
                                  ),
                                ),
                              ),
                              // This is the key change for text alignment
                              menuItemStyleData: const MenuItemStyleData(
                                padding: EdgeInsets.symmetric(horizontal: 16),
                              ),
                              // This aligns the hint text vertically centered
                              hint: Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Text(
                                  'Select Category',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Colors.grey,
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 18),
                            _buildLabel('Stock'),
                            _buildTextField(
                              _stockController,
                              'Stock',
                              isNumber: true,
                            ),
                            const SizedBox(height: 18),
                            _buildLabel('Description'),
                            _buildTextField(
                              _descController,
                              'Description',
                              maxLines: 5,
                            ),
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
                            _buildLabel('Item Photo'),
                            GestureDetector(
                              onTap: () async {
                                final picker = ImagePicker();
                                final picked = await picker.pickImage(
                                  source: ImageSource.gallery,
                                  imageQuality: 70,
                                );
                                if (picked != null) {
                                  setState(() {
                                    _pickedImage = File(picked.path);
                                    _imagePath = null;
                                    _imageError = false;
                                  });
                                }
                              },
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
                                  child:
                                      _pickedImage != null
                                          ? ClipRRect(
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                            child: Image.file(
                                              _pickedImage!,
                                              width: double.infinity,
                                              height: 150,
                                              fit: BoxFit.cover,
                                            ),
                                          )
                                          : _imagePath != null &&
                                              _imagePath!.isNotEmpty
                                          ? ClipRRect(
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                            child: Image.network(
                                              _imagePath!,
                                              width: double.infinity,
                                              height: 150,
                                              fit: BoxFit.cover,
                                              errorBuilder: (
                                                context,
                                                error,
                                                stackTrace,
                                              ) {
                                                return Column(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment.center,
                                                  children: const [
                                                    Icon(
                                                      Icons.broken_image,
                                                      size: 26,
                                                      color: Color(0xFF1976D2),
                                                    ),
                                                    SizedBox(height: 8),
                                                    Text(
                                                      'Failed to load image',
                                                      style: TextStyle(
                                                        fontWeight:
                                                            FontWeight.w500,
                                                        color: Colors.black87,
                                                      ),
                                                    ),
                                                  ],
                                                );
                                              },
                                            ),
                                          )
                                          : Column(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: const [
                                              Icon(
                                                Icons.insert_drive_file,
                                                size: 26,
                                                color: Color(0xFF1976D2),
                                              ),
                                              SizedBox(height: 8),
                                              Text(
                                                'Upload the file',
                                                style: TextStyle(
                                                  fontWeight: FontWeight.w500,
                                                  color: Colors.black87,
                                                ),
                                              ),
                                              SizedBox(height: 4),
                                              Text(
                                                'Max file size: 2MB',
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
                            if (_imageError)
                              const Padding(
                                padding: EdgeInsets.only(top: 8.0),
                                child: Text(
                                  'Please upload an image.',
                                  style: TextStyle(
                                    color: Colors.red,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),
          ),
          // Fixed button at bottom
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: BottomActionButton(
              buttonText: widget.itemId == null ? 'Confirm' : 'Update',
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 40),
              onPressed: () async {
                setState(() {
                  _imageError = false;
                });
                if (_formKey.currentState?.validate() ?? false) {
                  final isEditing = widget.itemId != null;
                  final hasImage =
                      _pickedImage != null ||
                      (_imagePath != null && _imagePath!.isNotEmpty);
                  if (!hasImage) {
                    setState(() {
                      _imageError = true;
                    });
                    return;
                  }
                  final shouldProceed = await showDialog<bool>(
                    context: context,
                    builder:
                        (context) => Dialog(
                          insetPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                          ),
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
                                Text(
                                  widget.itemId == null
                                      ? 'Add Item?'
                                      : 'Update Item?',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 22,
                                    color: Colors.black,
                                  ),
                                  textAlign: TextAlign.left,
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  widget.itemId == null
                                      ? 'Please check the data you entered again. Do you want to add this item?'
                                      : 'Please check the data you entered again. Do you want to update this item?',
                                  textAlign: TextAlign.left,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    color: Colors.black87,
                                  ),
                                ),
                                const SizedBox(height: 24),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    TextButton(
                                      onPressed:
                                          () =>
                                              Navigator.of(context).pop(false),
                                      child: const Text('Cancel'),
                                    ),
                                    const SizedBox(width: 8),
                                    ElevatedButton(
                                      onPressed:
                                          () => Navigator.of(context).pop(true),
                                      child: Text(
                                        widget.itemId == null
                                            ? 'Add'
                                            : 'Update',
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                  );
                  if (shouldProceed == true) {
                    _showLoadingDialog(context);
                    final itemVM = Provider.of<ItemViewModel>(
                      context,
                      listen: false,
                    );
                    String? imageUrl = _imagePath;
                    if (_pickedImage != null) {
                      imageUrl = await uploadImageToImgur(_pickedImage!);
                      print(
                        '[DEBUG] Imgur returned imageUrl: ' +
                            (imageUrl ?? 'null'),
                      );
                      if (imageUrl == null) {
                        Navigator.of(context).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Failed to upload image to Imgur.'),
                          ),
                        );
                        return;
                      }
                    }
                    bool success;
                    if (widget.itemId == null) {
                      success = await itemVM.addItem(
                        name: _nameController.text.trim(),
                        category: _selectedCategory ?? '',
                        stock: _stockController.text.trim(),
                        description: _descController.text.trim(),
                        imageUrl: imageUrl,
                      );
                    } else {
                      success = await itemVM.updateItem(
                        id: widget.itemId!,
                        name: _nameController.text.trim(),
                        category: _selectedCategory ?? '',
                        stock: _stockController.text.trim(),
                        description: _descController.text.trim(),
                        imageUrl: imageUrl,
                      );
                    }
                    Navigator.of(context).pop();
                    if (success) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            widget.itemId == null
                                ? 'Item added successfully!'
                                : 'Item updated successfully!',
                          ),
                        ),
                      );
                      Navigator.of(context).pushNamedAndRemoveUntil(
                        '/admin/items',
                        (route) => false,
                      );
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            itemVM.errorMessage ??
                                (widget.itemId == null
                                    ? 'Failed to add item'
                                    : 'Failed to update item'),
                          ),
                        ),
                      );
                    }
                  }
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  void _showLoadingDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Center(child: CircularProgressIndicator()),
    );
  }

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

  Widget _buildTextField(
    TextEditingController controller,
    String hint, {
    bool isNumber = false,
    int maxLines = 1,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: isNumber ? TextInputType.number : TextInputType.text,
      maxLines: maxLines,
      validator:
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
          borderSide: const BorderSide(color: Color(0xFF1976D2), width: 1.5),
        ),
      ),
    );
  }
}
