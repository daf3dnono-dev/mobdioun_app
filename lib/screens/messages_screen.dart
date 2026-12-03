import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/message_service.dart';
import '../services/search_service.dart';
import '../utils/app_colors.dart';
import 'chat_screen.dart';

class MessagesScreen extends StatefulWidget {
  const MessagesScreen({super.key});

  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;
  Timer? _timer;
  final _searchC = TextEditingController();
  bool _inReq = false;
  String _q = '';

  @override
  void initState() {
    super.initState();
    _loadCache();
    _load();
    _timer = Timer.periodic(const Duration(seconds: 6), (_) => _load());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _searchC.dispose();
    super.dispose();
  }

  static const _cacheBase = 'conversations_cache_v1';

  Future<String> _cacheKey() async {
    final prefs = await SharedPreferences.getInstance();
    // مفتاح خاص بالحساب حتى لا تظهر محادثات مستخدم لمستخدم آخر
    return '${_cacheBase}_${(prefs.getString('access_token') ?? '').hashCode}';
  }

  /// عرض فوري من النسخة المحفوظة ثم تحديث بالخلفية
  Future<void> _loadCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(await _cacheKey());
      if (raw == null || !mounted || !_loading) return;
      final list = List<Map<String, dynamic>>.from(jsonDecode(raw));
      setState(() {
        _items = list;
        _loading = false;
      });
    } catch (_) {}
  }

  Future<void> _load() async {
    final items = await MessageService.conversations();
    if (!mounted) return;
    if (items == null) {
      // فشل الشبكة: أبقِ القائمة الحالية. لو ما فيه شيء بعد، ما تعرض "لا محادثات".
      if (!_loading) return;
      Future.delayed(const Duration(seconds: 2), () { if (mounted && _loading) _load(); });
      return;
    }
    setState(() {
      _items = items;
      _loading = false;
    });
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(await _cacheKey(), jsonEncode(items));
    } catch (_) {}
  }

  String _name(Map u) => (u['full_name'] ?? '').toString().trim().isNotEmpty
      ? u['full_name'].toString()
      : (u['username'] ?? '').toString();

  String _time(String? iso) {
    if (iso == null) return '';
    var s = iso;
    if (!s.endsWith('Z') && !s.contains('+')) s = '${s}Z';
    final d = DateTime.tryParse(s)?.toLocal();
    if (d == null) return '';
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(d.year, d.month, d.day);
    final diff = today.difference(day).inDays;
    if (diff == 0) {
      final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
      return '$h:${d.minute.toString().padLeft(2, '0')} ${d.hour < 12 ? 'ص' : 'م'}';
    }
    if (diff == 1) return 'أمس';
    if (diff < 7) return const ['الإثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد'][d.weekday - 1];
    return '${d.day}/${d.month}/${d.year % 100}';
  }

  Future<void> _open(Map u) async {
    await Navigator.push(
        context, MaterialPageRoute(builder: (_) => ChatScreen(userId: u['id'], user: Map<String, dynamic>.from(u))));
    _load();
  }

  bool _online(Map u) {
    final raw = u['last_seen'];
    if (raw == null) return false;
    final t = DateTime.tryParse(raw.toString())?.toLocal();
    if (t == null) return false;
    return DateTime.now().difference(t).inSeconds < 75;
  }

  Widget _avatar(Map u, double r) {
    final url = (u['avatar_url'] ?? '').toString();
    final n = _name(u);
    final av = CircleAvatar(
      radius: r,
      backgroundColor: AppColors.darkBrown,
      backgroundImage: url.isNotEmpty ? NetworkImage(url) : null,
      child: url.isEmpty
          ? Text(n.isNotEmpty ? n[0] : '?', style: TextStyle(color: AppColors.lightBeige, fontSize: r * 0.8))
          : null,
    );
    if (!_online(u)) return av;
    return Stack(children: [
      av,
      Positioned(
        bottom: 0, left: 0,
        child: Container(
          width: r * 0.55, height: r * 0.55,
          decoration: BoxDecoration(
            color: Colors.green,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.paperWhite, width: 1.5),
          ),
        ),
      ),
    ]);
  }

  void _newMessage() {
    final c = TextEditingController();
    List<Map<String, dynamic>> res = [];
    Timer? deb;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.paperWhite,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
            child: SizedBox(
              height: MediaQuery.of(ctx).size.height * 0.6,
              child: Column(children: [
                const SizedBox(height: 14),
                Text('رسالة جديدة', style: GoogleFonts.amiri(fontSize: 20, fontWeight: FontWeight.w900, color: AppColors.darkBrown)),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: TextField(
                    controller: c,
                    autofocus: true,
                    decoration: InputDecoration(
                      hintText: 'ابحث بالاسم أو اليوزر',
                      prefixIcon: const Icon(Icons.search),
                      filled: true,
                      fillColor: AppColors.cream,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                    ),
                    onChanged: (v) {
                      deb?.cancel();
                      deb = Timer(const Duration(milliseconds: 300), () async {
                        final r = v.trim().isEmpty ? <Map<String, dynamic>>[] : await MentionApi.search(v.trim());
                        setS(() => res = r);
                      });
                    },
                  ),
                ),
                Expanded(
                  child: ListView(
                    children: [
                      for (final u in res)
                        ListTile(
                          leading: _avatar(u, 20),
                          title: Text(_name(u), style: GoogleFonts.cairo(fontWeight: FontWeight.w700, color: AppColors.darkBrown)),
                          subtitle: Text('@${u['username']}', textDirection: TextDirection.ltr, textAlign: TextAlign.right),
                          onTap: () {
                            Navigator.pop(ctx);
                            _open(u);
                          },
                        ),
                    ],
                  ),
                ),
              ]),
            ),
          ),
        );
      }),
    );
  }

  Widget _row(Map<String, dynamic> c) {
    final u = Map<String, dynamic>.from(c['user']);
    final unread = (c['unread'] ?? 0) as int;
    final last = Map<String, dynamic>.from(c['last_message'] ?? {});
    final mine = last['sender_id'] != u['id'];
    final txt = last['deleted'] == true
        ? '🚫 رسالة محذوفة'
        : ((last['content'] ?? '').toString().isEmpty && (last['image_url'] ?? '').toString().isNotEmpty)
            ? '📷 صورة'
            : (last['content'] ?? '').toString().replaceAll('\n', ' ');
    return InkWell(
      onTap: () => _open(u),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(children: [
          _avatar(u, 27),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                  child: Text(_name(u),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.cairo(
                          fontSize: 15,
                          fontWeight: unread > 0 ? FontWeight.w800 : FontWeight.w700,
                          color: AppColors.darkBrown)),
                ),
                Text(_time(last['created_at']?.toString()),
                    style: GoogleFonts.cairo(
                        fontSize: 11,
                        color: unread > 0 ? AppColors.copper : AppColors.mediumBrown.withValues(alpha: 0.7),
                        fontWeight: unread > 0 ? FontWeight.w700 : FontWeight.w400)),
              ]),
              const SizedBox(height: 2),
              Row(children: [
                if (mine)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 4),
                    child: Icon(last['read'] == true ? Icons.done_all : Icons.done,
                        size: 15, color: last['read'] == true ? AppColors.copper : AppColors.mediumBrown.withValues(alpha: 0.6)),
                  ),
                Expanded(
                  child: Text((mine ? 'أنت: ' : '') + txt,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.cairo(
                          fontSize: 13,
                          color: unread > 0 ? AppColors.darkBrown : AppColors.mediumBrown,
                          fontWeight: unread > 0 ? FontWeight.w600 : FontWeight.w400)),
                ),
                if (unread > 0)
                  Container(
                    margin: const EdgeInsetsDirectional.only(start: 8),
                    constraints: const BoxConstraints(minWidth: 20),
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(color: AppColors.copper, borderRadius: BorderRadius.circular(12)),
                    child: Text(unread > 99 ? '99+' : '$unread',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.onAccent, fontSize: 11, fontWeight: FontWeight.w700)),
                  ),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final reqs = _items.where((c) => c['is_request'] == true).toList();
    final base = _inReq ? reqs : _items.where((c) => c['is_request'] != true).toList();
    if (_inReq && reqs.isEmpty) _inReq = false;
    final shown = _q.isEmpty
        ? base
        : base.where((c) {
            final u = Map<String, dynamic>.from(c['user']);
            return (_name(u) + ' ' + (u['username'] ?? '').toString()).toLowerCase().contains(_q.toLowerCase());
          }).toList();
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.paperWhite,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 8, 4),
                child: Row(children: [
                  Expanded(
                    child: Text('المحادثات',
                        style: GoogleFonts.amiri(fontSize: 26, fontWeight: FontWeight.bold, color: AppColors.darkBrown)),
                  ),
                  IconButton(
                    onPressed: _newMessage,
                    tooltip: 'رسالة جديدة',
                    icon: Icon(Icons.edit_square, color: AppColors.darkBrown),
                  ),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: TextField(
                  controller: _searchC,
                  onChanged: (v) => setState(() => _q = v.trim()),
                  decoration: InputDecoration(
                    hintText: 'ابحث في المحادثات',
                    hintStyle: GoogleFonts.cairo(fontSize: 13),
                    prefixIcon: const Icon(Icons.search, size: 20),
                    isDense: true,
                    filled: true,
                    fillColor: AppColors.cream,
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                  ),
                ),
              ),
              if (!_inReq && reqs.isNotEmpty)
                InkWell(
                  onTap: () => setState(() => _inReq = true),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                    child: Row(children: [
                      Icon(Icons.mark_email_unread_outlined, color: AppColors.copper),
                      const SizedBox(width: 12),
                      Expanded(child: Text('طلبات المراسلة (${reqs.length})', style: GoogleFonts.cairo(fontWeight: FontWeight.w800, color: AppColors.darkBrown))),
                      Icon(Icons.chevron_left, color: AppColors.mediumBrown),
                    ]),
                  ),
                ),
              if (_inReq)
                Container(
                  width: double.infinity,
                  color: AppColors.cream,
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  child: Row(children: [
                    IconButton(icon: Icon(Icons.arrow_forward, color: AppColors.darkBrown), onPressed: () => setState(() => _inReq = false)),
                    Expanded(child: Text('رسائل من أعضاء لا تتابعهم. ردّك عليهم ينقل المحادثة إلى قائمتك.', style: GoogleFonts.cairo(fontSize: 12, color: AppColors.mediumBrown))),
                  ]),
                ),
              Expanded(
                child: _loading
                    ? Center(child: CircularProgressIndicator(color: AppColors.copper))
                    : shown.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(32),
                              child: Column(mainAxisSize: MainAxisSize.min, children: [
                                Icon(Icons.chat_bubble_outline, size: 56, color: AppColors.copper),
                                const SizedBox(height: 12),
                                Text(_q.isEmpty ? 'لا محادثات بعد' : 'لا نتائج',
                                    style: GoogleFonts.amiri(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.darkBrown)),
                                const SizedBox(height: 6),
                                if (_q.isEmpty) ...[
                                  Text('ابدأ محادثة مع أي كاتب',
                                      textAlign: TextAlign.center,
                                      style: GoogleFonts.cairo(fontSize: 13, color: AppColors.mediumBrown)),
                                  const SizedBox(height: 14),
                                  FilledButton.icon(
                                    onPressed: _newMessage,
                                    style: FilledButton.styleFrom(backgroundColor: AppColors.darkBrown),
                                    icon: const Icon(Icons.edit_square, size: 18),
                                    label: Text('رسالة جديدة', style: GoogleFonts.cairo()),
                                  ),
                                ],
                              ]),
                            ),
                          )
                        : RefreshIndicator(
                            color: AppColors.copper,
                            onRefresh: _load,
                            child: ListView.separated(
                              itemCount: shown.length,
                              separatorBuilder: (_, __) => Divider(
                                  height: 1, indent: 85, color: AppColors.copper.withValues(alpha: 0.12)),
                              itemBuilder: (_, i) => _row(shown[i]),
                            ),
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
