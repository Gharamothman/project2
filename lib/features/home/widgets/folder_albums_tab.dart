import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:photo_manager_image_provider/photo_manager_image_provider.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/router/app_router.dart';
import '../../../data/repositories/media_repository.dart';
import '../../favorites/favorites_controller.dart';

class FolderAlbumsState {
  final List<AlbumInfo> albums;
  final bool loading;
  final String? error;

  const FolderAlbumsState({
    this.albums = const [],
    this.loading = false,
    this.error,
  });

  FolderAlbumsState copyWith({
    List<AlbumInfo>? albums,
    bool? loading,
    String? error,
  }) =>
      FolderAlbumsState(
        albums: albums ?? this.albums,
        loading: loading ?? this.loading,
        error: error,
      );
}

class FolderAlbumsController extends StateNotifier<FolderAlbumsState> {
  final MediaRepository _repo;

  FolderAlbumsController(this._repo) : super(const FolderAlbumsState()) {
    load();
  }

  Future<void> load() async {
    state = state.copyWith(loading: true);
    try {
      final albums = await _repo.getFolderAlbums();
      state = state.copyWith(albums: albums, loading: false);
    } catch (e) {
      state = state.copyWith(loading: false, error: 'Failed to load albums');
    }
  }
}

final folderAlbumsProvider =
    StateNotifierProvider<FolderAlbumsController, FolderAlbumsState>((ref) {
  return FolderAlbumsController(ref.read(mediaRepositoryProvider));
});

class FolderAlbumsTab extends ConsumerWidget {
  const FolderAlbumsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(folderAlbumsProvider);
    final favCount = ref.watch(favoritesProvider).length;

    if (state.loading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.navyDeep),
      );
    }

    if (state.error != null) {
      return Center(
        child: Text(state.error!,
            style: const TextStyle(color: AppColors.textSecondary)),
      );
    }

    final albums = state.albums;
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 18,
        crossAxisSpacing: 14,
        childAspectRatio: 0.82,
      ),
      // أول كرت دائماً = المفضلة، بعده ألبومات الجهاز.
      itemCount: albums.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return _FavoritesCard(
            count: favCount,
            onTap: () => context.push(AppRoutes.favorites),
          );
        }
        final album = albums[index - 1];
        return _AlbumCard(
          album: album,
          onTap: () => context.push(AppRoutes.albumDetail, extra: album),
        );
      },
    );
  }
}

// كرت "المفضلة" — أول كرت بالألبومات، يفتح ألبوم المفضلة.
class _FavoritesCard extends StatelessWidget {
  final int count;
  final VoidCallback onTap;
  const _FavoritesCard({required this.count, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColors.navyDeep, AppColors.skyBlue],
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.navyDeep.withOpacity(0.20),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Center(
                child: Icon(Icons.favorite_rounded,
                    color: Colors.white, size: 42),
              ),
            ),
          ),
          const SizedBox(height: 10),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 2),
            child: Text('Favorites',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary)),
          ),
          const SizedBox(height: 2),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Text('$count items',
                style: const TextStyle(
                    fontSize: 12, color: AppColors.textSecondary)),
          ),
        ],
      ),
    );
  }
}

class _AlbumCard extends StatelessWidget {
  final AlbumInfo album;
  final VoidCallback onTap;

  const _AlbumCard({required this.album, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.navyDeep.withOpacity(0.10),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: album.coverAsset != null
                    ? Image(
                        image: AssetEntityImageProvider(
                          album.coverAsset!,
                          isOriginal: false,
                          thumbnailSize: const ThumbnailSize.square(400),
                        ),
                        fit: BoxFit.cover,
                        width: double.infinity,
                        errorBuilder: (_, __, ___) => _placeholder(),
                      )
                    : _placeholder(),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  album.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${album.count} items',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _placeholder() {
    return Container(
      color: AppColors.navyDeep.withOpacity(0.06),
      child: const Center(
        child: Icon(Icons.photo_album_outlined,
            color: AppColors.textHint, size: 40),
      ),
    );
  }
}
