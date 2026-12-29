// lib/screens/counters/counters_screen.dart
import 'dart:ui' show PathMetric;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/repositories/counters_repo.dart';
import '../../providers/theme_provider.dart';

class CountersScreen extends StatefulWidget {
  const CountersScreen({super.key});

  @override
  State<CountersScreen> createState() => _CountersScreenState();
}

class _CountersScreenState extends State<CountersScreen> {
  final _repo = CountersRepository();
  List<Map<String, dynamic>> _counters = [];
  Map<int, int> _todayDeltas = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final all = await _repo.all();
    final deltas = <int, int>{};
    for (final c in all) {
      deltas[c.id!] = await _repo.todayDelta(c.id!);
    }
    if (!mounted) return;
    setState(() {
      _counters = all
          .map((c) => {'id': c.id, 'name': c.name, 'unit': c.unit, 'value': c.value})
          .toList();
      _todayDeltas = deltas;
    });
  }

  Future<void> _bump(int id, int delta) async {
    await _repo.bump(id, delta);
    _load();
  }

  Future<void> _reset(int id) async {
    final t = context.read<ThemeProvider>().theme;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: t.card,
        title: Text('تصفير العداد؟', style: TextStyle(color: t.text)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text('لا', style: TextStyle(color: t.sub))),
          ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true), child: const Text('نعم')),
        ],
      ),
    );
    if (ok == true) {
      await _repo.reset(id);
      _load();
    }
  }

  Future<void> _delete(int id) async {
    final t = context.read<ThemeProvider>().theme;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: t.card,
        title: Text('حذف العداد؟', style: TextStyle(color: t.text)),
        content: Text('سيتم حذف العداد وسجله.', style: TextStyle(color: t.sub)),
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
      await _repo.deleteWithLog(id);
      _load();
    }
  }

  Future<void> _addDialog() async {
    final t = context.read<ThemeProvider>().theme;
    final nameCtrl = TextEditingController();
    final unitCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: t.card,
        title: Text('عداد جديد', style: TextStyle(color: t.text)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              style: TextStyle(color: t.text),
              decoration: InputDecoration(
                  labelText: 'اسم العداد',
                  labelStyle: TextStyle(color: t.sub),
                  filled: true,
                  fillColor: t.bg),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: unitCtrl,
              style: TextStyle(color: t.text),
              decoration: InputDecoration(
                  labelText: 'الوحدة',
                  labelStyle: TextStyle(color: t.sub),
                  filled: true,
                  fillColor: t.bg),
            ),
          ],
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
      await _repo.create(nameCtrl.text.trim(), unitCtrl.text.trim());
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.watch<ThemeProvider>().theme;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ..._counters.map((c) => _counterCard(c, t)),
        const SizedBox(height: 8),
        CustomPaint(
          painter: _DashedBorderPainter(color: t.btn),
          child: InkWell(
            onTap: _addDialog,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 16),
              alignment: Alignment.center,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.add, color: t.btn, size: 20),
                  const SizedBox(width: 6),
                  Text('عداد جديد',
                      style: TextStyle(
                          color: t.btn, fontSize: 16, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _counterCard(Map<String, dynamic> c, dynamic t) {
    final id = c['id'] as int;
    final delta = _todayDeltas[id] ?? 0;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: t.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: t.sub),
      ),
      child: Row(
        children: [
          _roundBtn(t, Icons.add, () => _bump(id, 1), isPrimary: true),
          const SizedBox(width: 8),
          _roundBtn(t, Icons.remove, () => _bump(id, -1)),
          const SizedBox(width: 8),
          _roundBtn(t, Icons.delete_outline, () => _delete(id), isDanger: true),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(c['name'],
                    style: TextStyle(
                        color: t.text, fontSize: 15, fontWeight: FontWeight.bold),
                    textAlign: TextAlign.right),
                const SizedBox(height: 4),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text('${c['value']}',
                        style: TextStyle(
                            color: t.btn, fontSize: 30, fontWeight: FontWeight.bold)),
                    const SizedBox(width: 6),
                    Text(c['unit'], style: TextStyle(color: t.sub, fontSize: 12)),
                  ],
                ),
                if (delta != 0)
                  Text('اليوم: ${delta > 0 ? '+' : ''}$delta',
                      style: TextStyle(color: t.sub, fontSize: 10)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _roundBtn(dynamic t, IconData icon, VoidCallback onTap,
      {bool isPrimary = false, bool isDanger = false}) {
    Color bg;
    Color fg;
    if (isPrimary) {
      bg = t.btn;
      fg = t.bg;
    } else if (isDanger) {
      bg = Colors.red.withOpacity(0.15);
      fg = Colors.red;
    } else {
      bg = t.bg;
      fg = t.text;
    }
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: isPrimary ? t.btn : t.sub),
        ),
        child: Icon(icon, color: fg, size: 22),
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  final Color color;
  _DashedBorderPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, size.width, size.height),
      const Radius.circular(14),
    );
    final path = Path()..addRRect(rrect);
    final dashPath = _dashPath(path, dashWidth: 6, dashSpace: 4);
    canvas.drawPath(dashPath, paint);
  }

  Path _dashPath(Path source, {required double dashWidth, required double dashSpace}) {
    final Path dest = Path();
    for (final PathMetric metric in source.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        dest.addPath(metric.extractPath(distance, distance + dashWidth), Offset.zero);
        distance += dashWidth + dashSpace;
      }
    }
    return dest;
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}