import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/router/app_router.dart';
import '../../../data/models/album.dart';
import '../../albums/providers/album_provider.dart';
import '../../albums/widgets/create_album_dialog.dart';
import '../../shared/dialogs/confirmation_dialog.dart';
import '../../shared/dialogs/rename_dialog.dart';
import '../../shared/widgets/app_popup_menu.dart';

enum _AlbumMenuAction {
  rename,
  delete,
}

class FolderAlbumsTab extends ConsumerWidget {
  const FolderAlbumsTab({super.key});

  Future<void> _createAlbum(BuildContext context, WidgetRef ref) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => const CreateAlbumDialog(),
    );

    if (name == null || name.trim().isEmpty) return;

    await ref.read(albumControllerProvider.notifier).createAlbum(name);

    if (!context.mounted) return;

    final state = ref.read(albumControllerProvider);

    if (state.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(state.error!)),
      );
      ref.read(albumControllerProvider.notifier).clearError();
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تم إنشاء الألبوم')),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final albumState = ref.watch(albumControllerProvider);

    if (albumState.loading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.navyDeep),
      );
    }

    if (albumState.error != null && albumState.albums.isEmpty) {
      return Center(
        child: Text(
          albumState.error!,
          style: const TextStyle(color: AppColors.textSecondary),
        ),
      );
    }

    final albums = albumState.albums;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(AppSizes.md),
          child: Align(
            alignment: Alignment.centerRight,
            child: IconButton.filled(
              onPressed: () => _createAlbum(context, ref),
              icon: const Icon(Icons.add),
              tooltip: 'إنشاء ألبوم',
            ),
          ),
        ),
        Expanded(
          child: albums.isEmpty
              ? const Center(
            child: Text(
              'لا توجد ألبومات',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          )
              : ListView(
            padding: const EdgeInsets.all(AppSizes.md),
            children: [
              const _SectionTitle(title: 'الألبومات'),
              const SizedBox(height: 12),
              _AlbumsGrid(albums: albums),
            ],
          ),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;

  const _SectionTitle({
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: AppColors.textPrimary,
      ),
    );
  }
}

class _AlbumsGrid extends StatelessWidget {
  final List<Album> albums;

  const _AlbumsGrid({
    required this.albums,
  });

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      itemCount: albums.length,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: AppSizes.md,
        crossAxisSpacing: AppSizes.md,
        childAspectRatio: 0.85,
      ),
      itemBuilder: (context, index) {
        return _AlbumCard(album: albums[index]);
      },
    );
  }
}

class _AlbumCard extends ConsumerWidget {
  final Album album;

  const _AlbumCard({
    required this.album,
  });

  Future<void> _handleMenuAction(
      BuildContext context,
      WidgetRef ref,
      _AlbumMenuAction action,
      ) async {
    switch (action) {
      case _AlbumMenuAction.rename:
        await _renameAlbum(context, ref);
        break;

      case _AlbumMenuAction.delete:
        await _deleteAlbum(context, ref);
        break;
    }
  }

  Future<void> _renameAlbum(BuildContext context, WidgetRef ref) async {
    final newName = await showRenameDialog(
      context: context,
      title: 'إعادة تسمية الألبوم',
      initialValue: album.name,
    );

    if (newName == null || newName.trim().isEmpty) return;

    await ref.read(albumControllerProvider.notifier).renameAlbum(
      albumId: album.id,
      newName: newName,
    );

    if (!context.mounted) return;

    final state = ref.read(albumControllerProvider);

    if (state.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(state.error!)),
      );
      ref.read(albumControllerProvider.notifier).clearError();
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تم تغيير اسم الألبوم')),
    );
  }

  Future<void> _deleteAlbum(BuildContext context, WidgetRef ref) async {
    final confirmed = await showConfirmationDialog(
      context: context,
      title: 'حذف الألبوم',
      message: 'هل تريد حذف ألبوم "${album.name}"؟',
      cancelText: 'إلغاء',
      confirmText: 'حذف',
    );

    if (!confirmed) return;

    await ref.read(albumControllerProvider.notifier).deleteAlbum(album.id);

    if (!context.mounted) return;

    final state = ref.read(albumControllerProvider);

    if (state.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(state.error!)),
      );
      ref.read(albumControllerProvider.notifier).clearError();
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تم حذف الألبوم')),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GestureDetector(
      onTap: () {
        context.push(
          AppRoutes.customAlbumDetail,
          extra: album,
        );
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                  child: Container(
                    width: double.infinity,
                    color: AppColors.textHint.withOpacity(0.15),
                    child: const Center(
                      child: Icon(
                        Icons.folder_special_outlined,
                        color: AppColors.navyDeep,
                        size: 44,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 6,
                  right: 6,
                  child: Material(
                    color: Colors.white.withOpacity(0.9),
                    shape: const CircleBorder(),
                    child: AppPopupMenu<_AlbumMenuAction>(
                      items: [
                        AppPopupMenuItem(
                          value: _AlbumMenuAction.rename,
                          label: 'إعادة تسمية',
                          icon: Icons.edit_outlined,
                        ),
                        AppPopupMenuItem(
                          value: _AlbumMenuAction.delete,
                          label: 'حذف',
                          icon: Icons.delete_outline,
                          destructive: true,
                        ),
                      ],
                      onSelected: (action) {
                        _handleMenuAction(context, ref, action);
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            album.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '${album.count} عنصر',
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}