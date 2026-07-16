import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../data/models/album.dart';

class AlbumService {
  static const _storageKey = 'pixmind_custom_albums';

  final FlutterSecureStorage _storage;

  AlbumService({
    FlutterSecureStorage? storage,
  }) : _storage = storage ?? const FlutterSecureStorage();

  Future<List<Album>> getAlbums() async {
    final raw = await _storage.read(key: _storageKey);

    if (raw == null || raw.isEmpty) {
      return [];
    }

    final decoded = jsonDecode(raw) as List;

    return decoded
        .map((e) => Album.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveAlbums(List<Album> albums) async {
    await _storage.write(
      key: _storageKey,
      value: jsonEncode(
        albums.map((e) => e.toJson()).toList(),
      ),
    );
  }

  Future<Album> createAlbum(String name) async {
    final albums = await getAlbums();

    final trimmed = name.trim();

    if (trimmed.isEmpty) {
      throw Exception("اسم الألبوم فارغ");
    }

    final exists = albums.any(
          (e) => e.name.toLowerCase() == trimmed.toLowerCase(),
    );

    if (exists) {
      throw Exception("الألبوم موجود مسبقاً");
    }

    final album = Album(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: trimmed,
      type: AlbumType.custom,
      assetIds: const [],
    );

    albums.add(album);

    await saveAlbums(albums);

    return album;
  }

  Future<void> deleteAlbum(String albumId) async {
    final albums = await getAlbums();

    albums.removeWhere((e) => e.id == albumId);

    await saveAlbums(albums);
  }

  Future<void> renameAlbum({
    required String albumId,
    required String newName,
  }) async {
    final albums = await getAlbums();

    final index = albums.indexWhere((e) => e.id == albumId);

    if (index == -1) return;

    albums[index] = albums[index].copyWith(
      name: newName.trim(),
    );

    await saveAlbums(albums);
  }

  Future<void> addAsset({
    required String albumId,
    required String assetId,
  }) async {
    final albums = await getAlbums();

    final index = albums.indexWhere((e) => e.id == albumId);

    if (index == -1) return;

    if (!albums[index].assetIds.contains(assetId)) {
      albums[index] = albums[index].copyWith(
        assetIds: [
          ...albums[index].assetIds,
          assetId,
        ],
      );
    }

    await saveAlbums(albums);
  }

  Future<void> removeAsset({
    required String albumId,
    required String assetId,
  }) async {
    final albums = await getAlbums();

    final index = albums.indexWhere((e) => e.id == albumId);

    if (index == -1) return;

    albums[index] = albums[index].copyWith(
      assetIds: albums[index]
          .assetIds
          .where((e) => e != assetId)
          .toList(),
    );

    await saveAlbums(albums);
  }
}