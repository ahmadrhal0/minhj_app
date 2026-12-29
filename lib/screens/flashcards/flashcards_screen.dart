// lib/screens/flashcards/flashcards_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/models/flashcard.dart';
import '../../data/repositories/flashcards_repo.dart';
import '../../providers/theme_provider.dart';

class FlashcardsScreen extends StatefulWidget {
  const FlashcardsScreen({super.key});

  @override
  State<FlashcardsScreen> createState() => _FlashcardsScreenState();
}

class _FlashcardsScreenState extends State<FlashcardsScreen> {
  final _repo = FlashcardsRepository();
  List<Flashcard> _cards = [];
  int _current = 0;
  bool _flipped = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await _repo.all();
    if (!mounted) return;
    setState(() {
      _cards = list;
      if (_current >= _cards.length) _current = 0;
      _flipped = false;
    });
  }

  Future<void> _add() async {
    final t = context.read<ThemeProvider>().theme;
    final q = TextEditingController();
    final a = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: t.card,
        title: Text('بطاقة جديدة', style: TextStyle(color: t.text)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: q, style: TextStyle(color: t.text), decoration: InputDecoration(labelText: 'السؤال', labelStyle: TextStyle(color: t.sub), filled: true, fillColor: t.bg)),
            const SizedBox(height: 8),
            TextField(controller: a, maxLines: 3, style: TextStyle(color: t.text), decoration: InputDecoration(labelText: 'الجواب', labelStyle: TextStyle(color: t.sub), filled: true, fillColor: t.bg)),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('إلغاء', style: TextStyle(color: t.sub))),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حفظ')),
        ],
      ),
    );
    if (ok == true && q.text.trim().isNotEmpty && a.text.trim().isNotEmpty) {
      await _repo.add(q.text.trim(), a.text.trim());
      _load();
    }
  }

  Future<void> _rate(int quality) async {
    if (_cards.isEmpty) return;
    await _repo.review(_cards[_current].id!, quality);
    if (_current < _cards.length - 1) {
      setState(() {
        _current++;
        _flipped = false;
      });
    } else {
      setState(() {
        _current = 0;
        _flipped = false;
      });
    }
  }

  Future<void> _delete(Flashcard card) async {
    final t = context.read<ThemeProvider>().theme;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: t.card,
        title: Text('حذف البطاقة؟', style: TextStyle(color: t.text)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('لا', style: TextStyle(color: t.sub))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حذف', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (ok == true) {
      await _repo.delete(card.id!);
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.watch<ThemeProvider>().theme;

    if (_cards.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.style, size: 64, color: t.sub),
            const SizedBox(height: 12),
            Text('لا توجد بطاقات', style: TextStyle(color: t.sub)),
            const SizedBox(height: 12),
            ElevatedButton.icon(onPressed: _add, icon: const Icon(Icons.add), label: const Text('بطاقة جديدة')),
          ],
        ),
      );
    }

    final card = _cards[_current];

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Text('${_current + 1} / ${_cards.length}', style: TextStyle(color: t.sub)),
              const SizedBox(width: 8),
              Expanded(
                child: LinearProgressIndicator(
                  value: (_current + 1) / _cards.length,
                  backgroundColor: t.sub,
                  color: t.btn,
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton.icon(onPressed: _add, icon: const Icon(Icons.add, size: 16), label: const Text('جديدة')),
            ],
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: GestureDetector(
              onTap: () => setState(() => _flipped = !_flipped),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: _flipped
                        ? [t.btn.withOpacity(0.3), t.card]
                        : [t.card, t.bg],
                  ),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: _flipped ? t.btn : t.sub, width: 2),
                  boxShadow: [
                    BoxShadow(color: t.btn.withOpacity(0.15), blurRadius: 20, spreadRadius: 2),
                  ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: _flipped ? t.btn : t.sub,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        _flipped ? 'الجواب' : 'السؤال',
                        style: TextStyle(color: _flipped ? t.bg : t.text, fontSize: 12, fontWeight: FontWeight.bold),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      _flipped ? card.answer : card.question,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: t.text, fontSize: 22, fontWeight: FontWeight.bold, height: 1.6),
                    ),
                    const SizedBox(height: 20),
                    Text('اضغط للانقلاب 🔄', style: TextStyle(color: t.sub, fontSize: 12)),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (_flipped)
          Padding(
            padding: const EdgeInsets.all(12),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                _rateBtn('❌ صعب', 0, Colors.red, t),
                _rateBtn('⚠️ متوسط', 3, Colors.orange, t),
                _rateBtn('✅ جيد', 4, Colors.lightGreen, t),
                _rateBtn('🌟 سهل', 5, Colors.green, t),
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                icon: Icon(Icons.arrow_back, color: t.text),
                onPressed: () {
                  if (_current > 0) {
                    setState(() {
                      _current--;
                      _flipped = false;
                    });
                  }
                },
              ),
              IconButton(
                icon: Icon(Icons.arrow_forward, color: t.text),
                onPressed: () {
                  if (_current < _cards.length - 1) {
                    setState(() {
                      _current++;
                      _flipped = false;
                    });
                  }
                },
              ),
              IconButton(
                icon: const Icon(Icons.delete, color: Colors.red),
                onPressed: () => _delete(card),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _rateBtn(String label, int quality, Color color, dynamic t) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(backgroundColor: color, padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8)),
      onPressed: () => _rate(quality),
      child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 12)),
    );
  }
}