// lib/screens/habits/habits_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/database.dart';
import '../../providers/theme_provider.dart';
import '../../utils/helpers.dart';

class HabitsScreen extends StatefulWidget {
  const HabitsScreen({super.key});

  @override
  State<HabitsScreen> createState() => _HabitsScreenState();
}

class _HabitsScreenState extends State<HabitsScreen> {
  final _db = AppDatabase();
  List<Map<String, dynamic>> _habits = [];
  Map<int, bool> _todayDone = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final habits = await _db.query('SELECT * FROM habits ORDER BY id DESC');
    final today = todayStr();
    final done = <int, bool>{};
    for (final h in habits) {
      final row = await _db.queryOne(
          'SELECT 1 FROM habit_log WHERE habit_id=? AND day=?', [h['id'], today]);
      done[h['id'] as int] = row != null;
    }
    if (!mounted) return;
    setState(() {
      _habits = List<Map<String, dynamic>>.from(habits);
      _todayDone = done;
    });
  }

  Future<void> _toggle(int habitId) async {
    final today = todayStr();
    final row = await _db.queryOne(
        'SELECT id FROM habit_log WHERE habit_id=? AND day=?', [habitId, today]);
    if (row != null) {
      await _db.execute('DELETE FROM habit_log WHERE id=?', [row['id']]);
    } else {
      await _db.insert('habit_log', {'habit_id': habitId, 'day': today, 'done': 1});
    }
    _load();
  }

  Future<void> _addHabit() async {
    final t = context.read<ThemeProvider>().theme;
    final nameCtrl = TextEditingController();
    String icon = '✅';
    final icons = ['✅', '📚', '💪', '🧘', '📖', '💧', '🏃', '😴', '🥗', '✍️'];

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) => AlertDialog(
          backgroundColor: t.card,
          title: Text('عادة جديدة', style: TextStyle(color: t.text)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                style: TextStyle(color: t.text),
                decoration: InputDecoration(
                  labelText: 'اسم العادة',
                  labelStyle: TextStyle(color: t.sub),
                  filled: true,
                  fillColor: t.bg,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                children: icons.map((i) => GestureDetector(
                  onTap: () => setSt(() => icon = i),
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: icon == i ? t.btn : t.bg,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(i, style: const TextStyle(fontSize: 22)),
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
      await _db.insert('habits', {
        'name': nameCtrl.text.trim(),
        'icon': icon,
        'created_at': DateTime.now().toIso8601String(),
      });
      _load();
    }
  }

  Future<void> _deleteHabit(int id) async {
    final t = context.read<ThemeProvider>().theme;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: t.card,
        title: Text('حذف العادة؟', style: TextStyle(color: t.text)),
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
      await _db.execute('DELETE FROM habit_log WHERE habit_id=?', [id]);
      await _db.execute('DELETE FROM habits WHERE id=?', [id]);
      _load();
    }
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
              Text('🔥 العادات اليومية', style: TextStyle(color: t.text, fontSize: 18, fontWeight: FontWeight.bold)),
              const Spacer(),
              ElevatedButton.icon(onPressed: _addHabit, icon: const Icon(Icons.add, size: 16), label: const Text('عادة جديدة')),
            ],
          ),
        ),
        Expanded(
          child: _habits.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.local_fire_department, size: 64, color: t.sub),
                      const SizedBox(height: 12),
                      Text('لا توجد عادات بعد', style: TextStyle(color: t.sub)),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: _habits.length,
                  itemBuilder: (_, i) {
                    final h = _habits[i];
                    final done = _todayDone[h['id']] ?? false;
                    return Card(
                      color: t.card,
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: Text(h['icon'] ?? '✅', style: const TextStyle(fontSize: 32)),
                        title: Text(h['name'], style: TextStyle(color: t.text, fontWeight: FontWeight.bold)),
                        subtitle: Text(done ? '✅ تم اليوم' : '⏳ لم يتم اليوم',
                            style: TextStyle(color: done ? Colors.green : t.sub, fontSize: 12)),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Checkbox(
                              value: done,
                              onChanged: (_) => _toggle(h['id'] as int),
                              activeColor: t.btn,
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red, size: 18),
                              onPressed: () => _deleteHabit(h['id'] as int),
                            ),
                          ],
                        ),
                        onTap: () => _toggle(h['id'] as int),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}