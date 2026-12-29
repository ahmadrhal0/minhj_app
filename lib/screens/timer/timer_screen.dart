// lib/screens/timer/timer_screen.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/database.dart';
import '../../providers/theme_provider.dart';
import '../../providers/settings_provider.dart';
import '../../utils/helpers.dart';

class TimerScreen extends StatefulWidget {
  const TimerScreen({super.key});

  @override
  State<TimerScreen> createState() => _TimerScreenState();
}

class _TimerScreenState extends State<TimerScreen> {
  final _db = AppDatabase();
  int _totalSeconds = 25 * 60;
  int _left = 25 * 60;
  bool _running = false;
  Timer? _timer;
  String _mode = 'study';
  int _minutes = 25;
  int _seconds = 0;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _toggle() {
    if (_running) {
      _timer?.cancel();
      setState(() => _running = false);
    } else {
      setState(() => _running = true);
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (_left > 0) {
          setState(() => _left--);
        } else {
          _finish();
        }
      });
    }
  }

  Future<void> _finish() async {
    _timer?.cancel();
    await _db.logSession(null, _mode, _totalSeconds);
    if (mounted) {
      setState(() {
        _running = false;
        _left = _totalSeconds;
      });
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('✅ انتهى الوقت!')));
    }
  }

  void _reset() {
    _timer?.cancel();
    setState(() {
      _running = false;
      _left = _totalSeconds;
    });
  }

  void _setDuration(int minutes, int seconds, String mode) {
    _timer?.cancel();
    setState(() {
      _mode = mode;
      _minutes = minutes;
      _seconds = seconds;
      _totalSeconds = minutes * 60 + seconds;
      _left = _totalSeconds;
      _running = false;
    });
  }

  Future<void> _customDuration() async {
    final t = context.read<ThemeProvider>().theme;
    final minCtrl = TextEditingController(text: _minutes.toString());
    final secCtrl = TextEditingController(text: _seconds.toString());
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: t.card,
        title: Text('مدة مخصصة', style: TextStyle(color: t.text)),
        content: Row(
          children: [
            Expanded(
              child: TextField(
                controller: minCtrl,
                keyboardType: TextInputType.number,
                style: TextStyle(color: t.text),
                decoration: InputDecoration(labelText: 'دقائق', labelStyle: TextStyle(color: t.sub), filled: true, fillColor: t.bg),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: secCtrl,
                keyboardType: TextInputType.number,
                style: TextStyle(color: t.text),
                decoration: InputDecoration(labelText: 'ثواني', labelStyle: TextStyle(color: t.sub), filled: true, fillColor: t.bg),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('إلغاء', style: TextStyle(color: t.sub))),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حفظ')),
        ],
      ),
    );
    if (ok == true) {
      final m = int.tryParse(minCtrl.text) ?? 0;
      final s = int.tryParse(secCtrl.text) ?? 0;
      if (m >= 0 && m <= 180 && s >= 0 && s < 60 && (m > 0 || s > 0)) {
        _setDuration(m, s, 'study');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.watch<ThemeProvider>().theme;
    final sp = context.watch<SettingsProvider>();
    final pct = _totalSeconds == 0 ? 0.0 : (_totalSeconds - _left) / _totalSeconds;
    final style = sp.timerStyle;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _modeChip('25 د', 25, 0, 'study', t),
              _modeChip('50 د', 50, 0, 'study', t),
              _modeChip('15 د', 15, 0, 'study', t),
              _modeChip('5 د استراحة', 5, 0, 'break', t),
              GestureDetector(
                onTap: _customDuration,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(color: t.card, borderRadius: BorderRadius.circular(20), border: Border.all(color: t.btn)),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.edit, color: t.btn, size: 14),
                      const SizedBox(width: 4),
                      Text('مخصص', style: TextStyle(color: t.btn, fontWeight: FontWeight.bold, fontSize: 13)),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 32),
          if (style == 'circular')
            SizedBox(
              width: 280,
              height: 280,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 280,
                    height: 280,
                    child: CircularProgressIndicator(
                      value: pct,
                      strokeWidth: 12,
                      backgroundColor: t.sub,
                      valueColor: AlwaysStoppedAnimation(t.btn),
                    ),
                  ),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(formatHms(_left), style: TextStyle(color: t.text, fontSize: 48, fontWeight: FontWeight.bold)),
                      Text(_mode == 'study' ? 'وضع الدراسة' : 'استراحة', style: TextStyle(color: t.sub, fontSize: 14)),
                    ],
                  ),
                ],
              ),
            )
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 30),
              decoration: BoxDecoration(color: t.card, borderRadius: BorderRadius.circular(20), border: Border.all(color: t.sub)),
              child: Column(
                children: [
                  Text(formatHms(_left), style: TextStyle(color: t.text, fontSize: 72, fontWeight: FontWeight.bold, fontFamily: 'monospace')),
                  Text(_mode == 'study' ? 'وضع الدراسة' : 'استراحة', style: TextStyle(color: t.sub, fontSize: 16)),
                ],
              ),
            ),
          const SizedBox(height: 32),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(iconSize: 40, icon: Icon(Icons.refresh, color: t.sub), onPressed: _reset),
              const SizedBox(width: 24),
              ElevatedButton.icon(
                onPressed: _toggle,
                style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16)),
                icon: Icon(_running ? Icons.pause : Icons.play_arrow),
                label: Text(_running ? 'إيقاف' : 'ابدأ', style: const TextStyle(fontSize: 18)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _modeChip(String label, int min, int sec, String mode, dynamic t) {
    final selected = _mode == mode && _minutes == min && _seconds == sec;
    return GestureDetector(
      onTap: () => _setDuration(min, sec, mode),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(color: selected ? t.btn : t.card, borderRadius: BorderRadius.circular(20), border: Border.all(color: t.sub)),
        child: Text(label, style: TextStyle(color: selected ? t.bg : t.text, fontWeight: FontWeight.bold, fontSize: 13)),
      ),
    );
  }
}