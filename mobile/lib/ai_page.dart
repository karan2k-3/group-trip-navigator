import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

const _ink = Color(0xFF18241F);
const _paper = Color(0xFFFFFDF8);
const _lime = Color(0xFFD7F04E);
const _muted = Color(0xFF68746D);
const _line = Color(0xFFDCDED6);

String get backendUrl {
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    return 'http://10.0.2.2:8000';
  }
  return 'http://127.0.0.1:8000';
}

class _Msg {
  final String text;
  final bool mine;
  _Msg(this.text, this.mine);
}

class AiPage extends StatefulWidget {
  const AiPage({super.key});

  @override
  State<AiPage> createState() => _AiPageState();
}

class _AiPageState extends State<AiPage> {
  final _controller = TextEditingController();
  final _scroll = ScrollController();
  final List<_Msg> _messages = [
    _Msg('Hi! I\'m Wayfinder. Ask me anything about your Melbourne weekend.', false),
  ];
  bool _loading = false;

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _loading) return;
    setState(() {
      _messages.add(_Msg(text, true));
      _loading = true;
      _controller.clear();
    });
    _scrollDown();

    try {
      final res = await http.post(
        Uri.parse('$backendUrl/chat'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'session_id': 'melbourne-weekend-ai', 'message': text}),
      );
      if (res.statusCode != 200) {
        throw Exception('Status ${res.statusCode}');
      }
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      setState(() => _messages.add(_Msg(data['reply'] as String, false)));
    } catch (e) {
      setState(() => _messages.add(_Msg('Could not reach the backend. Is it running?', false)));
    } finally {
      setState(() => _loading = false);
      _scrollDown();
    }
  }

  void _scrollDown() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: ListView.builder(
            controller: _scroll,
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
            itemCount: _messages.length + (_loading ? 1 : 0),
            itemBuilder: (context, i) {
              if (i == _messages.length) {
                return const Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text('Wayfinder is thinking…', style: TextStyle(color: _muted)),
                  ),
                );
              }
              final m = _messages[i];
              return Align(
                alignment: m.mine ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.fromLTRB(14, 11, 14, 12),
                  constraints: const BoxConstraints(maxWidth: 310),
                  decoration: BoxDecoration(
                    color: m.mine ? _ink : _paper,
                    borderRadius: BorderRadius.circular(16),
                    border: m.mine ? null : Border.all(color: _line),
                  ),
                  child: Text(
                    m.text,
                    style: TextStyle(color: m.mine ? Colors.white : _ink, height: 1.35),
                  ),
                ),
              );
            },
          ),
        ),
        SafeArea(
          top: false,
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
            decoration: const BoxDecoration(
              color: _paper,
              border: Border(top: BorderSide(color: _line)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    onSubmitted: (_) => _send(),
                    decoration: const InputDecoration(hintText: 'Ask Wayfinder…'),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  decoration: const BoxDecoration(color: _lime, shape: BoxShape.circle),
                  child: IconButton(
                    onPressed: _send,
                    icon: const Icon(Icons.send, color: _ink),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}