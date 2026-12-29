// lib/data/models/lesson.dart
class Lesson {
  final int? id;
  final int folderId;
  final String title;
  final String notes;
  final int done;

  const Lesson({
    this.id,
    required this.folderId,
    required this.title,
    this.notes = '',
    this.done = 0,
  });

  factory Lesson.fromMap(Map<String, dynamic> m) => Lesson(
        id: m['id'] as int?,
        folderId: (m['folder_id'] ?? 0) as int,
        title: (m['title'] ?? '') as String,
        notes: (m['notes'] ?? '') as String,
        done: (m['done'] ?? 0) as int,
      );

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'folder_id': folderId,
        'title': title,
        'notes': notes,
        'done': done,
      };
}