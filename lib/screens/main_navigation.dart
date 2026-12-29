// lib/screens/main_navigation.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/theme_provider.dart';
import '../providers/settings_provider.dart';
import 'home/home_screen.dart';
import 'tasks/tasks_screen.dart';
import 'library/library_screen.dart';
import 'counters/counters_screen.dart';
import 'tables/tables_screen.dart';
import 'calendar/calendar_screen.dart';
import 'timer/timer_screen.dart';
import 'stats/stats_screen.dart';
import 'quotes/quotes_screen.dart';
import 'subjects/subjects_screen.dart';
import 'flashcards/flashcards_screen.dart';
import 'assistant/assistant_screen.dart';
import 'trash/trash_screen.dart';
import 'settings/settings_screen.dart';
import 'habits/habits_screen.dart';
import 'achievements/achievements_screen.dart';
import 'search/search_screen.dart';

class NavItem {
  final String label;
  final IconData icon;
  final String key;
  const NavItem(this.label, this.icon, this.key);
}

const List<NavItem> kAllPages = [
  NavItem('الرئيسية', Icons.home, 'home'),
  NavItem('المكتبة', Icons.folder, 'library'),
  NavItem('المهام', Icons.task, 'tasks'),
  NavItem('العدادات', Icons.countertops, 'counters'),
  NavItem('الجداول', Icons.table_chart, 'tables'),
  NavItem('التقويم', Icons.calendar_month, 'calendar'),
  NavItem('المؤقت', Icons.timer, 'timer'),
  NavItem('الإحصائيات', Icons.bar_chart, 'stats'),
  NavItem('العبارات', Icons.format_quote, 'quotes'),
  NavItem('المواد والمناهج', Icons.menu_book, 'subjects'),
  NavItem('البطاقات التعليمية', Icons.style, 'flashcards'),
  NavItem('المساعد الذكي', Icons.auto_awesome, 'assistant'),
  NavItem('العادات', Icons.local_fire_department, 'habits'),
  NavItem('الإنجازات', Icons.emoji_events, 'achievements'),
  NavItem('بحث شامل', Icons.search, 'search'),
  NavItem('سلة المهملات', Icons.delete, 'trash'),
  NavItem('الإعدادات', Icons.settings, 'settings'),
];

const List<String> kBottomKeys = ['home', 'tasks', 'library', 'timer', 'more'];

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _currentBottom = 0;
  String _currentPage = 'home';
  final List<String> _history = [];
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  Widget _buildPage(String key) {
    switch (key) {
      case 'home':
        return HomeScreen(
          onNewTask: () => _goToPage('tasks'),
          onStartTimer: () => _goToPage('timer'),
        );
      case 'tasks':
        return const TasksScreen();
      case 'library':
        return const LibraryScreen();
      case 'counters':
        return const CountersScreen();
      case 'tables':
        return const TablesScreen();
      case 'calendar':
        return const CalendarScreen();
      case 'timer':
        return const TimerScreen();
      case 'stats':
        return const StatsScreen();
      case 'quotes':
        return const QuotesScreen();
      case 'subjects':
        return const SubjectsScreen();
      case 'flashcards':
        return const FlashcardsScreen();
      case 'assistant':
        return const AssistantScreen();
      case 'habits':
        return const HabitsScreen();
      case 'achievements':
        return const AchievementsScreen();
      case 'search':
        return const SearchScreen();
      case 'trash':
        return const TrashScreen();
      case 'settings':
        return const SettingsScreen();
      default:
        return HomeScreen(
          onNewTask: () => _goToPage('tasks'),
          onStartTimer: () => _goToPage('timer'),
        );
    }
  }

  void _goToPage(String key, {bool addToHistory = true}) {
    setState(() {
      if (addToHistory && _currentPage != key) {
        _history.add(_currentPage);
      }
      _currentPage = key;
      final idx = kBottomKeys.indexOf(key);
      if (idx >= 0 && idx < 4) _currentBottom = idx;
    });

    if (_scaffoldKey.currentState?.isDrawerOpen ?? false) {
      Navigator.of(context).pop();
    }
  }

  void _goBack() {
    if (_history.isNotEmpty) {
      setState(() {
        _currentPage = _history.removeLast();
        final idx = kBottomKeys.indexOf(_currentPage);
        if (idx >= 0 && idx < 4) _currentBottom = idx;
      });
    } else {
      setState(() {
        _currentPage = 'home';
        _currentBottom = 0;
      });
    }
  }

  void _onBottomTap(int idx) {
    if (idx == 4) {
      _scaffoldKey.currentState?.openDrawer();
      return;
    }
    _goToPage(kBottomKeys[idx]);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.watch<ThemeProvider>().theme;
    final settings = context.watch<SettingsProvider>();
    final currentLabel = kAllPages
        .firstWhere((p) => p.key == _currentPage, orElse: () => kAllPages.first)
        .label;

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: t.bg,
      appBar: AppBar(
        backgroundColor: t.card,
        foregroundColor: t.text,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.menu, color: t.text),
          onPressed: () => _scaffoldKey.currentState?.openDrawer(),
        ),
        title: Text(currentLabel,
            style: TextStyle(color: t.text, fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: Icon(Icons.search, color: t.text),
            tooltip: 'بحث شامل',
            onPressed: () => _goToPage('search'),
          ),
          IconButton(
            icon: Icon(Icons.arrow_back, color: t.text),
            tooltip: 'رجوع',
            onPressed: _goBack,
          ),
        ],
      ),
      drawer: _buildDrawer(t, settings),
      body: _buildPage(_currentPage),
      bottomNavigationBar: NavigationBar(
        backgroundColor: t.card,
        indicatorColor: t.btn.withOpacity(0.3),
        selectedIndex: _currentBottom,
        onDestinationSelected: _onBottomTap,
        destinations: [
          NavigationDestination(icon: Icon(Icons.home, color: t.text), selectedIcon: Icon(Icons.home, color: t.btn), label: 'الرئيسية'),
          NavigationDestination(icon: Icon(Icons.task, color: t.text), selectedIcon: Icon(Icons.task, color: t.btn), label: 'المهام'),
          NavigationDestination(icon: Icon(Icons.folder, color: t.text), selectedIcon: Icon(Icons.folder, color: t.btn), label: 'المكتبة'),
          NavigationDestination(icon: Icon(Icons.timer, color: t.text), selectedIcon: Icon(Icons.timer, color: t.btn), label: 'المؤقت'),
          NavigationDestination(icon: Icon(Icons.more_horiz, color: t.text), selectedIcon: Icon(Icons.more_horiz, color: t.btn), label: 'المزيد'),
        ],
      ),
    );
  }

  Widget _buildDrawer(dynamic t, SettingsProvider settings) {
    return Drawer(
      backgroundColor: t.card,
      child: SafeArea(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              width: double.infinity,
              decoration: BoxDecoration(border: Border(bottom: BorderSide(color: t.sub))),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.school, color: t.btn, size: 50),
                  const SizedBox(height: 8),
                  Text('منهاج', style: TextStyle(color: t.btn, fontSize: 24, fontWeight: FontWeight.bold)),
                  Text(settings.name.isNotEmpty ? settings.name : 'Minhaj Study Book',
                      style: TextStyle(color: t.text, fontSize: 14)),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: kAllPages.map((p) {
                  final selected = p.key == _currentPage;
                  return ListTile(
                    leading: Icon(p.icon, color: selected ? t.bg : t.icon),
                    title: Text(p.label,
                        style: TextStyle(
                            color: selected ? t.bg : t.text,
                            fontWeight: selected ? FontWeight.bold : FontWeight.normal)),
                    selected: selected,
                    selectedTileColor: t.btn,
                    onTap: () => _goToPage(p.key),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}