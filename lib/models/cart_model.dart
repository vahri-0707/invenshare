import 'package:invenshare/models/cart_item_model.dart';
import 'package:invenshare/models/item_model.dart';

class Cart {
  // Store items grouped by category
  Map<String, List<CartItem>> _categoryItems = {};
  String? _selectedCategory;

  // Maximum number of categories allowed
  static const int MAX_CATEGORIES = 5;

  // Getters
  bool get isEmpty => _categoryItems.isEmpty;
  bool get isNotEmpty => _categoryItems.isNotEmpty;
  int get categoryCount => _categoryItems.length;

  // Get all categories
  List<String> get categories => _categoryItems.keys.toList();

  // Get the currently selected category
  String? get selectedCategory => _selectedCategory;

  // Set the selected category
  set selectedCategory(String? category) {
    if (category == null || _categoryItems.containsKey(category)) {
      _selectedCategory = category;
    }
  }

  // Get all items (flattened)
  List<CartItem> get allItems {
    List<CartItem> result = [];
    _categoryItems.forEach((_, items) => result.addAll(items));
    return result;
  }

  // Get items for a specific category
  List<CartItem> getItemsByCategory(String category) {
    return _categoryItems[category] ?? [];
  }

  // Get items for the selected category
  List<CartItem> get selectedItems {
    if (_selectedCategory == null) return [];
    return _categoryItems[_selectedCategory!] ?? [];
  }

  // Get total number of items across all categories
  int get totalItemCount {
    int count = 0;
    _categoryItems.forEach((_, items) => count += items.length);
    return count;
  }

  // Get total quantity of items across all categories
  int get totalQuantity {
    int quantity = 0;
    _categoryItems.forEach((_, items) {
      for (var item in items) {
        quantity += item.quantity;
      }
    });
    return quantity;
  }

  // Get total quantity for a specific category
  int getCategoryQuantity(String category) {
    int quantity = 0;
    final items = _categoryItems[category] ?? [];
    for (var item in items) {
      quantity += item.quantity;
    }
    return quantity;
  }

  // Check if adding another category would exceed the limit
  bool canAddCategory(String category) {
    if (_categoryItems.containsKey(category)) {
      return true; // Already exists, so it's allowed
    }
    return _categoryItems.length < MAX_CATEGORIES;
  }

  // Add an item to the cart
  bool addItem(Item item) {
    final category = item.category;

    // Check if adding a new category would exceed the limit
    if (!_categoryItems.containsKey(category) &&
        _categoryItems.length >= MAX_CATEGORIES) {
      return false; // Can't add more categories
    }

    // Initialize category list if it doesn't exist
    if (!_categoryItems.containsKey(category)) {
      _categoryItems[category] = [];
    }

    // Check if item already exists in this category
    final itemsList = _categoryItems[category]!;
    final existingItemIndex = itemsList.indexWhere(
      (cartItem) => cartItem.item.id == item.id,
    );

    if (existingItemIndex >= 0) {
      // Item already exists, just increment quantity
      itemsList[existingItemIndex].incrementQuantity();
    } else {
      // Add new item to cart
      itemsList.add(CartItem.fromItem(item));
    }

    // If this is the first item, auto-select this category
    if (_selectedCategory == null) {
      _selectedCategory = category;
    }

    return true;
  }

  // Remove an item from the cart
  void removeItem(String itemId, String category) {
    if (!_categoryItems.containsKey(category)) return;

    _categoryItems[category]!.removeWhere(
      (cartItem) => cartItem.item.id == itemId,
    );

    // If this category is now empty, remove it
    if (_categoryItems[category]!.isEmpty) {
      _categoryItems.remove(category);

      // If the removed category was selected, select another one if available
      if (_selectedCategory == category) {
        _selectedCategory =
            _categoryItems.isNotEmpty ? _categoryItems.keys.first : null;
      }
    }
  }

  // Update quantity of an item
  void updateQuantity(String itemId, String category, int quantity) {
    if (!_categoryItems.containsKey(category)) return;

    final itemList = _categoryItems[category]!;
    final itemIndex = itemList.indexWhere(
      (cartItem) => cartItem.item.id == itemId,
    );
    if (itemIndex >= 0) {
      // Ensure quantity is within valid range
      final item = itemList[itemIndex];
      final newQuantity = quantity.clamp(1, item.item.stock);
      itemList[itemIndex].quantity = newQuantity;
    }
  }

  // Increment item quantity
  void incrementItemQuantity(String itemId, String category) {
    if (!_categoryItems.containsKey(category)) return;

    final itemList = _categoryItems[category]!;
    final itemIndex = itemList.indexWhere(
      (cartItem) => cartItem.item.id == itemId,
    );
    if (itemIndex >= 0) {
      itemList[itemIndex].incrementQuantity();
    }
  }

  // Decrement item quantity
  void decrementItemQuantity(String itemId, String category) {
    if (!_categoryItems.containsKey(category)) return;

    final itemList = _categoryItems[category]!;
    final itemIndex = itemList.indexWhere(
      (cartItem) => cartItem.item.id == itemId,
    );
    if (itemIndex >= 0) {
      itemList[itemIndex].decrementQuantity();
    }
  }

  // Check if an item is in the cart (in any category)
  bool isItemInCart(String itemId) {
    for (var items in _categoryItems.values) {
      if (items.any((cartItem) => cartItem.item.id == itemId)) {
        return true;
      }
    }
    return false;
  }

  // Get the category of an item if it exists in the cart
  String? getItemCategory(String itemId) {
    for (var entry in _categoryItems.entries) {
      if (entry.value.any((cartItem) => cartItem.item.id == itemId)) {
        return entry.key;
      }
    }
    return null;
  }

  // Clear items from a specific category
  void clearCategory(String category) {
    _categoryItems.remove(category);
    if (_selectedCategory == category) {
      _selectedCategory =
          _categoryItems.isNotEmpty ? _categoryItems.keys.first : null;
    }
  }

  // Clear the entire cart
  void clear() {
    _categoryItems.clear();
    _selectedCategory = null;
  }
}
