import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:share_plus/share_plus.dart';

/// بطاقة مشاركة النص كصورة (ألوان ثابتة فاتحة بغضّ النظر عن الوضع الداكن).
class ShareCardDialog extends StatefulWidget {
  final Map<String, dynamic> text;
  const ShareCardDialog({super.key, required this.text});

  static Future<void> show(BuildContext context, Map<String, dynamic> text) {
    return showDialog(context: context, builder: (_) => ShareCardDialog(text: text));
  }

  @override
  State<ShareCardDialog> createState() => _ShareCardDialogState();
}

class _ShareCardDialogState extends State<ShareCardDialog> {
  final _key = GlobalKey();
  bool _busy = false;

  int? _sel;

  List<String> get _parts => (widget.text['content'] ?? '')
      .toString()
      .split(RegExp(r'\n+'))
      .map((e) => e.replaceAll(' * ', '   ').trim())
      .where((e) => e.length > 3)
      .toList();

  String get _content {
    final parts = _parts;
    if (_sel != null && _sel! < parts.length) return parts[_sel!];
    var c = (widget.text['content'] ?? '').toString().trim();
    if (c.length > 600) c = '${c.substring(0, 600).trimRight()}...';
    return c;
  }

  Future<void> _share() async {
    setState(() => _busy = true);
    try {
      final boundary = _key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 3);
      final bytes = (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
      await SharePlus.instance.share(ShareParams(
        files: [XFile.fromData(bytes, mimeType: 'image/png', name: 'mubdioon.png')],
        text: 'https://kuzan.duckdns.org/text/${widget.text['id']}',
      ));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذّرت المشاركة')));
      }
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final author = widget.text['author'] as Map<String, dynamic>?;
    final name = (author?['full_name'] ?? author?['username'] ?? '').toString();
    final title = (widget.text['title'] ?? '').toString();
    const brown = Color(0xFF3D1F1A);
    const copper = Color(0xFFA8673D);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: SingleChildScrollView(
                child: RepaintBoundary(
                  key: _key,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFAF6EE),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: copper.withValues(alpha: 0.4), width: 2),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.format_quote, color: copper, size: 36),
                        if (title.isNotEmpty) ...[
                          Text(title, style: GoogleFonts.amiri(fontSize: 22, fontWeight: FontWeight.w900, color: brown)),
                          const SizedBox(height: 8),
                        ],
                        Text(_content, style: GoogleFonts.amiri(fontSize: 19, height: 1.9, color: brown)),
                        const SizedBox(height: 20),
                        Row(
                          children: [
                            Expanded(
                              child: Text(name.isEmpty ? '' : '— $name',
                                  style: GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.bold, color: copper)),
                            ),
                            Text('مبدعون', style: GoogleFonts.amiri(fontSize: 16, fontWeight: FontWeight.w900, color: brown)),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (_parts.length > 1) ...[
              const SizedBox(height: 10),
              SizedBox(
                height: 38,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: ChoiceChip(
                        label: const Text('النص كله'),
                        selected: _sel == null,
                        onSelected: (_) => setState(() => _sel = null),
                      ),
                    ),
                    for (var i = 0; i < _parts.length && i < 30; i++)
                      Padding(
                        padding: const EdgeInsets.only(left: 6),
                        child: ChoiceChip(
                          label: Text(_parts[i].length > 18 ? '${_parts[i].substring(0, 18)}…' : _parts[i]),
                          selected: _sel == i,
                          onSelected: (_) => setState(() => _sel = i),
                        ),
                      ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: _busy ? null : _share,
              style: ElevatedButton.styleFrom(
                  backgroundColor: copper, foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24))),
              icon: const Icon(Icons.ios_share, size: 18),
              label: Text('مشاركة', style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }
}
