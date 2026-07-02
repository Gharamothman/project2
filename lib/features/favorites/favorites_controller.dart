import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Favorites = a virtual album of asset IDs, persisted with SharedPreferences.
/// Works for both photos and videos.
class FavoritesController extends StateNotifier<Set<String>> {
  FavoritesController() : super(const {}) {
    _load();
  }

  static const _key = 'favorite_asset_ids';

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    state = (p.getStringList(_key) ?? const <String>[]).toSet();
  }

  bool isFavorite(String id) => state.contains(id);

  Future<void> toggle(String id) async {
    final next = Set<String>.from(state);
    if (!next.remove(id)) next.add(id);
    state = next;
    final p = await SharedPreferences.getInstance();
    await p.setStringList(_key, next.toList());
  }
}

final favoritesProvider =
    StateNotifierProvider<FavoritesController, Set<String>>(
  (ref) => FavoritesController(),
);
