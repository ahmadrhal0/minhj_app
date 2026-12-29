// lib/data/models/flashcard.dart
class Flashcard {
  final int? id;
  final String question;
  final String answer;
  final String createdAt;
  final double easeFactor;
  final int intervalDays;
  final int repetitions;
  final String? nextReview;

  const Flashcard({
    this.id,
    required this.question,
    required this.answer,
    this.createdAt = '',
    this.easeFactor = 2.5,
    this.intervalDays = 0,
    this.repetitions = 0,
    this.nextReview,
  });

  factory Flashcard.fromMap(Map<String, dynamic> m) => Flashcard(
        id: m['id'] as int?,
        question: (m['question'] ?? '') as String,
        answer: (m['answer'] ?? '') as String,
        createdAt: (m['created_at'] ?? '') as String,
        easeFactor: ((m['ease_factor'] ?? 2.5) as num).toDouble(),
        intervalDays: (m['interval_days'] ?? 0) as int,
        repetitions: (m['repetitions'] ?? 0) as int,
        nextReview: m['next_review'] as String?,
      );

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'question': question,
        'answer': answer,
        'created_at': createdAt,
        'ease_factor': easeFactor,
        'interval_days': intervalDays,
        'repetitions': repetitions,
        'next_review': nextReview,
      };
}