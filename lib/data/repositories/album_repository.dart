import '../../services/album_service.dart';
import '../models/album.dart';
import '../../services/album_service.dart';

class AlbumRepository {
  final AlbumService _service;

  AlbumRepository(this._service);

  Future<List<Album>> getAlbums() {
    return _service.getAlbums();
  }

  Future<Album> createAlbum(String name) {
    return _service.createAlbum(name);
  }

  Future<void> deleteAlbum(String albumId) {
    return _service.deleteAlbum(albumId);
  }

  Future<void> renameAlbum({
    required String albumId,
    required String newName,
  }) {
    return _service.renameAlbum(
      albumId: albumId,
      newName: newName,
    );
  }

  Future<void> addAsset({
    required String albumId,
    required String assetId,
  }) {
    return _service.addAsset(
      albumId: albumId,
      assetId: assetId,
    );
  }

  Future<void> removeAsset({
    required String albumId,
    required String assetId,
  }) {
    return _service.removeAsset(
      albumId: albumId,
      assetId: assetId,
    );
  }
}