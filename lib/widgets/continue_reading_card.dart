import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../screens/text_detail_screen.dart';
import '../services/reading_progress.dart';
import '../utils/app_colors.dart';

/// بطاقة "أكمل القراءة" في الرئيسية.
class ContinueReadingCard extends StatefulWidget {
  const ContinueReadingCard({super.key});
  @override
  State<ContinueReadingCard> createState() => _ContinueReadingCardState();
}

class _ContinueReadingCardState extends State<ContinueReadingCard> {
  Map<String, dynamic>? _e;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final e = await ReadingProgress.lastUnfinished();
    if (mounted) setState(() => _e = e);
  }

  @override
  Widget build(BuildContext context) {
    final e = _e;
    if (e == null) return const SizedBox.shrink();
    final title = (e['title'] as String).isNotEmpty ? e['title'] as String : '${e['preview']}…';
    final pct = (e['pct'] as num).toDouble();
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
        child: Material(
          color: AppColors.cream,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () async {
              await Navigator.push(context, MaterialPageRoute(builder: (_) => TextDetailScreen(text: {'id': e['id']})));
              _load();
            },
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(children: [
                Icon(Icons.auto_stories, color: AppColors.copper),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('أكمل القراءة', style: GoogleFonts.cairo(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.copper)),
                    Text(title, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.darkBrown)),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(value: pct, minHeight: 4, color: AppColors.copper, backgroundColor: AppColors.darkBeige),
                    ),
                  ]),
                ),
                const SizedBox(width: 8),
                Text('${(pct * 100).round()}٪', style: GoogleFonts.cairo(fontSize: 12, color: AppColors.mediumBrown)),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
