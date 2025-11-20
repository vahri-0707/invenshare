import 'package:flutter/material.dart';
import 'package:invenshare/models/cart_item_model.dart';
import 'package:invenshare/viewmodels/cart_viewmodel.dart';

class CartItemCard extends StatelessWidget {
  final CartItem cartItem;
  final CartViewModel cartViewModel;
  final VoidCallback? onItemRemoved;

  const CartItemCard({
    Key? key,
    required this.cartItem,
    required this.cartViewModel,
    this.onItemRemoved,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final item = cartItem.item;
    final category = item.category;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Item image (left side)
          Container(
            width: 110,
            height: 110,
            decoration: const BoxDecoration(color: Colors.white),
            child:
                item.imageUrl.isNotEmpty
                    ? Image.network(item.imageUrl, fit: BoxFit.contain)
                    : const Icon(Icons.image, color: Colors.grey, size: 48),
          ),

          const SizedBox(width: 16),

          // Content area (right side)
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                // Top row with item name and close button
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Item name and category
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.name,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: Colors.black,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            category,
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Close button
                    GestureDetector(
                      onTap: () {
                        cartViewModel.removeItem(item.id, category);
                        if (onItemRemoved != null) {
                          onItemRemoved!();
                        }
                      },
                      child: Icon(
                        Icons.close,
                        size: 22,
                        color: Colors.grey.shade500,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                // Bottom row with stock count and quantity controls
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Stock info
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${item.stock}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: Colors.black,
                          ),
                        ),
                        Text(
                          'Stocks Left',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade700,
                          ),
                        ),
                      ],
                    ),

                    // Quantity controls
                    Row(
                      children: [
                        // Decrement button
                        InkWell(
                          onTap: () {
                            if (cartItem.quantity > 1) {
                              cartViewModel.decrementItemQuantity(
                                item.id,
                                category,
                              );
                            }
                          },
                          child: Container(
                            width: 38,
                            height: 40,
                            decoration: BoxDecoration(
                              border: Border.all(color: Colors.grey.shade300),
                              borderRadius: BorderRadius.circular(2),
                            ),
                            child: Icon(
                              Icons.remove,
                              size: 15,
                              color:
                                  cartItem.quantity > 1
                                      ? Colors.black
                                      : Colors.grey.shade400,
                            ),
                          ),
                        ),

                        // Quantity display
                        Container(
                          width: 40,
                          height: 42,
                          alignment: Alignment.center,
                          child: Text(
                            '${cartItem.quantity}',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.black,
                            ),
                          ),
                        ),

                        // Increment button
                        InkWell(
                          onTap: () {
                            if (cartItem.quantity < item.stock) {
                              cartViewModel.incrementItemQuantity(
                                item.id,
                                category,
                              );
                            }
                          },
                          child: Container(
                            width: 38,
                            height: 40,
                            decoration: BoxDecoration(
                              border: Border.all(color: Colors.grey.shade300),
                              borderRadius: BorderRadius.circular(2),
                            ),
                            child: Icon(
                              Icons.add,
                              size: 16,
                              color:
                                  cartItem.quantity < item.stock
                                      ? Colors.black
                                      : Colors.grey.shade400,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
