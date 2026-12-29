// lib/screens/about/about_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/theme_provider.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.watch<ThemeProvider>().theme;

    return Scaffold(
      backgroundColor: t.bg,
      appBar: AppBar(
        backgroundColor: t.card,
        foregroundColor: t.text,
        title: const Text('حول التطبيق'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 24),
          Icon(Icons.school, size: 80, color: t.btn),
          const SizedBox(height: 16),
          Text('منهاج', textAlign: TextAlign.center,
              style: TextStyle(color: t.text, fontSize: 32, fontWeight: FontWeight.bold)),
          Text('Minhaj | Study Book', textAlign: TextAlign.center,
              style: TextStyle(color: t.icon, fontSize: 16)),
          Text('الإصدار 1.0.0', textAlign: TextAlign.center,
              style: TextStyle(color: t.sub, fontSize: 14)),
          const SizedBox(height: 32),
          _card(t, [
            Text('عن التطبيق', style: TextStyle(color: t.icon, fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 12),
            Text(
              'منهاج هو تطبيق إدارة تعلم شخصي متكامل، يهدف إلى مساعدة الطلاب على تنظيم وقتهم، إدارة مهامهم الدراسية، متابعة إحصائياتهم، والمراجعة باستخدام البطاقات التعليمية. يتميز بواجهة عربية أنيقة ويدعم المساعد الذكي.',
              style: TextStyle(color: t.text, fontSize: 14, height: 1.6),
            ),
          ]),
          const SizedBox(height: 16),
          _card(t, [
            Text('الميزات', style: TextStyle(color: t.icon, fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 12),
            _feature(t, Icons.task, 'إدارة المهام', 'إضافة، تعديل، حذف، وفلترة المهام مع مؤقت مدمج'),
            _feature(t, Icons.folder, 'المكتبة الدراسية', 'تنظيم الدروس والملاحظات في مجلدات'),
            _feature(t, Icons.style, 'البطاقات التعليمية', 'مراجعة ذكية بالتكرار المتباعد'),
            _feature(t, Icons.timer, 'مؤقت الدراسة', 'بومودورو بأشكال متعددة'),
            _feature(t, Icons.bar_chart, 'الإحصائيات', 'رسوم بيانية وتقارير CSV'),
            _feature(t, Icons.auto_awesome, 'المساعد الذكي', 'شرح الدروس وتلخيصها'),
            _feature(t, Icons.palette, '7 ثيمات', 'تخصيص كامل للمظهر'),
          ]),
          const SizedBox(height: 24),
          Text('© 2025 منهاج — جميع الحقوق محفوظة',
              textAlign: TextAlign.center, style: TextStyle(color: t.sub, fontSize: 12)),
        ],
      ),
    );
  }

  Widget _card(dynamic t, List<Widget> children) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: t.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: t.sub),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
    );
  }

  Widget _feature(dynamic t, IconData icon, String title, String desc) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Icon(icon, color: t.btn, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(color: t.text, fontWeight: FontWeight.bold, fontSize: 13)),
                Text(desc, style: TextStyle(color: t.sub, fontSize: 11)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}