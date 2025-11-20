import 'package:flutter/material.dart';
import 'package:invenshare/theme/app_theme.dart';
import 'package:provider/provider.dart';
import 'package:invenshare/viewmodels/cart_viewmodel.dart';
import 'package:invenshare/models/item_model.dart';
import 'package:invenshare/widgets/bottom_action_button.dart';

class PeminjamItemDetailScreen extends StatefulWidget {
  final String id;
  final String name;
  final String imageUrl;
  final String stock;
  final String? description;
  final String? category;

  const PeminjamItemDetailScreen({
    Key? key,
    required this.id,
    required this.name,
    required this.imageUrl,
    required this.stock,
    this.description,
    this.category,
  }) : super(key: key);

  @override
  State<PeminjamItemDetailScreen> createState() =>
      _PeminjamItemDetailScreenState();
}

class _PeminjamItemDetailScreenState extends State<PeminjamItemDetailScreen> {
  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final cartViewModel = Provider.of<CartViewModel>(context);

    // Create an Item object from passed parameters
    final item = Item(
      id: widget.id,
      name: widget.name,
      category: widget.category ?? 'Uncategorized',
      stock: int.tryParse(widget.stock) ?? 0,
      description: widget.description ?? '',
      imageUrl: widget.imageUrl,
    );

    // Check if this item can be added to cart (same category constraint)
    final bool canAddToCart = cartViewModel.canAddItem(item);
    final String errorMessage = cartViewModel.getAddToCartErrorMessage(item);

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // Image at the top
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SizedBox(
              width: double.infinity,
              height: screenWidth,
              child: Stack(
                children: [
                  // Item image
                  Positioned.fill(
                    child:
                        widget.imageUrl.isNotEmpty
                            ? Image.network(
                              widget.imageUrl,
                              fit: BoxFit.cover,
                              errorBuilder:
                                  (_, __, ___) => Container(
                                    color: Colors.grey.shade300,
                                    child: const Icon(
                                      Icons.image_not_supported,
                                      color: Colors.white54,
                                      size: 80,
                                    ),
                                  ),
                            )
                            : Container(color: Colors.grey.shade300),
                  ),
                  // Back button
                  Positioned(
                    top: MediaQuery.of(context).viewPadding.top + 8,
                    left: 12,
                    child: IconButton(
                      icon: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: Image.asset(
                          'assets/images/icon_chevron_left.png',
                          width: 20,
                          height: 20,
                        ),
                      ),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Content container with details
          Positioned(
            top: MediaQuery.of(context).size.width * 1.0,
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(60),
                  topRight: Radius.circular(60),
                ),
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 18, 24, 36),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Item name and amount row
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // Item name
                        Expanded(
                          child: Text(
                            widget.name,
                            style: const TextStyle(
                              fontSize: 20.5,
                              color: Colors.black87,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        // Total amount
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey.shade300),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text(
                                'Amount:',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                widget.stock,
                                style: const TextStyle(
                                  fontSize: 16,
                                  color: Colors.black,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    // Category information
                    if (widget.category != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 26,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          widget.category!,
                          style: TextStyle(
                            fontSize: 14,
                            color: const Color(0xFF1976D2),
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],

                    // Item description
                    if (widget.description != null &&
                        widget.description!.isNotEmpty) ...[
                      Text(
                        widget.description!,
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.black87,
                          height: 1.5,
                        ),
                        textAlign: TextAlign.justify,
                      ),
                      const SizedBox(height: 24),
                    ],
                  ],
                ),
              ),
            ),
          ),

          // Add to Cart button at the bottom
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: BottomActionButton(
              buttonText: 'Add to Cart',
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 40),
              onPressed:
                  cartViewModel.canAddItem(item)
                      ? () async {
                        final result = await cartViewModel.addItem(item);
                        if (result == CartAddStatus.success) {
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('${item.name} added to cart'),
                              action: SnackBarAction(
                                label: 'VIEW CART',
                                onPressed: () {
                                  Navigator.pushNamed(
                                    context,
                                    '/peminjam/cart',
                                  );
                                },
                              ),
                            ),
                          );
                        } else if (result ==
                            CartAddStatus.maxCategoriesReached) {
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                cartViewModel.errorMessage ??
                                    'Cannot add item: maximum categories reached',
                              ),
                              duration: const Duration(seconds: 3),
                            ),
                          );
                        }
                      }
                      : () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              cartViewModel.getAddToCartErrorMessage(item),
                            ),
                            duration: const Duration(seconds: 3),
                          ),
                        );
                      },
            ),
          ),
        ],
      ),
    );
  }
}
