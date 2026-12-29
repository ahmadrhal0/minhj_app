// lib/screens/onboarding/onboarding_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/database.dart';
import '../../providers/theme_provider.dart';
import '../main_navigation.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = PageController();
  int _page = 0;

  static const _slides = [
    {
      'icon': Icons.school,
      'title': 'مرحباً بك في منهاج',
      'desc': 'تطبيقك الشخصي لإدارة التعلم وتنظيم الوقت.\nكل ما تحتاجه للتفوق في مكان واحد.',
    },
    {
      'icon': Icons.task_alt,
      'title': 'نظّم مهامك',
      'desc': 'أضف مهامك، حدد أولوياتها،\nوتابع تقدمك بمؤقت مدمج لكل مهمة.',
    },
    {
      'icon': Icons.auto_awesome,
      'title': 'ذاكر بذكاء',
      'desc': 'بطاقات تعليمية للمراجعة،\nمساعد ذكي، وإحصائيات تحفزك على الاستمرار.',
    },
  ];

  Future<void> _finish() async {
    final db = AppDatabase();
    await db.setSetting('onboarding_done', true);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const MainNavigation()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.watch<ThemeProvider>().theme;

    return Scaffold(
      backgroundColor: t.bg,
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.topLeft,
              child: TextButton(
                onPressed: _finish,
                child: Text('تخطي', style: TextStyle(color: t.sub)),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: _slides.length,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (_, i) {
                  final s = _slides[i];
                  return Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(32),
                          decoration: BoxDecoration(
                            color: t.card,
                            shape: BoxShape.circle,
                            border: Border.all(color: t.btn, width: 2),
                          ),
                          child: Icon(s['icon'] as IconData, size: 80, color: t.btn),
                        ),
                        const SizedBox(height: 48),
                        Text(
                          s['title'] as String,
                          style: TextStyle(
                            color: t.text,
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          s['desc'] as String,
                          style: TextStyle(
                            color: t.sub,
                            fontSize: 16,
                            height: 1.6,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                _slides.length,
                (i) => Container(
                  margin: const EdgeInsets.all(4),
                  width: _page == i ? 24 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: _page == i ? t.btn : t.sub,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Padding(
              padding: const EdgeInsets.all(24),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    if (_page < _slides.length - 1) {
                      _controller.nextPage(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeInOut,
                      );
                    } else {
                      _finish();
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: Text(
                    _page < _slides.length - 1 ? 'التالي' : 'ابدأ الآن',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}