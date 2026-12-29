// lib/data/repositories/flashcards_repo.dart
import '../../data/database.dart';
import '../../data/models/flashcard.dart';

class FlashcardsRepository {
  final AppDatabase _db = AppDatabase();

  Future<int> add(String question, String answer) async {
    final now = DateTime.now().toIso8601String();
    return _db.insert('flashcards', {
      'question': question,
      'answer': answer,
      'created_at': now,
    });
  }

  Future<List<Flashcard>> all() async {
    final rows = await _db.query('SELECT * FROM flashcards');
    return rows.map((r) => Flashcard.fromMap(r)).toList();
  }

  Future<List<Flashcard>> dueToday() async {
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final rows = await _db.query(
      'SELECT * FROM flashcards WHERE next_review IS NULL OR next_review <= ?',
      [today],
    );
    return rows.map((r) => Flashcard.fromMap(r)).toList();
  }

  /// خوارزمية SM-2 (نفس flashcards_repo.py)
  Future<void> review(int cardId, int quality) async {
    final row = await _db.queryOne('SELECT * FROM flashcards WHERE id=?', [cardId]);
    if (row == null) return;

    double ef = ((row['ease_factor'] ?? 2.5) as num).toDouble();
    int interval = (row['interval_days'] ?? 0) as int;
    int reps = (row['repetitions'] ?? 0) as int;

    if (quality < 3) {
      reps = 0;
      interval = 1;
    } else {
      if (reps == 0) {
        interval = 1;
      } else if (reps == 1) {
        interval = 6;
      } else {
        interval = (interval * ef).round();
      }
      reps++;
      ef = ef + (0.1 - (5 - quality) * (0.08 + (5 - quality) * 0.02));
      if (ef < 1.3) ef = 1.3;
    }

    final nextReview = DateTime.now().add(Duration(days: interval)).toIso8601String().substring(0, 10);
    await _db.execute(
      'UPDATE flashcards SET ease_factor=?, interval_days=?, repetitions=?, next_review=? WHERE id=?',
      [ef, interval, reps, nextReview, cardId],
    );
  }

  Future<void> delete(int id) async {
    await _db.execute('DELETE FROM flashcards WHERE id=?', [id]);
  }
}