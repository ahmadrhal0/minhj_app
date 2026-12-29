// lib/screens/home/home_screen.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/database.dart';
import '../../data/models/task.dart';
import '../../data/repositories/tasks_repo.dart';
import '../../providers/theme_provider.dart';
import '../../providers/auth_provider.dart';
import '../../utils/helpers.dart';
import '../../utils/quotes_data.dart';

class HomeScreen extends StatefulWidget {
  final VoidCallback? onNewTask;
  final VoidCallback? onStartTimer;

  const HomeScreen({super.key, this.onNewTask, this.onStartTimer});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _db = AppDatabase();
  final _tasksRepo = TasksRepository();
  int _totalTasks = 0;
  int _doneTasks = 0;
  double _hoursToday = 0;
  int _folders = 0;
  int _streak = 0;
  String _quote = '';
  List<Task> _upcoming = [];
  Timer? _quoteTimer;

  @override
  void initState() {
    super.initState();
    _load();
    _quote = QuotesData.randomQuote();
    _quoteTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() => _quote = QuotesData.randomQuote());
    });
  }

  @override
  void dispose() {
    _quoteTimer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final tasks = await _tasksRepo.today();
    final done = tasks.where((t) => t.status == 'مكتملة').length;
    final today = todayStr();
    final row = await _db.queryOne(
      "SELECT COALESCE(SUM(seconds),0) AS s FROM sessions WHERE kind='study' AND day=?",
      [today],
    );
    final secs = (row?['s'] ?? 0) as int;
    final fRow = await _db.queryOne('SELECT COUNT(*) AS n FROM folders');
    final nFolders = (fRow?['n'] ?? 0) as int;

    int streak = 0;
    DateTime checkDay = DateTime.now();
    while (true) {
      final dayStr = dateStr(checkDay);
      final hasStudy = await _db.queryOne("SELECT 1 FROM sessions WHERE day=? AND kind='study'", [dayStr]);
      final hasDone = await _db.queryOne("SELECT 1 FROM tasks WHERE day=? AND status='مكتملة'", [dayStr]);
      if (hasStudy != null || hasDone != null) {
        streak++;
        checkDay = checkDay.subtract(const Duration(days: 1));
      } else {
        if (dayStr == today) {
          checkDay = checkDay.subtract(const Duration(days: 1));
        } else {
          break;
        }
      }
    }

    final upcoming = await _tasksRepo.filter();
    final up = upcoming
        .where((t) => t.status != 'مكتملة' && t.day.compareTo(today) >= 0)
        .take(5)
        .toList();

    if (!mounted) return;
    setState(() {
      _totalTasks = tasks.length;
      _doneTasks = done;
      _hoursToday = secs / 3600;
      _folders = nFolders;
      _streak = streak;
      _upcoming = up;
    });
  }

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'صباح الخير';
    if (h < 19) return 'مساء الخير';
    return 'مساء النور';
  }

  @override
  Widget build(BuildContext context) {
    final t = context.watch<ThemeProvider>().theme;
    final auth = context.watch<AuthProvider>();
    final pct = _totalTasks == 0 ? 0 : (_doneTasks * 100 / _totalTasks).round();

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // الترحيب
          Row(
            children: [
              CircleAvatar(
                radius: 30,
                backgroundColor: t.card,
                backgroundImage: auth.photoProvider,
                child: auth.photo.isEmpty
                    ? Icon(Icons.person, color: t.btn, size: 30)
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${_greeting()}${auth.name.isNotEmpty ? '، ${auth.name}' : ''} 👋',
                      style: TextStyle(color: t.text, fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    Text(todayStr(), style: TextStyle(color: t.sub, fontSize: 12)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // ⭐ أزرار سريعة — تنقّل فعلي
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: widget.onNewTask,
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('مهمة جديدة', style: TextStyle(fontSize: 13)),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: widget.onStartTimer,
                  icon: const Icon(Icons.timer, size: 18),
                  label: const Text('ابدأ المؤقت', style: TextStyle(fontSize: 13)),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // الترحيب اليومي
          _card(t, Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
              _doneTasks == _totalTasks && _totalTasks > 0
                  ? '🎉 رائع! لقد أنجزت جميع مهام اليوم.'
                  : _totalTasks == 0
                      ? '☕ لا توجد مهام اليوم. ابدأ بإضافة مهمة جديدة!'
                      : '📌 لديك ${_totalTasks - _doneTasks} مهام متبقية اليوم.',
              style: TextStyle(color: t.text, fontSize: 14),
            ),
          )),
          const SizedBox(height: 10),

          // العبارة
          _card(t, Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.auto_awesome, color: t.icon, size: 16),
                    const SizedBox(width: 6),
                    Text('ومضة إلهام', style: TextStyle(color: t.sub, fontSize: 11)),
                    const Spacer(),
                    IconButton(
                      icon: Icon(Icons.refresh, color: t.sub, size: 16),
                      onPressed: () => setState(() => _quote = QuotesData.randomQuote()),
                    ),
                  ],
                ),
                Text('« $_quote »',
                    style: TextStyle(color: t.text, fontSize: 14, fontWeight: FontWeight.w600)),
              ],
            ),
          )),
          const SizedBox(height: 10),

          // شبكة الإحصائيات
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 3,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
            childAspectRatio: 1.2,
            children: [
              _statCard(t, Icons.task, 'مهام', '$_totalTasks', Colors.blue),
              _statCard(t, Icons.check_circle, 'إنجاز', '$pct%', Colors.green),
              _statCard(t, Icons.timer, 'ساعات', _hoursToday.toStringAsFixed(1), Colors.orange),
              _statCard(t, Icons.folder, 'مجلدات', '$_folders', Colors.purple),
              _statCard(t, Icons.local_fire_department, 'سلسلة', '$_streak', Colors.red),
              _statCard(t, Icons.event, 'اليوم', '${DateTime.now().day}', Colors.teal),
            ],
          ),
          const SizedBox(height: 16),

          // المهام القادمة
          if (_upcoming.isNotEmpty) ...[
            Row(
              children: [
                Icon(Icons.upcoming, color: t.icon, size: 18),
                const SizedBox(width: 6),
                Text('المهام القادمة',
                    style: TextStyle(color: t.text, fontWeight: FontWeight.bold, fontSize: 15)),
              ],
            ),
            const SizedBox(height: 8),
            ..._upcoming.map((task) => Card(
                  color: t.card,
                  margin: const EdgeInsets.only(bottom: 6),
                  child: ListTile(
                    dense: true,
                    leading: Icon(Icons.task, color: t.icon, size: 20),
                    title: Text(task.title,
                        style: TextStyle(color: t.text, fontSize: 13, fontWeight: FontWeight.bold)),
                    subtitle: Text('${task.day}  •  ${task.start}',
                        style: TextStyle(color: t.sub, fontSize: 11)),
                  ),
                )),
          ],
        ],
      ),
    );
  }

  Widget _card(dynamic t, Widget child) {
    return Container(
      decoration: BoxDecoration(
        color: t.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: t.sub),
      ),
      child: child,
    );
  }

  Widget _statCard(dynamic t, IconData icon, String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: t.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: t.sub),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 4),
          Text(value, style: TextStyle(color: t.text, fontSize: 18, fontWeight: FontWeight.bold)),
          Text(label, style: TextStyle(color: t.sub, fontSize: 10), textAlign: TextAlign.center),
        ],
      ),
    );
  }
}