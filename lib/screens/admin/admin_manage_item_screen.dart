import 'package:flutter/material.dart';
import 'package:invenshare/widgets/admin_scaffold.dart';
import 'package:invenshare/screens/admin/admin_add_items_screen.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:invenshare/widgets/admin_item_card.dart';
import 'package:provider/provider.dart';
import 'package:invenshare/viewmodels/item_viewmodel.dart';

class AdminManageItemScreen extends StatefulWidget {
  const AdminManageItemScreen({Key? key}) : super(key: key);

  @override
  State<AdminManageItemScreen> createState() => _AdminManageItemScreenState();
}

class _AdminManageItemScreenState extends State<AdminManageItemScreen> {
  final List<String> categories = [
    'All',
    'Lab Stuffs',
    'Electronics',
    'Furniture',
    'Books',
    'Sport Stuffs',
  ];
  String selectedCategory = 'All';
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();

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
    // Clean up the controller when the widget is disposed
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _showDeleteConfirmation(
    BuildContext context,
    String itemId,
  ) async {
    final shouldDelete = await showDialog<bool>(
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
                    'Delete Item?',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 22,
                      color: Colors.black,
                    ),
                    textAlign: TextAlign.left,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Are you sure you want to delete this item? This action cannot be undone.',
                    textAlign: TextAlign.left,
                    style: TextStyle(fontSize: 15, color: Colors.black87),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(false),
                        child: const Text('Cancel'),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: () => Navigator.of(context).pop(true),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                          foregroundColor: Colors.white,
                        ),
                        child: const Text('Delete'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
    );

    if (shouldDelete == true) {
      final itemVM = Provider.of<ItemViewModel>(context, listen: false);
      bool success = await itemVM.deleteItem(itemId);
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Item deleted successfully!')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(itemVM.errorMessage ?? 'Failed to delete item'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AdminScaffold(
      title: 'Manage Items',
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 24.0),
        child: Column(
          children: [
            Row(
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
                        padding: EdgeInsets.all(12),
                        child: Image.asset(
                          'assets/images/loupe.png',
                          width: 20,
                          height: 20,
                          color: Colors.black38,
                        ),
                      ),
                      hintText: 'Search items here...',
                      hintStyle: TextStyle(fontSize: 14),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: EdgeInsets.symmetric(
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
                const SizedBox(width: 12),
                SizedBox(
                  height: 48,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Color(0xFF1976D2),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: EdgeInsets.symmetric(horizontal: 18),
                      elevation: 0,
                    ),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => AdminAddItemsScreen(),
                        ),
                      );
                    },
                    child: Text(
                      'Add Item',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Category Tab Bar
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: categories.length,
                separatorBuilder: (context, i) => const SizedBox(width: 12),
                itemBuilder: (context, i) {
                  final cat = categories[i];
                  final isSelected = selectedCategory == cat;
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        selectedCategory = cat;
                      });
                    },
                    child: Container(
                      height: 48,
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 28,
                        vertical: 0,
                      ),
                      decoration: BoxDecoration(
                        color:
                            isSelected
                                ? const Color(0xFF1976D2)
                                : Colors.blue[100],
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        cat,
                        style: TextStyle(
                          color:
                              isSelected
                                  ? Colors.white
                                  : const Color(0xFF1976D2),
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: StreamBuilder<DatabaseEvent>(
                stream: FirebaseDatabase.instance.ref('items').onValue,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return Center(child: Text('Error loading items'));
                  }
                  final data =
                      snapshot.data?.snapshot.value as Map<dynamic, dynamic>?;
                  if (data == null || data.isEmpty) {
                    return const Center(child: Text('No items found'));
                  }
                  final items = data.entries.toList();
                  // Filter items by selected category and search query
                  final filteredItems =
                      items.where((entry) {
                        final item = entry.value;

                        // First filter by category
                        bool matchesCategory =
                            selectedCategory == 'All' ||
                            item['category'] == selectedCategory;

                        // If doesn't match category or search is empty, return category match result
                        if (!matchesCategory || _searchQuery.isEmpty) {
                          return matchesCategory;
                        }

                        // Then filter by search query if it exists
                        final query = _searchQuery.toLowerCase();
                        final name = (item['name'] ?? '').toLowerCase();
                        final category = (item['category'] ?? '').toLowerCase();
                        final description =
                            (item['description'] ?? '').toLowerCase();

                        return name.contains(query) ||
                            category.contains(query) ||
                            description.contains(query);
                      }).toList();

                  if (filteredItems.isEmpty) {
                    final String noItemsText =
                        _searchQuery.isNotEmpty
                            ? 'No items found matching "$_searchQuery"'
                            : 'No items found in this category';
                    return Center(child: Text(noItemsText));
                  }
                  return ListView.separated(
                    itemCount: filteredItems.length,
                    separatorBuilder:
                        (context, i) => const SizedBox(height: 12),
                    itemBuilder: (context, i) {
                      final item = filteredItems[i].value;
                      final id = filteredItems[i].key;
                      return AdminItemCard(
                        name: item['name'] ?? '',
                        category: item['category'] ?? '',
                        stock: item['stock']?.toString() ?? '',
                        onEdit: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder:
                                  (context) => AdminAddItemsScreen(
                                    itemId: id,
                                    initialData: {
                                      'name': item['name'] ?? '',
                                      'category': item['category'] ?? '',
                                      'stock': item['stock']?.toString() ?? '',
                                      'description': item['description'] ?? '',
                                      'imageUrl': item['imageUrl'],
                                    },
                                  ),
                            ),
                          );
                        },
                        onDelete: () => _showDeleteConfirmation(context, id),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
