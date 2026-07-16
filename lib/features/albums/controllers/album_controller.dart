import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/album.dart';
import '../../../data/repositories/album_repository.dart';

class AlbumState {
  final List<Album> albums;
  final bool loading;
  final String? error;

  const AlbumState({
    this.albums = const [],
    this.loading = false,
    this.error,
  });

  AlbumState copyWith({
    List<Album>? albums,
    bool? loading,
    String? error,
  }) {
    return AlbumState(
      albums: albums ?? this.albums,
      loading: loading ?? this.loading,
      error: error,
    );
  }
}

class AlbumController extends StateNotifier<AlbumState> {
  final AlbumRepository _repository;

  AlbumController(this._repository) : super(const AlbumState()) {
    loadAlbums();
  }

  Future<void> loadAlbums() async {
    state = state.copyWith(loading: true, error: null);

    try {
      final albums = await _repository.getAlbums();
      state = state.copyWith(
        albums: albums,
        loading: false,
      );
    } catch (_) {
      state = state.copyWith(
        loading: false,
        error: 'خطأ في تحميل الألبومات',
      );
    }
  }

  Future<void> createAlbum(String name) async {
    final trimmedName = name.trim();

    if (trimmedName.isEmpty) {
      state = state.copyWith(error: 'اكتب اسم الألبوم');
      return;
    }

    if (trimmedName.length > 50) {
      state = state.copyWith(error: 'اسم الألبوم طويل جدًا');
      return;
    }

    try {
      await _repository.createAlbum(trimmedName);
      await loadAlbums();
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> deleteAlbum(String albumId) async {
    try {
      await _repository.deleteAlbum(albumId);
      await loadAlbums();
    } catch (_) {
      state = state.copyWith(error: 'تعذر حذف الألبوم');
    }
  }

  Future<void> renameAlbum({
    required String albumId,
    required String newName,
  }) async {
    final trimmedName = newName.trim();

    if (trimmedName.isEmpty) {
      state = state.copyWith(error: 'اكتب اسم الألبوم');
      return;
    }

    try {
      await _repository.renameAlbum(
        albumId: albumId,
        newName: trimmedName,
      );

      await loadAlbums();
    } catch (_) {
      state = state.copyWith(error: 'تعذر تغيير اسم الألبوم');
    }
  }

  Future<void> addAssetToAlbum({
    required String albumId,
    required String assetId,
  }) async {
    try {
      await _repository.addAsset(
        albumId: albumId,
        assetId: assetId,
      );

      await loadAlbums();
    } catch (_) {
      state = state.copyWith(error: 'تعذر إضافة الصورة للألبوم');
    }
  }

  Future<void> removeAssetFromAlbum({
    required String albumId,
    required String assetId,
  }) async {
    try {
      await _repository.removeAsset(
        albumId: albumId,
        assetId: assetId,
      );

      await loadAlbums();
    } catch (_) {
      state = state.copyWith(error: 'تعذر إزالة الصورة من الألبوم');
    }
  }
  Future<void> addAssetsToAlbum({
    required String albumId,
    required Set<String> assetIds,
  }) async {
    try {
      for (final assetId in assetIds) {
        await _repository.addAsset(
          albumId: albumId,
          assetId: assetId,
        );
      }

      await loadAlbums();
    } catch (_) {
      state = state.copyWith(error: 'تعذر نسخ الصور للألبوم');
    }
  }

  Future<void> moveAssetsToAlbum({
    required String fromAlbumId,
    required String toAlbumId,
    required Set<String> assetIds,
  }) async {
    try {
      for (final assetId in assetIds) {
        await _repository.addAsset(
          albumId: toAlbumId,
          assetId: assetId,
        );

        await _repository.removeAsset(
          albumId: fromAlbumId,
          assetId: assetId,
        );
      }

      await loadAlbums();
    } catch (_) {
      state = state.copyWith(error: 'تعذر نقل الصور للألبوم');
    }
  }

  void clearError() {
    state = state.copyWith(error: null);
  }
}