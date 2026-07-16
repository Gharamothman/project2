import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:photo_manager_image_provider/photo_manager_image_provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/router/app_router.dart';
import '../../../data/models/album.dart';
import '../../../data/models/media_item.dart';
import '../../albums/controllers/album_selection_controller.dart';
import '../../albums/providers/album_provider.dart';
import '../../albums/widgets/choose_album_dialog.dart';
import '../../shared/dialogs/confirmation_dialog.dart';

class CustomAlbumDetailScreen extends ConsumerWidget {
  final Album album;

  const CustomAlbumDetailScreen({
    super.key,
    required this.album,
  });

  Future<List<MediaItem>> _loadItems(Album currentAlbum) async {
    final items = <MediaItem>[];

    for (final id in currentAlbum.assetIds) {
      final asset = await AssetEntity.fromId(id);
      if (asset != null) {
        items.add(MediaItem.fromAsset(asset));
      }
    }

    return items;
  }

  Future<void> _copySelectedToAlbum({
    required BuildContext context,
    required WidgetRef ref,
    required Set<String> selectedIds,
  }) async {
    if (selectedIds.isEmpty) return;

    final targetAlbum = await showChooseAlbumDialog(context: context);
    if (targetAlbum == null) return;

    await ref.read(albumControllerProvider.notifier).addAssetsToAlbum(
      albumId: targetAlbum.id,
      assetIds: selectedIds,
    );

    ref.read(albumSelectionControllerProvider.notifier).clearSelection();

    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('تم نسخ الصور إلى "${targetAlbum.name}"')),
    );
  }

  Future<void> _moveSelectedToAlbum({
    required BuildContext context,
    required WidgetRef ref,
    required Album currentAlbum,
    required Set<String> selectedIds,
  }) async {
    if (selectedIds.isEmpty) return;

    final targetAlbum = await showChooseAlbumDialog(context: context);
    if (targetAlbum == null) return;

    if (targetAlbum.id == currentAlbum.id) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('اختر ألبومًا مختلفًا للنقل')),
      );
      return;
    }

    await ref.read(albumControllerProvider.notifier).moveAssetsToAlbum(
      fromAlbumId: currentAlbum.id,
      toAlbumId: targetAlbum.id,
      assetIds: selectedIds,
    );

    ref.read(albumSelectionControllerProvider.notifier).clearSelection();

    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('تم نقل الصور إلى "${targetAlbum.name}"')),
    );
  }

  Future<void> _removeSelectedFromAlbum({
    required BuildContext context,
    required WidgetRef ref,
    required Album currentAlbum,
    required Set<String> selectedIds,
  }) async {
    if (selectedIds.isEmpty) return;

    final confirmed = await showConfirmationDialog(
      context: context,
      title: 'إزالة الصور',
      message: 'هل تريد إزالة ${selectedIds.length} صورة من الألبوم؟',
      cancelText: 'إلغاء',
      confirmText: 'إزالة',
    );

    if (!confirmed) return;

    for (final assetId in selectedIds) {
      await ref.read(albumControllerProvider.notifier).removeAssetFromAlbum(
        albumId: currentAlbum.id,
        assetId: assetId,
      );
    }

    ref.read(albumSelectionControllerProvider.notifier).clearSelection();

    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تمت إزالة الصور من الألبوم')),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final albumState = ref.watch(albumControllerProvider);
    final selectionState = ref.watch(albumSelectionControllerProvider);

    final currentAlbum = albumState.albums.firstWhere(
          (a) => a.id == album.id,
      orElse: () => album,
    );

    return Scaffold(
      backgroundColor: AppColors.lightBackground,
      appBar: AppBar(
        backgroundColor: AppColors.navyDeep,
        foregroundColor: Colors.white,
        title: selectionState.selectionMode
            ? Text('${selectionState.count} محددة')
            : Text(currentAlbum.name),
        leading: selectionState.selectionMode
            ? IconButton(
          icon: const Icon(Icons.close),
          onPressed: () {
            ref
                .read(albumSelectionControllerProvider.notifier)
                .clearSelection();
          },
        )
            : null,
        actions: selectionState.selectionMode
            ? [
          FutureBuilder<List<MediaItem>>(
            future: _loadItems(currentAlbum),
            builder: (context, snapshot) {
              final items = snapshot.data ?? [];
              final ids = items.map((e) => e.id).toList();

              return IconButton(
                tooltip: 'تحديد الكل',
                icon: const Icon(Icons.select_all),
                onPressed: ids.isEmpty
                    ? null
                    : () {
                  ref
                      .read(albumSelectionControllerProvider
                      .notifier)
                      .selectAll(ids);
                },
              );
            },
          ),
          IconButton(
            tooltip: 'نسخ إلى ألبوم',
            icon: const Icon(Icons.copy_outlined),
            onPressed: () => _copySelectedToAlbum(
              context: context,
              ref: ref,
              selectedIds: selectionState.selectedAssetIds,
            ),
          ),
          IconButton(
            tooltip: 'نقل إلى ألبوم',
            icon: const Icon(Icons.drive_file_move_outlined),
            onPressed: () => _moveSelectedToAlbum(
              context: context,
              ref: ref,
              currentAlbum: currentAlbum,
              selectedIds: selectionState.selectedAssetIds,
            ),
          ),
          IconButton(
            tooltip: 'إزالة من الألبوم',
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _removeSelectedFromAlbum(
              context: context,
              ref: ref,
              currentAlbum: currentAlbum,
              selectedIds: selectionState.selectedAssetIds,
            ),
          ),
        ]
            : null,
      ),
      body: FutureBuilder<List<MediaItem>>(
        future: _loadItems(currentAlbum),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.navyDeep),
            );
          }

          final items = snapshot.data ?? [];

          if (items.isEmpty) {
            return const Center(
              child: Text('لا توجد صور داخل هذا الألبوم بعد'),
            );
          }

          return GridView.builder(
            padding: const EdgeInsets.all(AppSizes.md),
            itemCount: items.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: AppSizes.gridCrossAxisCount,
              mainAxisSpacing: AppSizes.gridSpacing,
              crossAxisSpacing: AppSizes.gridSpacing,
            ),
            itemBuilder: (context, index) {
              final item = items[index];
              final isSelected = selectionState.isSelected(item.id);

              return GestureDetector(
                onTap: () {
                  if (selectionState.selectionMode) {
                    ref
                        .read(albumSelectionControllerProvider.notifier)
                        .toggleSelection(item.id);
                    return;
                  }

                  context.push(
                    AppRoutes.detail,
                    extra: {
                      'id': item.id,
                      'items': items,
                    },
                  );
                },
                onLongPress: () {
                  ref
                      .read(albumSelectionControllerProvider.notifier)
                      .enterSelectionMode(item.id);
                },
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppSizes.radiusSm),
                      child: Image(
                        image: AssetEntityImageProvider(
                          item.asset,
                          isOriginal: false,
                          thumbnailSize: const ThumbnailSize.square(300),
                        ),
                        fit: BoxFit.cover,
                      ),
                    ),
                    if (selectionState.selectionMode)
                      Container(
                        decoration: BoxDecoration(
                          color: isSelected
                              ? Colors.black.withOpacity(0.45)
                              : Colors.black.withOpacity(0.12),
                          borderRadius:
                          BorderRadius.circular(AppSizes.radiusSm),
                          border: Border.all(
                            color: isSelected
                                ? AppColors.mintAccent
                                : Colors.transparent,
                            width: 3,
                          ),
                        ),
                      ),
                    if (selectionState.selectionMode)
                      Positioned(
                        top: 6,
                        right: 6,
                        child: CircleAvatar(
                          radius: 13,
                          backgroundColor: isSelected
                              ? AppColors.mintAccent
                              : Colors.black54,
                          child: Icon(
                            isSelected ? Icons.check : Icons.circle_outlined,
                            color: Colors.white,
                            size: 16,
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}