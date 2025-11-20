import 'package:invenshare/models/item_model.dart';

class CartItem {
  final String id;
  final Item item;
  int quantity;

  CartItem({required this.id, required this.item, this.quantity = 1});

  Map<String, dynamic> toMap() {
    return {'id': id, 'itemId': item.id, 'quantity': quantity};
  }
  
  // For transaction model compatibility
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'itemId': item.id,
      'name': item.name,
      'category': item.category,
      'quantity': quantity,
      'imageUrl': item.imageUrl,
      'stock': item.stock.toString(),
      'description': item.description,
    };
  }
  
  // For transaction model compatibility
  factory CartItem.fromJson(String id, Map<dynamic, dynamic> json) {
    return CartItem(
      id: id,
      item: Item(
        id: json['itemId'] ?? '',
        name: json['name'] ?? '',
        category: json['category'] ?? '',
        stock: int.tryParse(json['stock']?.toString() ?? '0') ?? 0,
        description: json['description'] ?? '',
        imageUrl: json['imageUrl'] ?? '',
      ),
      quantity: json['quantity'] ?? 1,
    );
  }

  factory CartItem.fromItem(Item item) {
    // Add debug logging to track item data
    print('CART_ITEM_DEBUG: Creating CartItem from Item');
    print('CART_ITEM_DEBUG: Item ID: ${item.id}');
    print('CART_ITEM_DEBUG: Item name: ${item.name}');
    print('CART_ITEM_DEBUG: Item stock: ${item.stock} (type: ${item.stock.runtimeType})');
    
    // Generate a unique ID for the cart item
    final cartItemId = DateTime.now().millisecondsSinceEpoch.toString();
    print('CART_ITEM_DEBUG: Generated cart item ID: $cartItemId');
    
    return CartItem(
      id: cartItemId,
      item: item,
      quantity: 1,
    );
  }

  void incrementQuantity() {
    if (quantity < item.stock) {
      quantity++;
    }
  }

  void decrementQuantity() {
    if (quantity > 1) {
      quantity--;
    }
  }
}
