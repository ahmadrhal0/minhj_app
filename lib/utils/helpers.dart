
// lib/utils/helpers.dart
import 'package:flutter/material.dart';

/// تنسيق الوقت HH:MM:SS
String formatHms(int seconds) {
  final h = (seconds ~/ 3600).toString().padLeft(2, '0');
  final m = ((seconds % 3600) ~/ 60).toString().padLeft(2, '0');
  final s = (seconds % 60).toString().padLeft(2, '0');
  return '$h:$m:$s';
}

/// تاريخ اليوم بصيغة YYYY-MM-DD
String todayStr() {
  final now = DateTime.now();
  return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
}

/// تاريخ يوم معيّن
String dateStr(DateTime d) {
  return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

/// مزج لونين (نفس mix_colors في PySide6)
Color mixColors(Color c1, Color c2, double factor) {
  return Color.lerp(c1, c2, factor) ?? c1;
}

/// تحويل لون لـ hex
String colorToHex(Color c) {
  return '#${c.toARGB32().toRadixString(16).substring(2).toUpperCase()}';
}

/// تحويل hex لـ لون
Color hexToColor(String hex) {
  hex = hex.replaceAll('#', '');
  if (hex.length == 6) hex = 'FF$hex';
  return Color(int.parse(hex, radix: 16));
}