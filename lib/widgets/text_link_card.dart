import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../screens/text_detail_screen.dart';
import '../services/text_service.dart';
import '../utils/app_colors.dart';

/// معاينة لرابط نص من مبدعون داخل رسالة أو تعليق (عنوان + مقتطف + الكاتب).
class TextLinkCard extends StatefulWidget {
  final int textId;
  const TextLinkCard({super.key, required this.textId});

  static final _re = RegExp(r'kuzan\.duckdns\.org/text/(\d+)');

  /// يرجع رقم النص لو الرسالة فيها رابط نص، وإلا null
  static int? idIn(dynamic content) {
    final m = _re.firstMatch((content ?? '').toString());
    return m == null ? null : int.tryParse(m.group(1)!);
  }

  @override
  State<TextLinkCard> createState() => _TextLinkCardState();
}

class _TextLinkCardState extends State<TextLinkCard> {
  static final Map<int, Map<String, dynamic>?> _cache = {};
  Map<String, dynamic>? _t;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    if (_cache.containsKey(widget.textId)) {
      _t = _cache[widget.textId];
      _done = true;
    } else {
      TextService.getTextById(widget.textId).then((r) {
        final t = r['success'] == true ? Map<String, dynamic>.from(r['text']) : null;
        _cache[widget.textId] = t;
        if (mounted) setState(() { _t = t; _done = true; });
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_done || _t == null) return const SizedBox.shrink();
    final t = _t!;
    final title = (t['title'] ?? '').toString();
    final content = (t['content'] ?? '').toString().replaceAll('\n', ' ');
    final author = (t['author']?['full_name'] ?? t['author']?['username'] ?? '').toString();
    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => TextDetailScreen(text: t))),
      child: Container(
        margin: const EdgeInsets.only(top: 6),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.paperWhite,
          borderRadius: BorderRadius.circular(12),
          border: Border(right: BorderSide(color: AppColors.copper, width: 3)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (title.isNotEmpty)
            Text(title, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.w900, color: AppColors.darkBrown)),
          Text(content, maxLines: 2, overflow: TextOverflow.ellipsis,
              style: GoogleFonts.amiri(fontSize: 13, height: 1.6, color: AppColors.darkBrown)),
          if (author.isNotEmpty)
            Text('— $author', style: GoogleFonts.cairo(fontSize: 11, color: AppColors.copper, fontWeight: FontWeight.bold)),
        ]),
      ),
    );
  }
}
