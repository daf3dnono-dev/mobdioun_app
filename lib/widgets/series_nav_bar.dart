import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../screens/series_screen.dart';
import '../screens/text_detail_screen.dart';
import '../services/series_service.dart';
import '../services/text_service.dart';
import '../utils/app_colors.dart';

/// شريط التنقل بين فصول السلسلة داخل صفحة النص: السابق / فهرس السلسلة / التالي.
class SeriesNavBar extends StatefulWidget {
  final int seriesId;
  final int textId;
  const SeriesNavBar({super.key, required this.seriesId, required this.textId});
  @override
  State<SeriesNavBar> createState() => _SeriesNavBarState();
}

class _SeriesNavBarState extends State<SeriesNavBar> {
  Map<String, dynamic>? _s;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    SeriesService.detail(widget.seriesId).then((d) {
      if (mounted) setState(() => _s = d);
    });
  }

  Future<void> _go(int textId) async {
    if (_busy) return;
    setState(() => _busy = true);
    final r = await TextService.getTextById(textId);
    if (!mounted) return;
    setState(() => _busy = false);
    if (r['success'] == true) {
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => TextDetailScreen(text: r['text'])));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = _s;
    if (s == null) return const SizedBox.shrink();
    final texts = (s['texts'] as List).cast<Map>();
    final idx = texts.indexWhere((t) => t['id'] == widget.textId);
    if (idx < 0 || texts.length < 2) return const SizedBox.shrink();
    final prev = idx > 0 ? texts[idx - 1] : null;
    final next = idx < texts.length - 1 ? texts[idx + 1] : null;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        margin: const EdgeInsets.only(top: 18),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.cream,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.copper.withValues(alpha: 0.25)),
        ),
        child: Column(children: [
          InkWell(
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SeriesScreen(seriesId: widget.seriesId))),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(Icons.menu_book_outlined, size: 16, color: AppColors.copper),
              const SizedBox(width: 6),
              Flexible(
                child: Text('${s['title']} · الفصل ${idx + 1} من ${texts.length}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.darkBrown)),
              ),
            ]),
          ),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: prev == null || _busy ? null : () => _go(prev['id']),
                icon: const Icon(Icons.arrow_forward, size: 16),
                label: Text('السابق', style: GoogleFonts.cairo(fontSize: 12)),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton.icon(
                onPressed: next == null || _busy ? null : () => _go(next['id']),
                style: FilledButton.styleFrom(backgroundColor: AppColors.darkBrown),
                icon: Icon(Icons.arrow_back, size: 16, color: AppColors.paperWhite),
                label: Text('الفصل التالي', style: GoogleFonts.cairo(fontSize: 12, color: AppColors.paperWhite, fontWeight: FontWeight.w800)),
              ),
            ),
          ]),
        ]),
      ),
    );
  }
}
