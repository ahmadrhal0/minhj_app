// lib/screens/assistant/assistant_screen.dart
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';

import '../../providers/theme_provider.dart';

class AssistantScreen extends StatefulWidget {
  const AssistantScreen({super.key});

  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends State<AssistantScreen> {
  final _promptCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  final List<Map<String, String>> _messages = [];
  bool _loading = false;

  // ⭐ المفتاح يُقرأ من --dart-define
  static const _groqKey = String.fromEnvironment(
    'GROQ_KEY',
    defaultValue: 'YOUR_GROQ_API_KEY_HERE',
  );
  static const _groqUrl = 'https://api.groq.com/openai/v1/chat/completions';
  static const _model = 'openai/gpt-oss-120b';

  Future<void> _send() async {
    final text = _promptCtrl.text.trim();
    if (text.isEmpty || _loading) return;

    if (_groqKey == 'YOUR_GROQ_API_KEY_HERE') {
      setState(() {
        _messages.add({
          'role': 'assistant',
          'content': '⚠️ لم يتم ضبط مفتاح API.',
        });
      });
      return;
    }

    setState(() {
      _messages.add({'role': 'user', 'content': text});
      _promptCtrl.clear();
      _loading = true;
    });
    _scrollDown();

    try {
      final resp = await http.post(
        Uri.parse(_groqUrl),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_groqKey',
        },
        body: jsonEncode({
          'model': _model,
          'messages': [
            {
              'role': 'system',
              'content': 'أنت مساعد دراسي ذكي باللغة العربية. ساعد الطالب في شرح المفاهيم وتلخيص الدروس.',
            },
            ..._messages.map((m) => m),
          ],
          'temperature': 0.7,
          'max_tokens': 1024,
        }),
      );

      if (resp.statusCode == 200) {
        final data = jsonDecode(utf8.decode(resp.bodyBytes));
        final answer = data['choices'][0]['message']['content'] as String;
        setState(() {
          _messages.add({'role': 'assistant', 'content': answer});
          _loading = false;
        });
      } else {
        setState(() {
          _messages.add({
            'role': 'assistant',
            'content': '❌ خطأ: ${resp.statusCode}'
          });
          _loading = false;
        });
      }
    } catch (e) {
      setState(() {
        _messages.add({'role': 'assistant', 'content': '❌ تعذر الاتصال: $e'});
        _loading = false;
      });
    }
    _scrollDown();
  }

  void _scrollDown() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = context.watch<ThemeProvider>().theme;

    return Column(
      children: [
        Expanded(
          child: _messages.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.auto_awesome, size: 64, color: t.icon),
                      const SizedBox(height: 12),
                      Text('✨ المساعد الدراسي الذكي',
                          style: TextStyle(color: t.text, fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text('اسأل عن شرح، تلخيص، أو حل مسألة...',
                            textAlign: TextAlign.center, style: TextStyle(color: t.sub)),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  controller: _scrollCtrl,
                  padding: const EdgeInsets.all(12),
                  itemCount: _messages.length,
                  itemBuilder: (_, i) {
                    final m = _messages[i];
                    final isUser = m['role'] == 'user';
                    return Align(
                      alignment: isUser ? Alignment.centerLeft : Alignment.centerRight,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(12),
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.of(context).size.width * 0.8,
                        ),
                        decoration: BoxDecoration(
                          color: isUser ? t.btn : t.card,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: t.sub),
                        ),
                        child: Text(
                          m['content']!,
                          style: TextStyle(color: isUser ? t.bg : t.text, fontSize: 15),
                        ),
                      ),
                    );
                  },
                ),
        ),
        if (_loading)
          Padding(
            padding: const EdgeInsets.all(8),
            child: CircularProgressIndicator(color: t.btn),
          ),
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: t.card,
            border: Border(top: BorderSide(color: t.sub)),
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _promptCtrl,
                  style: TextStyle(color: t.text),
                  decoration: InputDecoration(
                    hintText: 'اكتب سؤالك...',
                    hintStyle: TextStyle(color: t.sub),
                    filled: true,
                    fillColor: t.bg,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: t.sub),
                    ),
                  ),
                  onSubmitted: (_) => _send(),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                onPressed: _loading ? null : _send,
                icon: Icon(Icons.send, color: t.btn),
              ),
            ],
          ),
        ),
      ],
    );
  }
}