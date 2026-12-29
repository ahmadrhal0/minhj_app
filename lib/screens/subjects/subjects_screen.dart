// lib/screens/subjects/subjects_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/database.dart';
import '../../providers/theme_provider.dart';

class SubjectsScreen extends StatefulWidget {
  const SubjectsScreen({super.key});

  @override
  State<SubjectsScreen> createState() => _SubjectsScreenState();
}

class _SubjectsScreenState extends State<SubjectsScreen> {
  final _db = AppDatabase();
  List<Map<String, dynamic>> _subjects = [];
  int? _selectedId;
  List<Map<String, dynamic>> _lessons = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final rows = await _db.query('''
      SELECT s.id, s.name, COUNT(l.id) AS total, COALESCE(SUM(l.done), 0) AS done
      FROM subjects s
      LEFT JOIN subject_lessons l ON l.subject_id = s.id
      GROUP BY s.id
      ORDER BY s.name
    ''');
    if (!mounted) return;
    setState(() => _subjects = List<Map<String, dynamic>>.from(rows));
    if (_selectedId != null) {
      await _loadLessons(_selectedId!);
    } else if (_subjects.isNotEmpty) {
      _selectedId = _subjects.first['id'] as int;
      await _loadLessons(_selectedId!);
    }
  }

  Future<void> _loadLessons(int subjectId) async {
    final rows = await _db.query(
        'SELECT * FROM subject_lessons WHERE subject_id=? ORDER BY id',
        [subjectId]);
    if (!mounted) return;
    setState(() => _lessons = List<Map<String, dynamic>>.from(rows));
  }

  Future<void> _addSubject() async {
    final t = context.read<ThemeProvider>().theme;
    final nameCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: t.card,
        title: Text('مادة جديدة', style: TextStyle(color: t.text)),
        content: TextField(
          controller: nameCtrl,
          style: TextStyle(color: t.text),
          decoration: InputDecoration(
            labelText: 'اسم المادة',
            labelStyle: TextStyle(color: t.sub),
            filled: true,
            fillColor: t.bg,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('إلغاء', style: TextStyle(color: t.sub)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
    if (ok == true && nameCtrl.text.trim().isNotEmpty) {
      try {
        await _db.insert('subjects', {'name': nameCtrl.text.trim()});
        _load();
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('المادة موجودة مسبقاً')),
          );
        }
      }
    }
  }

  Future<void> _addLesson() async {
    if (_selectedId == null) return;
    final t = context.read<ThemeProvider>().theme;
    final titleCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: t.card,
        title: Text('درس جديد', style: TextStyle(color: t.text)),
        content: TextField(
          controller: titleCtrl,
          style: TextStyle(color: t.text),
          decoration: InputDecoration(
            labelText: 'عنوان الدرس',
            labelStyle: TextStyle(color: t.sub),
            filled: true,
            fillColor: t.bg,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('إلغاء', style: TextStyle(color: t.sub)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
    if (ok == true && titleCtrl.text.trim().isNotEmpty) {
      await _db.insert('subject_lessons', {
        'subject_id': _selectedId,
        'title': titleCtrl.text.trim(),
      });
      _load();
    }
  }

  Future<void> _deleteSubject(int id) async {
    await _db.execute('DELETE FROM subject_lessons WHERE subject_id=?', [id]);
    await _db.execute('DELETE FROM subjects WHERE id=?', [id]);
    _selectedId = null;
    _lessons = [];
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.watch<ThemeProvider>().theme;
    final selected = _subjects.firstWhere(
      (s) => s['id'] == _selectedId,
      orElse: () => {},
    );
    final total = (selected['total'] ?? 0) as int;
    final done = (selected['done'] ?? 0) as int;
    final pct = total == 0 ? 0 : (done * 100 / total).round();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Text('المواد والمناهج',
                  style: TextStyle(
                      color: t.text, fontSize: 18, fontWeight: FontWeight.bold)),
              const Spacer(),
              ElevatedButton.icon(
                onPressed: _addSubject,
                icon: const Icon(Icons.add, size: 16),
                label: const Text('مادة جديدة'),
              ),
            ],
          ),
        ),
        Expanded(
          child: Row(
            children: [
              // قائمة المواد
              SizedBox(
                width: 140,
                child: ListView(
                  children: _subjects.map((s) {
                    final sel = s['id'] == _selectedId;
                    return ListTile(
                      dense: true,
                      selected: sel,
                      selectedTileColor: t.btn.withOpacity(0.2),
                      title: Text(
                        '${s['name']}\n${s['done']}/${s['total']}',
                        style: TextStyle(
                          color: sel ? t.btn : t.text,
                          fontWeight: sel ? FontWeight.bold : FontWeight.normal,
                          fontSize: 13,
                        ),
                      ),
                      onTap: () {
                        setState(() => _selectedId = s['id'] as int);
                        _loadLessons(s['id'] as int);
                      },
                      onLongPress: () => _deleteSubject(s['id'] as int),
                    );
                  }).toList(),
                ),
              ),
              // الدروس
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${selected['name'] ?? ''} — $pct%',
                          style: TextStyle(
                              color: t.text, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      LinearProgressIndicator(
                        value: total == 0 ? 0 : done / total,
                        backgroundColor: t.sub,
                        color: t.btn,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Text('الدروس',
                              style: TextStyle(color: t.icon)),
                          const Spacer(),
                          TextButton.icon(
                            onPressed: _addLesson,
                            icon: const Icon(Icons.add, size: 16),
                            label: const Text('درس'),
                          ),
                        ],
                      ),
                      Expanded(
                        child: _lessons.isEmpty
                            ? Center(
                                child: Text('لا توجد دروس',
                                    style: TextStyle(color: t.sub)))
                            : ListView.builder(
                                itemCount: _lessons.length,
                                itemBuilder: (_, i) {
                                  final l = _lessons[i];
                                  return CheckboxListTile(
                                    title: Text(l['title'],
                                        style: TextStyle(color: t.text)),
                                    value: (l['done'] ?? 0) == 1,
                                    onChanged: (v) async {
                                      await _db.execute(
                                          'UPDATE subject_lessons SET done=? WHERE id=?',
                                          [v == true ? 1 : 0, l['id']]);
                                      _loadLessons(_selectedId!);
                                      _load();
                                    },
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}