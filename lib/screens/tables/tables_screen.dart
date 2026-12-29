// lib/screens/tables/tables_screen.dart
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/database.dart';
import '../../providers/theme_provider.dart';

class TablesScreen extends StatefulWidget {
  const TablesScreen({super.key});

  @override
  State<TablesScreen> createState() => _TablesScreenState();
}

class _TablesScreenState extends State<TablesScreen> {
  final _db = AppDatabase();
  List<Map<String, dynamic>> _tables = [];
  int? _currentId;
  List<String> _headers = [];
  List<List<String>> _rows = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final rows = await _db.query('SELECT id, name FROM tables_');
    if (!mounted) return;
    setState(() => _tables = List<Map<String, dynamic>>.from(rows));
  }

  Future<void> _select(int id) async {
    final row = await _db.queryOne('SELECT data FROM tables_ WHERE id=?', [id]);
    if (row == null) return;

    try {
      final data = jsonDecode(row['data']) as Map<String, dynamic>;
      final headers = (data['headers'] as List).map((e) => e.toString()).toList();
      final rowsRaw = data['rows'] as List;
      final cols = headers.length;

      final fixedRows = <List<String>>[];
      for (final r in rowsRaw) {
        final list = (r as List).map((e) => e.toString()).toList();
        while (list.length < cols) {
          list.add('');
        }
        if (list.length > cols) {
          list.removeRange(cols, list.length);
        }
        fixedRows.add(list);
      }

      if (!mounted) return;
      setState(() {
        _currentId = id;
        _headers = headers;
        _rows = fixedRows;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('❌ خطأ: $e')),
        );
      }
    }
  }

  Future<void> _save() async {
    if (_currentId == null) return;
    final cols = _headers.length;
    for (final r in _rows) {
      while (r.length < cols) {
        r.add('');
      }
      if (r.length > cols) {
        r.removeRange(cols, r.length);
      }
    }
    await _db.execute(
      'UPDATE tables_ SET data=? WHERE id=?',
      [jsonEncode({'headers': _headers, 'rows': _rows}), _currentId],
    );
  }

  Future<void> _addTable() async {
    final t = context.read<ThemeProvider>().theme;
    final nameCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: t.card,
        title: Text('جدول جديد', style: TextStyle(color: t.text)),
        content: TextField(
          controller: nameCtrl,
          style: TextStyle(color: t.text),
          decoration: InputDecoration(
            labelText: 'اسم الجدول',
            labelStyle: TextStyle(color: t.sub),
            filled: true,
            fillColor: t.bg,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('إلغاء', style: TextStyle(color: t.sub)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
    if (ok == true && nameCtrl.text.trim().isNotEmpty) {
      final data = {
        'headers': ['عمود 1', 'عمود 2', 'عمود 3'],
        'rows': List.generate(5, (_) => ['', '', '']),
      };
      await _db.insert('tables_', {
        'name': nameCtrl.text.trim(),
        'data': jsonEncode(data),
      });
      _load();
    }
  }

  Future<void> _deleteTable() async {
    if (_currentId == null) return;
    final t = context.read<ThemeProvider>().theme;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: t.card,
        title: Text('حذف الجدول؟', style: TextStyle(color: t.text)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('لا', style: TextStyle(color: t.sub)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حذف', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (ok == true) {
      await _db.execute('DELETE FROM tables_ WHERE id=?', [_currentId]);
      setState(() {
        _currentId = null;
        _headers = [];
        _rows = [];
      });
      _load();
    }
  }

  void _addRow() {
    if (_currentId == null) return;
    setState(() => _rows.add(List.generate(_headers.length, (_) => '')));
    _save();
  }

  void _addColumn() {
    if (_currentId == null) return;
    setState(() {
      _headers.add('عمود ${_headers.length + 1}');
      for (final r in _rows) {
        r.add('');
      }
    });
    _save();
  }

  Future<void> _confirmDeleteRow(int index) async {
    final t = context.read<ThemeProvider>().theme;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: t.card,
        title: Text('حذف الصف؟', style: TextStyle(color: t.text)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('لا', style: TextStyle(color: t.sub)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حذف', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (ok == true) {
      setState(() => _rows.removeAt(index));
      _save();
    }
  }

  void _deleteColumn(int index) {
    if (_currentId == null || _headers.length <= 1) return;
    setState(() {
      _headers.removeAt(index);
      for (final r in _rows) {
        r.removeAt(index);
      }
    });
    _save();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.watch<ThemeProvider>().theme;

    return Row(
      children: [
        // قائمة الجداول
        Container(
          width: 130,
          color: t.card,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      icon: Icon(Icons.add, color: t.btn),
                      onPressed: _addTable,
                      tooltip: 'جدول جديد',
                    ),
                    if (_currentId != null)
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: _deleteTable,
                        tooltip: 'حذف الجدول',
                      ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  children: _tables.map((tbl) {
                    final sel = tbl['id'] == _currentId;
                    return ListTile(
                      dense: true,
                      selected: sel,
                      selectedTileColor: t.btn.withOpacity(0.2),
                      title: Text(
                        '🗂 ${tbl['name']}',
                        style: TextStyle(color: sel ? t.btn : t.text, fontSize: 12),
                      ),
                      onTap: () => _select(tbl['id'] as int),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),
        // الجدول
        Expanded(
          child: _currentId == null
              ? Center(
                  child: Text('اختر جدولاً أو أنشئ جديداً',
                      style: TextStyle(color: t.sub)),
                )
              : Column(
                  children: [
                    // شريط الأدوات
                    Container(
                      padding: const EdgeInsets.all(8),
                      color: t.card,
                      child: Row(
                        children: [
                          ElevatedButton(
                            onPressed: _addRow,
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 6),
                              minimumSize: const Size(0, 30),
                            ),
                            child: const Text('➕ صف',
                                style: TextStyle(fontSize: 12)),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            onPressed: _addColumn,
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 6),
                              minimumSize: const Size(0, 30),
                            ),
                            child: const Text('➕ عمود',
                                style: TextStyle(fontSize: 12)),
                          ),
                          const Spacer(),
                          Text('💡 اضغط مطولاً على صف للحذف',
                              style: TextStyle(color: t.sub, fontSize: 10)),
                        ],
                      ),
                    ),
                    // الجدول
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(12),
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: _buildTable(t),
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _buildTable(dynamic t) {
    final tableRows = <TableRow>[];

    // صف العناوين
    tableRows.add(TableRow(
      decoration: BoxDecoration(color: t.sub),
      children: _headers.map((h) {
        final idx = _headers.indexOf(h);
        return Padding(
          padding: const EdgeInsets.all(8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Expanded(
                child: Text(h,
                    style: TextStyle(
                        color: t.text,
                        fontWeight: FontWeight.bold,
                        fontSize: 12),
                    overflow: TextOverflow.ellipsis),
              ),
              GestureDetector(
                onTap: () => _deleteColumn(idx),
                child: Icon(Icons.close, size: 14, color: t.text),
              ),
            ],
          ),
        );
      }).toList(),
    ));

    // صفوف البيانات — بدون عمود حذف
    for (var i = 0; i < _rows.length; i++) {
      tableRows.add(TableRow(
        decoration: BoxDecoration(
          color: i.isEven ? t.card : t.bg,
          border: Border(bottom: BorderSide(color: t.sub, width: 0.5)),
        ),
        children: List.generate(_headers.length, (j) {
          return GestureDetector(
            onLongPress: () => _confirmDeleteRow(i),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: TextFormField(
                key: ValueKey('${_currentId}_${i}_$j'),
                initialValue: _rows[i][j],
                style: TextStyle(color: t.text, fontSize: 13),
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: EdgeInsets.all(6),
                ),
                onChanged: (v) {
                  _rows[i][j] = v;
                  _save();
                },
              ),
            ),
          );
        }),
      ));
    }

    return Table(
      border: TableBorder.all(color: t.sub, width: 0.5),
      defaultColumnWidth: const FixedColumnWidth(120),
      children: tableRows,
    );
  }
}