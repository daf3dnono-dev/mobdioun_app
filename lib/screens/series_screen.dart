import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/auth_service.dart';
import '../services/series_service.dart';
import '../services/text_service.dart';
import '../utils/app_colors.dart';
import 'text_detail_screen.dart';

/// صفحة سلسلة: عنوانها ووصفها وفصولها بالترتيب.
class SeriesScreen extends StatefulWidget {
  final int seriesId;
  const SeriesScreen({super.key, required this.seriesId});

  @override
  State<SeriesScreen> createState() => _SeriesScreenState();
}

class _SeriesScreenState extends State<SeriesScreen> {
  Map<String, dynamic>? _s;
  bool _loading = true;
  bool _mine = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final d = await SeriesService.detail(widget.seriesId);
    final me = await AuthService.getUser();
    if (!mounted) return;
    setState(() {
      _s = d;
      _loading = false;
      _mine = d != null && me?['id'] == d['author_id'];
    });
  }

  Future<void> _open(int textId) async {
    final r = await TextService.getTextById(textId);
    if (!mounted) return;
    if (r['success'] == true) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => TextDetailScreen(text: r['text'])));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = _s;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.paperWhite,
        appBar: AppBar(
          backgroundColor: AppColors.paperWhite,
          elevation: 0,
          iconTheme: IconThemeData(color: AppColors.darkBrown),
          title: Text('سلسلة', style: GoogleFonts.amiri(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.darkBrown)),
          actions: [
            if (_mine && s != null)
              IconButton(
                icon: Icon(Icons.delete_outline, color: AppColors.mediumBrown),
                onPressed: () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (c) => AlertDialog(
                      title: const Text('حذف السلسلة؟'),
                      content: const Text('تُحذف السلسلة فقط وتبقى نصوصك منشورة.'),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('إلغاء')),
                        TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('حذف')),
                      ],
                    ),
                  );
                  if (ok == true) {
                    await SeriesService.delete(widget.seriesId);
                    if (mounted) Navigator.pop(context);
                  }
                },
              ),
          ],
        ),
        body: _loading
            ? Center(child: CircularProgressIndicator(color: AppColors.copper))
            : s == null
                ? Center(child: Text('تعذّر تحميل السلسلة', style: GoogleFonts.cairo(color: AppColors.mediumBrown)))
                : ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      Text(s['title'], style: GoogleFonts.amiri(fontSize: 28, fontWeight: FontWeight.w900, color: AppColors.darkBrown)),
                      const SizedBox(height: 4),
                      Text('بقلم ${s['author']['full_name'] ?? s['author']['username']} · ${s['texts_count']} فصل',
                          style: GoogleFonts.cairo(fontSize: 12, color: AppColors.copper, fontWeight: FontWeight.bold)),
                      if ((s['description'] ?? '').toString().isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Text(s['description'], style: GoogleFonts.cairo(fontSize: 14, height: 1.7, color: AppColors.mediumBrown)),
                      ],
                      const SizedBox(height: 16),
                      if ((s['texts'] as List).isEmpty)
                        Text('لا فصول بعد. أضف نصوصك من قائمة ⋯ في أي نص.', style: GoogleFonts.cairo(color: AppColors.mediumBrown)),
                      ...(s['texts'] as List).map((t) => Card(
                            color: AppColors.cream,
                            elevation: 0,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            child: ListTile(
                              onTap: () => _open(t['id']),
                              leading: CircleAvatar(
                                backgroundColor: AppColors.darkBrown,
                                child: Text('${t['order']}', style: TextStyle(color: AppColors.lightBeige)),
                              ),
                              title: Text((t['title'] ?? '').toString().isEmpty ? 'فصل ${t['order']}' : t['title'],
                                  style: GoogleFonts.cairo(fontWeight: FontWeight.w700, color: AppColors.darkBrown)),
                              subtitle: Text('${t['word_count']} كلمة · ${t['likes_count']} إعجاب',
                                  style: GoogleFonts.cairo(fontSize: 11, color: AppColors.mediumBrown)),
                              trailing: _mine
                                  ? IconButton(
                                      icon: Icon(Icons.link_off, size: 20, color: AppColors.mediumBrown),
                                      onPressed: () async {
                                        await SeriesService.removeText(widget.seriesId, t['id']);
                                        _load();
                                      })
                                  : null,
                            ),
                          )),
                    ],
                  ),
      ),
    );
  }
}
