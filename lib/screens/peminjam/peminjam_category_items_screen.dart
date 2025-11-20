import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:provider/provider.dart';
import 'package:invenshare/widgets/peminjam_item_card.dart';
import 'package:invenshare/viewmodels/cart_viewmodel.dart';
import 'package:invenshare/theme/app_theme.dart';
import 'peminjam_item_detail_screen.dart';

class PeminjamCategoryItemsScreen extends StatefulWidget {
  final String category;
  final String imageAsset;

  const PeminjamCategoryItemsScreen({
    Key? key, 
    required this.category, 
    required this.imageAsset,
  }) : super(key: key);

  @override
  State<PeminjamCategoryItemsScreen> createState() => _PeminjamCategoryItemsScreenState();
}

class _PeminjamCategoryItemsScreenState extends State<PeminjamCategoryItemsScreen> {
  late Stream<DatabaseEvent> _itemsStream;
  
  // Search functionality
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Set up stream to listen for items of this category
    _itemsStream = FirebaseDatabase.instance.ref('items').onValue;
    
    // Add listener to search controller
    _searchController.addListener(() {
      if (_searchController.text != _searchQuery) {
        setState(() {
          _searchQuery = _searchController.text.trim();
        });
      }
    });
  }
  
  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.category,
          style: const TextStyle(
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
      ),
      body: Column(
        children: [
          
          // Search bar with white background
          Container(
            width: double.infinity,
            color: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 16.0),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      onChanged: (value) {
                        setState(() {
                          _searchQuery = value.trim();
                        });
                      },
                      textInputAction: TextInputAction.search,
                      autofocus: false,
                      decoration: InputDecoration(
                        prefixIcon: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Image.asset(
                            'assets/images/loupe.png',
                            width: 20,
                            height: 20,
                            color: Colors.black38,
                          ),
                        ),
                        hintText: 'Search ${widget.category.toLowerCase()}...',
                        hintStyle: const TextStyle(fontSize: 14),
                        filled: true,
                        fillColor: const Color(0xFFF5F6FA),
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 0,
                          horizontal: 16,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide.none,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(
                            color: AppTheme.primaryColor,
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (_searchQuery.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(left: 8.0),
                      child: IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          setState(() {
                            _searchController.clear();
                            _searchQuery = '';
                          });
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),
          // Divider after search bar
          Divider(height: 1, color: Colors.grey.shade200),
          
          const SizedBox(height: 8),
          // Items grid
          Expanded(
            child: Container(
              color: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: StreamBuilder<DatabaseEvent>(
                stream: _itemsStream,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  
                  if (snapshot.hasError) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.error_outline, size: 48, color: Colors.red),
                          const SizedBox(height: 16),
                          const Text(
                            'Error loading items',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            snapshot.error.toString(),
                            style: const TextStyle(color: Colors.red),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    );
                  }
                  
                  final data = snapshot.data?.snapshot.value as Map<dynamic, dynamic>?;
                  
                  if (data == null || data.isEmpty) {
                    return const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.inventory_2_outlined, size: 64, color: Colors.grey),
                          SizedBox(height: 16),
                          Text(
                            'No items found',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    );
                  }
                  
                  // First filter items by category
                  var categoryFilteredItems = data.entries
                      .where((item) => (item.value['category'] ?? '') == widget.category)
                      .toList();
                      
                  // Then filter by search query if present
                  final filteredItems = _searchQuery.isEmpty
                      ? categoryFilteredItems
                      : categoryFilteredItems.where((entry) {
                          final item = entry.value;
                          final name = (item['name'] ?? '').toString().toLowerCase();
                          final description = (item['description'] ?? '').toString().toLowerCase();
                          final category = (item['category'] ?? '').toString().toLowerCase();
                          final lowercaseQuery = _searchQuery.toLowerCase();
                          
                          return name.contains(lowercaseQuery) ||
                                 description.contains(lowercaseQuery) ||
                                 category.contains(lowercaseQuery);
                        }).toList();
                  
                  if (filteredItems.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.category_outlined, size: 64, color: Colors.grey),
                          const SizedBox(height: 16),
                          Text(
                            'No ${widget.category} items found',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Check back later for updates',
                            style: TextStyle(color: Colors.grey),
                          ),
                        ],
                      ),
                    );
                  }
                  
                  return GridView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 16,
                      crossAxisSpacing: 16,
                      childAspectRatio: 0.75,
                    ),
                    itemCount: filteredItems.length,
                    itemBuilder: (context, i) {
                      final item = filteredItems[i].value;
                      final itemId = filteredItems[i].key;
                      final imageUrl = item['imageUrl'] as String? ?? '';
                      final name = item['name'] ?? '-';
                      final stock = item['stock']?.toString() ?? '0';
                      final description = item['description'] as String?;
                      final category = item['category'] as String?;

                      return PeminjamItemCard(
                        imageUrl: imageUrl,
                        name: name,
                        stock: stock,
                        onTap: () {
                          // Navigate to detail screen when item is tapped
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => ChangeNotifierProvider.value(
                                // Use .value constructor to reuse the existing CartViewModel instance
                                value: Provider.of<CartViewModel>(
                                  context,
                                  listen: false,
                                ),
                                child: PeminjamItemDetailScreen(
                                  id: itemId,
                                  name: name,
                                  imageUrl: imageUrl,
                                  stock: stock,
                                  description: description,
                                  category: category,
                                ),
                              ),
                            ),
                          );
                        },
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
