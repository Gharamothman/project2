import 'package:flutter/material.dart';

import '../../../core/constants/app_sizes.dart';

enum DetailOptionAction {
  info,
  ocr,
  addToAlbum,
  moveToAlbum,
}

Future<DetailOptionAction?> showDetailOptionsSheet({
  required BuildContext context,
}) {
  return showModalBottomSheet<DetailOptionAction>(
    context: context,
    backgroundColor: const Color(0xFF1C2B3A),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    builder: (_) => const DetailOptionsSheet(),
  );
}

class DetailOptionsSheet extends StatelessWidget {
  const DetailOptionsSheet({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSizes.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 20),
          _Opt(
            icon: Icons.info_outline,
            label: 'File Info',
            action: DetailOptionAction.info,
          ),
          _Opt(
            icon: Icons.text_fields,
            label: 'Extract Text (OCR)',
            action: DetailOptionAction.ocr,
          ),
          _Opt(
            icon: Icons.photo_album_outlined,
            label: 'Add to Album',
            action: DetailOptionAction.addToAlbum,
          ),
          _Opt(
            icon: Icons.drive_file_move_outline,
            label: 'Move to Album',
            action: DetailOptionAction.moveToAlbum,
          ),
        ],
      ),
    );
  }
}

class _Opt extends StatelessWidget {
  final IconData icon;
  final String label;
  final DetailOptionAction action;

  const _Opt({
    required this.icon,
    required this.label,
    required this.action,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: Colors.white70),
      title: Text(
        label,
        style: const TextStyle(color: Colors.white),
      ),
      onTap: () => Navigator.of(context).pop(action),
    );
  }
}