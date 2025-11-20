class Item {
  final String id;
  final String name;
  final String category;
  final int stock;
  final String description;
  final String imageUrl;

  Item({
    required this.id,
    required this.name,
    required this.category,
    required this.stock,
    required this.description,
    required this.imageUrl,
  });

  factory Item.fromMap(String id, Map<String, dynamic> map) {
    // Add debug logging for stock parsing
    final stockRaw = map['stock'];
    print('ITEM_DEBUG: Creating item with ID: $id, name: ${map['name']}, raw stock value: "$stockRaw" (type: ${stockRaw?.runtimeType})');
    
    int parsedStock = 0;
    if (stockRaw != null) {
      try {
        // Try parsing the stock value
        String stockStr = stockRaw.toString();
        parsedStock = int.tryParse(stockStr) ?? 0;
        print('ITEM_DEBUG: Successfully parsed stock "$stockStr" to int: $parsedStock');
      } catch (e) {
        print('ITEM_DEBUG: Error parsing stock: $e, using default 0');
      }
    } else {
      print('ITEM_DEBUG: Stock value is null, using default 0');
    }
    
    // Create and return the Item with properly parsed stock
    return Item(
      id: id,
      name: map['name'] ?? '',
      category: map['category'] ?? '',
      stock: parsedStock,
      description: map['description'] ?? '',
      imageUrl: map['imageUrl'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'category': category,
      'stock': stock,
      'description': description,
      'imageUrl': imageUrl,
    };
  }

  Item copyWith({
    String? id,
    String? name,
    String? category,
    int? stock,
    String? description,
    String? imageUrl,
  }) {
    return Item(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      stock: stock ?? this.stock,
      description: description ?? this.description,
      imageUrl: imageUrl ?? this.imageUrl,
    );
  }
}
