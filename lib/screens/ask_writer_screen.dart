import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/qa_service.dart';
import '../utils/app_colors.dart';

/// أسئلة الكاتب: للزائر يسأل ويقرأ الإجابات، وللكاتب نفسه يجيب عن الأسئلة المعلّقة.
class AskWriterScreen extends StatefulWidget {
  final int userId;
  final String name;
  final bool isMe;
  const AskWriterScreen({super.key, required this.userId, required this.name, required this.isMe});

  @override
  State<AskWriterScreen> createState() => _AskWriterScreenState();
}

class _AskWriterScreenState extends State<AskWriterScreen> {
  List<Map<String, dynamic>> _answered = [];
  List<Map<String, dynamic>> _pending = [];
  bool _loading = true;
  final _ctrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final a = await QaService.answered(widget.userId);
    final p = widget.isMe ? await QaService.pending() : <Map<String, dynamic>>[];
    if (!mounted) return;
    setState(() {
      _answered = a;
      _pending = p;
      _loading = false;
    });
  }

  void _toast(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _ask() async {
    final q = _ctrl.text.trim();
    if (q.length < 5) return _toast('اكتب سؤالاً أوضح');
    final r = await QaService.ask(widget.userId, q);
    if (!mounted) return;
    if (r['success'] == true) {
      _ctrl.clear();
      FocusScope.of(context).unfocus();
      _toast('وصل سؤالك، سيظهر هنا حين يجيب ${widget.name}');
    } else {
      _toast(r['message'] ?? 'خطأ');
    }
  }

  Future<void> _reply(Map<String, dynamic> q) async {
    final c = TextEditingController();
    final a = await showDialog<String>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: Text(q['question'].toString(), style: GoogleFonts.cairo(fontSize: 15, fontWeight: FontWeight.bold)),
          content: TextField(controller: c, maxLines: 5, maxLength: 2000, decoration: const InputDecoration(hintText: 'إجابتك (ستظهر على ملفك)')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
            TextButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: const Text('نشر الإجابة')),
          ],
        ),
      ),
    );
    if (a == null || a.isEmpty) return;
    final r = await QaService.answer(q['id'], a);
    if (!mounted) return;
    if (r['success'] != true) _toast(r['message'] ?? 'خطأ');
    _load();
  }

  Widget _card(Map<String, dynamic> q, {bool pending = false}) {
    final asker = q['asker'] as Map<String, dynamic>?;
    final who = (asker?['full_name'] ?? asker?['username'] ?? 'قارئ').toString();
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.cream,
        borderRadius: BorderRadius.circular(16),
        border: Border(right: BorderSide(color: AppColors.copper, width: 4)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('$who يسأل', style: GoogleFonts.cairo(fontSize: 12, color: AppColors.copper, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text(q['question'].toString(), style: GoogleFonts.cairo(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.darkBrown)),
        if (!pending && q['answer'] != null) ...[
          const Divider(height: 18),
          Text(q['answer'].toString(), style: GoogleFonts.amiri(fontSize: 17, height: 1.8, color: AppColors.darkBrown)),
        ],
        if (pending)
          Row(children: [
            TextButton.icon(onPressed: () => _reply(q), icon: const Icon(Icons.reply, size: 18), label: const Text('أجب')),
            TextButton(
              onPressed: () async {
                await QaService.delete(q['id']);
                _load();
              },
              child: Text('تجاهل', style: TextStyle(color: AppColors.error)),
            ),
          ]),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.paperWhite,
        appBar: AppBar(
          backgroundColor: AppColors.paperWhite,
          elevation: 0,
          iconTheme: IconThemeData(color: AppColors.darkBrown),
          title: Text(widget.isMe ? 'أسئلتي' : 'اسأل ${widget.name}',
              style: GoogleFonts.cairo(fontWeight: FontWeight.w900, color: AppColors.darkBrown)),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _load,
                child: ListView(padding: const EdgeInsets.all(16), children: [
                  if (!widget.isMe) ...[
                    TextField(
                      controller: _ctrl,
                      maxLines: 3,
                      maxLength: 500,
                      decoration: InputDecoration(
                        hintText: 'اكتب سؤالك لـ${widget.name}...',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: ElevatedButton(
                        onPressed: _ask,
                        style: ElevatedButton.styleFrom(backgroundColor: AppColors.copper, foregroundColor: AppColors.onAccent),
                        child: const Text('إرسال السؤال'),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (_pending.isNotEmpty) ...[
                    Text('بانتظار إجابتك', style: GoogleFonts.cairo(fontWeight: FontWeight.w900, color: AppColors.darkBrown)),
                    const SizedBox(height: 8),
                    ..._pending.map((q) => _card(q, pending: true)),
                    const SizedBox(height: 8),
                  ],
                  Text('الأسئلة المجاب عنها', style: GoogleFonts.cairo(fontWeight: FontWeight.w900, color: AppColors.darkBrown)),
                  const SizedBox(height: 8),
                  if (_answered.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: Center(child: Text('لا أسئلة مجاب عنها بعد', style: GoogleFonts.cairo(color: AppColors.mediumBrown))),
                    ),
                  ..._answered.map(_card),
                ]),
              ),
      ),
    );
  }
}
