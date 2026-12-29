// lib/screens/quotes/quotes_screen.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../providers/theme_provider.dart';
import '../../utils/quotes_data.dart';

class QuotesScreen extends StatefulWidget {
  const QuotesScreen({super.key});

  @override
  State<QuotesScreen> createState() => _QuotesScreenState();
}

class _QuotesScreenState extends State<QuotesScreen> {
  String _quote = QuotesData.randomQuote();
  String _category = 'الكل';
  String _currentCat = 'تحفيز';
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() => _quote = QuotesData.randomQuote());
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.watch<ThemeProvider>().theme;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // تصنيفات
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _chip('الكل', t),
                ...QuotesData.categories.keys.map((c) => _chip(c, t)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          // بطاقة العبارة — تصميم أحلى
          Expanded(
            child: Center(
              child: Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [t.card, t.bg],
                  ),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: t.btn, width: 1.5),
                  boxShadow: [
                    BoxShadow(color: t.btn.withOpacity(0.2), blurRadius: 20, spreadRadius: 2),
                  ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.format_quote, color: t.btn, size: 56),
                    const SizedBox(height: 20),
                    Text(
                      _quote,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: t.text, fontSize: 22, fontWeight: FontWeight.w600, height: 1.7),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ElevatedButton.icon(
                          onPressed: () => setState(() => _quote = QuotesData.randomQuote()),
                          icon: const Icon(Icons.refresh, size: 18),
                          label: const Text('تحديث'),
                        ),
                        const SizedBox(width: 12),
                        OutlinedButton.icon(
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: _quote));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('📋 تم نسخ العبارة')),
                            );
                          },
                          icon: const Icon(Icons.copy, size: 18),
                          label: const Text('نسخ'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(String label, dynamic t) {
    final selected = _category == label;
    return GestureDetector(
      onTap: () {
        setState(() {
          _category = label;
          _quote = label == 'الكل' ? QuotesData.randomQuote() : QuotesData.randomFromCategory(label);
        });
      },
      child: Container(
        margin: const EdgeInsets.only(left: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? t.btn : t.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: t.sub),
        ),
        child: Text(label, style: TextStyle(color: selected ? t.bg : t.text, fontWeight: FontWeight.bold, fontSize: 13)),
      ),
    );
  }
}