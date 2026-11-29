import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../screens/reading_list_screen.dart';
import '../services/list_service.dart';
import '../utils/app_colors.dart';

/// قوائم القراءة العامة للكاتب في ملفه (تختفي إن لا قوائم).
class ListsStrip extends StatefulWidget {
  final int userId;
  const ListsStrip({super.key, required this.userId});
  @override
  State<ListsStrip> createState() => _ListsStripState();
}

class _ListsStripState extends State<ListsStrip> {
  List<Map<String, dynamic>> _items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (widget.userId == 0) return;
    final r = await ListService.byUser(widget.userId);
    if (mounted) setState(() => _items = r);
  }

  @override
  Widget build(BuildContext context) {
    if (_items.isEmpty) return const SizedBox.shrink();
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Padding(
        padding: const EdgeInsets.only(top: 4, bottom: 4),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text('قوائم القراءة', style: GoogleFonts.amiri(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.darkBrown)),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 64,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _items.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (_, i) {
                final l = _items[i];
                return InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ReadingListScreen(listId: l['id']))),
                  child: Container(
                    width: 160,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.cream,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.copper.withValues(alpha: 0.25)),
                    ),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                      Text('${l['name']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.cairo(fontWeight: FontWeight.w800, fontSize: 13, color: AppColors.darkBrown)),
                      Text('${l['texts_count']} نص', style: GoogleFonts.cairo(fontSize: 11, color: AppColors.mediumBrown)),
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
