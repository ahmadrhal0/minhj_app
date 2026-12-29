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

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  String _currentPage = 'home';
  bool _sidebarOpen = false;
  final List<String> _history = [];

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
      _sidebarOpen = false;
    });
  }

  void _goBack() {
    setState(() {
      if (_history.isNotEmpty) {
        _currentPage = _history.removeLast();
      } else {
        _currentPage = 'home';
      }
    });
  }

  void _toggleSidebar() {
    setState(() => _sidebarOpen = !_sidebarOpen);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.watch<ThemeProvider>().theme;
    final settings = context.watch<SettingsProvider>();
    final currentLabel = kAllPages
        .firstWhere((p) => p.key == _currentPage, orElse: () => kAllPages.first)
        .label;

    return Scaffold(
      backgroundColor: t.bg,
      appBar: AppBar(
        backgroundColor: t.card,
        foregroundColor: t.text,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.menu, color: t.text),
          onPressed: _toggleSidebar,
        ),
        title: Text(
          currentLabel,
          style: TextStyle(color: t.text, fontWeight: FontWeight.bold),
        ),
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
      body: Stack(
        children: [
          // المحتوى
          _buildPage(_currentPage),

          // الخلفية المعتمة
          if (_sidebarOpen)
            GestureDetector(
              onTap: _toggleSidebar,
              child: Container(color: Colors.black.withOpacity(0.5)),
            ),

          // القائمة على اليمين (RTL)
          AnimatedPositioned(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeInOut,
            right: _sidebarOpen ? 0 : -280,
            top: 0,
            bottom: 0,
            width: 280,
            child: _buildSidebar(t, settings),
          ),
        ],
      ),
    );
  }

  Widget _buildSidebar(dynamic t, SettingsProvider settings) {
    return Material(
      color: t.card,
      elevation: 8,
      clipBehavior: Clip.hardEdge,
      child: Column(
        children: [
          // رأس القائمة
          Container(
            padding: EdgeInsets.only(
              top: MediaQuery.of(context).padding.top + 20,
              left: 20,
              right: 20,
              bottom: 20,
            ),
            width: double.infinity,
            decoration: BoxDecoration(
              color: t.card,
              border: Border(bottom: BorderSide(color: t.sub)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.school, color: t.btn, size: 50),
                const SizedBox(height: 8),
                Text(
                  'منهاج',
                  style: TextStyle(
                    color: t.btn,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  settings.name.isNotEmpty
                      ? settings.name
                      : 'Minhaj Study Book',
                  style: TextStyle(color: t.text, fontSize: 14),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 6),
              itemCount: kAllPages.length,
              itemBuilder: (context, index) {
                final p = kAllPages[index];
                final selected = p.key == _currentPage;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  child: Material(
                    color: selected ? t.btn : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                    clipBehavior: Clip.antiAlias,
                    child: ListTile(
                      dense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 2,
                      ),
                      leading: Icon(p.icon, color: selected ? t.bg : t.icon),
                      title: Text(
                        p.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: selected ? t.bg : t.text,
                          fontWeight:
                              selected ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                      onTap: () => _goToPage(p.key),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}