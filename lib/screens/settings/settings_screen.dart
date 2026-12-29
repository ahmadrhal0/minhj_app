// lib/screens/settings/settings_screen.dart
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../config/themes.dart';
import '../../data/database.dart';
import '../../providers/theme_provider.dart';
import '../../providers/settings_provider.dart';
import '../../providers/auth_provider.dart';
import '../about/about_screen.dart';
import '../auth/login_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _db = AppDatabase();
  bool _editingProfile = false;

  Future<void> _pickPhoto(AuthProvider auth) async {
    final t = context.read<ThemeProvider>().theme;
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(source: ImageSource.gallery, maxWidth: 500, imageQuality: 80);
      if (picked != null) {
        // على الويب: نستخدم data URL أو path
        await auth.setPhoto(picked.path);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('✅ تم حفظ الصورة')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('❌ خطأ: $e')),
        );
      }
    }
  }

  Future<void> _exportBackup() async {
    final t = context.read<ThemeProvider>().theme;
    final data = {
      'version': '1.0.0',
      'exported_at': DateTime.now().toIso8601String(),
      'tasks': await _db.query('SELECT * FROM tasks'),
      'folders': await _db.query('SELECT * FROM folders'),
      'lessons': await _db.query('SELECT * FROM lessons'),
      'counters': await _db.query('SELECT * FROM counters'),
      'flashcards': await _db.query('SELECT * FROM flashcards'),
      'subjects': await _db.query('SELECT * FROM subjects'),
      'subject_lessons': await _db.query('SELECT * FROM subject_lessons'),
    };
    final json = const JsonEncoder.withIndent('  ').convert(data);
    if (!mounted) return;
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: t.card,
        title: Text('💾 نسخة احتياطية', style: TextStyle(color: t.text)),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: SelectableText(
                json.length > 2000 ? json.substring(0, 2000) + '\n...' : json,
                style: TextStyle(color: t.text, fontSize: 11)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: json));
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('📋 تم نسخ النسخة الاحتياطية')));
            },
            child: Text('نسخ JSON', style: TextStyle(color: t.btn)),
          ),
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('إغلاق', style: TextStyle(color: t.sub))),
        ],
      ),
    );
  }

  Future<void> _importBackup() async {
    final t = context.read<ThemeProvider>().theme;
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: t.card,
        title: Text('📤 استيراد نسخة', style: TextStyle(color: t.text)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('الصق محتوى JSON:', style: TextStyle(color: t.sub, fontSize: 12)),
            const SizedBox(height: 8),
            TextField(
              controller: ctrl,
              maxLines: 8,
              style: TextStyle(color: t.text, fontSize: 11),
              decoration: InputDecoration(
                  filled: true,
                  fillColor: t.bg,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8))),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text('إلغاء', style: TextStyle(color: t.sub))),
          ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true), child: const Text('استيراد')),
        ],
      ),
    );
    if (ok == true && ctrl.text.trim().isNotEmpty) {
      try {
        final data = jsonDecode(ctrl.text) as Map<String, dynamic>;
        for (final table in ['tasks', 'folders', 'lessons', 'counters', 'flashcards', 'subjects', 'subject_lessons']) {
          await _db.execute('DELETE FROM $table');
        }
        for (final key in ['tasks', 'folders', 'lessons', 'counters', 'flashcards', 'subjects', 'subject_lessons']) {
          if (data[key] is List) {
            for (final row in data[key] as List) {
              await _db.insert(key, Map<String, dynamic>.from(row));
            }
          }
        }
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('✅ تم الاستيراد بنجاح')));
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('❌ خطأ: $e')));
        }
      }
    }
  }

  Future<void> _resetAll() async {
    final t = context.read<ThemeProvider>().theme;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: t.card,
        title: Text('إعادة تعيين التطبيق؟', style: TextStyle(color: t.text)),
        content: Text('سيتم حذف جميع البيانات.', style: TextStyle(color: t.sub)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text('إلغاء', style: TextStyle(color: t.sub))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حذف الكل', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (ok == true) {
      for (final table in ['tasks', 'folders', 'lessons', 'counters', 'counter_log', 'tables_', 'subjects', 'subject_lessons', 'flashcards', 'sessions', 'attachments']) {
        await _db.execute('DELETE FROM $table');
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('✅ تم إعادة تعيين التطبيق')));
      }
    }
  }

  Future<void> _logout() async {
    final t = context.read<ThemeProvider>().theme;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: t.card,
        title: Text('تسجيل الخروج؟', style: TextStyle(color: t.text)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text('إلغاء', style: TextStyle(color: t.sub))),
          ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('تسجيل الخروج')),
        ],
      ),
    );
    if (ok == true) {
      await context.read<AuthProvider>().logout();
      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (route) => false,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.watch<ThemeProvider>().theme;
    final tp = context.watch<ThemeProvider>();
    final sp = context.watch<SettingsProvider>();
    final auth = context.watch<AuthProvider>();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // الملف الشخصي
        _section('👤 الملف الشخصي', t),
        _card(t, Padding(
          padding: const EdgeInsets.all(16),
          child: _editingProfile || auth.name.isEmpty
              ? _profileForm(t, auth)
              : _profileView(t, auth),
        )),
        const SizedBox(height: 16),

        // المظهر
        _section('🎨 المظهر', t),
        _card(t, Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                children: [
                  Icon(Icons.palette, color: t.icon),
                  const SizedBox(width: 12),
                  Expanded(child: Text('الثيم', style: TextStyle(color: t.text))),
                  DropdownButton<String>(
                    value: tp.theme.name,
                    dropdownColor: t.card,
                    style: TextStyle(color: t.text),
                    underline: Container(height: 1, color: t.sub),
                    items: Themes.all.keys
                        .map((name) => DropdownMenuItem(
                            value: name,
                            child: Text(name, style: TextStyle(color: t.text))))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) tp.setTheme(v);
                    },
                  ),
                ],
              ),
              const Divider(color: Colors.grey, height: 20),
              Row(
                children: [
                  Icon(Icons.text_fields, color: t.icon),
                  const SizedBox(width: 12),
                  Text('حجم الخط', style: TextStyle(color: t.text)),
                  Expanded(
                    child: Slider(
                      value: tp.fontSize,
                      min: 13,
                      max: 22,
                      divisions: 9,
                      activeColor: t.btn,
                      label: '${tp.fontSize.toInt()}',
                      onChanged: (v) => tp.setFontSize(v),
                    ),
                  ),
                  Text('${tp.fontSize.toInt()}', style: TextStyle(color: t.sub)),
                ],
              ),
              const Divider(color: Colors.grey, height: 20),
              Row(
                children: [
                  Icon(Icons.timer, color: t.icon),
                  const SizedBox(width: 12),
                  Expanded(child: Text('شكل المؤقت', style: TextStyle(color: t.text))),
                  DropdownButton<String>(
                    value: sp.timerStyle,
                    dropdownColor: t.card,
                    style: TextStyle(color: t.text),
                    underline: Container(height: 1, color: t.sub),
                    items: const [
                      DropdownMenuItem(value: 'circular', child: Text('دائري')),
                      DropdownMenuItem(value: 'digital', child: Text('رقمي')),
                    ],
                    onChanged: (v) {
                      if (v != null) sp.setTimerStyle(v);
                    },
                  ),
                ],
              ),
            ],
          ),
        )),
        const SizedBox(height: 16),

        // النسخ الاحتياطي
        _section('💾 النسخ الاحتياطي', t),
        _card(t, Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                      onPressed: _exportBackup,
                      icon: const Icon(Icons.download),
                      label: const Text('📥 تصدير نسخة'))),
              const SizedBox(height: 8),
              SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                      onPressed: _importBackup,
                      icon: const Icon(Icons.upload),
                      label: const Text('📤 استيراد نسخة'))),
            ],
          ),
        )),
        const SizedBox(height: 16),

        // الإشعارات
        _section('🔔 الإشعارات', t),
        _card(t, Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              SwitchListTile(
                title: Text('تفعيل إشعارات المهام', style: TextStyle(color: t.text)),
                value: sp.notifications,
                onChanged: sp.setNotifications,
                activeColor: t.btn,
              ),
              SwitchListTile(
                title: Text('التذكير اليومي', style: TextStyle(color: t.text)),
                value: sp.dailyReminder,
                onChanged: sp.setDailyReminder,
                activeColor: t.btn,
              ),
            ],
          ),
        )),
        const SizedBox(height: 16),

        // الحساب
        _section('🔐 الحساب', t),
        _card(t, Column(
          children: [
            ListTile(
              leading: Icon(Icons.logout, color: Colors.red),
              title: const Text('تسجيل الخروج', style: TextStyle(color: Colors.red)),
              onTap: _logout,
            ),
          ],
        )),
        const SizedBox(height: 16),

        // حول
        _section('ℹ️ حول', t),
        _card(t, Column(
          children: [
            ListTile(
              leading: Icon(Icons.info, color: t.icon),
              title: Text('حول التطبيق', style: TextStyle(color: t.text)),
              trailing: Icon(Icons.arrow_forward, color: t.sub),
              onTap: () => Navigator.push(
                  context, MaterialPageRoute(builder: (_) => const AboutScreen())),
            ),
            ListTile(
              leading: const Icon(Icons.delete_forever, color: Colors.red),
              title: const Text('إعادة تعيين التطبيق', style: TextStyle(color: Colors.red)),
              onTap: _resetAll,
            ),
          ],
        )),
      ],
    );
  }

  Widget _profileForm(dynamic t, AuthProvider auth) {
    final nameCtrl = TextEditingController(text: auth.name);
    return Column(
      children: [
        Center(
          child: GestureDetector(
            onTap: () => _pickPhoto(auth),
            child: CircleAvatar(
              radius: 50,
              backgroundColor: t.bg,
              backgroundImage: auth.photoProvider,
              child: auth.photo.isEmpty
                  ? Icon(Icons.person, color: t.btn, size: 50)
                  : null,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text('اضغط لتغيير الصورة',
            style: TextStyle(color: t.sub, fontSize: 11)),
        const SizedBox(height: 12),
        TextField(
          controller: nameCtrl,
          style: TextStyle(color: t.text),
          decoration: InputDecoration(
            labelText: 'الاسم',
            labelStyle: TextStyle(color: t.sub),
            filled: true,
            fillColor: t.bg,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () async {
              final n = nameCtrl.text.trim();
              if (n.isEmpty) return;
              await auth.login(n, photo: auth.photo);
              setState(() => _editingProfile = false);
            },
            icon: const Icon(Icons.check),
            label: const Text('حفظ'),
          ),
        ),
      ],
    );
  }

  Widget _profileView(dynamic t, AuthProvider auth) {
    return Column(
      children: [
        Center(
          child: GestureDetector(
            onTap: () => _pickPhoto(auth),
            child: CircleAvatar(
              radius: 50,
              backgroundColor: t.bg,
              backgroundImage: auth.photoProvider,
              child: auth.photo.isEmpty
                  ? Icon(Icons.person, color: t.btn, size: 50)
                  : null,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text('اضغط لتغيير الصورة',
            style: TextStyle(color: t.sub, fontSize: 11)),
        const SizedBox(height: 8),
        Text(auth.name,
            style: TextStyle(color: t.text, fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () => setState(() => _editingProfile = true),
          icon: const Icon(Icons.edit, size: 16),
          label: const Text('تعديل الاسم'),
        ),
      ],
    );
  }

  Widget _section(String title, dynamic t) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(title,
          style: TextStyle(color: t.icon, fontWeight: FontWeight.bold, fontSize: 16)),
    );
  }

  Widget _card(dynamic t, Widget child) {
    return Container(
      decoration: BoxDecoration(
        color: t.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: t.sub),
      ),
      child: child,
    );
  }
}