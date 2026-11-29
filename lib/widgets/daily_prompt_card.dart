import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import '../screens/main_navigation.dart';
import '../utils/app_colors.dart';

/// فكرة اليوم + تحدّي الأسبوع (هاشتاق). تختفي بصمت لو تعذّر الجلب.
class DailyPromptCard extends StatefulWidget {
  const DailyPromptCard({super.key});

  @override
  State<DailyPromptCard> createState() => _DailyPromptCardState();
}

class _DailyPromptCardState extends State<DailyPromptCard> {
  Map<String, dynamic>? _data;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await http
          .get(Uri.parse('${AppConstants.apiUrl}/challenges/current'))
          .timeout(const Duration(seconds: 8));
      if (r.statusCode == 200 && mounted) {
        setState(() => _data = jsonDecode(utf8.decode(r.bodyBytes)));
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final d = _data;
    if (d == null) return const SizedBox.shrink();
    final prompt = d['daily']['prompt'] as String;
    final w = d['weekly'] as Map<String, dynamic>;
    final tag = '#${w['tag']}';
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cream,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.copper.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Icon(Icons.wb_sunny_outlined, color: AppColors.copper, size: 18),
            const SizedBox(width: 6),
            Text('فكرة اليوم',
                style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.copper)),
          ]),
          const SizedBox(height: 6),
          Text(prompt, style: GoogleFonts.amiri(fontSize: 18, height: 1.6, color: AppColors.darkBrown)),
          const SizedBox(height: 10),
          Row(children: [
            const Icon(Icons.emoji_events_outlined, color: AppColors.copper, size: 18),
            const SizedBox(width: 6),
            Expanded(
              child: Text('تحدّي الأسبوع: ${w['title']} ${w['participants_texts'] > 0 ? '(${w['participants_texts']} مشاركة)' : ''}',
                  style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.darkBrown)),
            ),
          ]),
          Text(w['description'] ?? '', style: GoogleFonts.cairo(fontSize: 12, color: AppColors.mediumBrown)),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.darkBrown,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: tag));
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: Text('نسخنا $tag، ألصقه في نصك للمشاركة في التحدّي')));
                  context.findAncestorStateOfType<MainNavigationState>()?.changeTab(2);
                },
                icon: const Icon(Icons.edit_outlined, size: 16, color: AppColors.lightBeige),
                label: Text('اكتب الآن  $tag',
                    style: GoogleFonts.cairo(fontSize: 12, color: AppColors.lightBeige, fontWeight: FontWeight.bold)),
              ),
            ),
          ]),
        ],
      ),
    );
  }
}
