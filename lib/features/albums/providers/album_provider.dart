import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/repositories/album_repository.dart';
import '../../../services/album_service.dart';
import '../controllers/album_controller.dart';

final albumServiceProvider = Provider<AlbumService>((ref) {
  return AlbumService();
});

final albumRepositoryProvider = Provider<AlbumRepository>((ref) {
  return AlbumRepository(ref.read(albumServiceProvider));
});

final albumControllerProvider =
StateNotifierProvider<AlbumController, AlbumState>((ref) {
  return AlbumController(ref.read(albumRepositoryProvider));
});