import 'package:flutter/material.dart';

class PeminjamItemCard extends StatelessWidget {
  final String imageUrl;
  final String name;
  final String stock;
  final VoidCallback? onTap;

  const PeminjamItemCard({
    Key? key,
    required this.imageUrl,
    required this.name,
    required this.stock,
    this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Get the width from the context
    final screenWidth = MediaQuery.of(context).size.width;
    // Calculate the card width (screen width / 2 - horizontal padding)
    final cardWidth =
        (screenWidth / 2) - 24; // Accounting for padding and spacing

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: cardWidth,
        decoration: BoxDecoration(color: Colors.white),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image section with slightly modified aspect ratio
            AspectRatio(
              aspectRatio:
                  1.05, // Slightly wider than tall to save vertical space
              child: Container(
                color: Colors.grey[100],
                child:
                    imageUrl.isNotEmpty
                        ? Image.network(
                          imageUrl,
                          fit: BoxFit.cover,
                          errorBuilder:
                              (context, error, stackTrace) => Image.asset(
                                'assets/images/microscope.png',
                                fit: BoxFit.cover,
                              ),
                        )
                        : Image.asset(
                          'assets/images/microscope.png',
                          fit: BoxFit.cover,
                        ),
              ),
            ),
            const SizedBox(height: 4),

            // Text section with absolutely minimal spacing
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 8.0,
                vertical: 4.0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                      fontSize: 13, // Slightly smaller font
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  // No SizedBox height spacer
                  Text(
                    'Amounts: $stock',
                    style: const TextStyle(color: Colors.black54, fontSize: 11),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
