import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/app_colors.dart';
import 'hashtag_text.dart';

/// نص مقسّم لفقرات؛ ضغطة مطوّلة على أي فقرة تضيف ملاحظة خاصة بك فقط (تظليل شخصي).
class NotesBody extends StatefulWidget {
  final int textId;
  final String text;
  final TextStyle style;
  const NotesBody({super.key, required this.textId, required this.text, required this.style});

  @override
  State<NotesBody> createState() => _NotesBodyState();
}

class _NotesBodyState extends State<NotesBody> {
  Map<String, dynamic> _notes = {};

  Future<Map<String, String>> _h() async {
    final t = (await SharedPreferences.getInstance()).getString('access_token');
    return {'Content-Type': 'application/json', 'Authorization': 'Bearer $t'};
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await http.get(Uri.parse('${AppConstants.apiUrl}/texts/${widget.textId}/my-notes'), headers: await _h()).timeout(const Duration(seconds: 10));
      if (r.statusCode == 200 && mounted) setState(() => _notes = Map<String, dynamic>.from(jsonDecode(utf8.decode(r.bodyBytes))));
    } catch (_) {}
  }

  Future<void> _edit(int i) async {
    final c = TextEditingController(text: (_notes['$i'] ?? '').toString());
    final v = await showDialog<String>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('ملاحظتك الخاصة على هذه الفقرة'),
          content: TextField(controller: c, maxLines: 4, maxLength: 1000, decoration: const InputDecoration(hintText: 'لا يراها أحد غيرك. اتركها فارغة لحذفها')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
            TextButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: const Text('حفظ')),
          ],
        ),
      ),
    );
    if (v == null) return;
    try {
      final r = await http.put(Uri.parse('${AppConstants.apiUrl}/texts/${widget.textId}/my-notes'),
          headers: await _h(), body: jsonEncode({'para_index': i, 'note': v})).timeout(const Duration(seconds: 10));
      if (r.statusCode == 200 && mounted) {
        setState(() => v.isEmpty ? _notes.remove('$i') : _notes['$i'] = v);
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final lines = widget.text.split('\n');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < lines.length; i++)
          if (lines[i].trim().isEmpty)
            SizedBox(height: (widget.style.fontSize ?? 16) * 0.8)
          else
            GestureDetector(
              behavior: HitTestBehavior.translucent,
              onLongPress: () => _edit(i),
              child: Container(
                decoration: _notes.containsKey('$i')
                    ? BoxDecoration(
                        color: AppColors.copper.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(8),
                      )
                    : null,
                padding: _notes.containsKey('$i') ? const EdgeInsets.symmetric(horizontal: 6, vertical: 2) : EdgeInsets.zero,
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  HashtagText(text: lines[i], baseStyle: widget.style),
                  if (_notes.containsKey('$i'))
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text('📝 ${_notes['$i']}',
                          textDirection: TextDirection.rtl,
                          style: GoogleFonts.cairo(fontSize: 12, height: 1.6, color: AppColors.copper, fontWeight: FontWeight.bold)),
                    ),
                ]),
              ),
            ),
      ],
    );
  }
}
