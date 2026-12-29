// lib/data/database.dart
import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

/// قاعدة البيانات — Singleton
class AppDatabase {
  static final AppDatabase _instance = AppDatabase._();
  factory AppDatabase() => _instance;
  AppDatabase._();

  Database? _db;
  static const _dbName = 'study_book.db';
  static const _dbVersion = 2;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDb();
    return _db!;
  }

  Future<Database> _initDb() async {
    if (kIsWeb) {
      databaseFactory = databaseFactoryFfiWeb;
      return await openDatabase(
        _dbName,
        version: _dbVersion,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: (db, version) async {
          await _createSchema(db);
          await _seedDefaults(db);
        },
        onUpgrade: (db, oldVersion, newVersion) async {
          // ترقية: نضيف الجداول الجديدة
          await _createNewTables(db);
        },
      );
    }

    final dir = await getApplicationDocumentsDirectory();
    final path = join(dir.path, _dbName);
    return await openDatabase(
      path,
      version: _dbVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await _createSchema(db);
        await _seedDefaults(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        await _createNewTables(db);
      },
    );
  }

  /// إنشاء الـ 12 جدول الأساسية
  Future<void> _createSchema(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS schema_version(
        version INTEGER PRIMARY KEY,
        applied_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS settings(
        k TEXT PRIMARY KEY,
        v TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS folders(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        parent_id INTEGER,
        name TEXT NOT NULL,
        color TEXT DEFAULT '#c9a24a',
        icon TEXT DEFAULT '📁',
        cover TEXT DEFAULT '',
        pos INTEGER DEFAULT 0,
        FOREIGN KEY(parent_id) REFERENCES folders(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS lessons(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        folder_id INTEGER NOT NULL,
        title TEXT NOT NULL,
        notes TEXT DEFAULT '',
        done INTEGER DEFAULT 0,
        FOREIGN KEY(folder_id) REFERENCES folders(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS tasks(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        subject TEXT DEFAULT '',
        lesson TEXT DEFAULT '',
        qty INTEGER DEFAULT 1,
        done_qty INTEGER DEFAULT 0,
        day TEXT,
        start TEXT,
        end TEXT,
        priority TEXT DEFAULT 'متوسطة',
        notes TEXT DEFAULT '',
        status TEXT DEFAULT 'لم تبدأ',
        seconds INTEGER DEFAULT 0,
        deleted INTEGER DEFAULT 0
      )
    ''');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_tasks_day ON tasks(day)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_tasks_status ON tasks(status)');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS attachments(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        task_id INTEGER,
        path TEXT NOT NULL,
        name TEXT NOT NULL,
        FOREIGN KEY(task_id) REFERENCES tasks(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS counters(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        unit TEXT DEFAULT '',
        value INTEGER DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS counter_log(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        counter_id INTEGER,
        delta INTEGER,
        day TEXT,
        FOREIGN KEY(counter_id) REFERENCES counters(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS tables_(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        data TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS subjects(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT UNIQUE NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS subject_lessons(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        subject_id INTEGER NOT NULL,
        title TEXT NOT NULL,
        done INTEGER DEFAULT 0,
        FOREIGN KEY(subject_id) REFERENCES subjects(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS flashcards(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        question TEXT NOT NULL,
        answer TEXT NOT NULL,
        created_at TEXT,
        ease_factor REAL DEFAULT 2.5,
        interval_days INTEGER DEFAULT 0,
        repetitions INTEGER DEFAULT 0,
        next_review TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS sessions(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        task_id INTEGER,
        kind TEXT,
        seconds INTEGER,
        day TEXT,
        ts TEXT
      )
    ''');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_sessions_day ON sessions(day)');

    await db.insert('schema_version', {
      'version': 1,
      'applied_at': DateTime.now().toIso8601String(),
    });

    // الجداول الجديدة (v2)
    await _createNewTables(db);
  }

  /// إنشاء الجداول الجديدة (v2) — تُستدعى عند onCreate و onUpgrade
  Future<void> _createNewTables(Database db) async {
    // ⭐ جدول المهام المتكررة
    await db.execute('''
      CREATE TABLE IF NOT EXISTS recurring_tasks(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        task_id INTEGER,
        pattern TEXT,
        active INTEGER DEFAULT 1,
        FOREIGN KEY(task_id) REFERENCES tasks(id) ON DELETE CASCADE
      )
    ''');

    // ⭐ جدول العلامات
    await db.execute('''
      CREATE TABLE IF NOT EXISTS tags(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        task_id INTEGER,
        tag TEXT,
        FOREIGN KEY(task_id) REFERENCES tasks(id) ON DELETE CASCADE
      )
    ''');

    // ⭐ جدول العادات
    await db.execute('''
      CREATE TABLE IF NOT EXISTS habits(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        icon TEXT DEFAULT '✅',
        color TEXT DEFAULT '#42C7B7',
        target_days INTEGER DEFAULT 30,
        created_at TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS habit_log(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        habit_id INTEGER,
        day TEXT,
        done INTEGER DEFAULT 1,
        FOREIGN KEY(habit_id) REFERENCES habits(id) ON DELETE CASCADE
      )
    ''');

    // ⭐ جدول الإنجازات
    await db.execute('''
      CREATE TABLE IF NOT EXISTS achievements(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        key TEXT UNIQUE,
        unlocked_at TEXT
      )
    ''');
  }

  /// إضافة العدادات الخمسة الافتراضية
  Future<void> _seedDefaults(Database db) async {
    final res = await db.rawQuery('SELECT COUNT(*) AS n FROM counters');
    final count = Sqflite.firstIntValue(res) ?? 0;
    if (count > 0) return;

    final defaults = [
      ['كم تمريناً حللت؟', 'تمرين'],
      ['كم فقرة حفظت؟', 'فقرة'],
      ['كم درساً أنجزت؟', 'درس'],
      ['كم صفحة درست؟', 'صفحة'],
      ['كم ساعة درست؟', 'ساعة'],
    ];
    for (final item in defaults) {
      await db.insert('counters', {'name': item[0], 'unit': item[1]});
    }
  }

  // ================ عمليات CRUD عامة ================

  Future<List<Map<String, dynamic>>> query(String sql, [List<dynamic>? params]) async {
    final db = await database;
    return await db.rawQuery(sql, params);
  }

  Future<Map<String, dynamic>?> queryOne(String sql, [List<dynamic>? params]) async {
    final rows = await query(sql, params);
    return rows.isNotEmpty ? rows.first : null;
  }

  Future<int> execute(String sql, [List<dynamic>? params]) async {
    final db = await database;
    return await db.rawInsert(sql, params);
  }

  Future<int> insert(String table, Map<String, dynamic> values) async {
    final db = await database;
    return await db.insert(table, values);
  }

  Future<int> update(String table, Map<String, dynamic> values, String where, [List<dynamic>? args]) async {
    final db = await database;
    return await db.update(table, values, where: where, whereArgs: args);
  }

  Future<int> delete(String table, String where, [List<dynamic>? args]) async {
    final db = await database;
    return await db.delete(table, where: where, whereArgs: args);
  }

  // ================ الإعدادات (JSON) ================

  Future<T> getSetting<T>(String key, T defaultValue) async {
    final row = await queryOne('SELECT v FROM settings WHERE k=?', [key]);
    if (row == null) return defaultValue;
    try {
      final decoded = jsonDecode(row['v'] as String);
      return decoded as T;
    } catch (_) {
      return defaultValue;
    }
  }

  Future<void> setSetting(String key, dynamic value) async {
    final db = await database;
    await db.insert(
      'settings',
      {'k': key, 'v': jsonEncode(value)},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // ================ جلسات الدراسة ================

  Future<void> logSession(int? taskId, String kind, int seconds) async {
    if (seconds <= 0) return;
    final now = DateTime.now();
    final day = now.toIso8601String().substring(0, 10);
    await insert('sessions', {
      'task_id': taskId,
      'kind': kind,
      'seconds': seconds.toInt(),
      'day': day,
      'ts': now.toIso8601String(),
    });
    if (taskId != null && kind == 'study') {
      await execute('UPDATE tasks SET seconds=seconds+? WHERE id=?', [seconds.toInt(), taskId]);
    }
  }
}