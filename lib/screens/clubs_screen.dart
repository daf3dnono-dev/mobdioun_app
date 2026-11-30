import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/app_colors.dart';

Future<Map<String, String>> _h() async {
  final t = (await SharedPreferences.getInstance()).getString('access_token');
  return {'Content-Type': 'application/json', 'Authorization': 'Bearer $t'};
}

Future<dynamic> _get(String path) async {
  try {
    final r = await http.get(Uri.parse('${AppConstants.apiUrl}$path'), headers: await _h()).timeout(const Duration(seconds: 12));
    if (r.statusCode == 200) return jsonDecode(utf8.decode(r.bodyBytes));
  } catch (_) {}
  return null;
}

Future<Map<String, dynamic>> _post(String path, Map body) async {
  try {
    final r = await http.post(Uri.parse('${AppConstants.apiUrl}$path'), headers: await _h(), body: jsonEncode(body)).timeout(const Duration(seconds: 12));
    final d = r.bodyBytes.isEmpty ? {} : jsonDecode(utf8.decode(r.bodyBytes));
    if (r.statusCode < 300) return {'success': true, 'data': d};
    final detail = d is Map ? d['detail'] : null;
    return {'success': false, 'message': detail is String ? detail : 'تحقق من البيانات'};
  } catch (_) {
    return {'success': false, 'message': 'تعذّر الاتصال'};
  }
}

/// قائمة أندية القراءة + إنشاء نادٍ.
class ClubsScreen extends StatefulWidget {
  const ClubsScreen({super.key});
  @override
  State<ClubsScreen> createState() => _ClubsScreenState();
}

class _ClubsScreenState extends State<ClubsScreen> {
  List _clubs = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final d = await _get('/clubs');
    if (!mounted) return;
    setState(() {
      _clubs = d is List ? d : [];
      _loading = false;
    });
  }

  Future<void> _create() async {
    final n = TextEditingController(), d = TextEditingController(), b = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('نادي قراءة جديد'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(controller: n, maxLength: 80, decoration: const InputDecoration(hintText: 'اسم النادي')),
              TextField(controller: b, maxLength: 120, decoration: const InputDecoration(hintText: 'كتاب أو موضوع هذا الشهر')),
              TextField(controller: d, maxLength: 400, maxLines: 2, decoration: const InputDecoration(hintText: 'وصف قصير')),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('إنشاء')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    final r = await _post('/clubs', {'name': n.text, 'description': d.text, 'book_title': b.text});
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
          title: Text('أندية القراءة', style: GoogleFonts.cairo(fontWeight: FontWeight.w900, color: AppColors.darkBrown)),
        ),
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: AppColors.copper,
          foregroundColor: AppColors.onAccent,
          onPressed: _create,
          icon: const Icon(Icons.add),
          label: Text('نادٍ جديد', style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _clubs.isEmpty
                ? Center(child: Text('لا توجد أندية بعد. أنشئ أول نادٍ!', style: GoogleFonts.cairo(color: AppColors.mediumBrown)))
                : RefreshIndicator(
                    onRefresh: _load,
                    child: ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _clubs.length,
                      itemBuilder: (_, i) {
                        final c = _clubs[i] as Map;
                        return GestureDetector(
                          onTap: () async {
                            await Navigator.push(context, MaterialPageRoute(builder: (_) => ClubScreen(clubId: c['id'])));
                            _load();
                          },
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppColors.cream,
                              borderRadius: BorderRadius.circular(18),
                              border: Border(right: BorderSide(color: AppColors.copper, width: 4)),
                            ),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(c['name'].toString(), style: GoogleFonts.cairo(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.darkBrown)),
                              if ((c['book_title'] ?? '').toString().isNotEmpty)
                                Text('📖 ${c['book_title']}', style: GoogleFonts.amiri(fontSize: 15, color: AppColors.copper, fontWeight: FontWeight.bold)),
                              if ((c['description'] ?? '').toString().isNotEmpty)
                                Padding(padding: const EdgeInsets.only(top: 4), child: Text(c['description'].toString(), style: GoogleFonts.cairo(fontSize: 12, color: AppColors.mediumBrown))),
                              const SizedBox(height: 6),
                              Row(children: [
                                Icon(Icons.group, size: 16, color: AppColors.copper),
                                const SizedBox(width: 4),
                                Text('${c['members_count']} عضو', style: GoogleFonts.cairo(fontSize: 12, color: AppColors.copper)),
                                const Spacer(),
                                if (c['is_member'] == true) Text('عضو ✓', style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.darkBrown)),
                              ]),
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

/// نادٍ واحد: انضمام + نقاش.
class ClubScreen extends StatefulWidget {
  final int clubId;
  const ClubScreen({super.key, required this.clubId});
  @override
  State<ClubScreen> createState() => _ClubScreenState();
}

class _ClubScreenState extends State<ClubScreen> {
  Map? _club;
  List _posts = [];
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
    final c = await _get('/clubs/${widget.clubId}');
    final p = await _get('/clubs/${widget.clubId}/posts');
    if (!mounted) return;
    setState(() {
      _club = c is Map ? c : null;
      _posts = p is List ? p : [];
    });
  }

  void _toast(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _join() async {
    final r = await _post('/clubs/${widget.clubId}/join', {});
    if (r['success'] == true) {
      _load();
    } else {
      _toast((r['message'] ?? 'خطأ').toString());
    }
  }

  Future<void> _send() async {
    final t = _ctrl.text.trim();
    if (t.isEmpty) return;
    final r = await _post('/clubs/${widget.clubId}/posts', {'content': t});
    if (r['success'] == true) {
      _ctrl.clear();
      _load();
    } else {
      _toast((r['message'] ?? 'خطأ').toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = _club;
    final member = c?['is_member'] == true;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.paperWhite,
        appBar: AppBar(
          backgroundColor: AppColors.paperWhite,
          elevation: 0,
          iconTheme: IconThemeData(color: AppColors.darkBrown),
          title: Text((c?['name'] ?? 'النادي').toString(), style: GoogleFonts.cairo(fontWeight: FontWeight.w900, color: AppColors.darkBrown)),
        ),
        body: c == null
            ? const Center(child: CircularProgressIndicator())
            : Column(children: [
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: AppColors.cream, borderRadius: BorderRadius.circular(16)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    if ((c['book_title'] ?? '').toString().isNotEmpty)
                      Text('📖 كتاب الشهر: ${c['book_title']}', style: GoogleFonts.amiri(fontSize: 17, fontWeight: FontWeight.w900, color: AppColors.copper)),
                    if ((c['description'] ?? '').toString().isNotEmpty)
                      Text(c['description'].toString(), style: GoogleFonts.cairo(fontSize: 13, color: AppColors.darkBrown)),
                    const SizedBox(height: 8),
                    Row(children: [
                      Text('${c['members_count']} عضو', style: GoogleFonts.cairo(fontSize: 12, color: AppColors.mediumBrown)),
                      const Spacer(),
                      if (true)
                        OutlinedButton(
                          onPressed: _join,
                          child: Text(member ? 'مغادرة' : 'انضمام', style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
                        ),
                    ]),
                  ]),
                ),
                Expanded(
                  child: _posts.isEmpty
                      ? Center(child: Text('ابدأ النقاش!', style: GoogleFonts.cairo(color: AppColors.mediumBrown)))
                      : ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: _posts.length,
                          itemBuilder: (_, i) {
                            final p = _posts[i] as Map;
                            final u = p['user'] as Map?;
                            return Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(color: AppColors.cream, borderRadius: BorderRadius.circular(14)),
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text((u?['full_name'] ?? u?['username'] ?? '').toString(),
                                    style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.w900, color: AppColors.copper)),
                                Text(p['content'].toString(), style: GoogleFonts.cairo(fontSize: 14, height: 1.7, color: AppColors.darkBrown)),
                              ]),
                            );
                          },
                        ),
                ),
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: member
                        ? Row(children: [
                            Expanded(
                              child: TextField(
                                controller: _ctrl,
                                maxLength: 1500,
                                decoration: InputDecoration(
                                  counterText: '',
                                  hintText: 'شارك رأيك في النقاش...',
                                  filled: true,
                                  fillColor: AppColors.cream,
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                                ),
                              ),
                            ),
                            IconButton(onPressed: _send, icon: Icon(Icons.send, color: AppColors.copper)),
                          ])
                        : Text('انضم للنادي لتشارك في النقاش', style: GoogleFonts.cairo(color: AppColors.mediumBrown)),
                  ),
                ),
              ]),
      ),
    );
  }
}
