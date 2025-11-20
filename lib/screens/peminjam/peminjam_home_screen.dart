import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:invenshare/services/session_manager.dart';
import 'peminjam_cart_screen.dart';
import 'package:invenshare/widgets/peminjam_item_card.dart';
import 'peminjam_item_detail_screen.dart';
import 'package:invenshare/viewmodels/cart_viewmodel.dart';
import 'peminjam_category_items_screen.dart';
import 'peminjam_all_items_screen.dart';

class PeminjamHomeScreen extends StatefulWidget {
  const PeminjamHomeScreen({Key? key}) : super(key: key);

  @override
  State<PeminjamHomeScreen> createState() => _PeminjamHomeScreenState();

  static const List<Map<String, dynamic>> categories = [
    {'image': 'assets/images/icon_lab.png', 'label': 'Lab Stuffs'},
    {'image': 'assets/images/icon_electronics.png', 'label': 'Electronics'},
    {'image': 'assets/images/icon_furniture.png', 'label': 'Furniture'},
    {'image': 'assets/images/icon_books.png', 'label': 'Books'},
    {'image': 'assets/images/icon_sports.png', 'label': 'Sport Stuffs'},
  ];
}

class _PeminjamHomeScreenState extends State<PeminjamHomeScreen> {
  // Stream controller to force refresh of items data
  late Stream<DatabaseEvent> _itemsStream;

  @override
  void initState() {
    super.initState();
    _refreshItemsData();
  }

  // Method to refresh data when returning from checkout
  void _refreshItemsData() {
    _itemsStream = FirebaseDatabase.instance.ref('items').onValue;
    setState(() {}); // Trigger rebuild with fresh data
  }

  @override
  Widget build(BuildContext context) {
    final userName = context.watch<SessionManager>().userName ?? '';
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Container for top section with white background
          Container(
            width: double.infinity,
            decoration: BoxDecoration(color: Colors.white),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24.0, 16.0, 24.0, 16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 54),
                  // Header & AppBar
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Image.asset(
                              'assets/images/logo.png',
                              height: 45,
                              fit: BoxFit.contain,
                            ),
                            const SizedBox(height: 4),
                          ],
                        ),
                      ),
                      Stack(
                        children: [
                          InkWell(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder:
                                      (context) => const PeminjamCartScreen(),
                                ),
                              );
                            },
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.grey[100],
                              ),
                              child: Image.asset(
                                'assets/images/icon_cart.png',
                                width: 24,
                                height: 24,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  // Search Bar (redirects to All Items screen with autofocus)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    child: InkWell(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder:
                                (context) => const PeminjamAllItemsScreen(
                                  autoFocusSearch: true,
                                ),
                          ),
                        );
                      },
                      child: Container(
                        height: 50,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF5F6FA),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        child: Row(
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12.0,
                              ),
                              child: Image.asset(
                                'assets/images/loupe.png',
                                width: 20,
                                height: 20,
                                color: Colors.black38,
                              ),
                            ),
                            const Text(
                              'What are you looking for...?',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.black54,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  // Categories
                  const Text(
                    'Categories',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 17,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    height: 114,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 0),
                      itemCount: PeminjamHomeScreen.categories.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (context, i) {
                        final cat = PeminjamHomeScreen.categories[i];
                        return GestureDetector(
                          onTap: () {
                            // Navigate to category items screen
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder:
                                    (context) => PeminjamCategoryItemsScreen(
                                      category: cat['label'],
                                      imageAsset: cat['image'],
                                    ),
                              ),
                            );
                          },
                          child: Container(
                            width: 80,
                            child: Column(
                              children: [
                                Container(
                                  width: 70,
                                  height: 70,
                                  decoration: BoxDecoration(
                                    color: Colors.grey[100],
                                    shape: BoxShape.circle,
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.all(21.0),
                                    child: Image.asset(
                                      cat['image'],
                                      fit: BoxFit.contain,
                                      width: 12,
                                      height: 12,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Text(
                                  cat['label'],
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Colors.black87,
                                    fontWeight: FontWeight.w900,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Add space between top container and items grid
          const SizedBox(height: 14),
          // Items section
          Container(
            margin: const EdgeInsets.fromLTRB(0, 0, 0, 0),
            padding: const EdgeInsets.fromLTRB(24.0, 16.0, 24.0, 16.0),
            decoration: BoxDecoration(color: Colors.white),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(0, 0, 0, 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Items',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 18,
                          color: Colors.black87,
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder:
                                  (context) => const PeminjamAllItemsScreen(),
                            ),
                          );
                        },
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: const Text(
                          'See All',
                          style: TextStyle(color: Colors.black87, fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
                // Use a non-scrollable grid with fixed height
                StreamBuilder<DatabaseEvent>(
                  stream: _itemsStream, // Use our managed stream for fresh data
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snapshot.hasError) {
                      return const Center(child: Text('Error loading items'));
                    }
                    final data =
                        snapshot.data?.snapshot.value as Map<dynamic, dynamic>?;
                    if (data == null || data.isEmpty) {
                      return const Center(child: Text('No items found'));
                    }
                    final items = data.entries.toList();

                    // Limit to only 6 items for home screen preview
                    final limitedItems =
                        items.length > 6 ? items.sublist(0, 6) : items;

                    // Instead of calculating a fixed height, we'll just build the grid directly
                    return GridView.builder(
                      shrinkWrap:
                          true, // Important - makes grid take only needed space
                      padding: const EdgeInsets.only(top: 8),
                      physics:
                          NeverScrollableScrollPhysics(), // Disable scrolling for the grid
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisSpacing: 16,
                        crossAxisSpacing: 16,
                        childAspectRatio:
                            0.75, // Adjusted from 0.85 to 0.75 to give more vertical space
                      ),
                      itemCount: limitedItems.length,
                      itemBuilder: (context, i) {
                        final item = limitedItems[i].value;
                        final itemId = limitedItems[i].key;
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
                                builder:
                                    (context) => ChangeNotifierProvider.value(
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
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavItem(IconData icon, String label, {bool isActive = false}) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 24, color: isActive ? Colors.black : Colors.grey),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: isActive ? Colors.black : Colors.grey,
          ),
        ),
      ],
    );
  }
}
