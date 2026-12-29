// lib/widgets/app_snackbar.dart
import 'package:flutter/material.dart';

class AppSnackBar {
  static void show(
    BuildContext context,
    String message, {
    Color? color,
    IconData icon = Icons.info,
    Duration duration = const Duration(seconds: 3),
  }) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(icon, color: Colors.white, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(color: Colors.white, fontSize: 14),
              ),
            ),
          ],
        ),
        backgroundColor: color ?? Colors.green.shade700,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(12),
        duration: duration,
      ),
    );
  }

  static void success(BuildContext context, String message) {
    show(context, message, color: const Color(0xFF10B981), icon: Icons.check_circle);
  }

  static void error(BuildContext context, String message) {
    show(context, message, color: const Color(0xFFEF4444), icon: Icons.error);
  }

  static void warning(BuildContext context, String message) {
    show(context, message, color: const Color(0xFFF59E0B), icon: Icons.warning);
  }

  static void info(BuildContext context, String message) {
    show(context, message, color: const Color(0xFF3B82F6), icon: Icons.info);
  }
}