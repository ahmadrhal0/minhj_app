// lib/data/repositories/tasks_repo.dart
import '../../data/database.dart';
import '../../data/models/task.dart';

class TasksRepository {
  final AppDatabase _db = AppDatabase();

  Future<int> create(Task task) async {
    return _db.insert('tasks', {
      'title': task.title,
      'subject': task.subject,
      'lesson': task.lesson,
      'qty': task.qty,
      'done_qty': task.doneQty,
      'day': task.day,
      'start': task.start,
      'end': task.end,
      'priority': task.priority,
      'notes': task.notes,
      'status': task.status,
      'deleted': 0,
    });
  }

  Future<void> update(int id, Task task) async {
    await _db.update(
      'tasks',
      {
        'title': task.title,
        'subject': task.subject,
        'lesson': task.lesson,
        'qty': task.qty,
        'done_qty': task.doneQty,
        'day': task.day,
        'start': task.start,
        'end': task.end,
        'priority': task.priority,
        'notes': task.notes,
        'status': task.status,
      },
      'id=?',
      [id],
    );
  }

  /// جلب مع فلترة (نفس TasksRepository.filter في PySide6)
  Future<List<Task>> filter({
    String? day,
    String? status,
    String? search,
  }) async {
    String sql = 'SELECT * FROM tasks WHERE deleted=0';
    final params = <dynamic>[];

    if (day != null && day.isNotEmpty) {
      sql += ' AND day=?';
      params.add(day);
    }
    if (status != null && status.isNotEmpty) {
      sql += ' AND status=?';
      params.add(status);
    }
    if (search != null && search.isNotEmpty) {
      sql += ' AND (title LIKE ? OR subject LIKE ?)';
      params.add('%$search%');
      params.add('%$search%');
    }

    sql += " ORDER BY day, CASE priority WHEN 'عالية' THEN 1 WHEN 'متوسطة' THEN 2 WHEN 'منخفضة' THEN 3 ELSE 4 END, start";

    final rows = await _db.query(sql, params);
    return rows.map((r) => Task.fromMap(r)).toList();
  }

  Future<Task?> get(int id) async {
    final row = await _db.queryOne('SELECT * FROM tasks WHERE id=?', [id]);
    return row != null ? Task.fromMap(row) : null;
  }

  Future<void> complete(int id) async {
    await _db.execute(
      "UPDATE tasks SET status='مكتملة', done_qty=qty WHERE id=?",
      [id],
    );
  }

  Future<List<Task>> today() async {
    final d = DateTime.now().toIso8601String().substring(0, 10);
    return filter(day: d);
  }

  // ============ سلة المهملات ============

  Future<void> softDelete(int id) async {
    await _db.execute('UPDATE tasks SET deleted=1 WHERE id=?', [id]);
  }

  Future<void> restore(int id) async {
    await _db.execute('UPDATE tasks SET deleted=0 WHERE id=?', [id]);
  }

  Future<void> hardDelete(int id) async {
    await _db.execute('DELETE FROM tasks WHERE id=?', [id]);
  }

  Future<List<Task>> getDeleted() async {
    final rows = await _db.query('SELECT * FROM tasks WHERE deleted=1 ORDER BY id DESC');
    return rows.map((r) => Task.fromMap(r)).toList();
  }
}