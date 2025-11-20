import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:invenshare/models/cart_model.dart';
import 'package:invenshare/models/item_model.dart';
import 'package:invenshare/models/cart_item_model.dart';

enum CartState { idle, loading, error }

enum CartAddStatus { success, error, maxCategoriesReached }

class CartViewModel extends ChangeNotifier {
  final Cart _cart = Cart();
  CartState state = CartState.idle;
  String? errorMessage;
  String? _userId;

  // Set user ID for cart operations
  void setUserId(String userId) {
    print('Setting user ID in CartViewModel: $userId');
    // Important: Clear any existing cart data before changing users
    _cart.clear();
    state = CartState.idle;
    errorMessage = null;

    // Set the new user ID
    _userId = userId;

    // Log to verify the actual user ID being used
    print('CART NOW USING USER ID: $_userId');

    // Immediately notify listeners that the cart is loading
    state = CartState.loading;
    notifyListeners();

    // Load existing cart from Firebase when user ID is set
    _loadCartFromFirebase();
  }

  // Reference to user's cart in Firebase
  DatabaseReference? get _cartRef {
    if (_userId == null) {
      print('Cart ref is null because userId is null');
      return null;
    }
    print('Creating cart ref for userId: $_userId');
    return FirebaseDatabase.instance.ref('carts/$_userId');
  }

  // Getters to expose cart properties
  List<CartItem> get allItems => _cart.allItems;
  List<String> get categories => _cart.categories;
  String? get selectedCategory => _cart.selectedCategory;
  bool get isEmpty => _cart.isEmpty;
  bool get isNotEmpty => !_cart.isEmpty;
  int get totalItemCount => _cart.totalItemCount;
  List<CartItem> get selectedItems => 
      _cart.selectedCategory != null 
        ? _cart.getItemsByCategory(_cart.selectedCategory!) 
        : [];

  // Setter for selected category
  set selectedCategory(String? category) {
    _cart.selectedCategory = category;
    notifyListeners();
  }

  // Set selected category
  void setSelectedCategory(String category) {
    _cart.selectedCategory = category;
    notifyListeners();
  }

  // Get items by category
  List<CartItem> getItemsByCategory(String category) {
    return _cart.getItemsByCategory(category);
  }

  // Get the current user ID assigned to this cart
  String? getCurrentUserId() {
    return _userId;
  }

  // Detach user from cart (nullify userId but keep cart content)
  Future<void> detachUser() async {
    print('DEBUG: Detaching user ID (was: $_userId)');
    _userId = null;
    notifyListeners();
    print('DEBUG: User detached from cart');
  }

  // Load cart from Firebase
  Future<void> _loadCartFromFirebase() async {
    print('====================== CART DEBUGGING ======================');
    print('Loading cart from Firebase for userId: $_userId');
    print('Cart state: $state');
    print('Cart empty? ${_cart.isEmpty ? "YES" : "NO"}');
    print('Cart categories: ${_cart.categories}');

    if (_userId == null) {
      print('WARNING: Cannot load cart - userId is null');
      state = CartState.idle;
      notifyListeners();
      return;
    }

    try {
      print('Getting snapshot from Firebase at: carts/$_userId');
      final snapshot = await _cartRef!.get();
      print('Firebase cart snapshot exists: ${snapshot.exists}');
      print('Firebase cart snapshot value: ${snapshot.value}');

      // Clear current cart first to avoid duplicate items
      _cart.clear();
      print('Cart cleared, now empty: ${_cart.isEmpty}');

      // If cart exists in Firebase, load it
      if (snapshot.exists && snapshot.value != null) {
        final cartData = snapshot.value as Map<dynamic, dynamic>;
        print('Cart data from Firebase: $cartData');

        // Process categories and items
        if (cartData.containsKey('categories') && 
            cartData['categories'] != null) {
          final categoriesData = cartData['categories'] as Map<dynamic, dynamic>;
          print('Categories found: ${categoriesData.length}');
          print('Category names: ${categoriesData.keys.toList()}');
          
          // Create a list to track categories with actual items
          final List<String> validCategories = [];

          // Process each category
          for (final categoryKey in categoriesData.keys) {
            final category = categoryKey.toString();
            
            // Skip empty categories
            if (category.trim().isEmpty) {
              print('Skipping empty category name');
              continue;
            }
            
            print('Processing category: $category');
            
            // Check if this category has items
            if (categoriesData[categoryKey] != null && 
                categoriesData[categoryKey]['items'] != null) {
              final itemsData = categoriesData[categoryKey]['items'] as Map<dynamic, dynamic>;
              print(
                'Found ${itemsData.length} items in category: $category',
              );
              print('Item IDs: ${itemsData.keys.toList()}');

              // Process each item in this category
              for (final itemIdKey in itemsData.keys) {
                final itemId = itemIdKey.toString();
                final itemData = itemsData[itemIdKey] as Map<dynamic, dynamic>?;
                
                print('Loading item $itemId');
                
                // FIRST: Try to use the item details stored directly in the cart data
                // This is more reliable after app restart since we stored complete item details
                if (itemData != null && 
                    itemData.containsKey('name') && 
                    itemData.containsKey('category') && 
                    itemData.containsKey('stock')) {
                    
                  print('CART_DEBUG: Using item details stored in cart document');
                  
                  // Get quantity (default to 1)
                  final quantity = itemData['quantity'] as int? ?? 1;
                  print('CART_DEBUG: Item quantity: $quantity');
                  
                  // Get stored item details - use the itemId if we have the 'itemId' field, otherwise use the cart item id
                  final originalItemId = itemData.containsKey('itemId') ? itemData['itemId']?.toString() ?? itemId : itemId;
                  final itemStockStr = itemData['stock']?.toString() ?? '1';
                  final itemStock = int.tryParse(itemStockStr) ?? 1;
                  print('CART_DEBUG: Stored stock value: $itemStock');
                  
                  // Get additional details with fallbacks to prevent empty values
                  final itemName = itemData['name']?.toString() ?? 'Unknown Item';
                  
                  // Get category - first try from item data, then use the category from the loop if available
                  // Critically important: use the outer category variable to correctly maintain category associations
                  final String? itemDataCategory = itemData['category']?.toString();
                  final itemCategory = (itemDataCategory != null && itemDataCategory.isNotEmpty) 
                      ? itemDataCategory
                      : category.isNotEmpty ? category : 'Uncategorized';
                      
                  final itemDesc = itemData['description']?.toString() ?? '';
                  final itemImgUrl = itemData['imageUrl']?.toString() ?? '';
                  
                  print('CART_DEBUG: Creating item from cart data with:');
                  print('CART_DEBUG: - ID: $originalItemId');
                  print('CART_DEBUG: - Name: $itemName');
                  print('CART_DEBUG: - Category: $itemCategory'); // Critical to ensure category is correct
                  print('CART_DEBUG: - Stock: $itemStock');
                  
                  // Create Item object using the details stored in the cart
                  // Crucially using the correct category to ensure items are properly associated
                  final item = Item(
                    id: originalItemId,
                    name: itemName,
                    category: itemCategory, // Using either stored category or the outer category variable
                    description: itemDesc,
                    stock: itemStock > 0 ? itemStock : 1, // Ensure the stock is at least 1
                    imageUrl: itemImgUrl,
                  );
                  
                  // Add item to cart
                  print('CART_DEBUG: Adding item to cart: ${item.name} in category: ${item.category}');
                  final success = _cart.addItem(item);
                  print('CART_DEBUG: Added item to cart: ${success ? "SUCCESS" : "FAILED"}');
                  
                  // Track this as a valid category if the item was added successfully
                  if (success && !validCategories.contains(itemCategory)) {
                    validCategories.add(itemCategory);
                    print('CART_DEBUG: Added $itemCategory to valid categories list');
                  }
                  
                  // Update quantity if needed
                  if (quantity > 1 && success) {
                    print('CART_DEBUG: Updating quantity to $quantity');
                    for (int i = 1; i < quantity; i++) {
                      _cart.incrementItemQuantity(originalItemId, itemCategory);
                    }
                  }
                  
                  // Skip to the next item in the loop
                  continue;
                }
                
                // FALLBACK: If no details in cart data, fetch from items collection
                print('CART_DEBUG: Item details not found in cart, fetching from database');
                
                // Get quantity (default to 1)
                final quantity = itemData?['quantity'] as int? ?? 1;
                
                // Get item details from database
                print('CART_DEBUG: Fetching item details from Firebase: items/$itemId');
                final itemRef = FirebaseDatabase.instance.ref('items/$itemId');
                final itemSnapshot = await itemRef.get();
                print('CART_DEBUG: Item exists in database: ${itemSnapshot.exists}');
                
                // Process item if it exists in the database
                if (itemSnapshot.exists && itemSnapshot.value != null) {
                  final itemDetails = itemSnapshot.value as Map<dynamic, dynamic>;
                  
                  // Determine the structure of item details
                  Map<dynamic, dynamic> actualItemDetails;
                  
                  // Check if data is directly under itemId (flat structure)
                  if (itemDetails.containsKey('name') && 
                      itemDetails.containsKey('category')) {
                    print('CART_DEBUG: Found item details directly under item ID');
                    actualItemDetails = itemDetails;
                  } 
                  // Structure with details under a 'details' key
                  else if (itemDetails.containsKey('details') && 
                           itemDetails['details'] is Map) {
                    print('CART_DEBUG: Found item details under a "details" key');
                    actualItemDetails = itemDetails['details'] as Map<dynamic, dynamic>;
                  } 
                  // Use entire item details if we can't determine structure
                  else {
                    print('CART_DEBUG: Using entire itemDetails object');
                    actualItemDetails = itemDetails;
                  }
                  
                  // Get stock value
                  int stock = 0;
                  try {
                    final stockStr = actualItemDetails['stock']?.toString() ?? '0';
                    stock = int.tryParse(stockStr) ?? 0;
                    print('CART_DEBUG: Stock value from database: $stock');
                  } catch (e) {
                    print('CART_DEBUG: Error parsing stock: $e, using default 1');
                    stock = 1;
                  }
                  
                  // Create Item object
                  final item = Item(
                    id: itemId,
                    name: actualItemDetails['name'] ?? '',
                    category: actualItemDetails['category'] ?? '',
                    description: actualItemDetails['description'] ?? '',
                    stock: stock > 0 ? stock : 1, // Ensure stock is at least 1
                    imageUrl: actualItemDetails['imageUrl'] ?? '',
                  );

                  print('Created item object: ${item.name} (${item.category})');

                  // Add item to cart
                  final success = _cart.addItem(item);
                  print(
                    'Added item ${item.name} to cart: ${success ? "SUCCESS" : "FAILED"}',
                  );

                  // Update quantity if needed
                  if (quantity > 1) {
                    for (int i = 1; i < quantity; i++) {
                      _cart.incrementItemQuantity(itemId, category);
                    }
                    print('Updated quantity for ${item.name} to $quantity');
                  }
                } else {
                  print('WARNING: Item $itemId not found in database');
                }
              }
            } else {
              print('No items found for category: $category');
            }
          }
          
          // Process the list of valid categories we collected
          print('CART_DEBUG: Valid categories after processing: $validCategories');
          
          // Handle the case where we have items but no valid categories
          // This can happen if all items were loaded without proper category associations
          if (validCategories.isEmpty && !_cart.isEmpty) {
            print('CART_DEBUG: We have items but no valid categories, creating a default category');
            // Create a default category
            const defaultCategory = 'Uncategorized';
            
            // Get all items that might be in limbo
            final allItems = _cart.allItems;
            print('CART_DEBUG: Found ${allItems.length} items without proper category associations');
            
            // Clear the cart and re-add all items with the default category
            _cart.clear();
            
            // Re-add all items with the default category
            for (final item in allItems) {
              final newItem = Item(
                id: item.item.id,
                name: item.item.name,
                category: defaultCategory, // Force the default category
                description: item.item.description,
                stock: item.item.stock,
                imageUrl: item.item.imageUrl,
              );
              
              // Add the item to the cart with the default category
              final success = _cart.addItem(newItem);
              print('CART_DEBUG: Re-added item ${newItem.name} with default category: $success');
              
              // Update quantity if needed
              if (success && item.quantity > 1) {
                for (int i = 1; i < item.quantity; i++) {
                  _cart.incrementItemQuantity(item.item.id, defaultCategory);
                }
              }
            }
            
            // Add the default category to the valid categories list
            validCategories.add(defaultCategory);
            print('CART_DEBUG: Added default category: $defaultCategory');
          }
          
          // Set selected category if specified in Firebase
          if (cartData['selectedCategory'] != null) {
            final selectedCategory = cartData['selectedCategory'] as String;
            print('CART_DEBUG: Selected category in Firebase: $selectedCategory');
            
            // Only set the selected category if it exists in the cart
            if (_cart.categories.contains(selectedCategory)) {
              _cart.selectedCategory = selectedCategory;
              print('CART_DEBUG: Setting selected category to: $selectedCategory');
            } else if (_cart.categories.isNotEmpty) {
              // If the selected category doesn't exist, select the first available one
              _cart.selectedCategory = _cart.categories.first;
              print('CART_DEBUG: Selected category not found, setting to first available: ${_cart.categories.first}');
            }
          } else if (_cart.categories.isNotEmpty) {
            // No selected category in Firebase, but categories exist, select the first one
            _cart.selectedCategory = _cart.categories.first;
            print('CART_DEBUG: No selected category in Firebase, setting to first available: ${_cart.categories.first}');
          }
        } else {
          print('No categories found in cart data');
        }
      } else {
        print('No existing cart found in Firebase for user: $_userId');
      }

      state = CartState.idle;
      print('Cart loaded successfully');
      print(
        'Final cart state: isEmpty=${_cart.isEmpty}, categories=${_cart.categories}, selectedCategory=${_cart.selectedCategory}',
      );
    } catch (e) {
      print('ERROR loading cart: $e');
      state = CartState.idle;
    }

    // Notify listeners about cart changes
    print('Notifying listeners about cart changes');
    notifyListeners();
  }

  // Save cart to Firebase
  Future<void> _saveCartToFirebase() async {
    if (_userId == null || _userId!.isEmpty) {
      print('DEBUG: Cannot save cart, no user ID');
      return;
    }

    if (_cartRef == null) {
      print('DEBUG: Cannot save cart, cart reference is null');
      return;
    }

    try {
      print('DEBUG: Saving cart for user $_userId');
      
      // First check if the cart is completely empty
      if (_cart.isEmpty) {
        print('DEBUG: Cart is completely empty, removing entire cart from Firebase');
        await _cartRef!.remove();
        print('DEBUG: Empty cart node removed from Firebase');
        return;
      }
      
      // Convert cart to a format that can be saved to Firebase
      final Map<String, dynamic> cartData = {
        'categories': {},
        'lastUpdated': DateTime.now().millisecondsSinceEpoch,
      };
      
      // Add selected category if present
      if (_cart.selectedCategory != null) {
        cartData['selectedCategory'] = _cart.selectedCategory;
        print('DEBUG: Set selected category: ${_cart.selectedCategory}');
      }

      // Get all categories
      final categories = _cart.categories; // Using the getter defined in Cart model
      print('DEBUG: Found ${categories.length} categories to save');
      print('DEBUG: Category names: $categories');

      // For each category, save its items
      for (final category in categories) {
        print('DEBUG: Processing category "$category"');
        
        // Skip empty category names
        if (category.trim().isEmpty) {
          print('DEBUG: Skipping empty category name');
          continue;
        }
        
        final items = _cart.getItemsByCategory(category);
        print('DEBUG: Found ${items.length} items in category "$category"');
        
        // Skip empty categories
        if (items.isEmpty) {
          print('DEBUG: Category $category is empty, skipping');
          continue;
        }
        
        // Create map for this category
        final Map<String, dynamic> categoryData = {
          'items': {}
        };
        
        // Add each item to the category with complete details
        for (final item in items) {
          print('DEBUG: Adding item ${item.id} (${item.item.name}) to category "$category"');
          
          // CRITICAL FIX: Always use the original item ID as the key, not the cart item ID
          // This ensures we can find the items later by their original ID in the items collection
          final itemId = item.item.id; // Use the actual item ID, not the cart item ID
          
          // Store complete item details directly in the cart item to survive app restarts
          categoryData['items'][itemId] = {
            'quantity': item.quantity,
            'itemId': itemId, // Store the actual item ID explicitly
            'name': item.item.name,
            'category': item.item.category,
            'stock': item.item.stock,
            'description': item.item.description,
            'imageUrl': item.item.imageUrl,
          };
          
          print('CART_DEBUG: Stored item with ID $itemId and name ${item.item.name}');
          
          print('DEBUG: Saved item details: ${categoryData['items'][itemId]}');
        }
        
        // Add this category to cart data
        cartData['categories'][category] = categoryData;
        print('DEBUG: Added category $category with ${items.length} items to cart data');
      }

      // Add timestamp to track when the cart was last updated
      cartData['updatedAt'] = ServerValue.timestamp;

      // If the cart has categories, set the selected category
      if (_cart.categories.isNotEmpty) {
        // Save selected category if there is one and it's not empty
        if (_cart.selectedCategory != null &&
            _cart.selectedCategory!.trim().isNotEmpty &&
            _cart.categories.contains(_cart.selectedCategory)) {
          cartData['selectedCategory'] = _cart.selectedCategory;
          print('DEBUG: Setting selected category to: ${_cart.selectedCategory}');
        } else {
          // If no valid selected category, select the first available one
          cartData['selectedCategory'] = _cart.categories.first;
          _cart.selectedCategory = _cart.categories.first;
          print('DEBUG: No valid selected category, setting to: ${_cart.categories.first}');
        }
      } else {
        // If cart is empty, remove the selected category
        cartData['selectedCategory'] = null;
        print('DEBUG: No categories in cart, clearing selected category');
      }

      print('DEBUG: Final cart data to save: $cartData');

      // Save to Firebase
      await _cartRef!.set(cartData);
      print('DEBUG: Cart saved successfully to Firebase');
    } catch (e) {
      print('DEBUG: Error saving cart to Firebase: $e');
      // Don't update UI state here, just log the error
    }
  }

  // Check if an item can be added to the cart
  bool canAddItem(Item item) {
    // Check if adding this category would exceed the limit
    if (!_cart.canAddCategory(item.category)) {
      return false;
    }
    
    // Check stock availability
    if (item.stock <= 0) {
      return false;
    }
    
    return true;
  }
  
  // Get error message for why an item can't be added
  String getAddToCartErrorMessage(Item item) {
    if (!_cart.canAddCategory(item.category)) {
      return "You've reached the maximum of ${Cart.MAX_CATEGORIES} categories in your cart";
    }
    
    if (item.stock <= 0) {
      return "This item is out of stock";
    }
    
    return "";
  }

  // Add an item to the cart
  Future<CartAddStatus> addItem(Item item) async {
    print('CART_DEBUG: Adding item ${item.name} to cart with stock: ${item.stock}');
    state = CartState.loading;
    notifyListeners();

    try {
      // Validate the item has a stock value
      if (item.stock <= 0) {
        print('CART_DEBUG: Cannot add item with zero or negative stock: ${item.stock}');
        errorMessage = "This item is out of stock";
        state = CartState.error;
        notifyListeners();
        return CartAddStatus.error;
      }
      
      // Check if adding this category would exceed the limit
      if (!_cart.canAddCategory(item.category)) {
        print('CART_DEBUG: Cannot add item: maximum categories reached');
        errorMessage =
            "You've reached the maximum of ${Cart.MAX_CATEGORIES} categories in your cart";
        state = CartState.error;
        notifyListeners();
        return CartAddStatus.maxCategoriesReached;
      }
      
      // Create a deep copy of the item to avoid reference issues
      final itemCopy = Item(
        id: item.id,
        name: item.name,
        category: item.category,
        stock: item.stock, // Ensure stock is properly copied
        description: item.description,
        imageUrl: item.imageUrl,
      );
      
      print('CART_DEBUG: Created copy of item with stock: ${itemCopy.stock}');

      // Add item to cart
      final success = _cart.addItem(itemCopy);
      
      // If failed to add item
      if (!success) {
        print('CART_DEBUG: Failed to add item to cart: internal error');
        errorMessage = "Failed to add item to cart";
        state = CartState.error;
        notifyListeners();
        return CartAddStatus.error;
      }
      
      // Save to Firebase and update UI
      print('CART_DEBUG: Item added to cart, saving to Firebase');
      await _saveCartToFirebase();
      
      state = CartState.idle;
      notifyListeners();
      return CartAddStatus.success;
    } catch (e) {
      print('CART_DEBUG: Error adding item to cart: $e');
      errorMessage = "Failed to add item to cart: ${e.toString()}";
      state = CartState.idle;
      notifyListeners();
      return CartAddStatus.error;
    }
  }
  
  // Remove an item from the cart
  Future<void> removeItem(String itemId, String category) async {
    print('Removing item $itemId from cart (category: $category)');
    _cart.removeItem(itemId, category);
    await _saveCartToFirebase();
    notifyListeners();
  }
  
  // Remove item by ID (compatibility method)
  Future<void> removeItemById(String itemId) async {
    final category = _cart.getItemCategory(itemId);
    if (category != null) {
      await removeItem(itemId, category);
    }
  }
  
  // Increment item quantity
  Future<void> incrementItemQuantity(String itemId, String category) async {
    print('Incrementing quantity for item $itemId in category $category');
    _cart.incrementItemQuantity(itemId, category);
    await _saveCartToFirebase();
    notifyListeners();
  }
  
  // Increment item quantity (compatibility method)
  Future<void> incrementItemQuantityById(String itemId) async {
    final category = _cart.getItemCategory(itemId);
    if (category != null) {
      await incrementItemQuantity(itemId, category);
    }
  }
  
  // Decrement item quantity
  Future<void> decrementItemQuantity(String itemId, String category) async {
    print('Decrementing quantity for item $itemId in category $category');
    _cart.decrementItemQuantity(itemId, category);
    await _saveCartToFirebase();
    notifyListeners();
  }
  
  // Decrement item quantity (compatibility method)
  Future<void> decrementItemQuantityById(String itemId) async {
    final category = _cart.getItemCategory(itemId);
    if (category != null) {
      await decrementItemQuantity(itemId, category);
    }
  }
  
  // Check if an item is in the cart
  bool isItemInCart(String itemId) {
    return _cart.isItemInCart(itemId);
  }
  
  // Get the category of an item if it exists in the cart
  String? getItemCategory(String itemId) {
    return _cart.getItemCategory(itemId);
  }
  
  // Clear a specific category
  Future<void> clearCategory(String category) async {
    print('DEBUG: Clearing category $category');
    _cart.clearCategory(category);
    
    // If there's a valid user ID, update Firebase directly to ensure category is removed
    if (_userId != null && _cartRef != null) {
      try {
        print('DEBUG: Removing category $category from Firebase for user: $_userId');
        // Directly remove this category node instead of saving the entire cart
        await _cartRef!.child('categories/$category').remove();
        print('DEBUG: Category $category successfully removed from Firebase');
        
        // If this was the selected category, we need to update selected category in Firebase
        if (_cart.selectedCategory == category) {
          if (_cart.categories.isNotEmpty) {
            // Set the first available category as selected
            _cart.selectedCategory = _cart.categories[0];
            await _cartRef!.update({'selectedCategory': _cart.selectedCategory});
            print('DEBUG: Updated selected category to: ${_cart.selectedCategory}');
          } else {
            // No categories left, remove selected category
            await _cartRef!.child('selectedCategory').remove();
            print('DEBUG: No categories left, removed selected category');
          }
        }
      } catch (e) {
        print('DEBUG: Error removing category from Firebase: $e');
        // Fall back to saving the full cart if direct removal fails
        await _saveCartToFirebase();
      }
    } else {
      print('DEBUG: No valid user ID or cart reference, skipping Firebase update');
    }
    
    notifyListeners();
  }
  
  // Clear the cart
  Future<void> clearCart() async {
    print('Clearing cart');
    _cart.clear();

    if (_userId != null && _cartRef != null) {
      try {
        // Instead of saving an empty cart, completely remove the cart node
        print('Removing cart data from Firebase for user: $_userId');
        await _cartRef!.remove();
        print('Cart data successfully removed from Firebase');
      } catch (e) {
        print('Error removing cart from Firebase: $e');
      }
    } else {
      print('Cannot remove cart from Firebase: userId or cartRef is null');
    }

    notifyListeners();
  }
  
  // Force a complete reset of the cart (IMPORTANT: preserves Firebase data)
  Future<void> forceReset() async {
    print('DEBUG: Force resetting cart (locally only)');
    
    // FIXED: We no longer delete the cart data from Firebase
    // This ensures cart data persists between login sessions
    // Just detach the Firebase reference without deleting the data
    if (_userId != null && _cartRef != null) {
      print('DEBUG: Detaching from Firebase cart for user: $_userId (data preserved)');
      // We don't call remove() anymore, just detach the references
    }
    
    // Clear local state only
    _userId = null;
    // Don't delete the Firebase data, just detach from it
    // This ensures the cart data persists between logins
    // No need to set _cartRef = null as it will be reinitialized on next login
    _cart.clear();
    state = CartState.idle;
    errorMessage = null;
    notifyListeners();
    print('DEBUG: Local cart reset complete. Is empty? ${_cart.isEmpty}');
  }
  
  // Detach user and reset cart (for logout)
  Future<void> reset() async {
    print('Resetting cart (for logout)');
    
    // Clear user ID
    _userId = null;
    
    // Clear the cart and reset state
    _cart.clear();
    state = CartState.idle;
    errorMessage = null;
    
    notifyListeners();
  }
  
  // Clear error status
  void clearError() {
    errorMessage = null;
    state = CartState.idle;
    notifyListeners();
  }
  
  // Prepare cart for checkout
  Future<Map<String, dynamic>> prepareForCheckout({
    required String nim,
    required String phoneNumber,
    required String reason,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    print('Preparing cart for checkout');
    
    // Get the selected category
    final category = _cart.selectedCategory;
    
    // Validate selected category
    if (category == null || category.isEmpty) {
      print('No category selected for checkout');
      errorMessage = "Please select a category to checkout";
      state = CartState.error;
      notifyListeners();
      return {'success': false, 'message': 'No category selected'};
    }
    
    // Get items for the selected category
    final categoryItems = _cart.getItemsByCategory(category);
    
    if (categoryItems.isEmpty) {
      print('Selected category is empty');
      errorMessage = "The selected category is empty";
      state = CartState.error;
      notifyListeners();
      return {'success': false, 'message': 'Selected category is empty'};
    }
    
    state = CartState.loading;
    notifyListeners();
    
    try {
      // Format dates
      final startDateStr = startDate.toIso8601String();
      final endDateStr = endDate.toIso8601String();
      
      // Create checkout data
      final checkoutData = {
        'category': category,
        'items': categoryItems.map((cartItem) => {
          'itemId': cartItem.item.id,
          'name': cartItem.item.name,
          'quantity': cartItem.quantity,
          'imageUrl': cartItem.item.imageUrl,
        }).toList(),
        'nim': nim,
        'phoneNumber': phoneNumber,
        'reason': reason,
        'startDate': startDateStr,
        'endDate': endDateStr,
        'createdAt': DateTime.now().toIso8601String(),
      };
      
      // Successful preparation
      state = CartState.idle;
      notifyListeners();
      return {
        'success': true,
        'data': checkoutData,
      };
    } catch (e) {
      print('Error preparing checkout: $e');
      errorMessage = "Failed to submit request: ${e.toString()}";
      state = CartState.error;
      notifyListeners();
      return {'success': false, 'message': e.toString()};
    }
  }
}
