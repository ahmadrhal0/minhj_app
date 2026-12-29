// lib/data/models/folder.dart
class Folder {
  final int? id;
  final int? parentId;
  final String name;
  final String color;
  final String icon;
  final String cover;
  final int pos;

  const Folder({
    this.id,
    this.parentId,
    required this.name,
    this.color = '#c9a24a',
    this.icon = '📁',
    this.cover = '',
    this.pos = 0,
  });

  factory Folder.fromMap(Map<String, dynamic> m) => Folder(
        id: m['id'] as int?,
        parentId: m['parent_id'] as int?,
        name: (m['name'] ?? '') as String,
        color: (m['color'] ?? '#c9a24a') as String,
        icon: (m['icon'] ?? '📁') as String,
        cover: (m['cover'] ?? '') as String,
        pos: (m['pos'] ?? 0) as int,
      );

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'parent_id': parentId,
        'name': name,
        'color': color,
        'icon': icon,
        'cover': cover,
        'pos': pos,
      };

  Folder copyWith({
    int? id,
    int? parentId,
    String? name,
    String? color,
    String? icon,
    String? cover,
    int? pos,
  }) {
    return Folder(
      id: id ?? this.id,
      parentId: parentId ?? this.parentId,
      name: name ?? this.name,
      color: color ?? this.color,
      icon: icon ?? this.icon,
      cover: cover ?? this.cover,
      pos: pos ?? this.pos,
    );
  }
}