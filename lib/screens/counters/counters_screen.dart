// lib/screens/counters/counters_screen.dart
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
      _counters = all.map((c) => {'id': c.id, 'name': c.name, 'unit': c.unit, 'value': c.value}).toList();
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
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('لا', style: TextStyle(color: t.sub))),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('نعم')),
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
              decoration: InputDecoration(labelText: 'اسم العداد', labelStyle: TextStyle(color: t.sub), filled: true, fillColor: t.bg),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: unitCtrl,
              style: TextStyle(color: t.text),
              decoration: InputDecoration(labelText: 'الوحدة', labelStyle: TextStyle(color: t.sub), filled: true, fillColor: t.bg),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('إلغاء', style: TextStyle(color: t.sub))),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حفظ')),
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

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Text('العدادات الدراسية', style: TextStyle(color: t.text, fontSize: 16, fontWeight: FontWeight.bold)),
              const Spacer(),
              ElevatedButton.icon(
                onPressed: _addDialog,
                icon: const Icon(Icons.add, size: 16),
                label: const Text('عداد جديد'),
              ),
            ],
          ),
        ),
        Expanded(
          child: _counters.isEmpty
              ? Center(child: Text('لا توجد عدادات', style: TextStyle(color: t.sub)))
              : GridView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                    childAspectRatio: 0.75,
                  ),
                  itemCount: _counters.length,
                  itemBuilder: (_, i) => _counterCard(_counters[i], t),
                ),
        ),
      ],
    );
  }

  Widget _counterCard(Map<String, dynamic> c, dynamic t) {
    final id = c['id'] as int;
    final delta = _todayDeltas[id] ?? 0;
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: t.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: t.sub),
      ),
      child: Column(
        children: [
          Text(c['name'], style: TextStyle(color: t.text, fontSize: 11), textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis),
          const Spacer(),
          Text('${c['value']}', style: TextStyle(color: t.btn, fontSize: 28, fontWeight: FontWeight.bold)),
          Text('${c['unit']}  •  ${delta >= 0 ? '+' : ''}$delta', style: TextStyle(color: t.sub, fontSize: 9)),
          const Spacer(),
          Wrap(
            spacing: 3,
            runSpacing: 3,
            alignment: WrapAlignment.center,
            children: [
              _btn('➖', () => _bump(id, -1), t),
              _btn('➕', () => _bump(id, 1), t),
              _btn('+5', () => _bump(id, 5), t),
              _btn('↺', () => _reset(id), t),
              _btn('🗑', () => _delete(id), t),
            ],
          ),
        ],
      ),
    );
  }

  Widget _btn(String label, VoidCallback onTap, dynamic t) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        decoration: BoxDecoration(color: t.btn, borderRadius: BorderRadius.circular(6)),
        child: Text(label, style: TextStyle(color: t.bg, fontWeight: FontWeight.bold, fontSize: 11)),
      ),
    );
  }
}