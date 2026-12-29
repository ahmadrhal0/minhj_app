// lib/providers/theme_provider.dart
import 'package:flutter/material.dart';
import '../config/themes.dart';
import '../data/database.dart';

class ThemeProvider extends ChangeNotifier {
  final AppDatabase _db = AppDatabase();

  AppTheme _theme = Themes.turquoise;
  String _fontFamily = 'Cairo';
  double _fontSize = 17;

  AppTheme get theme => _theme;
  String get fontFamily => _fontFamily;
  double get fontSize => _fontSize;

  /// تحميل الإعدادات من قاعدة البيانات (عند بدء التطبيق)
  Future<void> load() async {
    final themeName = await _db.getSetting<String>('theme', 'تركواز');
    final font = await _db.getSetting<String>('font', 'Cairo');
    final size = await _db.getSetting<num>('size', 17);

    if (themeName == 'مخصص') {
      final custom = await _db.getSetting<Map<String, dynamic>>('custom', {});
      _theme = Themes.turquoise.copyWith(
        bg: _colorFromMap(custom, 'bg', Themes.turquoise.bg),
        card: _colorFromMap(custom, 'card', Themes.turquoise.card),
        btn: _colorFromMap(custom, 'btn', Themes.turquoise.btn),
        text: _colorFromMap(custom, 'text', Themes.turquoise.text),
        icon: _colorFromMap(custom, 'icon', Themes.turquoise.icon),
        sub: _colorFromMap(custom, 'sub', Themes.turquoise.sub),
      );
    } else {
      _theme = Themes.all[themeName] ?? Themes.turquoise;
    }

    _fontFamily = font;
    _fontSize = size.toDouble();
    notifyListeners();
  }

  Color _colorFromMap(Map<String, dynamic> m, String key, Color fallback) {
    final v = m[key];
    if (v == null) return fallback;
    if (v is int) return Color(v);
    final hex = v.toString().replaceAll('#', '');
    final full = hex.length == 6 ? 'FF$hex' : hex;
    return Color(int.parse(full, radix: 16));
  }

  /// تغيير الثيم
  Future<void> setTheme(String name) async {
    await _db.setSetting('theme', name);
    await load();
  }

  /// تعديل لون (للثيم المخصص)
  Future<void> setCustomColor(String key, Color color) async {
    final custom = await _db.getSetting<Map<String, dynamic>>('custom', {});
    custom[key] = '#${color.toARGB32().toRadixString(16).substring(2)}';
    await _db.setSetting('custom', custom);
    await _db.setSetting('theme', 'مخصص');
    await load();
  }

  /// تغيير الخط
  Future<void> setFont(String font) async {
    await _db.setSetting('font', font);
    _fontFamily = font;
    notifyListeners();
  }

  /// تغيير الحجم
  Future<void> setFontSize(double size) async {
    await _db.setSetting('size', size);
    _fontSize = size;
    notifyListeners();
  }
}