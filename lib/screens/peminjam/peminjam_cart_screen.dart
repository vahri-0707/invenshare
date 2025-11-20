import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:invenshare/viewmodels/cart_viewmodel.dart';
import 'package:invenshare/models/cart_item_model.dart';
import 'package:invenshare/screens/peminjam/peminjam_checkout_screen.dart';
import 'package:invenshare/widgets/bottom_action_button.dart';
import 'package:invenshare/widgets/cart_item_card.dart';

class PeminjamCartScreen extends StatefulWidget {
  const PeminjamCartScreen({Key? key}) : super(key: key);

  @override
  State<PeminjamCartScreen> createState() => _PeminjamCartScreenState();
}

class _PeminjamCartScreenState extends State<PeminjamCartScreen> {
  @override
  Widget build(BuildContext context) {
    print('==================== CART SCREEN DEBUGGING ====================');
    final cartViewModel = Provider.of<CartViewModel>(context);
    print('CartScreen: Cart isEmpty=${cartViewModel.isEmpty}');
    print('CartScreen: User ID=${cartViewModel.getCurrentUserId()}');
    print('CartScreen: Categories=${cartViewModel.categories}');
    print('CartScreen: Selected category=${cartViewModel.selectedCategory}');
    print('CartScreen: Total items=${cartViewModel.allItems.length}');
    print('CartScreen: Cart state=${cartViewModel.state}');
    print(
      '==================== END CART SCREEN DEBUGGING ====================',
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'My Cart',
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
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          Consumer<CartViewModel>(
            builder: (context, cartViewModel, child) {
              if (cartViewModel.isNotEmpty) {
                return IconButton(
                  icon: Image.asset(
                    'assets/images/icon_delete.png',
                    width: 28,
                    height: 28,
                    color: Colors.black,
                  ),
                  onPressed: () {
                    showDialog(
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
                                  const Text(
                                    'Clear Cart?',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 22,
                                      color: Colors.black,
                                    ),
                                    textAlign: TextAlign.left,
                                  ),
                                  const SizedBox(height: 16),
                                  const Text(
                                    'Are you sure you want to clear your cart? All items will be removed.',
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
                                        onPressed: () => Navigator.pop(context),
                                        child: const Text('Cancel'),
                                      ),
                                      const SizedBox(width: 8),
                                      ElevatedButton(
                                        onPressed: () {
                                          cartViewModel.clearCart();
                                          Navigator.pop(context);
                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            const SnackBar(
                                              content: Text('Cart cleared'),
                                            ),
                                          );
                                        },
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.red,
                                          foregroundColor: Colors.white,
                                        ),
                                        child: const Text('Clear Cart'),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                    );
                  },
                );
              } else {
                return const SizedBox.shrink();
              }
            },
          ),
        ],
      ),
      backgroundColor: Colors.white,
      body: Consumer<CartViewModel>(
        builder: (context, cartViewModel, child) {
          if (cartViewModel.isEmpty) {
            return _buildEmptyCart();
          }

          return Column(
            children: [
              // Category tabs
              _buildCategoryTabs(cartViewModel),

              // Item list for selected category
              Expanded(child: _buildItemList(cartViewModel)),

              // Checkout button
              _buildCheckoutButton(context, cartViewModel),
            ],
          );
        },
      ),
    );
  }

  Widget _buildCategoryTabs(CartViewModel cartViewModel) {
    return Container(
      height: 40,
      margin: const EdgeInsets.symmetric(vertical: 16),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: cartViewModel.categories.length,
        separatorBuilder: (context, i) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final category = cartViewModel.categories[index];
          final isSelected = category == cartViewModel.selectedCategory;
          final itemCount = cartViewModel.getItemsByCategory(category).length;

          return GestureDetector(
            onTap: () {
              cartViewModel.setSelectedCategory(category);
            },
            child: Container(
              height: 40,
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 0),
              decoration: BoxDecoration(
                color:
                    isSelected
                        ? const Color(0xFF1976D2) // Primary blue when selected
                        : Colors.blue[100], // Light blue when not selected
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    category,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: isSelected ? Colors.white : Colors.blue[800],
                      fontSize: 14,
                    ),
                  ),
                  if (itemCount > 0) ...[
                    const SizedBox(width: 8),
                    Container(
                      decoration: BoxDecoration(
                        color: isSelected ? Colors.blue.shade200 : Colors.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      child: Text(
                        '$itemCount',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: isSelected ? Colors.white : Colors.blue[800],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildItemList(CartViewModel cartViewModel) {
    final selectedItems = cartViewModel.selectedItems;

    if (selectedItems.isEmpty) {
      return Center(
        child: Text(
          'No items in this category',
          style: TextStyle(color: Colors.grey.shade600, fontSize: 16),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
      itemCount: selectedItems.length,
      itemBuilder: (context, index) {
        final cartItem = selectedItems[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: 0.0),
          child: CartItemCard(
            cartItem: cartItem,
            cartViewModel: cartViewModel,
            onItemRemoved: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('${cartItem.item.name} removed from cart'),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildCheckoutButton(
    BuildContext context,
    CartViewModel cartViewModel,
  ) {
    final selectedCategory = cartViewModel.selectedCategory;
    final hasItems =
        selectedCategory != null &&
        cartViewModel.getItemsByCategory(selectedCategory).isNotEmpty;

    final buttonText =
        hasItems
            ? 'Checkout ${selectedCategory ?? ""}'
            : 'Select a category with items';

    return BottomActionButton(
      buttonText: buttonText,
      onPressed:
          hasItems
              ? () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder:
                        (context) =>
                            PeminjamCheckoutScreen(category: selectedCategory!),
                  ),
                );
              }
              : null,
      backgroundColor: const Color(0xFF1976D2),
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 40),
    );
  }

  Widget _buildEmptyCart() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.shopping_cart_outlined,
              size: 80,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 24),
            Text(
              'Your cart is empty',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.grey.shade700,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Add items to your cart to get started',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
            ),
          ],
        ),
      ),
    );
  }
}
