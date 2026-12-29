// lib/screens/trash/trash_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/models/task.dart';
import '../../data/repositories/tasks_repo.dart';
import '../../providers/theme_provider.dart';

class TrashScreen extends StatefulWidget {
  const TrashScreen({super.key});

  @override
  State<TrashScreen> createState() => _TrashScreenState();
}

class _TrashScreenState extends State<TrashScreen> {
  final _repo = TasksRepository();
  List<Task> _deleted = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await _repo.getDeleted();
    if (!mounted) return;
    setState(() => _deleted = list);
  }

  Future<void> _restore(Task task) async {
    await _repo.restore(task.id!);
    _load();
  }

  Future<void> _hardDelete(Task task) async {
    final t = context.read<ThemeProvider>().theme;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: t.card,
        title: Text('حذف نهائي؟', style: TextStyle(color: t.text)),
        content: Text('لا يمكن التراجع عن هذا الإجراء.', style: TextStyle(color: t.sub)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('إلغاء', style: TextStyle(color: t.sub))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حذف نهائي', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (ok == true) {
      await _repo.hardDelete(task.id!);
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.watch<ThemeProvider>().theme;

    return _deleted.isEmpty
        ? Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.delete_outline, size: 64, color: t.sub),
                const SizedBox(height: 12),
                Text('سلة المهملات فارغة', style: TextStyle(color: t.sub)),
              ],
            ),
          )
        : ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: _deleted.length,
            itemBuilder: (_, i) {
              final task = _deleted[i];
              return Card(
                color: t.card,
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: Icon(Icons.delete, color: t.sub),
                  title: Text(task.title, style: TextStyle(color: t.text)),
                  subtitle: Text('${task.day}  •  ${task.status}', style: TextStyle(color: t.sub, fontSize: 12)),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(icon: Icon(Icons.restore, color: t.btn), tooltip: 'استرجاع', onPressed: () => _restore(task)),
                      IconButton(icon: const Icon(Icons.delete_forever, color: Colors.red), tooltip: 'حذف نهائي', onPressed: () => _hardDelete(task)),
                    ],
                  ),
                ),
              );
            },
          );
  }
}