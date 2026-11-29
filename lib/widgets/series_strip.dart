import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../screens/series_screen.dart';
import '../services/series_service.dart';
import '../utils/app_colors.dart';

/// شريط أفقي بسلاسل الكاتب في صفحته (يختفي إذا لا سلاسل).
class SeriesStrip extends StatefulWidget {
  final int userId;
  const SeriesStrip({super.key, required this.userId});
  @override
  State<SeriesStrip> createState() => _SeriesStripState();
}

class _SeriesStripState extends State<SeriesStrip> {
  List<Map<String, dynamic>> _items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant SeriesStrip old) {
    super.didUpdateWidget(old);
    if (old.userId != widget.userId) _load();
  }

  Future<void> _load() async {
    if (widget.userId == 0) return;
    final r = await SeriesService.byUser(widget.userId);
    if (mounted) setState(() => _items = r);
  }

  @override
  Widget build(BuildContext context) {
    if (_items.isEmpty) return const SizedBox.shrink();
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 4),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text('السلاسل', style: GoogleFonts.amiri(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.darkBrown)),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 78,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _items.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (_, i) {
                final s = _items[i];
                return InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SeriesScreen(seriesId: s['id']))),
                  child: Container(
                    width: 170,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.cream,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.copper.withValues(alpha: 0.25)),
                    ),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                      Text('${s['title']}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.cairo(fontWeight: FontWeight.w800, fontSize: 13, color: AppColors.darkBrown)),
                      const SizedBox(height: 4),
                      Row(children: [
                        Icon(Icons.menu_book_outlined, size: 14, color: AppColors.copper),
                        const SizedBox(width: 4),
                        Text('${s['texts_count']} فصل', style: GoogleFonts.cairo(fontSize: 11, color: AppColors.mediumBrown)),
                      ]),
                    ]),
                  ),
                );
              },
            ),
          ),
        ]),
      ),
    );
  }
}
