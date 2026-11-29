import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/app_colors.dart';
import '../services/text_service.dart';
import '../screens/text_detail_screen.dart';

/// بطاقة اقتباس: تعليق المقتبس فوق، والنص الأصلي مضمّن تحته.
class QuoteCard extends StatelessWidget {
  final Map<String, dynamic> quote;
  const QuoteCard({super.key, required this.quote});

  Future<void> _open(BuildContext context) async {
    final id = quote['text']?['id'];
    if (id == null) return;
    final nav = Navigator.of(context);
    final r = await TextService.getTextById(id);
    if (r['success'] == true) {
      nav.push(MaterialPageRoute(builder: (_) => TextDetailScreen(text: r['text'])));
    }
  }

  @override
  Widget build(BuildContext context) {
    final original = quote['text'] as Map<String, dynamic>?;
    final quoter = quote['user'] as Map<String, dynamic>?;
    final author = original?['author'] as Map<String, dynamic>?;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cream,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.darkBeige.withValues(alpha: 0.3)),
      ),
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              const Icon(Icons.format_quote, size: 18, color: AppColors.copper),
              const SizedBox(width: 6),
              Text(
                'اقتباس من ${quoter?['full_name'] ?? quoter?['username'] ?? ''}',
                style: GoogleFonts.cairo(fontSize: 12, color: AppColors.copper, fontWeight: FontWeight.w700),
              ),
            ]),
            const SizedBox(height: 8),
            Text(
              (quote['content'] ?? '').toString(),
              style: GoogleFonts.cairo(fontSize: 15, color: AppColors.darkBrown, height: 1.7),
            ),
            if (original != null) ...[
              const SizedBox(height: 10),
              InkWell(
                onTap: () => _open(context),
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.copper.withValues(alpha: 0.3)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        (author?['full_name'] ?? author?['username'] ?? '').toString(),
                        style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.darkBrown),
                      ),
                      if ((original['title'] ?? '').toString().isNotEmpty)
                        Text(original['title'].toString(),
                            style: GoogleFonts.amiri(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.darkBrown)),
                      const SizedBox(height: 4),
                      Text(
                        (original['content'] ?? '').toString(),
                        maxLines: 4,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.cairo(fontSize: 13, color: AppColors.darkBrown.withValues(alpha: 0.8), height: 1.6),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
