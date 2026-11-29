import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/list_service.dart';
import '../utils/app_colors.dart';
import '../utils/reading_time.dart';
import 'text_detail_screen.dart';

/// محتوى قائمة قراءة واحدة.
class ReadingListScreen extends StatefulWidget {
  final int listId;
  final bool editable;
  const ReadingListScreen({super.key, required this.listId, this.editable = false});
  @override
  State<ReadingListScreen> createState() => _ReadingListScreenState();
}

class _ReadingListScreenState extends State<ReadingListScreen> {
  Map<String, dynamic>? _d;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final d = await ListService.detail(widget.listId);
    if (mounted) setState(() {
      _d = d;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final texts = (_d?['texts'] as List?) ?? [];
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: Text(_d?['name']?.toString() ?? 'قائمة', style: GoogleFonts.amiri(fontWeight: FontWeight.w900)), centerTitle: true),
        body: _loading
            ? Center(child: CircularProgressIndicator(color: AppColors.copper))
            : _d == null
                ? Center(child: Text('القائمة غير متاحة', style: GoogleFonts.cairo()))
                : texts.isEmpty
                    ? Center(child: Text('القائمة فارغة. أضف نصوصاً من قائمة ⋯ على أي نص.', style: GoogleFonts.cairo(color: AppColors.mediumBrown)))
                    : ListView.builder(
                        padding: const EdgeInsets.all(14),
                        itemCount: texts.length,
                        itemBuilder: (_, i) {
                          final t = Map<String, dynamic>.from(texts[i] as Map);
                          final a = (t['author'] ?? {}) as Map;
                          return Card(
                            margin: const EdgeInsets.only(bottom: 10),
                            child: ListTile(
                              onTap: () async {
                                await Navigator.push(context, MaterialPageRoute(builder: (_) => TextDetailScreen(text: t)));
                              },
                              title: Text((t['title'] ?? (t['content'] ?? '').toString().split('\n').first).toString(),
                                  maxLines: 2, overflow: TextOverflow.ellipsis, style: GoogleFonts.amiri(fontSize: 17, fontWeight: FontWeight.w900)),
                              subtitle: Text('${a['full_name'] ?? a['username'] ?? ''} · ${readingTime(t['word_count'])}', style: GoogleFonts.cairo(fontSize: 11)),
                              trailing: widget.editable
                                  ? IconButton(
                                      icon: Icon(Icons.remove_circle_outline, color: AppColors.error),
                                      onPressed: () async {
                                        if (await ListService.removeText(widget.listId, t['id'])) {
                                          setState(() => texts.removeAt(i));
                                        }
                                      },
                                    )
                                  : null,
                            ),
                          );
                        },
                      ),
      ),
    );
  }
}
