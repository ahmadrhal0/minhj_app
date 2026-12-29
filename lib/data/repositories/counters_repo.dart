// lib/data/repositories/counters_repo.dart
import '../../data/database.dart';
import '../../data/models/counter.dart';

class CountersRepository {
  final AppDatabase _db = AppDatabase();

  Future<int> create(String name, String unit) async {
    return _db.insert('counters', {'name': name, 'unit': unit});
  }

  Future<List<Counter>> all() async {
    final rows = await _db.query('SELECT * FROM counters');
    return rows.map((r) => Counter.fromMap(r)).toList();
  }

  /// زيادة/إنقاص + تسجيل في السجل اليومي
  Future<void> bump(int counterId, int delta) async {
    final row = await _db.queryOne('SELECT value FROM counters WHERE id=?', [counterId]);
    if (row == null) return;
    final current = (row['value'] ?? 0) as int;
    final actual = delta < 0 && (delta.abs() > current) ? -current : delta;
    if (actual == 0) return;

    await _db.execute('UPDATE counters SET value=value+? WHERE id=?', [actual, counterId]);
    final day = DateTime.now().toIso8601String().substring(0, 10);
    await _db.insert('counter_log', {
      'counter_id': counterId,
      'delta': actual,
      'day': day,
    });
  }

  Future<void> reset(int counterId) async {
    final row = await _db.queryOne('SELECT value FROM counters WHERE id=?', [counterId]);
    if (row != null && (row['value'] as int) > 0) {
      await bump(counterId, -(row['value'] as int));
    }
  }

  Future<int> todayDelta(int counterId) async {
    final day = DateTime.now().toIso8601String().substring(0, 10);
    final row = await _db.queryOne(
      'SELECT COALESCE(SUM(delta),0) AS s FROM counter_log WHERE counter_id=? AND day=?',
      [counterId, day],
    );
    return (row?['s'] ?? 0) as int;
  }

  Future<void> deleteWithLog(int counterId) async {
    await _db.execute('DELETE FROM counter_log WHERE counter_id=?', [counterId]);
    await _db.execute('DELETE FROM counters WHERE id=?', [counterId]);
  }
}