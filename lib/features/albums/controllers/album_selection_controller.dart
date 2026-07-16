import 'package:flutter_riverpod/flutter_riverpod.dart';

class AlbumSelectionState {
  final Set<String> selectedAssetIds;
  final bool selectionMode;

  const AlbumSelectionState({
    this.selectedAssetIds = const {},
    this.selectionMode = false,
  });

  int get count => selectedAssetIds.length;

  bool get hasSelection => selectedAssetIds.isNotEmpty;

  bool isSelected(String assetId) {
    return selectedAssetIds.contains(assetId);
  }

  AlbumSelectionState copyWith({
    Set<String>? selectedAssetIds,
    bool? selectionMode,
  }) {
    return AlbumSelectionState(
      selectedAssetIds: selectedAssetIds ?? this.selectedAssetIds,
      selectionMode: selectionMode ?? this.selectionMode,
    );
  }
}

class AlbumSelectionController extends StateNotifier<AlbumSelectionState> {
  AlbumSelectionController() : super(const AlbumSelectionState());

  void enterSelectionMode(String assetId) {
    state = AlbumSelectionState(
      selectionMode: true,
      selectedAssetIds: {assetId},
    );
  }

  void toggleSelection(String assetId) {
    final updated = {...state.selectedAssetIds};

    if (updated.contains(assetId)) {
      updated.remove(assetId);
    } else {
      updated.add(assetId);
    }

    state = AlbumSelectionState(
      selectionMode: updated.isNotEmpty,
      selectedAssetIds: updated,
    );
  }

  void selectAll(List<String> assetIds) {
    state = AlbumSelectionState(
      selectionMode: true,
      selectedAssetIds: assetIds.toSet(),
    );
  }

  void clearSelection() {
    state = const AlbumSelectionState();
  }
}

final albumSelectionControllerProvider =
StateNotifierProvider<AlbumSelectionController, AlbumSelectionState>((ref) {
  return AlbumSelectionController();
});