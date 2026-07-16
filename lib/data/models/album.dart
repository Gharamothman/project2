import 'media_item.dart';

enum AlbumType {
  system,
  custom,
  smart,
  person,
}

class Album {
  final String id;
  final String name;

  /// للصور المحمّلة فعليًا، مثل ألبومات النظام
  final List<MediaItem> items;

  /// للصور المحفوظة داخل ألبومات PixMind
  final List<String> assetIds;

  final AlbumType type;
  final bool isSmartAlbum;
  final String? coverAssetId;

  const Album({
    required this.id,
    required this.name,
    this.items = const [],
    this.assetIds = const [],
    this.type = AlbumType.system,
    this.isSmartAlbum = false,
    this.coverAssetId,
  });

  int get count {
    if (assetIds.isNotEmpty) return assetIds.length;
    return items.length;
  }

  MediaItem? get coverItem {
    return items.isNotEmpty ? items.first : null;
  }

  bool get isCustomAlbum => type == AlbumType.custom;

  Album copyWith({
    String? id,
    String? name,
    List<MediaItem>? items,
    List<String>? assetIds,
    AlbumType? type,
    bool? isSmartAlbum,
    String? coverAssetId,
  }) {
    return Album(
      id: id ?? this.id,
      name: name ?? this.name,
      items: items ?? this.items,
      assetIds: assetIds ?? this.assetIds,
      type: type ?? this.type,
      isSmartAlbum: isSmartAlbum ?? this.isSmartAlbum,
      coverAssetId: coverAssetId ?? this.coverAssetId,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'assetIds': assetIds,
      'type': type.name,
      'isSmartAlbum': isSmartAlbum,
      'coverAssetId': coverAssetId,
    };
  }

  factory Album.fromJson(Map<String, dynamic> json) {
    return Album(
      id: json['id'] as String,
      name: json['name'] as String,
      assetIds: List<String>.from(json['assetIds'] ?? []),
      type: AlbumType.values.firstWhere(
            (e) => e.name == json['type'],
        orElse: () => AlbumType.custom,
      ),
      isSmartAlbum: json['isSmartAlbum'] ?? false,
      coverAssetId: json['coverAssetId'] as String?,
    );
  }
}

class PersonGroup {
  final String id;
  final String name;
  final List<String> assetIds;
  final String? coverAssetId;

  const PersonGroup({
    required this.id,
    required this.name,
    required this.assetIds,
    this.coverAssetId,
  });

  PersonGroup copyWith({String? name}) {
    return PersonGroup(
      id: id,
      name: name ?? this.name,
      assetIds: assetIds,
      coverAssetId: coverAssetId,
    );
  }
}