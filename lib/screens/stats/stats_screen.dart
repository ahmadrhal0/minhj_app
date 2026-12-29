// lib/screens/stats/stats_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/database.dart';
import '../../providers/theme_provider.dart';
import '../../utils/helpers.dart';

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  final _db = AppDatabase();
  int _streak = 0;
  double _totalHours = 0;
  int _doneToday = 0;
  int _doneWeek = 0;
  int _doneMonth = 0;
  int _tasksCount = 0;
  int _foldersCount = 0;
  int _flashcardsCount = 0;
  String _bestDay = 'لا يوجد';
  int _commitmentPct = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final now = DateTime.now();
    final today = todayStr();

    int streak = 0;
    DateTime checkDay = now;
    while (true) {
      final dayStr = dateStr(checkDay);
      final hasStudy = await _db.queryOne(
          "SELECT 1 FROM sessions WHERE day=? AND kind='study'", [dayStr]);
      final hasDone = await _db.queryOne(
          "SELECT 1 FROM tasks WHERE day=? AND status='مكتملة'", [dayStr]);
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

    final sRow = await _db.queryOne(
        "SELECT COALESCE(SUM(seconds),0) AS s FROM sessions WHERE kind='study'");
    final totalSecs = (sRow?['s'] ?? 0) as int;

    final dToday = await _db.queryOne(
        "SELECT COUNT(*) AS n FROM tasks WHERE status='مكتملة' AND day=?", [today]);
    final weekStart = dateStr(now.subtract(const Duration(days: 7)));
    final monthStart = dateStr(now.subtract(const Duration(days: 30)));
    final dWeek = await _db.queryOne(
        "SELECT COUNT(*) AS n FROM tasks WHERE status='مكتملة' AND day>=?",
        [weekStart]);
    final dMonth = await _db.queryOne(
        "SELECT COUNT(*) AS n FROM tasks WHERE status='مكتملة' AND day>=?",
        [monthStart]);

    final tCount = await _db.queryOne('SELECT COUNT(*) AS n FROM tasks');
    final fCount = await _db.queryOne('SELECT COUNT(*) AS n FROM folders');
    final fcCount = await _db.queryOne('SELECT COUNT(*) AS n FROM flashcards');

    final best = await _db.queryOne(
        "SELECT day, SUM(seconds) AS s FROM sessions WHERE kind='study' GROUP BY day ORDER BY s DESC LIMIT 1");
    String bestDay = 'لا يوجد';
    if (best != null && (best['s'] as int) > 0) {
      bestDay = '${best['day']}';
    }

    final totQ = await _db.queryOne(
        'SELECT COALESCE(SUM(qty),0) AS q, COALESCE(SUM(done_qty),0) AS d FROM tasks');
    int commitment = 0;
    if (totQ != null && (totQ['q'] as int) > 0) {
      commitment = (((totQ['d'] as int) * 100) / (totQ['q'] as int)).round();
    }

    if (!mounted) return;
    setState(() {
      _streak = streak;
      _totalHours = totalSecs / 3600;
      _doneToday = (dToday?['n'] ?? 0) as int;
      _doneWeek = (dWeek?['n'] ?? 0) as int;
      _doneMonth = (dMonth?['n'] ?? 0) as int;
      _tasksCount = (tCount?['n'] ?? 0) as int;
      _foldersCount = (fCount?['n'] ?? 0) as int;
      _flashcardsCount = (fcCount?['n'] ?? 0) as int;
      _bestDay = bestDay;
      _commitmentPct = commitment;
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = context.watch<ThemeProvider>().theme;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: t.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: t.btn, width: 1.5),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  children: [
                    Text('$_streak يوم',
                        style: TextStyle(
                            color: t.btn, fontSize: 32, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text('سلسلة الإنجاز', style: TextStyle(color: t.sub, fontSize: 12)),
                  ],
                ),
              ),
              Container(width: 1, height: 60, color: t.sub),
              Expanded(
                child: Column(
                  children: [
                    Text(_totalHours.toStringAsFixed(1),
                        style: TextStyle(
                            color: t.btn, fontSize: 32, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text('ساعات الدراسة', style: TextStyle(color: t.sub, fontSize: 12)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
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
              Text('المهام المكتملة',
                  style: TextStyle(color: t.text, fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _statNum(t, 'اليوم', _doneToday),
                  _statNum(t, 'الأسبوع', _doneWeek),
                  _statNum(t, 'الشهر', _doneMonth),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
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
                  Text('الالتزام',
                      style: TextStyle(color: t.text, fontSize: 14, fontWeight: FontWeight.bold)),
                  const Spacer(),
                  Text('$_commitmentPct%',
                      style: TextStyle(color: t.btn, fontSize: 14, fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: _commitmentPct / 100,
                  backgroundColor: t.sub,
                  color: t.btn,
                  minHeight: 6,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Text('أفضل يوم',
                      style: TextStyle(color: t.text, fontSize: 14, fontWeight: FontWeight.bold)),
                  const Spacer(),
                  Text(_bestDay,
                      style: TextStyle(color: t.text, fontSize: 14, fontWeight: FontWeight.bold)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: t.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: t.sub),
          ),
          child: Column(
            children: [
              _statRow(t, 'إجمالي المهام', _tasksCount),
              const Divider(color: Colors.grey, height: 16),
              _statRow(t, 'المجلدات', _foldersCount),
              const Divider(color: Colors.grey, height: 16),
              _statRow(t, 'البطاقات', _flashcardsCount),
            ],
          ),
        ),
      ],
    );
  }

  Widget _statNum(dynamic t, String label, int value) {
    return Column(
      children: [
        Text('$value',
            style: TextStyle(color: t.btn, fontSize: 32, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text(label, style: TextStyle(color: t.sub, fontSize: 12)),
      ],
    );
  }

  Widget _statRow(dynamic t, String label, int value) {
    return Row(
      children: [
        Text(label, style: TextStyle(color: t.text, fontSize: 14, fontWeight: FontWeight.bold)),
        const Spacer(),
        Text('$value', style: TextStyle(color: t.text, fontSize: 14, fontWeight: FontWeight.bold)),
      ],
    );
  }
}