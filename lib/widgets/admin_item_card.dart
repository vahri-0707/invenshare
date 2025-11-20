import 'package:flutter/material.dart';

class AdminItemCard extends StatelessWidget {
  final String name;
  final String category;
  final String stock;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const AdminItemCard({
    Key? key,
    required this.name,
    required this.category,
    required this.stock,
    this.onEdit,
    this.onDelete,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE5E7EB), width: 1),
      ),
      child: Column(
        children: [
          // Top row with checkbox and actions
          Container(
            height: 48,
            decoration: BoxDecoration(
              color: const Color(0xFFF3F4F6),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(8),
                topRight: Radius.circular(8),
              ),
            ),
            padding: const EdgeInsets.only(left: 12, right: 4),
            child: Row(
              children: [
                // Just the checkbox
                SizedBox(
                  width: 24,
                  height: 24,
                  child: Checkbox(
                    value: false,
                    onChanged: (_) {},
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(4),
                    ),
                    side: const BorderSide(
                      color: Color(0xFF6B7280),
                      width: 1.5,
                    ),
                    fillColor: MaterialStateProperty.all(Colors.white),
                    checkColor: const Color(0xFF6B7280),
                  ),
                ),
                const Spacer(),
                // Action buttons
                IconButton(
                  icon: Image.asset(
                    'assets/images/icon_delete.png',
                    width: 24,
                    height: 24,
                    color: Colors.black87,
                  ),
                  onPressed: onDelete,
                  splashRadius: 24,
                  visualDensity: VisualDensity.compact,
                ),
                SizedBox(width: 4),
                IconButton(
                  icon: Image.asset(
                    'assets/images/icon_edit.png',
                    width: 24,
                    height: 24,
                    color: Colors.black87,
                  ),
                  onPressed: onEdit,
                  splashRadius: 24,
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
          ),

          // Info rows
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                _infoRow('Product Name', name),
                const Divider(
                  height: 1,
                  thickness: 1,
                  color: Color(0xFFF3F4F6),
                ),
                _infoRow('Category', category),
                const Divider(
                  height: 1,
                  thickness: 1,
                  color: Color(0xFFF3F4F6),
                ),
                _infoRow('Stock', stock),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 120, // Fixed width for labels
            child: Text(
              label,
              style: const TextStyle(
                color: Color(0xFF6B7280),
                fontWeight: FontWeight.w500,
                fontSize: 14,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.w500,
                fontSize: 14,
                color: Colors.black87,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
