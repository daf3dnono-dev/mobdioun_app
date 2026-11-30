import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/app_colors.dart';

Future<Map<String, String>> _hc() async {
  final t = (await SharedPreferences.getInstance()).getString('access_token');
  return {'Content-Type': 'application/json', 'Authorization': 'Bearer $t'};
}

Future<dynamic> _cget(String path) async {
  try {
    final r = await http.get(Uri.parse('${AppConstants.apiUrl}$path'), headers: await _hc()).timeout(const Duration(seconds: 12));
    if (r.statusCode == 200) return jsonDecode(utf8.decode(r.bodyBytes));
  } catch (_) {}
  return null;
}

Future<Map<String, dynamic>> _cpost(String path, Map body) async {
  try {
    final r = await http.post(Uri.parse('${AppConstants.apiUrl}$path'), headers: await _hc(), body: jsonEncode(body)).timeout(const Duration(seconds: 12));
    final d = r.bodyBytes.isEmpty ? {} : jsonDecode(utf8.decode(r.bodyBytes));
    if (r.statusCode < 300) return {'success': true, 'data': d};
    final detail = d is Map ? d['detail'] : null;
    return {'success': false, 'message': detail is String ? detail : 'تحقق من البيانات'};
  } catch (_) {
    return {'success': false, 'message': 'تعذّر الاتصال'};
  }
}

/// الكتابة المشتركة: كاتبان يتناوبان على نص واحد.
class CoWriteListScreen extends StatefulWidget {
  const CoWriteListScreen({super.key});
  @override
  State<CoWriteListScreen> createState() => _CoWriteListScreenState();
}

class _CoWriteListScreenState extends State<CoWriteListScreen> {
  List _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final d = await _cget('/cowrite');
    if (!mounted) return;
    setState(() {
      _items = d is List ? d : [];
      _loading = false;
    });
  }

  Future<void> _start() async {
    final u = TextEditingController(), t = TextEditingController(), c = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('كتابة مشتركة جديدة'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(controller: u, decoration: const InputDecoration(hintText: 'اسم مستخدم شريكك (بدون @)')),
              TextField(controller: t, maxLength: 120, decoration: const InputDecoration(hintText: 'عنوان النص')),
              TextField(controller: c, maxLength: 3000, maxLines: 4, decoration: const InputDecoration(hintText: 'ابدأ بالفقرة الأولى...')),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('ابدأ')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    final r = await _cpost('/cowrite', {'partner_username': u.text, 'title': t.text, 'content': c.text});
    if (!mounted) return;
    if (r['success'] == true) {
      _load();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text((r['message'] ?? 'خطأ').toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.paperWhite,
        appBar: AppBar(
          backgroundColor: AppColors.paperWhite,
          elevation: 0,
          iconTheme: IconThemeData(color: AppColors.darkBrown),
          title: Text('الكتابة المشتركة', style: GoogleFonts.cairo(fontWeight: FontWeight.w900, color: AppColors.darkBrown)),
        ),
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: AppColors.copper,
          foregroundColor: AppColors.onAccent,
          onPressed: _start,
          icon: const Icon(Icons.edit),
          label: Text('نص جديد', style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _items.isEmpty
                ? Center(child: Text('اكتب نصاً مع كاتب آخر بالتناوب', style: GoogleFonts.cairo(color: AppColors.mediumBrown)))
                : RefreshIndicator(
                    onRefresh: _load,
                    child: ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _items.length,
                      itemBuilder: (_, i) {
                        final c = _items[i] as Map;
                        final mine = c['my_turn'] == true;
                        return GestureDetector(
                          onTap: () async {
                            await Navigator.push(context, MaterialPageRoute(builder: (_) => CoWriteScreen(id: c['id'])));
                            _load();
                          },
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppColors.cream,
                              borderRadius: BorderRadius.circular(18),
                              border: Border(right: BorderSide(color: mine ? AppColors.copper : AppColors.darkBeige, width: 4)),
                            ),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(c['title'].toString(), style: GoogleFonts.amiri(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.darkBrown)),
                              const SizedBox(height: 4),
                              Text('مع ${c['other_name']}', style: GoogleFonts.cairo(fontSize: 12, color: AppColors.mediumBrown)),
                              Text(
                                c['status'] == 'done' ? 'مكتمل ✓' : (mine ? '✍️ دورك الآن' : 'بانتظار الشريك'),
                                style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.copper),
                              ),
                            ]),
                          ),
                        );
                      },
                    ),
                  ),
      ),
    );
  }
}

class CoWriteScreen extends StatefulWidget {
  final int id;
  const CoWriteScreen({super.key, required this.id});
  @override
  State<CoWriteScreen> createState() => _CoWriteScreenState();
}

class _CoWriteScreenState extends State<CoWriteScreen> {
  Map? _d;
  final _ctrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final d = await _cget('/cowrite/${widget.id}');
    if (!mounted) return;
    setState(() => _d = d is Map ? d : null);
  }

  void _toast(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _add() async {
    final t = _ctrl.text.trim();
    if (t.isEmpty) return;
    final r = await _cpost('/cowrite/${widget.id}/add', {'content': t});
    if (r['success'] == true) {
      _ctrl.clear();
      _load();
    } else {
      _toast((r['message'] ?? 'خطأ').toString());
    }
  }

  Future<void> _finish() async {
    final r = await _cpost('/cowrite/${widget.id}/finish', {});
    if (r['success'] == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    final d = _d;
    final segs = (d?['segments'] as List?) ?? [];
    final active = d?['status'] == 'active';
    final myTurn = d?['my_turn'] == true;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.paperWhite,
        appBar: AppBar(
          backgroundColor: AppColors.paperWhite,
          elevation: 0,
          iconTheme: IconThemeData(color: AppColors.darkBrown),
          title: Text((d?['title'] ?? 'نص مشترك').toString(), style: GoogleFonts.cairo(fontWeight: FontWeight.w900, color: AppColors.darkBrown)),
          actions: [if (active) TextButton(onPressed: _finish, child: Text('إنهاء', style: GoogleFonts.cairo(fontWeight: FontWeight.bold)))],
        ),
        body: d == null
            ? const Center(child: CircularProgressIndicator())
            : Column(children: [
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: segs.length,
                    itemBuilder: (_, i) {
                      final s = segs[i] as Map;
                      final mine = s['mine'] == true;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: mine ? AppColors.cream : AppColors.paperWhite,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: mine ? AppColors.cream : AppColors.darkBeige),
                        ),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(s['author'].toString(), style: GoogleFonts.cairo(fontSize: 11, fontWeight: FontWeight.w900, color: AppColors.copper)),
                          Text(s['content'].toString(), style: GoogleFonts.amiri(fontSize: 18, height: 1.9, color: AppColors.darkBrown)),
                        ]),
                      );
                    },
                  ),
                ),
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: !active
                        ? Text('اكتمل هذا النص ✓', style: GoogleFonts.cairo(color: AppColors.mediumBrown))
                        : myTurn
                            ? Row(children: [
                                Expanded(
                                  child: TextField(
                                    controller: _ctrl,
                                    maxLength: 3000,
                                    maxLines: 3,
                                    minLines: 1,
                                    decoration: InputDecoration(
                                      counterText: '',
                                      hintText: 'دورك: أكمل النص...',
                                      filled: true,
                                      fillColor: AppColors.cream,
                                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
                                    ),
                                  ),
                                ),
                                IconButton(onPressed: _add, icon: Icon(Icons.send, color: AppColors.copper)),
                              ])
                            : Text('بانتظار ${d['other_name']} ليكمل...', style: GoogleFonts.cairo(color: AppColors.mediumBrown)),
                  ),
                ),
              ]),
      ),
    );
  }
}
