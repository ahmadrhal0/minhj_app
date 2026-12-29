// lib/screens/library/library_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/database.dart';
import '../../data/models/folder.dart';
import '../../data/models/lesson.dart';
import '../../data/repositories/folders_repo.dart';
import '../../providers/theme_provider.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  final _repo = FoldersRepository();
  final _db = AppDatabase();
  int? _currentFolderId;
  List<Folder> _folders = [];
  List<Lesson> _lessons = [];
  String _search = '';

  static const _icons = ['📁', '📘', '📗', '📕', '📙', '🧪', '📐', '🌍', '✍️', '💻', '🎨', '⚖️', '🩺', '🕌'];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final folders = await _repo.childrenOf(_currentFolderId);
    final filtered = _search.isEmpty ? folders : folders.where((f) => f.name.contains(_search)).toList();

    List<Lesson> lessons = [];
    if (_currentFolderId != null) {
      final rows = await _db.query('SELECT * FROM lessons WHERE folder_id=? ORDER BY id', [_currentFolderId]);
      lessons = rows.map((r) => Lesson.fromMap(r)).toList();
    }
    if (!mounted) return;
    setState(() {
      _folders = filtered;
      _lessons = lessons;
    });
  }

  Future<void> _goUp() async {
    if (_currentFolderId == null) return;
    final f = await _repo.get(_currentFolderId!);
    setState(() {
      _currentFolderId = f?.parentId;
      _search = '';
    });
    _load();
  }

  Future<void> _enter(Folder f) async {
    setState(() => _currentFolderId = f.id);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.watch<ThemeProvider>().theme;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              if (_currentFolderId != null)
                IconButton(icon: Icon(Icons.arrow_back, color: t.text), onPressed: _goUp),
              Expanded(
                child: TextField(
                  style: TextStyle(color: t.text),
                  decoration: InputDecoration(
                    hintText: '🔍 بحث...',
                    hintStyle: TextStyle(color: t.sub),
                    filled: true,
                    fillColor: t.card,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: t.sub)),
                    prefixIcon: Icon(Icons.search, color: t.icon),
                  ),
                  onChanged: (v) {
                    _search = v;
                    _load();
                  },
                ),
              ),
              IconButton(
                icon: Icon(Icons.create_new_folder, color: t.btn),
                tooltip: 'مجلد جديد',
                onPressed: _addFolderDialog,
              ),
            ],
          ),
        ),
        // المجلدات — قائمة
        if (_folders.isNotEmpty)
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: _folders.length,
              itemBuilder: (_, i) => _folderTile(_folders[i], t),
            ),
          ),
        // الدروس
        if (_currentFolderId != null) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                Text('الدروس', style: TextStyle(color: t.text, fontWeight: FontWeight.bold, fontSize: 15)),
                const Spacer(),
                ElevatedButton.icon(onPressed: _addLessonDialog, icon: const Icon(Icons.add, size: 16), label: const Text('درس جديد')),
              ],
            ),
          ),
          Expanded(
            child: _lessons.isEmpty
                ? Center(child: Text('لا توجد دروس بعد.', style: TextStyle(color: t.sub)))
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    itemCount: _lessons.length,
                    itemBuilder: (_, i) => _lessonTile(_lessons[i], t),
                  ),
          ),
        ],
      ],
    );
  }

  Widget _folderTile(Folder f, dynamic t) {
    return Card(
      color: t.card,
      margin: const EdgeInsets.only(bottom: 6),
      child: ListTile(
        onTap: () => _enter(f),
        onLongPress: () => _editFolderDialog(f),
        leading: Text(f.icon, style: const TextStyle(fontSize: 28)),
        title: Text(f.name, style: TextStyle(color: t.text, fontWeight: FontWeight.bold)),
        trailing: Icon(Icons.arrow_forward, color: t.sub),
      ),
    );
  }

  Widget _lessonTile(Lesson l, dynamic t) {
    return Card(
      color: t.card,
      margin: const EdgeInsets.only(bottom: 6),
      child: ListTile(
        onTap: () => _editLessonDialog(l),
        leading: Icon(l.done == 1 ? Icons.check_circle : Icons.description, color: l.done == 1 ? Colors.green : t.icon),
        title: Text(l.title, style: TextStyle(color: t.text)),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: Icon(Icons.check, color: t.sub),
              onPressed: () async {
                await _db.execute('UPDATE lessons SET done=1-done WHERE id=?', [l.id]);
                _load();
              },
            ),
            IconButton(
              icon: Icon(Icons.delete, color: t.sub),
              onPressed: () => _confirmDeleteLesson(l),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDeleteLesson(Lesson l) async {
    final t = context.read<ThemeProvider>().theme;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: t.card,
        title: Text('حذف الدرس؟', style: TextStyle(color: t.text)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('لا', style: TextStyle(color: t.sub))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حذف', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (ok == true) {
      await _db.execute('DELETE FROM lessons WHERE id=?', [l.id]);
      _load();
    }
  }

  Future<void> _addFolderDialog() async {
    final t = context.read<ThemeProvider>().theme;
    final nameCtrl = TextEditingController();
    String icon = '📁';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) => AlertDialog(
          backgroundColor: t.card,
          title: Text('مجلد جديد', style: TextStyle(color: t.text)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                style: TextStyle(color: t.text),
                decoration: InputDecoration(labelText: 'الاسم', labelStyle: TextStyle(color: t.sub), filled: true, fillColor: t.bg),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                children: _icons.map((i) => GestureDetector(
                  onTap: () => setSt(() => icon = i),
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(color: icon == i ? t.btn : t.bg, borderRadius: BorderRadius.circular(8)),
                    child: Text(i, style: const TextStyle(fontSize: 20)),
                  ),
                )).toList(),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('إلغاء', style: TextStyle(color: t.sub))),
            ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حفظ')),
          ],
        ),
      ),
    );
    if (ok == true && nameCtrl.text.trim().isNotEmpty) {
      await _repo.create(Folder(parentId: _currentFolderId, name: nameCtrl.text.trim(), icon: icon));
      _load();
    }
  }

  Future<void> _editFolderDialog(Folder f) async {
    final t = context.read<ThemeProvider>().theme;
    final nameCtrl = TextEditingController(text: f.name);
    String icon = f.icon;
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) => AlertDialog(
          backgroundColor: t.card,
          title: Text('تعديل مجلد', style: TextStyle(color: t.text)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                style: TextStyle(color: t.text),
                decoration: InputDecoration(labelText: 'الاسم', labelStyle: TextStyle(color: t.sub), filled: true, fillColor: t.bg),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                children: _icons.map((i) => GestureDetector(
                  onTap: () => setSt(() => icon = i),
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(color: icon == i ? t.btn : t.bg, borderRadius: BorderRadius.circular(8)),
                    child: Text(i, style: const TextStyle(fontSize: 20)),
                  ),
                )).toList(),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, 'delete'), child: const Text('حذف', style: TextStyle(color: Colors.red))),
            TextButton(onPressed: () => Navigator.pop(ctx, 'cancel'), child: Text('إلغاء', style: TextStyle(color: t.sub))),
            ElevatedButton(onPressed: () => Navigator.pop(ctx, 'save'), child: const Text('حفظ')),
          ],
        ),
      ),
    );
    if (result == 'save' && nameCtrl.text.trim().isNotEmpty) {
      await _repo.update(f.id!, f.copyWith(name: nameCtrl.text.trim(), icon: icon));
      _load();
    } else if (result == 'delete') {
      await _repo.deleteTree(f.id!);
      _load();
    }
  }

  Future<void> _addLessonDialog() async {
    final t = context.read<ThemeProvider>().theme;
    final titleCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: t.card,
        title: Text('درس جديد', style: TextStyle(color: t.text)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleCtrl,
              style: TextStyle(color: t.text),
              decoration: InputDecoration(labelText: 'العنوان', labelStyle: TextStyle(color: t.sub), filled: true, fillColor: t.bg),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: notesCtrl,
              maxLines: 4,
              style: TextStyle(color: t.text),
              decoration: InputDecoration(labelText: 'الملاحظات', labelStyle: TextStyle(color: t.sub), filled: true, fillColor: t.bg),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('إلغاء', style: TextStyle(color: t.sub))),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حفظ')),
        ],
      ),
    );
    if (ok == true && titleCtrl.text.trim().isNotEmpty) {
      await _db.insert('lessons', {'folder_id': _currentFolderId, 'title': titleCtrl.text.trim(), 'notes': notesCtrl.text});
      _load();
    }
  }

  Future<void> _editLessonDialog(Lesson l) async {
    final t = context.read<ThemeProvider>().theme;
    final titleCtrl = TextEditingController(text: l.title);
    final notesCtrl = TextEditingController(text: l.notes);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: t.card,
        title: Text('تعديل درس', style: TextStyle(color: t.text)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleCtrl,
              style: TextStyle(color: t.text),
              decoration: InputDecoration(labelText: 'العنوان', labelStyle: TextStyle(color: t.sub), filled: true, fillColor: t.bg),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: notesCtrl,
              maxLines: 6,
              style: TextStyle(color: t.text),
              decoration: InputDecoration(labelText: 'الملاحظات', labelStyle: TextStyle(color: t.sub), filled: true, fillColor: t.bg),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('إلغاء', style: TextStyle(color: t.sub))),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حفظ')),
        ],
      ),
    );
    if (ok == true) {
      await _db.execute('UPDATE lessons SET title=?, notes=? WHERE id=?', [titleCtrl.text.trim(), notesCtrl.text, l.id]);
      _load();
    }
  }
}