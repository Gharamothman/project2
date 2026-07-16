import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/album.dart';
import '../providers/album_provider.dart';

Future<Album?> showChooseAlbumDialog({
  required BuildContext context,
}) {
  return showDialog<Album>(
    context: context,
    builder: (_) => const ChooseAlbumDialog(),
  );
}

class ChooseAlbumDialog extends ConsumerWidget {
  const ChooseAlbumDialog({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(albumControllerProvider);
    final albums = state.albums;

    return AlertDialog(
      title: const Text('اختيار ألبوم'),
      content: SizedBox(
        width: double.maxFinite,
        child: albums.isEmpty
            ? const Text('لا توجد ألبومات PixMind بعد')
            : ListView.separated(
          shrinkWrap: true,
          itemCount: albums.length,
          separatorBuilder: (_, __) => const Divider(height: 1),
          itemBuilder: (context, index) {
            final album = albums[index];

            return ListTile(
              leading: const Icon(Icons.folder_special_outlined),
              title: Text(album.name),
              subtitle: Text('${album.count} عنصر'),
              onTap: () => Navigator.of(context).pop(album),
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('إلغاء'),
        ),
      ],
    );
  }
}