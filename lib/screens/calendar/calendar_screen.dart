// lib/screens/calendar/calendar_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/database.dart';
import '../../data/models/task.dart';
import '../../providers/theme_provider.dart';
import '../../utils/helpers.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  final _db = AppDatabase();
  DateTime _selectedDay = DateTime.now();
  Map<String, List<Task>> _tasksByDay = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final rows = await _db.query('SELECT * FROM tasks WHERE deleted=0');
    final map = <String, List<Task>>{};
    for (final r in rows) {
      final task = Task.fromMap(r);
      map.putIfAbsent(task.day, () => []).add(task);
    }
    if (!mounted) return;
    setState(() => _tasksByDay = map);
  }

  int _monthCount() {
    final prefix = '${_selectedDay.year}-${_selectedDay.month.toString().padLeft(2, '0')}';
    int total = 0;
    _tasksByDay.forEach((day, list) {
      if (day.startsWith(prefix)) total += list.length;
    });
    return total;
  }

  @override
  Widget build(BuildContext context) {
    final t = context.watch<ThemeProvider>().theme;
    final dayKey = dateStr(_selectedDay);
    final dayTasks = _tasksByDay[dayKey] ?? [];

    return Column(
      children: [
        // التقويم
        Container(
          margin: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: t.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: t.sub),
          ),
          child: CalendarDatePicker(
            initialDate: _selectedDay,
            firstDate: DateTime(2020),
            lastDate: DateTime(2030),
            onDateChanged: (d) => setState(() => _selectedDay = d),
          ),
        ),
        // إحصائيات
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Icon(Icons.bar_chart, color: t.icon, size: 16),
              const SizedBox(width: 6),
              Text(
                'هذا الشهر: ${_monthCount()} مهمة',
                style: TextStyle(color: t.sub, fontSize: 13),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        // قائمة المهام
        Expanded(
          child: dayTasks.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.event_busy, color: t.sub, size: 48),
                      const SizedBox(height: 8),
                      Text('لا توجد مهام في هذا اليوم', style: TextStyle(color: t.sub)),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: dayTasks.length,
                  itemBuilder: (_, i) {
                    final task = dayTasks[i];
                    final pc = task.priority == 'عالية'
                        ? Colors.red
                        : task.priority == 'متوسطة'
                            ? Colors.orange
                            : Colors.green;
                    return Card(
                      color: t.card,
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: pc.withOpacity(0.2),
                          child: Icon(
                            task.status == 'مكتملة' ? Icons.check : Icons.task,
                            color: pc,
                          ),
                        ),
                        title: Text(task.title, style: TextStyle(color: t.text)),
                        subtitle: Text('${task.start}–${task.end}  •  ${task.status}',
                            style: TextStyle(color: t.sub, fontSize: 12)),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}