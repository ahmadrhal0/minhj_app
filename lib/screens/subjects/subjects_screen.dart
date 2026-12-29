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
        'SELECT * FROM subject_lessons WHERE subject_id=? ORDER BY id', [subjectId]);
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
              child: Text('إلغاء', style: TextStyle(color: t.sub))),
          ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true), child: const Text('حفظ')),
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
              const SnackBar(content: Text('المادة موجودة مسبقاً')));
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
              child: Text('إلغاء', style: TextStyle(color: t.sub))),
          ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true), child: const Text('حفظ')),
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
    final t = context.read<ThemeProvider>().theme;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: t.card,
        title: Text('حذف المادة؟', style: TextStyle(color: t.text)),
        content: Text('سيتم حذف كل الدروس المرتبطة بها.', style: TextStyle(color: t.sub)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text('لا', style: TextStyle(color: t.sub))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حذف', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (ok == true) {
      await _db.execute('DELETE FROM subject_lessons WHERE subject_id=?', [id]);
      await _db.execute('DELETE FROM subjects WHERE id=?', [id]);
      _selectedId = null;
      _lessons = [];
      _load();
    }
  }

  Future<void> _toggleLesson(int lessonId, bool done) async {
    await _db.execute(
        'UPDATE subject_lessons SET done=? WHERE id=?', [done ? 1 : 0, lessonId]);
    await _loadLessons(_selectedId!);
    _load();
  }

  Future<void> _deleteLesson(int lessonId) async {
    await _db.execute('DELETE FROM subject_lessons WHERE id=?', [lessonId]);
    await _loadLessons(_selectedId!);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.watch<ThemeProvider>().theme;

    if (_subjects.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.menu_book, size: 64, color: t.sub),
            const SizedBox(height: 16),
            Text('لا توجد مواد بعد', style: TextStyle(color: t.sub)),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _addSubject,
              icon: const Icon(Icons.add),
              label: const Text('مادة جديدة'),
            ),
          ],
        ),
      );
    }

    final selected = _subjects.firstWhere(
      (s) => s['id'] == _selectedId,
      orElse: () => _subjects.first,
    );
    final total = (selected['total'] ?? 0) as int;
    final done = (selected['done'] ?? 0) as int;
    final pct = total == 0 ? 0 : (done * 100 / total).round();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(
              child: DropdownButton<String>(
                isExpanded: true,
                value: _selectedId.toString(),
                dropdownColor: t.card,
                style: TextStyle(color: t.text, fontSize: 14),
                icon: Icon(Icons.arrow_drop_down, color: t.btn),
                underline: Container(height: 1, color: t.sub),
                items: _subjects.map((s) {
                  return DropdownMenuItem(
                    value: s['id'].toString(),
                    child: Text(s['name']),
                  );
                }).toList(),
                onChanged: (v) {
                  if (v != null) {
                    setState(() => _selectedId = int.parse(v));
                    _loadLessons(_selectedId!);
                  }
                },
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton.icon(
              onPressed: _addSubject,
              icon: const Icon(Icons.add, size: 16),
              label: const Text('مادة جديدة'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: t.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: t.sub),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text('تقدمك في المادة',
                      style: TextStyle(color: t.text, fontSize: 16, fontWeight: FontWeight.bold)),
                  const Spacer(),
                  Text('$pct%',
                      style: TextStyle(
                          color: t.btn, fontSize: 32, fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: total == 0 ? 0 : done / total,
                  backgroundColor: t.sub,
                  color: t.btn,
                  minHeight: 8,
                ),
              ),
              const SizedBox(height: 8),
              Text('$done من $total دروس مكتملة',
                  style: TextStyle(color: t.sub, fontSize: 12)),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Text('الدروس',
                style: TextStyle(color: t.text, fontSize: 18, fontWeight: FontWeight.bold)),
            const Spacer(),
            IconButton(
              icon: Icon(Icons.delete, color: t.sub),
              tooltip: 'حذف المادة',
              onPressed: () => _deleteSubject(_selectedId!),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (_lessons.isEmpty)
          Container(
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: t.card,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: t.sub, style: BorderStyle.solid),
            ),
            child: Column(
              children: [
                Icon(Icons.menu_book, size: 64, color: t.btn),
                const SizedBox(height: 16),
                Text('لا توجد دروس بعد',
                    style: TextStyle(color: t.text, fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Text('أضف أول درس لتبدأ بمتابعة تقدمك',
                    style: TextStyle(color: t.sub, fontSize: 13)),
                const SizedBox(height: 20),
                ElevatedButton.icon(
                  onPressed: _addLesson,
                  icon: const Icon(Icons.add),
                  label: const Text('إضافة درس'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  ),
                ),
              ],
            ),
          )
        else
          ..._lessons.map((l) => _lessonTile(l, t)),
        const SizedBox(height: 16),
        if (_lessons.isNotEmpty)
          ElevatedButton.icon(
            onPressed: _addLesson,
            icon: const Icon(Icons.add),
            label: const Text('إضافة درس'),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
      ],
    );
  }

  Widget _lessonTile(Map<String, dynamic> l, dynamic t) {
    final done = (l['done'] ?? 0) == 1;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: t.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: t.sub),
      ),
      child: Row(
        children: [
          Checkbox(
            value: done,
            onChanged: (v) => _toggleLesson(l['id'] as int, v ?? false),
            activeColor: t.btn,
          ),
          Expanded(
            child: Text(
              l['title'] ?? '',
              style: TextStyle(
                color: done ? t.sub : t.text,
                fontSize: 14,
                decoration: done ? TextDecoration.lineThrough : null,
              ),
            ),
          ),
          IconButton(
            icon: Icon(Icons.delete, color: t.sub, size: 18),
            onPressed: () => _deleteLesson(l['id'] as int),
          ),
        ],
      ),
    );
  }
}