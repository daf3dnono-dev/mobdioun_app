import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/app_colors.dart';

/// إحصائيات الكاتب: المجاميع، آخر 7 أيام، وأفضل النصوص.
class WriterStatsScreen extends StatefulWidget {
  const WriterStatsScreen({super.key});
  @override
  State<WriterStatsScreen> createState() => _WriterStatsScreenState();
}

class _WriterStatsScreenState extends State<WriterStatsScreen> {
  Map<String, dynamic>? _d;
  bool _loading = true;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _failed = false; });
    try {
      final t = (await SharedPreferences.getInstance()).getString('access_token');
      final r = await http.get(Uri.parse('${AppConstants.apiUrl}/users/me/stats'), headers: {if (t != null) 'Authorization': 'Bearer $t'}).timeout(const Duration(seconds: 12));
      if (r.statusCode == 200) {
        _d = jsonDecode(utf8.decode(r.bodyBytes));
      } else {
        _failed = true;
      }
    } catch (_) {
      _failed = true;
    }
    if (mounted) setState(() => _loading = false);
  }

  Widget _card(IconData icon, String label, dynamic v, {Color? color}) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.all(4),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(color: AppColors.cream, borderRadius: BorderRadius.circular(16)),
        child: Column(children: [
          Icon(icon, color: color ?? AppColors.copper, size: 22),
          const SizedBox(height: 6),
          Text('$v', style: GoogleFonts.cairo(fontSize: 20, fontWeight: FontWeight.w900, color: AppColors.darkBrown)),
          Text(label, style: GoogleFonts.cairo(fontSize: 11, color: AppColors.mediumBrown)),
        ]),
      ),
    );
  }

  Widget _title(String s) => Padding(
        padding: const EdgeInsets.fromLTRB(8, 18, 8, 6),
        child: Text(s, style: GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.copper)),
      );

  @override
  Widget build(BuildContext context) {
    final d = _d;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.paperWhite,
        appBar: AppBar(
          backgroundColor: AppColors.paperWhite,
          elevation: 0,
          iconTheme: IconThemeData(color: AppColors.darkBrown),
          centerTitle: true,
          title: Text('إحصائياتي ككاتب', style: GoogleFonts.amiri(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.darkBrown)),
        ),
        body: _loading
            ? Center(child: CircularProgressIndicator(color: AppColors.copper))
            : (_failed || d == null)
                ? Center(child: TextButton(onPressed: _load, child: const Text('تعذّر التحميل، حاول مرة أخرى')))
                : RefreshIndicator(
                    onRefresh: _load,
                    color: AppColors.copper,
                    child: ListView(padding: const EdgeInsets.all(16), children: [
                      Row(children: [
                        _card(Icons.article_outlined, 'نصوص', d['texts']),
                        _card(Icons.visibility_outlined, 'مشاهدات', d['views']),
                        _card(Icons.favorite_border, 'إعجابات', d['likes'], color: AppColors.error),
                      ]),
                      Row(children: [
                        _card(Icons.chat_bubble_outline, 'تعليقات', d['comments']),
                        _card(Icons.people_outline, 'متابعون', d['followers']),
                        _card(Icons.edit_note, 'كلمات', d['words']),
                      ]),
                      _title('آخر 7 أيام'),
                      Row(children: [
                        _card(Icons.person_add_alt, 'متابعون جدد', d['week']['followers']),
                        _card(Icons.favorite, 'إعجابات جديدة', d['week']['likes'], color: AppColors.error),
                        _card(Icons.forum_outlined, 'تعليقات جديدة', d['week']['comments']),
                      ]),
                      _title('أكثر نصوصك مشاهدة'),
                      if ((d['top'] as List).isEmpty)
                        Padding(padding: const EdgeInsets.all(12), child: Text('انشر أول نص لتظهر الإحصائيات هنا.', style: GoogleFonts.cairo(color: AppColors.mediumBrown))),
                      ...(d['top'] as List).asMap().entries.map((e) {
                        final t = e.value;
                        return Container(
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(color: AppColors.cream, borderRadius: BorderRadius.circular(14)),
                          child: Row(children: [
                            CircleAvatar(radius: 13, backgroundColor: AppColors.copper, child: Text('${e.key + 1}', style: TextStyle(color: AppColors.onAccent, fontSize: 12))),
                            const SizedBox(width: 10),
                            Expanded(child: Text('${t['title']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.cairo(fontWeight: FontWeight.w700, color: AppColors.darkBrown))),
                            Text('👁 ${t['views']}  ❤ ${t['likes']}  💬 ${t['comments']}', style: GoogleFonts.cairo(fontSize: 11, color: AppColors.mediumBrown)),
                          ]),
                        );
                      }),
                      if ((d['by_type'] as List).isNotEmpty) ...[
                        _title('حسب النوع'),
                        Wrap(spacing: 8, runSpacing: 8, children: [
                          for (final b in d['by_type'] as List)
                            Chip(
                              backgroundColor: AppColors.cream,
                              label: Text('${b['type']}: ${b['count']}', style: GoogleFonts.cairo(fontSize: 12, color: AppColors.darkBrown)),
                            ),
                        ]),
                      ],
                    ]),
                  ),
      ),
    );
  }
}
