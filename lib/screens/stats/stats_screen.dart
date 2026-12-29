// lib/screens/stats/stats_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fl_chart/fl_chart.dart';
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
  List<double> _last7 = [];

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

    final sRow = await _db.queryOne("SELECT COALESCE(SUM(seconds),0) AS s FROM sessions WHERE kind='study'");
    final totalSecs = (sRow?['s'] ?? 0) as int;

    final dToday = await _db.queryOne("SELECT COUNT(*) AS n FROM tasks WHERE status='مكتملة' AND day=?", [today]);
    final weekStart = dateStr(now.subtract(const Duration(days: 7)));
    final monthStart = dateStr(now.subtract(const Duration(days: 30)));
    final dWeek = await _db.queryOne("SELECT COUNT(*) AS n FROM tasks WHERE status='مكتملة' AND day>=?", [weekStart]);
    final dMonth = await _db.queryOne("SELECT COUNT(*) AS n FROM tasks WHERE status='مكتملة' AND day>=?", [monthStart]);

    final tCount = await _db.queryOne('SELECT COUNT(*) AS n FROM tasks');
    final fCount = await _db.queryOne('SELECT COUNT(*) AS n FROM folders');
    final fcCount = await _db.queryOne('SELECT COUNT(*) AS n FROM flashcards');

    // ⭐ أفضل يوم
    final best = await _db.queryOne(
        "SELECT day, SUM(seconds) AS s FROM sessions WHERE kind='study' GROUP BY day ORDER BY s DESC LIMIT 1");
    String bestDay = 'لا يوجد';
    if (best != null && (best['s'] as int) > 0) {
      bestDay = '${best['day']} (${((best['s'] as int) / 3600).toStringAsFixed(1)} س)';
    }

    // ⭐ نسبة الالتزام
    final totQ = await _db.queryOne('SELECT COALESCE(SUM(qty),0) AS q, COALESCE(SUM(done_qty),0) AS d FROM tasks');
    int commitment = 0;
    if (totQ != null && (totQ['q'] as int) > 0) {
      commitment = (((totQ['d'] as int) * 100) / (totQ['q'] as int)).round();
    }

    final last7 = <double>[];
    for (int i = 6; i >= 0; i--) {
      final d = dateStr(now.subtract(Duration(days: i)));
      final r = await _db.queryOne("SELECT COALESCE(SUM(seconds),0) AS s FROM sessions WHERE kind='study' AND day=?", [d]);
      last7.add(((r?['s'] ?? 0) as int) / 3600);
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
      _last7 = last7;
    });
  }

  Future<void> _exportCsv() async {
    final t = context.read<ThemeProvider>().theme;
    final tasks = await _db.query('SELECT * FROM tasks ORDER BY day');
    final buffer = StringBuffer();
    buffer.writeln('المهمة,المادة,التاريخ,الحالة,المطلوب,المنجز,ثواني');
    for (final r in tasks) {
      buffer.writeln('${r['title']},${r['subject']},${r['day']},${r['status']},${r['qty']},${r['done_qty']},${r['seconds']}');
    }
    final csv = buffer.toString();
    if (!mounted) return;
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: t.card,
        title: Text('📤 تقرير CSV', style: TextStyle(color: t.text)),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: SelectableText(csv, style: TextStyle(color: t.text, fontSize: 11)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: csv));
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('📋 تم نسخ CSV')));
            },
            child: Text('نسخ', style: TextStyle(color: t.btn)),
          ),
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text('إغلاق', style: TextStyle(color: t.sub))),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.watch<ThemeProvider>().theme;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // بطاقات الإحصائيات
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: 1.3,
          children: [
            _card(t, Icons.local_fire_department, 'سلسلة الإنجاز', '$_streak يوم', Colors.red),
            _card(t, Icons.timer, 'ساعات الدراسة', '${_totalHours.toStringAsFixed(1)}', Colors.orange),
            _card(t, Icons.task, 'إجمالي المهام', '$_tasksCount', Colors.blue),
            _card(t, Icons.folder, 'المجلدات', '$_foldersCount', Colors.purple),
            _card(t, Icons.style, 'البطاقات', '$_flashcardsCount', Colors.teal),
            _card(t, Icons.check_circle, 'إنجاز اليوم', '$_doneToday', Colors.green),
          ],
        ),
        const SizedBox(height: 16),

        // ⭐ أفضل يوم + الالتزام
        Row(
          children: [
            Expanded(
              child: _miniCard(t, Icons.emoji_events, 'أفضل يوم', _bestDay),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _miniCard(t, Icons.check, 'الالتزام', '$_commitmentPct%'),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // ملخص
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: t.card, borderRadius: BorderRadius.circular(16), border: Border.all(color: t.sub)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('✅ مهام مكتملة', style: TextStyle(color: t.icon, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _miniStat(t, 'اليوم', '$_doneToday'),
                  _miniStat(t, 'الأسبوع', '$_doneWeek'),
                  _miniStat(t, 'الشهر', '$_doneMonth'),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // الرسم البياني
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: t.card, borderRadius: BorderRadius.circular(16), border: Border.all(color: t.sub)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('📊 ساعات الدراسة (٧ أيام)', style: TextStyle(color: t.text, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              SizedBox(
                height: 180,
                child: BarChart(
                  BarChartData(
                    alignment: BarChartAlignment.spaceAround,
                    maxY: _last7.isEmpty ? 4 : (_last7.reduce((a, b) => a > b ? a : b) * 1.2 + 0.5),
                    barGroups: List.generate(
                      _last7.length,
                      (i) => BarChartGroupData(x: i, barRods: [
                        BarChartRodData(toY: _last7[i], color: t.btn, width: 14, borderRadius: BorderRadius.circular(4)),
                      ]),
                    ),
                    titlesData: FlTitlesData(
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 28,
                          getTitlesWidget: (v, _) => Text('${v.toInt()}', style: TextStyle(color: t.sub, fontSize: 10)),
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          getTitlesWidget: (v, _) {
                            final labels = ['6', '5', '4', '3', '2', '1', 'اليوم'];
                            return Text(labels[v.toInt()], style: TextStyle(color: t.sub, fontSize: 10));
                          },
                        ),
                      ),
                      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    ),
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      getDrawingHorizontalLine: (_) => FlLine(color: t.sub.withOpacity(0.3), strokeWidth: 1),
                    ),
                    borderData: FlBorderData(show: false),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        ElevatedButton.icon(onPressed: _exportCsv, icon: const Icon(Icons.download), label: const Text('📤 تصدير CSV')),
      ],
    );
  }

  Widget _card(dynamic t, IconData icon, String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: t.card, borderRadius: BorderRadius.circular(12), border: Border.all(color: t.sub)),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 4),
          Text(value, style: TextStyle(color: t.text, fontSize: 16, fontWeight: FontWeight.bold)),
          Text(label, style: TextStyle(color: t.sub, fontSize: 10), textAlign: TextAlign.center),
        ],
      ),
    );
  }

  Widget _miniCard(dynamic t, IconData icon, String label, String value) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: t.card, borderRadius: BorderRadius.circular(12), border: Border.all(color: t.sub)),
      child: Row(
        children: [
          Icon(icon, color: t.btn, size: 22),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(color: t.sub, fontSize: 11)),
                Text(value, style: TextStyle(color: t.text, fontWeight: FontWeight.bold, fontSize: 13)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _miniStat(dynamic t, String label, String value) {
    return Column(
      children: [
        Text(value, style: TextStyle(color: t.btn, fontSize: 22, fontWeight: FontWeight.bold)),
        Text(label, style: TextStyle(color: t.sub, fontSize: 12)),
      ],
    );
  }
}