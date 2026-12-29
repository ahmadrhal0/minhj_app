// lib/screens/tasks/tasks_screen.dart
import 'dart:async';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:provider/provider.dart';

import '../../data/database.dart';
import '../../data/models/task.dart';
import '../../data/repositories/tasks_repo.dart';
import '../../providers/theme_provider.dart';
import '../../utils/helpers.dart';

class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key});

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  final _repo = TasksRepository();
  final _db = AppDatabase();
  List<Task> _tasks = [];
  String _statusFilter = 'الكل';
  String _priorityFilter = 'الكل';
  String _dateFilter = 'الكل';
  String _search = '';

  int? _runningTaskId;
  DateTime? _timerStart;
  Timer? _tickTimer;
  String _timerDisplay = '00:00:00';

  // مرفقات مؤقتة أثناء الإضافة/التعديل
  List<Map<String, String>> _pendingAttachments = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _tickTimer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final all = await _repo.filter();
    final today = todayStr();
    final tomorrow = dateStr(DateTime.now().add(const Duration(days: 1)));
    final weekEnd = dateStr(DateTime.now().add(const Duration(days: 7)));

    final filtered = all.where((t) {
      if (_statusFilter != 'الكل' && t.status != _statusFilter) return false;
      if (_priorityFilter != 'الكل' && t.priority != _priorityFilter) return false;
      if (_dateFilter == 'اليوم' && t.day != today) return false;
      if (_dateFilter == 'غداً' && t.day != tomorrow) return false;
      if (_dateFilter == 'هذا الأسبوع' &&
          (t.day.compareTo(today) < 0 || t.day.compareTo(weekEnd) > 0)) return false;
      if (_search.isNotEmpty) {
        final s = _search.toLowerCase();
        if (!t.title.toLowerCase().contains(s) &&
            !t.subject.toLowerCase().contains(s)) return false;
      }
      return true;
    }).toList();

    const weights = {'عالية': 1, 'متوسطة': 2, 'منخفضة': 3};
    filtered.sort(
        (a, b) => (weights[a.priority] ?? 4).compareTo(weights[b.priority] ?? 4));

    if (!mounted) return;
    setState(() => _tasks = filtered);
  }

  Future<void> _startTimer(Task task) async {
    if (task.id == null) return;
    setState(() {
      _runningTaskId = task.id;
      _timerStart = DateTime.now();
      _timerDisplay = '00:00:00';
    });
    _tickTimer?.cancel();
    _tickTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _timerStart == null) return;
      final elapsed = DateTime.now().difference(_timerStart!);
      setState(() => _timerDisplay = formatHms(elapsed.inSeconds));
    });
    if (task.status == 'لم تبدأ') {
      await _repo.update(task.id!, task.copyWith(status: 'قيد التنفيذ'));
      _load();
    }
  }

  Future<void> _stopTimer() async {
    if (_runningTaskId == null || _timerStart == null) return;
    final elapsed = DateTime.now().difference(_timerStart!);
    final taskId = _runningTaskId!;
    _tickTimer?.cancel();
    if (!mounted) return;
    setState(() {
      _runningTaskId = null;
      _timerStart = null;
      _timerDisplay = '00:00:00';
    });
    await _db.logSession(taskId, 'study', elapsed.inSeconds);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.watch<ThemeProvider>().theme;

    return Scaffold(
      backgroundColor: t.bg,
      body: Column(
        children: [
          if (_runningTaskId != null)
            Container(
              margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: t.btn.withOpacity(0.15),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: t.btn),
              ),
              child: Row(
                children: [
                  Icon(Icons.timer, color: t.btn),
                  const SizedBox(width: 8),
                  Text('⏱ $_timerDisplay',
                      style: TextStyle(
                          color: t.text, fontSize: 18, fontWeight: FontWeight.bold)),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: _stopTimer,
                    icon: const Icon(Icons.stop, color: Colors.red, size: 18),
                    label: const Text('إيقاف', style: TextStyle(color: Colors.red)),
                  ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                TextField(
                  style: TextStyle(color: t.text),
                  decoration: InputDecoration(
                    hintText: '🔍 بحث...',
                    hintStyle: TextStyle(color: t.sub),
                    filled: true,
                    fillColor: t.card,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: t.sub),
                    ),
                    prefixIcon: Icon(Icons.search, color: t.icon),
                  ),
                  onChanged: (v) {
                    _search = v;
                    _load();
                  },
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _filterChip('الحالة', ['الكل', 'لم تبدأ', 'قيد التنفيذ', 'مكتملة'],
                        _statusFilter, (v) {
                      setState(() => _statusFilter = v);
                      _load();
                    }),
                    const SizedBox(width: 8),
                    _filterChip('الأولوية', ['الكل', 'عالية', 'متوسطة', 'منخفضة'],
                        _priorityFilter, (v) {
                      setState(() => _priorityFilter = v);
                      _load();
                    }),
                    const SizedBox(width: 8),
                    _filterChip('التاريخ', ['الكل', 'اليوم', 'غداً', 'هذا الأسبوع'],
                        _dateFilter, (v) {
                      setState(() => _dateFilter = v);
                      _load();
                    }),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: _tasks.isEmpty
                ? Center(
                    child: Text('لا توجد مهام مطابقة.',
                        style: TextStyle(color: t.sub)))
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    itemCount: _tasks.length,
                    itemBuilder: (_, i) => _taskCard(_tasks[i], t),
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: t.btn,
        foregroundColor: t.bg,
        onPressed: () => _addDialog(),
        icon: const Icon(Icons.add),
        label: const Text('مهمة جديدة'),
      ),
    );
  }

  Widget _filterChip(String label, List<String> options, String current,
      Function(String) onChanged) {
    final t = context.watch<ThemeProvider>().theme;
    return Expanded(
      child: PopupMenuButton<String>(
        color: t.card,
        onSelected: onChanged,
        itemBuilder: (_) => options
            .map((o) => PopupMenuItem(
                value: o, child: Text(o, style: TextStyle(color: t.text))))
            .toList(),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
          decoration: BoxDecoration(
            color: t.card,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: t.sub),
          ),
          child: Text(
            '$label: $current',
            style: TextStyle(color: t.text, fontSize: 12),
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }

  Widget _taskCard(Task task, dynamic t) {
    final priorityColor = task.priority == 'عالية'
        ? Colors.red
        : task.priority == 'متوسطة'
            ? Colors.orange
            : Colors.green;
    final isRunning = _runningTaskId == task.id;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      color: t.card,
      child: ListTile(
        onTap: () => _editDialog(task),
        onLongPress: () => _confirmDelete(task),
        leading: CircleAvatar(
          backgroundColor: priorityColor.withOpacity(0.2),
          child: Icon(
            task.status == 'مكتملة' ? Icons.check : Icons.task,
            color: priorityColor,
          ),
        ),
        title: Text(task.title,
            style: TextStyle(color: t.text, fontWeight: FontWeight.bold)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (task.subject.isNotEmpty)
              Text('📚 ${task.subject}  •  ${task.day}  ${task.start}–${task.end}',
                  style: TextStyle(color: t.sub, fontSize: 12)),
            Text(
                '${task.doneQty}/${task.qty}  •  ${task.status}  •  ${formatHms(task.seconds)}',
                style: TextStyle(color: t.sub, fontSize: 12)),
            if (task.notes.isNotEmpty)
              Text('📝 ${task.notes}',
                  style: TextStyle(
                      color: t.sub, fontSize: 11, fontStyle: FontStyle.italic)),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 📎 زر عرض المرفقات (فقط)
            IconButton(
              icon: Icon(Icons.attach_file, color: t.icon, size: 18),
              tooltip: 'عرض المرفقات',
              onPressed: () => _showAttachments(task),
            ),
            // ▶ زر المؤقت
            IconButton(
              icon: Icon(
                isRunning ? Icons.stop_circle : Icons.play_circle,
                color: isRunning ? Colors.red : t.btn,
              ),
              tooltip: isRunning ? 'إيقاف' : 'ابدأ',
              onPressed: () => isRunning ? _stopTimer() : _startTimer(task),
            ),
            // ✅ زر الإكمال
            IconButton(
              icon: Icon(Icons.check_circle,
                  color: task.status == 'مكتملة' ? Colors.green : t.sub),
              onPressed: () async {
                await _repo.complete(task.id!);
                _load();
              },
            ),
          ],
        ),
      ),
    );
  }

  // ================ عرض المرفقات (فقط) ================

  Future<void> _showAttachments(Task task) async {
    final t = context.read<ThemeProvider>().theme;
    if (task.id == null) return;

    final rows = await _db.query('SELECT * FROM attachments WHERE task_id=?', [task.id]);
    if (!mounted) return;

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: t.card,
        title: Row(
          children: [
            Icon(Icons.attach_file, color: t.btn),
            const SizedBox(width: 8),
            Text('مرفقات: ${task.title}',
                style: TextStyle(color: t.text, fontSize: 16)),
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (rows.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Icon(Icons.folder_off, color: t.sub, size: 48),
                      const SizedBox(height: 8),
                      Text('لا توجد مرفقات', style: TextStyle(color: t.sub)),
                      const SizedBox(height: 8),
                      Text('لإضافة مرفق، اضغط على المهمة واختر "مرفقات"',
                          style: TextStyle(color: t.sub, fontSize: 11),
                          textAlign: TextAlign.center),
                    ],
                  ),
                ),
              ...rows.map((r) => ListTile(
                    dense: true,
                    leading: Icon(
                      _fileIcon(r['name'].toString()),
                      color: t.icon,
                    ),
                    title: Text(r['name'].toString(),
                        style: TextStyle(color: t.text, fontSize: 13)),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red, size: 18),
                      onPressed: () async {
                        await _db.execute('DELETE FROM attachments WHERE id=?', [r['id']]);
                        if (ctx.mounted) Navigator.pop(ctx);
                        _showAttachments(task);
                      },
                    ),
                  )),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('إغلاق', style: TextStyle(color: t.sub))),
        ],
      ),
    );
  }

  IconData _fileIcon(String name) {
    final lower = name.toLowerCase();
    if (lower.endsWith('.pdf')) return Icons.picture_as_pdf;
    if (lower.endsWith('.doc') || lower.endsWith('.docx')) return Icons.description;
    if (lower.endsWith('.jpg') || lower.endsWith('.png') || lower.endsWith('.jpeg')) return Icons.image;
    if (lower.endsWith('.mp4') || lower.endsWith('.mov')) return Icons.video_file;
    if (lower.endsWith('.mp3') || lower.endsWith('.wav')) return Icons.audio_file;
    if (lower.endsWith('.zip') || lower.endsWith('.rar')) return Icons.folder_zip;
    return Icons.insert_drive_file;
  }

  // ================ إضافة/تعديل مهمة ================

  Future<void> _addDialog() async {
    final t = context.read<ThemeProvider>().theme;
    final titleCtrl = TextEditingController();
    final subjectCtrl = TextEditingController();
    final qtyCtrl = TextEditingController(text: '1');
    final notesCtrl = TextEditingController();
    String priority = 'متوسطة';
    String status = 'لم تبدأ';
    DateTime day = DateTime.now();
    TimeOfDay start = const TimeOfDay(hour: 16, minute: 0);
    TimeOfDay end = const TimeOfDay(hour: 17, minute: 0);

    // ⭐ مرفقات مؤقتة
    _pendingAttachments = [];

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) => AlertDialog(
          backgroundColor: t.card,
          title: Text('مهمة جديدة', style: TextStyle(color: t.text)),
          content: SizedBox(
            width: 450,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _field('اسم المهمة', titleCtrl, t),
                  _field('المادة', subjectCtrl, t),
                  _field('الكمية', qtyCtrl, t, keyboard: TextInputType.number),
                  _field('ملاحظات', notesCtrl, t),
                  _dropdown('الأولوية', ['عالية', 'متوسطة', 'منخفضة'], priority,
                      (v) => setSt(() => priority = v), t),
                  _dropdown('الحالة', ['لم تبدأ', 'قيد التنفيذ', 'مكتملة'], status,
                      (v) => setSt(() => status = v), t),
                  const SizedBox(height: 8),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.calendar_today, size: 16),
                    label: Text(dateStr(day)),
                    onPressed: () async {
                      final picked = await showDatePicker(
                          context: ctx,
                          initialDate: day,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2030));
                      if (picked != null) setSt(() => day = picked);
                    },
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: TextButton.icon(
                          icon: const Icon(Icons.access_time),
                          label: Text(
                              '${start.hour.toString().padLeft(2, '0')}:${start.minute.toString().padLeft(2, '0')}'),
                          onPressed: () async {
                            final picked = await showTimePicker(
                                context: ctx, initialTime: start);
                            if (picked != null) setSt(() => start = picked);
                          },
                        ),
                      ),
                      Expanded(
                        child: TextButton.icon(
                          icon: const Icon(Icons.access_time),
                          label: Text(
                              '${end.hour.toString().padLeft(2, '0')}:${end.minute.toString().padLeft(2, '0')}'),
                          onPressed: () async {
                            final picked = await showTimePicker(
                                context: ctx, initialTime: end);
                            if (picked != null) setSt(() => end = picked);
                          },
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 24),
                  // ⭐ قسم المرفقات داخل نافذة المهمة
                  _attachmentsSection(ctx, setSt, t),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text('إلغاء', style: TextStyle(color: t.sub))),
            ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('حفظ')),
          ],
        ),
      ),
    );

    if (result == true && titleCtrl.text.trim().isNotEmpty) {
      final newId = await _repo.create(Task(
        title: titleCtrl.text.trim(),
        subject: subjectCtrl.text.trim(),
        qty: int.tryParse(qtyCtrl.text) ?? 1,
        day: dateStr(day),
        start: '${start.hour.toString().padLeft(2, '0')}:${start.minute.toString().padLeft(2, '0')}',
        end: '${end.hour.toString().padLeft(2, '0')}:${end.minute.toString().padLeft(2, '0')}',
        priority: priority,
        notes: notesCtrl.text.trim(),
        status: status,
      ));

      // ⭐ حفظ المرفقات المؤقتة
      for (final a in _pendingAttachments) {
        await _db.insert('attachments', {
          'task_id': newId,
          'path': a['path'],
          'name': a['name'],
        });
      }
      _pendingAttachments = [];
      _load();
    }
  }

  Future<void> _editDialog(Task task) async {
    final t = context.read<ThemeProvider>().theme;
    final titleCtrl = TextEditingController(text: task.title);
    final subjectCtrl = TextEditingController(text: task.subject);
    final qtyCtrl = TextEditingController(text: task.qty.toString());
    final doneCtrl = TextEditingController(text: task.doneQty.toString());
    final notesCtrl = TextEditingController(text: task.notes);
    String priority = task.priority;
    String status = task.status;

    _pendingAttachments = [];

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) => AlertDialog(
          backgroundColor: t.card,
          title: Text('تعديل مهمة', style: TextStyle(color: t.text)),
          content: SizedBox(
            width: 450,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _field('اسم المهمة', titleCtrl, t),
                  _field('المادة', subjectCtrl, t),
                  _field('الكمية', qtyCtrl, t, keyboard: TextInputType.number),
                  _field('المنجز', doneCtrl, t, keyboard: TextInputType.number),
                  _field('ملاحظات', notesCtrl, t),
                  _dropdown('الأولوية', ['عالية', 'متوسطة', 'منخفضة'], priority,
                      (v) => setSt(() => priority = v), t),
                  _dropdown('الحالة', ['لم تبدأ', 'قيد التنفيذ', 'مكتملة'], status,
                      (v) => setSt(() => status = v), t),
                  const Divider(height: 24),
                  // ⭐ قسم المرفقات داخل نافذة التعديل
                  _attachmentsSection(ctx, setSt, t),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text('إلغاء', style: TextStyle(color: t.sub))),
            ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('حفظ')),
          ],
        ),
      ),
    );

    if (result == true) {
      await _repo.update(
          task.id!,
          task.copyWith(
            title: titleCtrl.text.trim(),
            subject: subjectCtrl.text.trim(),
            qty: int.tryParse(qtyCtrl.text) ?? task.qty,
            doneQty: int.tryParse(doneCtrl.text) ?? task.doneQty,
            notes: notesCtrl.text.trim(),
            priority: priority,
            status: status,
          ));

      // ⭐ حفظ المرفقات المؤقتة
      for (final a in _pendingAttachments) {
        await _db.insert('attachments', {
          'task_id': task.id,
          'path': a['path'],
          'name': a['name'],
        });
      }
      _pendingAttachments = [];
      _load();
    }
  }

  /// ⭐ قسم المرفقات داخل نافذة المهمة (جديد + موجود)
  Widget _attachmentsSection(BuildContext ctx, StateSetter setSt, dynamic t) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.attach_file, color: t.icon, size: 18),
            const SizedBox(width: 6),
            Text('المرفقات', style: TextStyle(color: t.text, fontWeight: FontWeight.bold)),
            const Spacer(),
            TextButton.icon(
              onPressed: () async {
                final added = await _pickAttachment();
                if (added) setSt(() {});
              },
              icon: const Icon(Icons.add, size: 18),
              label: const Text('إضافة', style: TextStyle(fontSize: 12)),
            ),
          ],
        ),
        if (_pendingAttachments.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Text('لا توجد مرفقات',
                style: TextStyle(color: t.sub, fontSize: 11)),
          )
        else
          ..._pendingAttachments.map((a) => ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Icon(_fileIcon(a['name']!), color: t.icon, size: 20),
                title: Text(a['name']!,
                    style: TextStyle(color: t.text, fontSize: 12)),
                trailing: IconButton(
                  icon: const Icon(Icons.close, color: Colors.red, size: 16),
                  onPressed: () {
                    setSt(() => _pendingAttachments.remove(a));
                  },
                ),
              )),
      ],
    );
  }

  /// ⭐ اختيار مرفق — على Web نستخدم الاسم فقط
  Future<bool> _pickAttachment() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        withData: kIsWeb,
      );
      if (result != null && result.files.isNotEmpty) {
        final f = result.files.first;
        final path = kIsWeb ? f.name : (f.path ?? f.name);
        _pendingAttachments.add({'path': path, 'name': f.name});
        return true;
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('❌ خطأ: $e')),
        );
      }
    }
    return false;
  }

  Future<void> _confirmDelete(Task task) async {
    final t = context.read<ThemeProvider>().theme;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: t.card,
        title: Text('نقل إلى سلة المهملات؟', style: TextStyle(color: t.text)),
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
      await _repo.softDelete(task.id!);
      _load();
    }
  }

  Widget _field(String label, TextEditingController ctrl, dynamic t,
      {TextInputType? keyboard}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: TextField(
        controller: ctrl,
        keyboardType: keyboard,
        style: TextStyle(color: t.text),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(color: t.sub),
          filled: true,
          fillColor: t.bg,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: t.sub),
          ),
        ),
      ),
    );
  }

  Widget _dropdown(String label, List<String> options, String value,
      Function(String) onChanged, dynamic t) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: DropdownButtonFormField<String>(
        value: value,
        dropdownColor: t.card,
        style: TextStyle(color: t.text),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(color: t.sub),
          filled: true,
          fillColor: t.bg,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: t.sub),
          ),
        ),
        items: options
            .map((o) =>
                DropdownMenuItem(value: o, child: Text(o, style: TextStyle(color: t.text))))
            .toList(),
        onChanged: (v) => onChanged(v!),
      ),
    );
  }
}