// lib/data/models/subject.dart
class Subject {
  final int? id;
  final String name;
  final int totalLessons;
  final int doneLessons;

  const Subject({
    this.id,
    required this.name,
    this.totalLessons = 0,
    this.doneLessons = 0,
  });

  int get progressPercent {
    if (totalLessons == 0) return 0;
    return ((doneLessons * 100) / totalLessons).clamp(0, 100).toInt();
  }

  factory Subject.fromMap(Map<String, dynamic> m) => Subject(
        id: m['id'] as int?,
        name: (m['name'] ?? '') as String,
        totalLessons: (m['total'] ?? 0) as int,
        doneLessons: (m['done'] ?? 0) as int,
      );
}

class SubjectLesson {
  final int? id;
  final int subjectId;
  final String title;
  final int done;

  const SubjectLesson({
    this.id,
    required this.subjectId,
    required this.title,
    this.done = 0,
  });

  factory SubjectLesson.fromMap(Map<String, dynamic> m) => SubjectLesson(
        id: m['id'] as int?,
        subjectId: (m['subject_id'] ?? 0) as int,
        title: (m['title'] ?? '') as String,
        done: (m['done'] ?? 0) as int,
      );
}