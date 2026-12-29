// lib/data/repositories/folders_repo.dart
import '../../data/database.dart';
import '../../data/models/folder.dart';

class FoldersRepository {
  final AppDatabase _db = AppDatabase();

  Future<int> create(Folder folder) async {
    final posRow = await _db.queryOne('SELECT COALESCE(MAX(pos),0)+1 AS p FROM folders');
    final pos = (posRow?['p'] ?? 1) as int;
    return _db.insert('folders', {
      'parent_id': folder.parentId,
      'name': folder.name,
      'color': folder.color,
      'icon': folder.icon,
      'cover': folder.cover,
      'pos': pos,
    });
  }

  Future<void> update(int id, Folder folder) async {
    await _db.update(
      'folders',
      {
        'name': folder.name,
        'color': folder.color,
        'icon': folder.icon,
        'cover': folder.cover,
      },
      'id=?',
      [id],
    );
  }

  Future<Folder?> get(int id) async {
    final row = await _db.queryOne('SELECT * FROM folders WHERE id=?', [id]);
    return row != null ? Folder.fromMap(row) : null;
  }

  Future<List<Folder>> childrenOf(int? parentId) async {
    final rows = parentId == null
        ? await _db.query('SELECT * FROM folders WHERE parent_id IS NULL ORDER BY pos,id')
        : await _db.query('SELECT * FROM folders WHERE parent_id=? ORDER BY pos,id', [parentId]);
    return rows.map((r) => Folder.fromMap(r)).toList();
  }

  Future<void> deleteTree(int id) async {
    await _db.execute('DELETE FROM folders WHERE id=?', [id]);
  }

  Future<void> reorder(List<int> ids) async {
    for (var i = 0; i < ids.length; i++) {
      await _db.execute('UPDATE folders SET pos=? WHERE id=?', [i, ids[i]]);
    }
  }
}