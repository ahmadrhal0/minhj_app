// lib/screens/auth/login_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/theme_provider.dart';
import '../../providers/auth_provider.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _nameCtrl = TextEditingController();
  bool _loading = false;

  Future<void> _login() async {
    if (_nameCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('⚠️ اكتب اسمك أولاً')),
      );
      return;
    }
    setState(() => _loading = true);
    await context.read<AuthProvider>().login(_nameCtrl.text.trim());
    if (mounted) {
      Navigator.of(context).pushReplacementNamed('/home');
    }
  }

  Future<void> _skip() async {
    await context.read<AuthProvider>().skip();
    if (mounted) {
      Navigator.of(context).pushReplacementNamed('/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.watch<ThemeProvider>().theme;

    return Scaffold(
      backgroundColor: t.bg,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // الشعار
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: t.card,
                    shape: BoxShape.circle,
                    border: Border.all(color: t.btn, width: 2),
                  ),
                  child: Icon(Icons.school, size: 70, color: t.btn),
                ),
                const SizedBox(height: 24),
                Text('منهاج',
                    style: TextStyle(color: t.text, fontSize: 40, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Text('Minhaj | Study Book',
                    style: TextStyle(color: t.icon, fontSize: 15, fontWeight: FontWeight.bold)),
                Text('طريقك الواضح للتفوق', style: TextStyle(color: t.sub, fontSize: 13)),
                const SizedBox(height: 40),

                // الاسم فقط
                TextField(
                  controller: _nameCtrl,
                  style: TextStyle(color: t.text),
                  decoration: InputDecoration(
                    labelText: 'اسمك',
                    labelStyle: TextStyle(color: t.sub),
                    filled: true,
                    fillColor: t.card,
                    prefixIcon: Icon(Icons.person, color: t.icon),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onSubmitted: (_) => _login(),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _loading ? null : _login,
                    icon: const Icon(Icons.login),
                    label: const Text('ابدأ الآن', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: _loading ? null : _skip,
                  child: Text('تخطي', style: TextStyle(color: t.sub, fontSize: 14)),
                ),
                const SizedBox(height: 24),
                Text(
                  '💡 يمكنك إضافة اسمك لاحقاً\nمن صفحة الإعدادات',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: t.sub, fontSize: 11),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}