// lib/providers/settings_provider.dart
import 'package:flutter/material.dart';
import '../data/database.dart';

/// إعدادات عامة: الاسم، البريد، الصورة، الإشعارات
class SettingsProvider extends ChangeNotifier {
  final AppDatabase _db = AppDatabase();

  String _name = '';
  String _email = '';
  String _photo = '';
  bool _notifications = true;
  bool _dailyReminder = false;
  String _dailyTime = '20:00';
  String _timerStyle = 'circular';

  String get name => _name;
  String get email => _email;
  String get photo => _photo;
  bool get notifications => _notifications;
  bool get dailyReminder => _dailyReminder;
  String get dailyTime => _dailyTime;
  String get timerStyle => _timerStyle;

  Future<void> load() async {
    _name = await _db.getSetting<String>('name', '');
    _email = await _db.getSetting<String>('email', '');
    _photo = await _db.getSetting<String>('photo', '');
    _notifications = await _db.getSetting<bool>('notifications', true);
    _dailyReminder = await _db.getSetting<bool>('daily_reminder', false);
    _dailyTime = await _db.getSetting<String>('daily_time', '20:00');
    _timerStyle = await _db.getSetting<String>('timer_style', 'circular');
    notifyListeners();
  }

  Future<void> setName(String v) async {
    _name = v;
    await _db.setSetting('name', v);
    notifyListeners();
  }

  Future<void> setEmail(String v) async {
    _email = v;
    await _db.setSetting('email', v);
    notifyListeners();
  }

  Future<void> setPhoto(String v) async {
    _photo = v;
    await _db.setSetting('photo', v);
    notifyListeners();
  }

  Future<void> setNotifications(bool v) async {
    _notifications = v;
    await _db.setSetting('notifications', v);
    notifyListeners();
  }

  Future<void> setDailyReminder(bool v) async {
    _dailyReminder = v;
    await _db.setSetting('daily_reminder', v);
    notifyListeners();
  }

  Future<void> setDailyTime(String v) async {
    _dailyTime = v;
    await _db.setSetting('daily_time', v);
    notifyListeners();
  }

  Future<void> setTimerStyle(String v) async {
    _timerStyle = v;
    await _db.setSetting('timer_style', v);
    notifyListeners();
  }
}