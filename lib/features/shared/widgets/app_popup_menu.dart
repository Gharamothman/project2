import 'package:flutter/material.dart';

class AppPopupMenuItem<T> {
  final T value;
  final String label;
  final IconData icon;
  final bool destructive;

  const AppPopupMenuItem({
    required this.value,
    required this.label,
    required this.icon,
    this.destructive = false,
  });
}

class AppPopupMenu<T> extends StatelessWidget {
  final List<AppPopupMenuItem<T>> items;
  final ValueChanged<T> onSelected;

  const AppPopupMenu({
    super.key,
    required this.items,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<T>(
      onSelected: onSelected,
      itemBuilder: (context) {
        return items.map((item) {
          return PopupMenuItem<T>(
            value: item.value,
            child: Row(
              children: [
                Icon(
                  item.icon,
                  size: 20,
                  color: item.destructive ? Colors.red : null,
                ),
                const SizedBox(width: 12),
                Text(
                  item.label,
                  style: TextStyle(
                    color: item.destructive ? Colors.red : null,
                  ),
                ),
              ],
            ),
          );
        }).toList();
      },
    );
  }
}