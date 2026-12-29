// lib/screens/achievements/achievements_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/database.dart';
import '../../providers/theme_provider.dart';

class AchievementsScreen extends StatefulWidget {
  const AchievementsScreen({super.key});

  @override
  State<AchievementsScreen> createState() => _AchievementsScreenState();
}

class _AchievementsScreenState extends State<AchievementsScreen> {
  final _db = AppDatabase();
  final Map<String, bool> _unlocked = {};

  static const _achievements = [
    {'key': 'first_task', 'icon': '🎯', 'title': 'أول مهمة', 'desc': 'أضفت أول مهمة'},
    {'key': 'first_study', 'icon': '⏱', 'title': 'أول دراسة', 'desc': 'درست أول جلسة'},
    {'key': '10_tasks', 'icon': '✅', 'title': '10 مهام', 'desc': 'أكملت 10 مهام'},
    {'key': '50_tasks', 'icon': '🏆', 'title': '50 مهمة', 'desc': 'أكملت 50 مهمة'},
    {'key': 'streak_3', 'icon': '🔥', 'title': '3 أيام', 'desc': '3 أيام متتالية'},
    {'key': 'streak_7', 'icon': '⚡', 'title': 'أسبوع', 'desc': '7 أيام متتالية'},
    {'key': 'streak_30', 'icon': '👑', 'title': 'شهر', 'desc': '30 يوم متتالي'},
    {'key': '10_hours', 'icon': '📚', 'title': '10 ساعات', 'desc': '10 ساعات دراسة'},
    {'key': '100_hours', 'icon': '🎓', 'title': '100 ساعة', 'desc': '100 ساعة دراسة'},
    {'key': 'first_folder', 'icon': '📁', 'title': 'أول مجلد', 'desc': 'أنشأت أول مجلد'},
    {'key': 'first_card', 'icon': '🧠', 'title': 'أول بطاقة', 'desc': 'أنشأت أول بطاقة'},
    {'key': 'first_habit', 'icon': '💪', 'title': 'أول عادة', 'desc': 'أضفت أول عادة'},
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final rows = await _db.query('SELECT key FROM achievements');
    final map = <String, bool>{};
    for (final r in rows) {
      map[r['key']] = true;
    }
    if (!mounted) return;
    setState(() => _unlocked.addAll(map));
  }

  @override
  Widget build(BuildContext context) {
    final t = context.watch<ThemeProvider>().theme;
    final unlockedCount = _unlocked.length;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Text('🏆 الإنجازات', style: TextStyle(color: t.text, fontSize: 20, fontWeight: FontWeight.bold)),
              const Spacer(),
              Text('$unlockedCount / ${_achievements.length}',
                  style: TextStyle(color: t.btn, fontSize: 16, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 0.85,
            ),
            itemCount: _achievements.length,
            itemBuilder: (_, i) {
              final a = _achievements[i];
              final unlocked = _unlocked[a['key']] == true;
              return Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: unlocked ? t.btn.withOpacity(0.2) : t.card,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: unlocked ? t.btn : t.sub, width: unlocked ? 2 : 1),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(a['icon']!, style: TextStyle(fontSize: 32, color: unlocked ? null : Colors.grey)),
                    const SizedBox(height: 8),
                    Text(a['title']!, style: TextStyle(color: unlocked ? t.text : t.sub, fontSize: 12, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
                    Text(a['desc']!, style: TextStyle(color: t.sub, fontSize: 9), textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis),
                    if (unlocked)
                      Icon(Icons.check_circle, color: t.btn, size: 16),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}