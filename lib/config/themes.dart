// lib/config/themes.dart
import 'package:flutter/material.dart';

class AppTheme {
  final String name;
  final Color bg;
  final Color card;
  final Color btn;
  final Color text;
  final Color icon;
  final Color sub;

  const AppTheme({
    required this.name,
    required this.bg,
    required this.card,
    required this.btn,
    required this.text,
    required this.icon,
    required this.sub,
  });

  AppTheme copyWith({
    Color? bg,
    Color? card,
    Color? btn,
    Color? text,
    Color? icon,
    Color? sub,
  }) {
    return AppTheme(
      name: name,
      bg: bg ?? this.bg,
      card: card ?? this.card,
      btn: btn ?? this.btn,
      text: text ?? this.text,
      icon: icon ?? this.icon,
      sub: sub ?? this.sub,
    );
  }

  Map<String, Color> toMap() => {
        'bg': bg,
        'card': card,
        'btn': btn,
        'text': text,
        'icon': icon,
        'sub': sub,
      };

  factory AppTheme.fromMap(String name, Map<String, dynamic> m) {
    Color parse(dynamic v) => v is int ? Color(v) : _hexToColor(v.toString());
    return AppTheme(
      name: name,
      bg: parse(m['bg']),
      card: parse(m['card']),
      btn: parse(m['btn']),
      text: parse(m['text']),
      icon: parse(m['icon']),
      sub: parse(m['sub']),
    );
  }
}

Color _hexToColor(String hex) {
  hex = hex.replaceAll('#', '');
  if (hex.length == 6) hex = 'FF$hex';
  return Color(int.parse(hex, radix: 16));
}

/// ⭐ ألوان الحالة (ثابتة لكل الثيمات)
class StatusColors {
  static const success = Color(0xFF10B981);
  static const warning = Color(0xFFF59E0B);
  static const error = Color(0xFFEF4444);
  static const info = Color(0xFF3B82F6);
}

class Themes {
  static const turquoise = AppTheme(
    name: 'تركواز',
    bg: Color(0xFF071923),
    card: Color(0xFF102D38),
    btn: Color(0xFF42C7B7),
    text: Color(0xFFEAF7F7),
    icon: Color(0xFF62D9CB),
    sub: Color(0xFF28515B),
  );

  static const ocean = AppTheme(
    name: 'محيط',
    bg: Color(0xFF0B1F2E),
    card: Color(0xFF12324A),
    btn: Color(0xFF38BDF8),
    text: Color(0xFFEAF6FF),
    icon: Color(0xFF38BDF8),
    sub: Color(0xFF2C5D7C),
  );

  static const night = AppTheme(
    name: 'ليلي',
    bg: Color(0xFF000000),
    card: Color(0xFF1A1A1E),
    btn: Color(0xFFD4AF37),
    text: Color(0xFFF2F2F2),
    icon: Color(0xFFD4AF37),
    sub: Color(0xFF3A3A42),
  );

  static const day = AppTheme(
    name: 'نهاري',
    bg: Color(0xFFF6F1E7),
    card: Color(0xFFFFFAF0),
    btn: Color(0xFF167D78),
    text: Color(0xFF2B1A1F),
    icon: Color(0xFF167D78),
    sub: Color(0xFFD9C7A3),
  );

  static const forest = AppTheme(
    name: 'غابة',
    bg: Color(0xFF0F2418),
    card: Color(0xFF173524),
    btn: Color(0xFF7DDC8A),
    text: Color(0xFFECF8EE),
    icon: Color(0xFF7DDC8A),
    sub: Color(0xFF2F6B45),
  );

  static const purple = AppTheme(
    name: 'بنفسجي',
    bg: Color(0xFF1C1030),
    card: Color(0xFF2A1A48),
    btn: Color(0xFFC084FC),
    text: Color(0xFFF3EAFF),
    icon: Color(0xFFC084FC),
    sub: Color(0xFF5B3A96),
  );

  static const burgundy = AppTheme(
    name: 'برغندي',
    bg: Color(0xFF2A0F17),
    card: Color(0xFF3D1623),
    btn: Color(0xFFC9A24A),
    text: Color(0xFFF5ECD9),
    icon: Color(0xFFC9A24A),
    sub: Color(0xFF8C3A4E),
  );

  static final Map<String, AppTheme> all = {
    'تركواز': turquoise,
    'محيط': ocean,
    'ليلي': night,
    'نهاري': day,
    'غابة': forest,
    'بنفسجي': purple,
    'برغندي': burgundy,
  };

  static const colorLabels = {
    'bg': 'لون الخلفية',
    'card': 'لون البطاقات',
    'btn': 'لون الأزرار',
    'text': 'لون النصوص',
    'icon': 'لون الأيقونات',
    'sub': 'لون العناصر الثانوية',
  };

  static const fonts = [
    'Cairo',
    'Tajawal',
    'Amiri',
    'Segoe UI',
    'Tahoma',
    'Arial',
  ];
}