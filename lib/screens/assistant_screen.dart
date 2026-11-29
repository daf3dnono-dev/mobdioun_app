import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/ai_service.dart';
import '../utils/app_colors.dart';

class AssistantScreen extends StatefulWidget {
  const AssistantScreen({super.key});

  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends State<AssistantScreen> {
  final _controller = TextEditingController();
  final _scroll = ScrollController();
  final List<Map<String, String>> _messages = [
    {
      'role': 'assistant',
      'text': 'أهلاً بيك في مبدعون 👋 أنا مرشد التطبيق. اسألني عن أي حاجة: كيف تنشر نص، تقتبس، تستكشف، أو تعدّل ملفك.',
    },
  ];
  bool _sending = false;

  static const _suggestions = [
    'كيف أنشر نصاً؟',
    'ما الفرق بين إعادة النشر والاقتباس؟',
    'كيف أعدّل أو أحذف نصي؟',
    'ماذا يوجد في الاستكشاف؟',
  ];

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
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

  Future<void> _send([String? preset]) async {
    final text = (preset ?? _controller.text).trim();
    if (text.isEmpty || _sending) return;
    setState(() {
      _messages.add({'role': 'user', 'text': text});
      _controller.clear();
      _sending = true;
    });
    _scrollDown();

    // نرسل آخر ١٠ رسائل فقط، وأول رسالة (الترحيب) لا تُرسل
    final history = _messages.skip(1).toList();
    final recent = history.length > 10 ? history.sublist(history.length - 10) : history;
    final result = await AiService.askAssistant(recent);
    if (!mounted) return;
    setState(() {
      _sending = false;
      _messages.add({
        'role': 'assistant',
        'text': result['success'] == true ? (result['reply'] ?? '') : (result['message'] ?? 'خطأ'),
      });
    });
    _scrollDown();
  }

  Widget _bubble(Map<String, String> m) {
    final isUser = m['role'] == 'user';
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.8),
        decoration: BoxDecoration(
          color: isUser ? AppColors.copper : AppColors.cream,
          borderRadius: BorderRadius.circular(18),
          border: isUser ? null : Border.all(color: AppColors.darkBeige),
        ),
        child: SelectableText(
          m['text'] ?? '',
          style: GoogleFonts.cairo(
            fontSize: 14,
            height: 1.6,
            color: isUser ? AppColors.paperWhite : AppColors.darkBrown,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.paperWhite,
      appBar: AppBar(
        backgroundColor: AppColors.paperWhite,
        elevation: 0,
        iconTheme:  IconThemeData(color: AppColors.darkBrown),
        title: Text('مرشد مبدعون', style: GoogleFonts.amiri(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.darkBrown)),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              controller: _scroll,
              padding: const EdgeInsets.all(16),
              children: [
                ..._messages.map(_bubble),
                if (_messages.length == 1)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _suggestions
                          .map((s) => ActionChip(
                                label: Text(s, style: GoogleFonts.cairo(fontSize: 12)),
                                onPressed: () => _send(s),
                              ))
                          .toList(),
                    ),
                  ),
                if (_sending)
                   Padding(
                    padding: EdgeInsets.all(8),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.copper)),
                    ),
                  ),
              ],
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      maxLength: 1000,
                      minLines: 1,
                      maxLines: 3,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: InputDecoration(
                        counterText: '',
                        hintText: 'اسأل عن أي حاجة في التطبيق...',
                        hintStyle: GoogleFonts.cairo(fontSize: 13),
                        filled: true,
                        fillColor: AppColors.cream,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    style: IconButton.styleFrom(backgroundColor: AppColors.copper),
                    onPressed: _sending ? null : () => _send(),
                    icon: Icon(Icons.send, color: AppColors.onAccent),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
