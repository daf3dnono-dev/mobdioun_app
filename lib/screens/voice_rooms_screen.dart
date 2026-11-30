import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:share_plus/share_plus.dart';
import 'package:livekit_client/livekit_client.dart' as lk;
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/app_colors.dart';

Future<Map<String, String>> _vh() async {
  final t = (await SharedPreferences.getInstance()).getString('access_token');
  return {'Content-Type': 'application/json', 'Authorization': 'Bearer $t'};
}

Future<dynamic> _vget(String path) async {
  try {
    final r = await http.get(Uri.parse('${AppConstants.apiUrl}$path'), headers: await _vh()).timeout(const Duration(seconds: 10));
    if (r.statusCode == 200) return jsonDecode(utf8.decode(r.bodyBytes));
  } catch (_) {}
  return null;
}

Future<dynamic> _vget2(String path) async {
  try {
    final r = await http.get(Uri.parse('${AppConstants.apiUrl}$path'), headers: await _vh()).timeout(const Duration(seconds: 12));
    return jsonDecode(utf8.decode(r.bodyBytes));
  } catch (_) {
    return null;
  }
}

Future<void> _showLeaderboard(BuildContext context) async {
  final d = await _vget2('/voice/gifts/leaderboard');
  if (!context.mounted) return;
  Widget col(String title, String emoji, List l) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('$emoji $title', style: GoogleFonts.cairo(fontWeight: FontWeight.w900, fontSize: 15, color: AppColors.darkBrown)),
        const SizedBox(height: 6),
        if (l.isEmpty) Text('لا شيء بعد هذا الأسبوع', style: GoogleFonts.cairo(fontSize: 12, color: AppColors.mediumBrown)),
        for (var i = 0; i < l.length; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(children: [
              SizedBox(width: 26, child: Text(i < 3 ? ['🥇', '🥈', '🥉'][i] : '${i + 1}', style: const TextStyle(fontSize: 16))),
              Expanded(child: Text((l[i] as Map)['name'].toString(), style: GoogleFonts.cairo(fontWeight: FontWeight.w700, color: AppColors.darkBrown))),
              Text('${(l[i] as Map)['count']} 🎁', style: GoogleFonts.cairo(fontWeight: FontWeight.w800, color: AppColors.copper)),
            ]),
          ),
      ]);
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.paperWhite,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => Directionality(
      textDirection: TextDirection.rtl,
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('لوحة الأسبوع', style: GoogleFonts.cairo(fontWeight: FontWeight.w900, fontSize: 20, color: AppColors.darkBrown)),
            Text('هدايا رمزية مجانية، بلا أي قيمة مالية', style: GoogleFonts.cairo(fontSize: 11, color: AppColors.mediumBrown)),
            const SizedBox(height: 14),
            col('الأكثر دعماً', '💖', (d is Map ? d['supporters'] : null) as List? ?? []),
            const SizedBox(height: 16),
            col('الأكثر استلاماً', '🌟', (d is Map ? d['supported'] : null) as List? ?? []),
          ]),
        ),
      ),
    ),
  );
}

Future<Map<String, dynamic>> _vpost(String path, [Map body = const {}]) async {
  try {
    final r = await http.post(Uri.parse('${AppConstants.apiUrl}$path'), headers: await _vh(), body: jsonEncode(body)).timeout(const Duration(seconds: 12));
    final d = r.bodyBytes.isEmpty ? {} : jsonDecode(utf8.decode(r.bodyBytes));
    if (r.statusCode < 300) return {'success': true, 'data': d};
    final detail = d is Map ? d['detail'] : null;
    return {'success': false, 'message': detail is String ? detail : 'تعذّر التنفيذ'};
  } catch (_) {
    return {'success': false, 'message': 'تعذّر الاتصال'};
  }
}

const _vGreen = Color(0xFF3DDC84);
const _vDark1 = Color(0xFF1B120E);
const _vDark2 = Color(0xFF3A241A);

Widget _avatar(Map u, double r, {bool speaking = false, bool dark = false}) {
  final url = (u['avatar_url'] ?? '').toString();
  final full = url.isEmpty ? null : (url.startsWith('http') ? url : '${AppConstants.baseUrl}$url');
  final name = (u['name'] ?? '?').toString();
  return AnimatedContainer(
    duration: const Duration(milliseconds: 250),
    padding: const EdgeInsets.all(3),
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(color: speaking ? _vGreen : (dark ? Colors.white12 : Colors.transparent), width: speaking ? 3 : 2),
      boxShadow: speaking ? [BoxShadow(color: _vGreen.withOpacity(0.55), blurRadius: 18, spreadRadius: 2)] : const [],
    ),
    child: CircleAvatar(
      radius: r,
      backgroundColor: dark ? const Color(0xFF4A3025) : AppColors.cream,
      backgroundImage: full != null ? NetworkImage(full) : null,
      child: full == null ? Text(name.isEmpty ? '?' : name.characters.first, style: GoogleFonts.cairo(fontWeight: FontWeight.w900, fontSize: r * 0.8, color: dark ? const Color(0xFFE8B48F) : AppColors.copper)) : null,
    ),
  );
}

/// الغرف الصوتية الحيّة.
class VoiceRoomsScreen extends StatefulWidget {
  const VoiceRoomsScreen({super.key});
  @override
  State<VoiceRoomsScreen> createState() => _VoiceRoomsScreenState();
}

class _VoiceRoomsScreenState extends State<VoiceRoomsScreen> {
  List _rooms = [];
  List _planned = [];
  bool _canHost = false, _loading = true;
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _load();
    _t = Timer.periodic(const Duration(seconds: 6), (_) => _load());
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final d = await _vget('/voice');
    if (!mounted) return;
    setState(() {
      if (d is Map) {
        _rooms = (d['rooms'] as List?) ?? [];
        _planned = (d['scheduled'] as List?) ?? [];
        _canHost = d['can_host'] == true;
      }
      _loading = false;
    });
  }

  Future<void> _open(int id) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => VoiceRoomScreen(roomId: id)));
    _load();
  }

  Future<void> _create() async {
    final t = TextEditingController(), d = TextEditingController(), pw = TextEditingController();
    var priv = false;
    DateTime? when;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: StatefulBuilder(builder: (ctx, setD) => AlertDialog(
          title: const Text('ابدأ غرفة صوتية'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: t, maxLength: 100, decoration: const InputDecoration(hintText: 'موضوع الغرفة')),
            TextField(controller: d, maxLength: 300, maxLines: 2, decoration: const InputDecoration(hintText: 'وصف قصير (اختياري)')),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('غرفة خاصة بكلمة سر'),
              value: priv,
              onChanged: (v) => setD(() => priv = v),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('جدولة لوقت لاحق'),
              value: when != null,
              onChanged: (v) async {
                if (!v) return setD(() => when = null);
                final now = DateTime.now();
                final day = await showDatePicker(context: ctx, initialDate: now.add(const Duration(hours: 1)), firstDate: now, lastDate: now.add(const Duration(days: 14)));
                if (day == null || !ctx.mounted) return;
                final tm = await showTimePicker(context: ctx, initialTime: TimeOfDay.fromDateTime(now.add(const Duration(hours: 1))));
                if (tm == null) return;
                setD(() => when = DateTime(day.year, day.month, day.day, tm.hour, tm.minute));
              },
            ),
            if (when != null) Align(alignment: Alignment.centerRight, child: Text('سيبدأ: ${_fmtWhen(when!.toIso8601String())}', style: const TextStyle(fontWeight: FontWeight.bold))),
            if (priv) TextField(controller: pw, maxLength: 40, decoration: const InputDecoration(hintText: 'كلمة السر (٤ أحرف على الأقل)', prefixIcon: Icon(Icons.lock_outline))),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('ابدأ الآن')),
          ],
        )),
      ),
    );
    if (ok != true) return;
    final r = await _vpost('/voice', {'title': t.text, 'description': d.text, if (priv && pw.text.trim().isNotEmpty) 'password': pw.text.trim(), if (when != null) 'scheduled_at': when!.toUtc().toIso8601String()});
    if (!mounted) return;
    if (r['success'] == true && when != null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تمت جدولة الغرفة وأُبلغ متابعوك ✓')));
      _load();
    } else if (r['success'] == true) {
      _open((r['data'] as Map)['id'] as int);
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
          title: Text('الغرف الصوتية', style: GoogleFonts.cairo(fontWeight: FontWeight.w900, color: AppColors.darkBrown)),
          actions: [IconButton(tooltip: 'الأكثر دعماً', icon: Icon(Icons.emoji_events_outlined, color: AppColors.darkBrown), onPressed: () => _showLeaderboard(context))],
        ),
        floatingActionButton: _canHost
            ? FloatingActionButton.extended(
                backgroundColor: AppColors.copper,
                foregroundColor: AppColors.onAccent,
                onPressed: _create,
                icon: const Icon(Icons.mic),
                label: Text('ابدأ غرفة', style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
              )
            : null,
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _load,
                child: ListView(padding: const EdgeInsets.all(16), children: [
                  if (!_canHost)
                    Container(
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(color: AppColors.cream, borderRadius: BorderRadius.circular(14)),
                      child: Text('يمكنك الاستماع والمشاركة برفع يدك. بدء الغرف متاح للكتّاب الموثّقين أو من نشر ٣ نصوص.',
                          style: GoogleFonts.cairo(fontSize: 12, color: AppColors.mediumBrown, height: 1.6)),
                    ),
                  if (_rooms.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 80),
                      child: Column(children: [
                        Icon(Icons.headset_mic_outlined, size: 56, color: AppColors.darkBeige),
                        const SizedBox(height: 10),
                        Text('لا توجد غرف حيّة الآن', style: GoogleFonts.cairo(color: AppColors.mediumBrown)),
                      ]),
                    ),
                  for (final r in _rooms) _roomCard(r as Map),
                  if (_planned.isNotEmpty) ...[
                    Padding(padding: const EdgeInsets.fromLTRB(4, 8, 4, 10), child: Text('قادمة', style: GoogleFonts.cairo(fontSize: 15, fontWeight: FontWeight.w900, color: AppColors.darkBrown))),
                    for (final r in _planned) _plannedCard(r as Map),
                  ],
                ]),
              ),
      ),
    );
  }

  String _fmtWhen(String iso) {
    final d = DateTime.parse(iso).toLocal();
    final now = DateTime.now();
    final days = DateTime(d.year, d.month, d.day).difference(DateTime(now.year, now.month, now.day)).inDays;
    final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final t = '$h:${d.minute.toString().padLeft(2, '0')} ${d.hour >= 12 ? 'م' : 'ص'}';
    final day = days == 0 ? 'اليوم' : (days == 1 ? 'غداً' : '${d.day}/${d.month}');
    return '$day $t';
  }

  Widget _plannedCard(Map r) {
    final mine = r['mine'] == true;
    final host = r['host'] as Map?;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: AppColors.cream, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppColors.darkBeige.withValues(alpha: 0.4))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.schedule_rounded, size: 16, color: AppColors.copper),
          const SizedBox(width: 6),
          Text(_fmtWhen(r['scheduled_at'].toString()), style: GoogleFonts.cairo(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppColors.copper)),
          if (r['locked'] == true) ...[const SizedBox(width: 8), Icon(Icons.lock_rounded, size: 14, color: AppColors.mediumBrown)],
        ]),
        const SizedBox(height: 6),
        Text(r['title'].toString(), style: GoogleFonts.cairo(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.darkBrown)),
        Text('مع ${host?['name'] ?? ''}', style: GoogleFonts.cairo(fontSize: 12, color: AppColors.mediumBrown)),
        if (mine)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Row(children: [
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: AppColors.copper, foregroundColor: AppColors.onAccent),
                onPressed: () async {
                  final x = await _vpost('/voice/${r['id']}/start');
                  if (x['success'] == true && mounted) _open(r['id'] as int);
                },
                child: Text('ابدأ الآن', style: GoogleFonts.cairo(fontWeight: FontWeight.w900)),
              ),
              const SizedBox(width: 8),
              TextButton(
                onPressed: () async {
                  await _vpost('/voice/${r['id']}/cancel');
                  _load();
                },
                child: Text('إلغاء', style: GoogleFonts.cairo(color: const Color(0xFFE5484D), fontWeight: FontWeight.w800)),
              ),
            ]),
          ),
      ]),
    );
  }

  Widget _roomCard(Map r) {
    final speakers = (r['speakers'] as List?) ?? [];
    final host = r['host'] as Map?;
    return GestureDetector(
      onTap: () => _open(r['id'] as int),
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: [_vDark2, _vDark1]),
          borderRadius: BorderRadius.circular(26),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.18), blurRadius: 16, offset: const Offset(0, 6))],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(color: _vGreen.withOpacity(0.15), borderRadius: BorderRadius.circular(20)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.circle, size: 8, color: _vGreen),
                const SizedBox(width: 6),
                Text('مباشر', style: GoogleFonts.cairo(fontSize: 11, fontWeight: FontWeight.w900, color: _vGreen)),
              ]),
            ),
            if (r['locked'] == true) ...[
              const SizedBox(width: 8),
              const Icon(Icons.lock_rounded, size: 16, color: Color(0xFFE0A47A)),
            ],
            const Spacer(),
            Icon(Icons.headphones_rounded, size: 16, color: Colors.white54),
            const SizedBox(width: 5),
            Text('${r['count']}', style: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.w800, color: Colors.white70)),
          ]),
          const SizedBox(height: 12),
          Text(r['title'].toString(), style: GoogleFonts.cairo(fontSize: 19, fontWeight: FontWeight.w900, color: Colors.white, height: 1.3)),
          if ((r['description'] ?? '').toString().isNotEmpty)
            Padding(padding: const EdgeInsets.only(top: 4), child: Text(r['description'].toString(), style: GoogleFonts.cairo(fontSize: 12.5, color: Colors.white60))),
          const SizedBox(height: 16),
          Row(children: [
            SizedBox(
              height: 48,
              width: 48.0 + (speakers.take(4).length - 1).clamp(0, 3) * 30,
              child: Stack(children: [
                for (var i = 0; i < speakers.take(4).length; i++)
                  Positioned(right: i * 30.0, child: _avatar(speakers[i] as Map, 17, dark: true)),
              ]),
            ),
            const SizedBox(width: 10),
            if (host != null) Expanded(child: Text('مع ${host['name']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.cairo(fontSize: 12.5, fontWeight: FontWeight.w700, color: Colors.white70))),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(color: AppColors.copper, borderRadius: BorderRadius.circular(20)),
              child: Text('انضم', style: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.w900, color: Colors.white)),
            ),
          ]),
        ]),
      ),
    );
  }
}

/// داخل الغرفة: منصة المتحدثين + المستمعون + رفع اليد.
class VoiceRoomScreen extends StatefulWidget {
  final int roomId;
  const VoiceRoomScreen({super.key, required this.roomId});
  @override
  State<VoiceRoomScreen> createState() => _VoiceRoomScreenState();
}

class _VoiceRoomScreenState extends State<VoiceRoomScreen> {
  lk.Room? _room;
  Map? _info;
  List _roster = [];
  String _role = 'listener';
  int _meId = 0;
  bool _micOn = false, _hand = false, _connecting = true, _left = false;
  String? _error;
  Timer? _poll;
  Set<String> _speaking = {};

  @override
  void initState() {
    super.initState();
    _join();
  }

  Future<void> _join([String? pw]) async {
    final r = await _vpost('/voice/${widget.roomId}/join', pw == null ? {} : {'password': pw});
    if (!mounted) return;
    if (r['success'] != true && (r['message'] == 'password_required' || r['message'] == 'كلمة السر غير صحيحة')) {
      final c = TextEditingController();
      final got = await showDialog<String>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            title: const Text('🔒 غرفة خاصة'),
            content: TextField(controller: c, obscureText: true, autofocus: true, decoration: InputDecoration(hintText: 'كلمة السر', errorText: pw != null ? 'كلمة السر غير صحيحة' : null)),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
              TextButton(onPressed: () => Navigator.pop(ctx, c.text), child: const Text('دخول')),
            ],
          ),
        ),
      );
      if (!mounted) return;
      if (got == null || got.isEmpty) {
        Navigator.pop(context);
        return;
      }
      return _join(got);
    }
    if (r['success'] != true) {
      setState(() {
        _error = (r['message'] ?? 'تعذّر الدخول').toString();
        _connecting = false;
      });
      return;
    }
    final d = r['data'] as Map;
    _role = d['role'].toString();
    _info = d['room'] as Map?;
    try {
      final room = lk.Room();
      room.addListener(_onRoomChange);
      await room.connect(d['url'].toString(), d['token'].toString());
      _room = room;
      if (_role != 'listener') await _setMic(false);
    } catch (e) {
      setState(() {
        _error = 'تعذّر الاتصال بالصوت. تأكد من الإنترنت وحاول مجدداً';
        _connecting = false;
      });
      return;
    }
    setState(() => _connecting = false);
    await _refresh();
    _poll = Timer.periodic(const Duration(seconds: 3), (_) => _refresh());
    _pollChat();
    _reactT = Timer.periodic(const Duration(milliseconds: 1500), (_) => _pollReact());
    _chatT = Timer.periodic(const Duration(seconds: 2), (_) => _pollChat());
  }

  void _onRoomChange() {
    final r = _room;
    if (r == null || !mounted) return;
    final s = <String>{for (final p in <lk.Participant>[if (r.localParticipant != null) r.localParticipant!, ...r.remoteParticipants.values]) if (p.isSpeaking) p.identity};
    if (s.length != _speaking.length || !s.containsAll(_speaking)) setState(() => _speaking = s);
  }

  Future<void> _setMic(bool on) async {
    try {
      await _room?.localParticipant?.setMicrophoneEnabled(on);
      if (mounted) setState(() => _micOn = on);
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('اسمح للتطبيق باستخدام الميكروفون')));
    }
  }

  Future<void> _refresh() async {
    final d = await _vget('/voice/${widget.roomId}');
    if (!mounted || d is! Map) return;
    if (d['kicked'] == true || d['ended'] == true) {
      _leaveLocal(d['kicked'] == true ? 'تم إخراجك من الغرفة' : 'انتهت الغرفة');
      return;
    }
    _meId = (d['me'] as num?)?.toInt() ?? _meId;
    final newRole = d['role'].toString();
    if (newRole != _role) {
      final was = _role;
      _role = newRole;
      if (newRole == 'speaker' && was == 'listener') {
        _hand = false;
        await _setMic(true);
      } else if (newRole == 'listener') {
        await _setMic(false);
      }
    }
    setState(() {
      _info = d['room'] as Map? ?? _info;
      _roster = (d['roster'] as List?) ?? [];
    });
  }

  void _leaveLocal(String msg) {
    if (_left) return;
    _left = true;
    _poll?.cancel();
    _room?.disconnect();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      Navigator.of(context).pop();
    }
  }

  Future<void> _leave() async {
    await _vpost('/voice/${widget.roomId}/leave');
    _leaveLocal('غادرت الغرفة');
  }

  Future<void> _endRoom() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('إنهاء الغرفة؟'),
          content: const Text('ستنتهي الغرفة للجميع. إن أردت المغادرة فقط وتبقى الغرفة مفتوحة، اختر "غادر بهدوء".'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('إنهاء الغرفة')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    await _vpost('/voice/${widget.roomId}/end');
    _leaveLocal('انتهت الغرفة');
  }

  @override
  void dispose() {
    _poll?.cancel();
    _chatT?.cancel();
    _reactT?.cancel();
    if (!_left) {
      _vpost('/voice/${widget.roomId}/leave');
      _room?.disconnect();
    }
    _room?.removeListener(_onRoomChange);
    super.dispose();
  }

  Future<void> _toggleHand() async {
    final n = !_hand;
    final r = await _vpost('/voice/${widget.roomId}/hand', {'raised': n});
    if (r['success'] == true && mounted) setState(() => _hand = n);
  }

  void _manage(Map u) {
    if (_role != 'host' || u['role'] == 'host') return;
    final speaker = u['role'] == 'speaker';
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.paperWhite,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const SizedBox(height: 12),
            Text(u['name'].toString(), style: GoogleFonts.cairo(fontWeight: FontWeight.w900, fontSize: 16, color: AppColors.darkBrown)),
            ListTile(
              leading: Icon(speaker ? Icons.arrow_downward : Icons.mic, color: AppColors.copper),
              title: Text(speaker ? 'إنزاله إلى المستمعين' : 'دعوته إلى المنصة', style: GoogleFonts.cairo()),
              onTap: () {
                Navigator.pop(ctx);
                _vpost('/voice/${widget.roomId}/${speaker ? 'demote' : 'promote'}', {'user_id': u['id']});
              },
            ),
            ListTile(
              leading: const Icon(Icons.person_remove, color: Colors.red),
              title: Text('إخراجه من الغرفة', style: GoogleFonts.cairo(color: Colors.red)),
              onTap: () {
                Navigator.pop(ctx);
                _vpost('/voice/${widget.roomId}/kick', {'user_id': u['id']});
              },
            ),
          ]),
        ),
      ),
    );
  }

  Widget _tile(Map u, double r) {
    final id = 'u${u['id']}';
    return GestureDetector(
      onTap: () => _manage(u),
      child: SizedBox(
        width: r * 2 + 34,
        child: Column(children: [
          Stack(clipBehavior: Clip.none, children: [
            KeyedSubtree(
              key: _tileKeys.putIfAbsent(u['id'] as int, () => GlobalKey()),
              child: _avatar(u, r, speaking: _speaking.contains(id), dark: true),
            ),
            if (u['hand'] == true)
              Positioned(left: -4, top: -4, child: Container(
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(color: Color(0xFFFFC857), shape: BoxShape.circle),
                child: const Text('✋', style: TextStyle(fontSize: 14)),
              )),
            if (u['role'] == 'host')
              Positioned(right: -2, bottom: -2, child: Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(color: AppColors.copper, shape: BoxShape.circle, border: Border.all(color: _vDark1, width: 2)),
                child: const Icon(Icons.star_rounded, size: 14, color: Colors.white),
              )),
          ]),
          const SizedBox(height: 6),
          Text(u['name'].toString(), maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.cairo(fontSize: r > 30 ? 13 : 11.5, fontWeight: FontWeight.w700, color: Colors.white)),
        ]),
      ),
    );
  }

  // ===== ردود فعل طائرة =====
  final List<Map> _floats = [];
  int _reactLast = 0, _fid = 0;
  Timer? _reactT;
  static const _emojis = ['👏', '❤️', '🔥', '😂', '😮', '🎉', '🙏', '💯'];

  void _spawn(String e) {
    final id = _fid++;
    _floats.add({'id': id, 'e': e, 'x': 0.1 + (id * 37 % 80) / 100.0});
    if (_floats.length > 30) _floats.removeAt(0);
    if (mounted) setState(() {});
  }

  int _giftLast = 0;
  int _giftsLeft = 15;
  final Map<int, GlobalKey> _tileKeys = {};
  final GlobalKey _layerKey = GlobalKey();
  final List<Map<String, dynamic>> _flights = [];

  Offset? _centerOf(int uid, RenderBox? layer) {
    if (layer == null || !layer.attached) return null;
    final ctx = _tileKeys[uid]?.currentContext;
    if (ctx == null) return null;
    final box = ctx.findRenderObject() as RenderBox?;
    if (box == null || !box.attached) return null;
    final l = layer.globalToLocal(box.localToGlobal(box.size.center(Offset.zero)));
    if (l.dy < -60 || l.dy > layer.size.height + 60) return null;
    return l;
  }

  /// الهدية تطير من مرسلها إلى المُهدى إليه ثم تجوب الغرفة أمام الجميع، بلا نصوص.
  void _flyGift(String emoji, int fromId, int toId) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final layer = _layerKey.currentContext?.findRenderObject() as RenderBox?;
      final size = layer?.attached == true ? layer!.size : MediaQuery.of(context).size;
      final from = _centerOf(fromId, layer) ?? Offset(size.width / 2, size.height * 0.8);
      final to = _centerOf(toId, layer) ?? Offset(size.width / 2, size.height * 0.35);
      final id = _fid++;
      setState(() => _flights.add({'id': id, 'e': emoji, 'from': from, 'to': to}));
      Future.delayed(const Duration(milliseconds: 1150), () {
        if (mounted) { _spawn(emoji); _spawn('✨'); }
      });
    });
  }

  Future<void> _pollGifts() async {
    final g = await _vget('/voice/${widget.roomId}/gifts?after=$_giftLast');
    if (!mounted || g is! List) return;
    for (final x in g) {
      _giftLast = x['id'] as int;
      if (x['from_id'] != _meId) _flyGift(x['emoji'].toString(), x['from_id'] as int, x['to_id'] as int);
    }
  }

  Future<void> _giftSheet() async {
    final left = await _vget('/voice/gifts/left');
    if (left is Map) _giftsLeft = (left['left'] as int?) ?? _giftsLeft;
    if (!mounted) return;
    final stage = _roster.where((u) => (u as Map)['role'] != 'listener' && u['id'] != _meId).toList();
    String kind = 'rose';
    int? to = stage.isNotEmpty ? (stage.first as Map)['id'] as int : null;
    const kinds = {'rose': '🌹', 'heart': '💖', 'star': '⭐'};
    showModalBottomSheet(
      context: context,
      backgroundColor: _vDark2,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: StatefulBuilder(builder: (ctx, set) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: stage.isEmpty
                ? Padding(padding: const EdgeInsets.all(20), child: Text('لا يوجد متحدثون لإهدائهم الآن', textAlign: TextAlign.center, style: GoogleFonts.cairo(color: Colors.white70)))
                : Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('أهدِ متحدثاً 🎁', style: GoogleFonts.cairo(fontWeight: FontWeight.w900, fontSize: 18, color: Colors.white)),
                    Text('هدايا رمزية مجانية، متبقٍّ لك اليوم: $_giftsLeft', style: GoogleFonts.cairo(fontSize: 11, color: Colors.white54)),
                    const SizedBox(height: 12),
                    Wrap(spacing: 8, runSpacing: 8, children: [
                      for (final u in stage)
                        ChoiceChip(
                          label: Text((u as Map)['name'].toString()),
                          selected: to == u['id'],
                          onSelected: (_) => set(() => to = u['id'] as int),
                        ),
                    ]),
                    const SizedBox(height: 14),
                    Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                      for (final k in kinds.entries)
                        GestureDetector(
                          onTap: () => set(() => kind = k.key),
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(shape: BoxShape.circle, color: kind == k.key ? _vGreen.withOpacity(0.25) : Colors.white10, border: Border.all(color: kind == k.key ? _vGreen : Colors.transparent, width: 2)),
                            child: Text(k.value, style: const TextStyle(fontSize: 32)),
                          ),
                        ),
                    ]),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        style: FilledButton.styleFrom(backgroundColor: AppColors.copper, padding: const EdgeInsets.symmetric(vertical: 14)),
                        onPressed: to == null ? null : () async {
                          final r = await _vpost('/voice/${widget.roomId}/gift', {'to_user_id': to, 'kind': kind});
                          if (!mounted) return;
                          Navigator.pop(ctx);
                          if (r['success'] == true) {
                            _flyGift(kinds[kind]!, _meId, to!);
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text((r['message'] ?? 'خطأ').toString())));
                          }
                        },
                        child: Text('إرسال الهدية', style: GoogleFonts.cairo(fontWeight: FontWeight.w800, color: Colors.white)),
                      ),
                    ),
                  ]),
          ),
        )),
      ),
    );
  }

  Future<void> _pollReact() async {
    _pollGifts();
    final r = await _vget('/voice/${widget.roomId}/reactions?after=$_reactLast');
    if (!mounted || r is! List) return;
    for (final x in r) {
      _reactLast = x['id'] as int;
      if (x['user_id'] != _meId) _spawn(x['emoji'].toString());
    }
  }

  void _react(String e) {
    _spawn(e);
    _vpost('/voice/${widget.roomId}/react', {'emoji': e});
  }

  Widget _floatLayer() {
    return Positioned.fill(
      child: IgnorePointer(
        child: LayoutBuilder(
          key: _layerKey,
          builder: (_, c) => Stack(
            children: [
              for (final fl in _flights)
                _GiftFlight(
                  key: ValueKey('gf${fl['id']}'),
                  emoji: fl['e'] as String,
                  from: fl['from'] as Offset,
                  to: fl['to'] as Offset,
                  area: Size(c.maxWidth, c.maxHeight),
                  onEnd: () {
                    _flights.removeWhere((z) => z['id'] == fl['id']);
                    if (mounted) setState(() {});
                  },
                ),
              for (final f in _floats)
                Positioned(
                  key: ValueKey(f['id']),
                  left: c.maxWidth * (f['x'] as double),
                  bottom: 0,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 1),
                    duration: const Duration(milliseconds: 2800),
                    onEnd: () {
                      _floats.removeWhere((z) => z['id'] == f['id']);
                      if (mounted) setState(() {});
                    },
                    builder: (_, t, child) => Transform.translate(
                      offset: Offset(18 * (1 - 2 * ((t * 3) % 1 - 0.5).abs()), -(c.maxHeight * 0.7) * t - 90),
                      child: Opacity(opacity: (1 - t * t).clamp(0.0, 1.0), child: Transform.scale(scale: 0.8 + 0.6 * t, child: child)),
                    ),
                    child: Text(f['e'].toString(), style: const TextStyle(fontSize: 34)),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _reactStrip() => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (final e in _emojis)
              GestureDetector(
                onTap: () => _react(e),
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(color: Colors.white.withOpacity(0.08), shape: BoxShape.circle),
                  child: Text(e, style: const TextStyle(fontSize: 20)),
                ),
              ),
          ]),
        ),
      );

  // ===== دردشة الغرفة =====
  final List<Map> _chat = [];
  int _chatLast = 0, _chatSeen = 0;
  bool _chatOpen = false;
  Timer? _chatT;
  void Function()? _chatRefresh;

  Future<void> _pollChat() async {
    final r = await _vget('/voice/${widget.roomId}/chat?after=$_chatLast');
    if (!mounted || r is! List || r.isEmpty) return;
    for (final m in r) {
      _chat.add(Map.from(m as Map));
      _chatLast = m['id'] as int;
    }
    if (_chatOpen) _chatSeen = _chatLast;
    setState(() {});
    _chatRefresh?.call();
  }

  Future<void> _openChat() async {
    _chatOpen = true;
    _chatSeen = _chatLast;
    setState(() {});
    final ctl = TextEditingController();
    final scroll = ScrollController();
    await showModalBottomSheet(
      context: context,
      backgroundColor: _vDark2,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) {
        _chatRefresh = () {
          if (ctx.mounted) {
            setS(() {});
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (scroll.hasClients) scroll.animateTo(scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
            });
          }
        };
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (scroll.hasClients) scroll.jumpTo(scroll.position.maxScrollExtent);
        });
        Future<void> send() async {
          final t = ctl.text.trim();
          if (t.isEmpty) return;
          ctl.clear();
          await _vpost('/voice/${widget.roomId}/chat', {'text': t});
          await _pollChat();
        }
        return Directionality(
          textDirection: TextDirection.rtl,
          child: Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
            child: SafeArea(
              child: SizedBox(
                height: MediaQuery.of(ctx).size.height * 0.6,
                child: Column(children: [
                  const SizedBox(height: 14),
                  Text('دردشة الغرفة', style: GoogleFonts.cairo(fontWeight: FontWeight.w900, fontSize: 16, color: Colors.white)),
                  Expanded(
                    child: _chat.isEmpty
                        ? Center(child: Text('ابدأ الحديث 👋', style: GoogleFonts.cairo(color: Colors.white54)))
                        : ListView.builder(
                            controller: scroll,
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                            itemCount: _chat.length,
                            itemBuilder: (_, i) {
                              final m = _chat[i];
                              final mine = m['mine'] == true;
                              final u = m['user'] as Map;
                              return Align(
                                alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
                                child: Container(
                                  margin: const EdgeInsets.symmetric(vertical: 3),
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                  constraints: BoxConstraints(maxWidth: MediaQuery.of(ctx).size.width * 0.75),
                                  decoration: BoxDecoration(color: mine ? AppColors.copper : Colors.white.withOpacity(0.1), borderRadius: BorderRadius.circular(14)),
                                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                    if (!mine) Text(u['name'].toString(), style: GoogleFonts.cairo(fontSize: 11, fontWeight: FontWeight.w800, color: const Color(0xFFE0A47A))),
                                    Text(m['text'].toString(), style: GoogleFonts.cairo(fontSize: 14, color: Colors.white, height: 1.45)),
                                  ]),
                                ),
                              );
                            },
                          ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
                    child: Row(children: [
                      Expanded(
                        child: TextField(
                          controller: ctl,
                          maxLength: 300,
                          style: GoogleFonts.cairo(color: Colors.white),
                          onSubmitted: (_) => send(),
                          decoration: InputDecoration(
                            counterText: '',
                            hintText: 'اكتب رسالة...',
                            hintStyle: GoogleFonts.cairo(color: Colors.white38),
                            filled: true,
                            fillColor: Colors.white.withOpacity(0.08),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: send,
                        child: Container(width: 44, height: 44, decoration: BoxDecoration(color: AppColors.copper, shape: BoxShape.circle), child: const Icon(Icons.send_rounded, color: Colors.white, size: 20)),
                      ),
                    ]),
                  ),
                ]),
              ),
            ),
          ),
        );
      }),
    );
    _chatOpen = false;
    _chatRefresh = null;
    _chatSeen = _chatLast;
    if (mounted) setState(() {});
  }

  void _shareRoom() {
    final t = (_info?['title'] ?? 'غرفة صوتية').toString();
    SharePlus.instance.share(ShareParams(
      text: '🎙️ تعال نتحدث في غرفة "$t" على مبدعون\nhttps://kuzan.duckdns.org/room/${widget.roomId}',
    ));
  }

  Future<void> _invite() async {
    final list = await _vget('/voice/${widget.roomId}/invitable');
    if (!mounted) return;
    var people = list is List ? list : [];
    final sent = <int>{};
    Timer? deb;
    final qc = TextEditingController();
    showModalBottomSheet(
      context: context,
      backgroundColor: _vDark2,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Directionality(
          textDirection: TextDirection.rtl,
          child: Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
            child: SafeArea(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.65),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const SizedBox(height: 14),
                Text('ادعُ للانضمام إلى الغرفة', style: GoogleFonts.cairo(fontWeight: FontWeight.w900, fontSize: 16, color: Colors.white)),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                  child: TextField(
                    controller: qc,
                    style: GoogleFonts.cairo(color: Colors.white),
                    onChanged: (v) {
                      deb?.cancel();
                      deb = Timer(const Duration(milliseconds: 300), () async {
                        final r = await _vget('/voice/${widget.roomId}/invitable?q=${Uri.encodeQueryComponent(v.trim())}');
                        if (r is List) setS(() => people = r);
                      });
                    },
                    decoration: InputDecoration(
                      hintText: 'ابحث بالاسم أو @المعرّف',
                      hintStyle: GoogleFonts.cairo(color: Colors.white38, fontSize: 13),
                      prefixIcon: const Icon(Icons.search_rounded, color: Colors.white54),
                      filled: true,
                      fillColor: Colors.white.withOpacity(0.08),
                      contentPadding: const EdgeInsets.symmetric(vertical: 8),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                    ),
                  ),
                ),
                Flexible(
                  child: people.isEmpty
                      ? Padding(padding: const EdgeInsets.all(28), child: Text('لا توجد نتائج', style: GoogleFonts.cairo(color: Colors.white60)))
                      : ListView.builder(
                          shrinkWrap: true,
                          itemCount: people.length,
                          itemBuilder: (_, i) {
                            final u = people[i] as Map;
                            final done = sent.contains(u['id']);
                            return ListTile(
                              leading: _avatar(u, 20, dark: true),
                              title: Text(u['name'].toString(), style: GoogleFonts.cairo(color: Colors.white, fontWeight: FontWeight.w700)),
                              subtitle: Text('@${u['username']}', style: GoogleFonts.cairo(color: Colors.white54, fontSize: 12)),
                              trailing: FilledButton(
                                style: FilledButton.styleFrom(backgroundColor: done ? Colors.white24 : AppColors.copper, foregroundColor: Colors.white),
                                onPressed: done
                                    ? null
                                    : () async {
                                        final r = await _vpost('/voice/${widget.roomId}/invite', {'user_ids': [u['id']]});
                                        if (r['success'] == true) setS(() => sent.add(u['id'] as int));
                                      },
                                child: Text(done ? 'تمت الدعوة ✓' : 'دعوة', style: GoogleFonts.cairo(fontWeight: FontWeight.w900)),
                              ),
                            );
                          },
                        ),
                ),
                const SizedBox(height: 10),
              ]),
            ),
          ),
          ),
        ),
      ),
    );
  }

  Widget _pill(IconData icon, String label, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(color: Colors.white.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 15, color: Colors.white70),
            const SizedBox(width: 5),
            Text(label, style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.w800, color: Colors.white70)),
          ]),
        ),
      );

  Widget _circle(IconData icon, VoidCallback onTap, {Color bg = const Color(0x22FFFFFF), Color fg = Colors.white, double size = 54}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(width: size, height: size, decoration: BoxDecoration(color: bg, shape: BoxShape.circle), child: Icon(icon, color: fg, size: size * 0.46)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final stage = _roster.where((u) => (u as Map)['role'] != 'listener').toList();
    final listeners = _roster.where((u) => (u as Map)['role'] == 'listener').toList();
    final canSpeak = _role == 'host' || _role == 'speaker';
    return PopScope(
      canPop: _left || _error != null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: _vDark1,
          body: Stack(children: [Container(
            decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [_vDark2, _vDark1])),
            child: SafeArea(
              child: _connecting
                  ? const Center(child: CircularProgressIndicator(color: Colors.white))
                  : _error != null
                      ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [
                          Text(_error!, textAlign: TextAlign.center, style: GoogleFonts.cairo(color: Colors.white70, height: 1.7)),
                          const SizedBox(height: 14),
                          OutlinedButton(onPressed: () => Navigator.pop(context), child: Text('رجوع', style: GoogleFonts.cairo(color: Colors.white))),
                        ])))
                      : Column(children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                            child: Row(children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(color: _vGreen.withOpacity(0.15), borderRadius: BorderRadius.circular(20)),
                                child: Row(mainAxisSize: MainAxisSize.min, children: [
                                  const Icon(Icons.circle, size: 8, color: _vGreen),
                                  const SizedBox(width: 6),
                                  Text('مباشر', style: GoogleFonts.cairo(fontSize: 11, fontWeight: FontWeight.w900, color: _vGreen)),
                                ]),
                              ),
                              const SizedBox(width: 10),
                              Icon(Icons.headphones_rounded, size: 16, color: Colors.white54),
                              const SizedBox(width: 4),
                              Text('${_roster.length}', style: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.w800, color: Colors.white70)),
                              const Spacer(),
                              _pill(Icons.person_add_alt_1_rounded, 'دعوة', _invite),
                              const SizedBox(width: 6),
                              _pill(Icons.ios_share_rounded, 'مشاركة', _shareRoom),
                              const SizedBox(width: 6),
                              GestureDetector(
                                onTap: _openChat,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(color: Colors.white.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
                                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                                    const Icon(Icons.chat_bubble_outline_rounded, size: 15, color: Colors.white70),
                                    const SizedBox(width: 6),
                                    Text('دردشة', style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.w800, color: Colors.white70)),
                                    if (_chatLast > _chatSeen) ...[
                                      const SizedBox(width: 6),
                                      const Icon(Icons.circle, size: 8, color: Color(0xFFFF5A5F)),
                                    ],
                                  ]),
                                ),
                              ),
                            ]),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
                            child: Align(alignment: Alignment.centerRight, child: Text((_info?['title'] ?? 'غرفة صوتية').toString(), style: GoogleFonts.cairo(fontSize: 22, fontWeight: FontWeight.w900, color: Colors.white, height: 1.35))),
                          ),
                          if ((_info?['description'] ?? '').toString().isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                              child: Align(alignment: Alignment.centerRight, child: Text(_info!['description'].toString(), style: GoogleFonts.cairo(fontSize: 13, color: Colors.white60))),
                            ),
                          Expanded(
                            child: ListView(padding: const EdgeInsets.fromLTRB(16, 10, 16, 20), children: [
                              Center(child: Wrap(alignment: WrapAlignment.center, spacing: 10, runSpacing: 18, children: [for (final u in stage) _tile(u as Map, 38)])),
                              const SizedBox(height: 28),
                              if (listeners.isNotEmpty) ...[
                                Padding(padding: const EdgeInsets.symmetric(horizontal: 6), child: Text('المستمعون · ${listeners.length}', style: GoogleFonts.cairo(fontWeight: FontWeight.w800, fontSize: 13, color: Colors.white54))),
                                const SizedBox(height: 12),
                                Wrap(alignment: WrapAlignment.start, spacing: 2, runSpacing: 14, children: [for (final u in listeners) _tile(u as Map, 27)]),
                              ],
                            ]),
                          ),
                          _reactStrip(),
                          Container(
                            margin: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            decoration: BoxDecoration(color: Colors.white.withOpacity(0.08), borderRadius: BorderRadius.circular(36), border: Border.all(color: Colors.white10)),
                            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                              GestureDetector(
                                onTap: _leave,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                                  decoration: BoxDecoration(color: const Color(0x33FF5A5F), borderRadius: BorderRadius.circular(30)),
                                  child: Text('✌️ غادر بهدوء', style: GoogleFonts.cairo(fontWeight: FontWeight.w900, color: const Color(0xFFFF8A8E), fontSize: 13)),
                                ),
                              ),
                              if (canSpeak)
                                Row(children: [
                                  if (_role == 'host') ...[
                                    _circle(Icons.power_settings_new_rounded, _endRoom, bg: const Color(0x33FF5A5F), fg: const Color(0xFFFF8A8E)),
                                    const SizedBox(width: 10),
                                  ],
                                  _circle(Icons.card_giftcard_rounded, _giftSheet),
                                  const SizedBox(width: 12),
                                  if (_role == 'speaker') ...[
                                    _circle(Icons.arrow_downward_rounded, () => _vpost('/voice/${widget.roomId}/demote', {'user_id': _meId})),
                                    const SizedBox(width: 12),
                                  ],
                                  _circle(_micOn ? Icons.mic_rounded : Icons.mic_off_rounded, () => _setMic(!_micOn),
                                      bg: _micOn ? _vGreen : AppColors.copper, fg: _micOn ? _vDark1 : Colors.white, size: 62),
                                ])
                              else
                                Row(children: [
                                  _circle(Icons.card_giftcard_rounded, _giftSheet),
                                  const SizedBox(width: 12),
                                  _circle(Icons.back_hand_rounded, _toggleHand, bg: _hand ? const Color(0xFFFFC857) : const Color(0x22FFFFFF), fg: _hand ? _vDark1 : Colors.white, size: 62),
                                ]),
                            ]),
                          ),
                        ]),
            ),
          ),
          _floatLayer(),
        ]),
        ),
      ),
    );
  }
}

/// هدية طائرة: من مرسلها إلى المُهدى إليه، ثم تجوب الغرفة أمام الجميع وتتلاشى.
class _GiftFlight extends StatefulWidget {
  final String emoji;
  final Offset from;
  final Offset to;
  final Size area;
  final VoidCallback onEnd;
  const _GiftFlight({super.key, required this.emoji, required this.from, required this.to, required this.area, required this.onEnd});

  @override
  State<_GiftFlight> createState() => _GiftFlightState();
}

class _GiftFlightState extends State<_GiftFlight> with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 4400))
      ..forward().whenComplete(widget.onEnd);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Offset _pos(double t) {
    if (t < 0.27) {
      final s = Curves.easeInOut.transform(t / 0.27);
      final p = Offset.lerp(widget.from, widget.to, s)!;
      final lift = 70 * math.sin(math.pi * s);
      return p - Offset(0, lift);
    }
    final s = Curves.easeInOut.transform((t - 0.27) / 0.73);
    final center = Offset(widget.area.width / 2, widget.area.height * 0.36);
    final rx = widget.area.width * 0.32;
    final ry = widget.area.height * 0.17;
    final a0 = math.atan2(widget.to.dy - center.dy, widget.to.dx - center.dx);
    final a = a0 + 2 * math.pi * 1.4 * s;
    final orbit = center + Offset(rx * math.cos(a), ry * math.sin(a));
    final start = center + Offset(rx * math.cos(a0), ry * math.sin(a0));
    return orbit + (widget.to - start) * (1 - s);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) {
        final t = _c.value;
        final p = _pos(t);
        final op = t > 0.88 ? (1 - (t - 0.88) / 0.12) : 1.0;
        final scale = t < 0.27
            ? 1.0 + Curves.easeOut.transform(t / 0.27) * 0.5
            : 1.5 + 0.12 * math.sin(t * 22);
        return Positioned(
          left: p.dx - 26,
          top: p.dy - 26,
          child: Opacity(
            opacity: op.clamp(0.0, 1.0),
            child: Transform.scale(
              scale: scale,
              child: Text(widget.emoji, style: const TextStyle(fontSize: 34)),
            ),
          ),
        );
      },
    );
  }
}
