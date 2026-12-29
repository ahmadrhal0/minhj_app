// lib/screens/search/search_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/database.dart';
import '../../providers/theme_provider.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _db = AppDatabase();
  final _ctrl = TextEditingController();
  List<Map<String, dynamic>> _results = [];

  Future<void> _search(String q) async {
    if (q.trim().isEmpty) {
      if (mounted) setState(() => _results = []);
      return;
    }
    final results = <Map<String, dynamic>>[];
    final s = '%${q.trim()}%';

    try {
      final tasks = await _db.query(
          'SELECT id, title, subject FROM tasks WHERE deleted=0 AND (title LIKE ? OR subject LIKE ? OR notes LIKE ?)',
          [s, s, s]);
      for (final t in tasks) {
        results.add({'type': 'مهمة', 'icon': Icons.task, 'title': t['title'], 'sub': t['subject'] ?? ''});
      }

      final lessons = await _db.query(
          'SELECT id, title, notes FROM lessons WHERE title LIKE ? OR notes LIKE ?', [s, s]);
      for (final l in lessons) {
        results.add({'type': 'درس', 'icon': Icons.description, 'title': l['title'], 'sub': ''});
      }

      final cards = await _db.query(
          'SELECT id, question, answer FROM flashcards WHERE question LIKE ? OR answer LIKE ?', [s, s]);
      for (final c in cards) {
        results.add({'type': 'بطاقة', 'icon': Icons.style, 'title': c['question'], 'sub': ''});
      }

      final subjects = await _db.query('SELECT id, name FROM subjects WHERE name LIKE ?', [s]);
      for (final sub in subjects) {
        results.add({'type': 'مادة', 'icon': Icons.menu_book, 'title': sub['name'], 'sub': ''});
      }

      final folders = await _db.query('SELECT id, name FROM folders WHERE name LIKE ?', [s]);
      for (final f in folders) {
        results.add({'type': 'مجلد', 'icon': Icons.folder, 'title': f['name'], 'sub': ''});
      }
    } catch (_) {}

    if (!mounted) return;
    setState(() => _results = results);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.watch<ThemeProvider>().theme;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            controller: _ctrl,
            autofocus: true,
            style: TextStyle(color: t.text),
            decoration: InputDecoration(
              hintText: '🔍 ابحث في كل التطبيق...',
              hintStyle: TextStyle(color: t.sub),
              filled: true,
              fillColor: t.card,
              prefixIcon: Icon(Icons.search, color: t.icon),
              suffixIcon: _ctrl.text.isNotEmpty
                  ? IconButton(
                      icon: Icon(Icons.clear, color: t.sub),
                      onPressed: () {
                        _ctrl.clear();
                        _search('');
                      },
                    )
                  : null,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: t.sub),
              ),
            ),
            onChanged: _search,
          ),
        ),
        Expanded(
          child: _results.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.search, size: 64, color: t.sub),
                      const SizedBox(height: 12),
                      Text(_ctrl.text.isEmpty ? 'ابحث في التطبيق' : 'لا توجد نتائج',
                          style: TextStyle(color: t.sub)),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: _results.length,
                  itemBuilder: (_, i) {
                    final r = _results[i];
                    return Card(
                      color: t.card,
                      margin: const EdgeInsets.only(bottom: 6),
                      child: ListTile(
                        leading: Icon(r['icon'] as IconData, color: t.icon),
                        title: Text(r['title'] ?? '', style: TextStyle(color: t.text)),
                        subtitle: Text(
                            '${r['type']}${(r['sub'] as String).isNotEmpty ? ' • ${r['sub']}' : ''}',
                            style: TextStyle(color: t.sub, fontSize: 11)),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}