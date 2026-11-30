import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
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

Widget _avatar(Map u, double r, {bool speaking = false}) {
  final url = (u['avatar_url'] ?? '').toString();
  final full = url.isEmpty ? null : (url.startsWith('http') ? url : '${AppConstants.baseUrl}$url');
  final name = (u['name'] ?? '?').toString();
  return Container(
    padding: const EdgeInsets.all(3),
    decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: speaking ? const Color(0xFF2E9E5B) : Colors.transparent, width: 3)),
    child: CircleAvatar(
      radius: r,
      backgroundColor: AppColors.cream,
      backgroundImage: full != null ? NetworkImage(full) : null,
      child: full == null ? Text(name.isEmpty ? '?' : name.characters.first, style: GoogleFonts.cairo(fontWeight: FontWeight.w900, fontSize: r * 0.8, color: AppColors.copper)) : null,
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
    final t = TextEditingController(), d = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('ابدأ غرفة صوتية'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: t, maxLength: 100, decoration: const InputDecoration(hintText: 'موضوع الغرفة')),
            TextField(controller: d, maxLength: 300, maxLines: 2, decoration: const InputDecoration(hintText: 'وصف قصير (اختياري)')),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('ابدأ الآن')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    final r = await _vpost('/voice', {'title': t.text, 'description': d.text});
    if (!mounted) return;
    if (r['success'] == true) {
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
                ]),
              ),
      ),
    );
  }

  Widget _roomCard(Map r) {
    final speakers = (r['speakers'] as List?) ?? [];
    final host = r['host'] as Map?;
    return GestureDetector(
      onTap: () => _open(r['id'] as int),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: AppColors.cream, borderRadius: BorderRadius.circular(18), border: Border(right: BorderSide(color: const Color(0xFF2E9E5B), width: 4))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.circle, size: 9, color: Color(0xFF2E9E5B)),
            const SizedBox(width: 6),
            Text('مباشر', style: GoogleFonts.cairo(fontSize: 11, fontWeight: FontWeight.w900, color: const Color(0xFF2E9E5B))),
          ]),
          const SizedBox(height: 4),
          Text(r['title'].toString(), style: GoogleFonts.cairo(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.darkBrown)),
          if ((r['description'] ?? '').toString().isNotEmpty)
            Text(r['description'].toString(), style: GoogleFonts.cairo(fontSize: 12, color: AppColors.mediumBrown)),
          const SizedBox(height: 8),
          Row(children: [
            for (final s in speakers.take(4)) Padding(padding: const EdgeInsets.only(left: 4), child: _avatar(s as Map, 16)),
            const Spacer(),
            Icon(Icons.headphones, size: 16, color: AppColors.copper),
            const SizedBox(width: 4),
            Text('${r['count']}', style: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.copper)),
          ]),
          if (host != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text('المنظّم: ${host['name']}', style: GoogleFonts.cairo(fontSize: 11, color: AppColors.mediumBrown)),
            ),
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

  Future<void> _join() async {
    final r = await _vpost('/voice/${widget.roomId}/join');
    if (!mounted) return;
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
    if (_role == 'host') {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            title: const Text('إنهاء الغرفة؟'),
            content: const Text('مغادرتك كمنظّم تنهي الغرفة للجميع.'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
              TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('إنهاء')),
            ],
          ),
        ),
      );
      if (ok != true) return;
    }
    await _vpost('/voice/${widget.roomId}/leave');
    _leaveLocal('غادرت الغرفة');
  }

  @override
  void dispose() {
    _poll?.cancel();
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
        width: r * 2 + 40,
        child: Column(children: [
          Stack(clipBehavior: Clip.none, children: [
            _avatar(u, r, speaking: _speaking.contains(id)),
            if (u['hand'] == true)
              const Positioned(left: -2, top: -2, child: Text('✋', style: TextStyle(fontSize: 20))),
            if (u['role'] == 'host')
              Positioned(right: -2, bottom: -2, child: Icon(Icons.star_rounded, size: 20, color: AppColors.copper)),
          ]),
          const SizedBox(height: 4),
          Text(u['name'].toString(), maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.cairo(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.darkBrown)),
        ]),
      ),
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
          backgroundColor: AppColors.paperWhite,
          appBar: AppBar(
            backgroundColor: AppColors.paperWhite,
            elevation: 0,
            automaticallyImplyLeading: false,
            title: Text((_info?['title'] ?? 'غرفة صوتية').toString(), style: GoogleFonts.cairo(fontWeight: FontWeight.w900, color: AppColors.darkBrown, fontSize: 17)),
            actions: [
              TextButton(
                onPressed: _error != null ? () => Navigator.pop(context) : _leave,
                child: Text(_role == 'host' ? 'إنهاء' : '✌️ غادر بهدوء', style: GoogleFonts.cairo(fontWeight: FontWeight.w900, color: Colors.red.shade700)),
              ),
            ],
          ),
          body: _connecting
              ? const Center(child: CircularProgressIndicator())
              : _error != null
                  ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(_error!, textAlign: TextAlign.center, style: GoogleFonts.cairo(color: AppColors.mediumBrown))))
                  : Column(children: [
                      Expanded(
                        child: ListView(padding: const EdgeInsets.all(16), children: [
                          if ((_info?['description'] ?? '').toString().isNotEmpty)
                            Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(_info!['description'].toString(), style: GoogleFonts.cairo(fontSize: 13, color: AppColors.mediumBrown))),
                          Text('المنصة', style: GoogleFonts.cairo(fontWeight: FontWeight.w900, color: AppColors.copper)),
                          const SizedBox(height: 8),
                          Wrap(spacing: 8, runSpacing: 12, children: [for (final u in stage) _tile(u as Map, 34)]),
                          const SizedBox(height: 22),
                          Text('المستمعون (${listeners.length})', style: GoogleFonts.cairo(fontWeight: FontWeight.w900, color: AppColors.mediumBrown)),
                          const SizedBox(height: 8),
                          Wrap(spacing: 4, runSpacing: 10, children: [for (final u in listeners) _tile(u as Map, 24)]),
                        ]),
                      ),
                      Container(
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                        decoration: BoxDecoration(color: AppColors.cream, border: Border(top: BorderSide(color: AppColors.darkBeige))),
                        child: SafeArea(
                          top: false,
                          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                            if (canSpeak) ...[
                              FilledButton.icon(
                                style: FilledButton.styleFrom(backgroundColor: _micOn ? const Color(0xFF2E9E5B) : AppColors.copper, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 14)),
                                onPressed: () => _setMic(!_micOn),
                                icon: Icon(_micOn ? Icons.mic : Icons.mic_off),
                                label: Text(_micOn ? 'أنت تتحدث' : 'ميكروفونك مكتوم', style: GoogleFonts.cairo(fontWeight: FontWeight.w900)),
                              ),
                              if (_role == 'speaker') ...[
                                const SizedBox(width: 10),
                                OutlinedButton(
                                  onPressed: () => _vpost('/voice/${widget.roomId}/demote', {'user_id': _meId}),
                                  child: Text('انزل من المنصة', style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
                                ),
                              ],
                            ] else
                              FilledButton.icon(
                                style: FilledButton.styleFrom(backgroundColor: _hand ? AppColors.darkBrown : AppColors.copper, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 14)),
                                onPressed: _toggleHand,
                                icon: const Text('✋', style: TextStyle(fontSize: 18)),
                                label: Text(_hand ? 'خفض يدك' : 'ارفع يدك للتحدث', style: GoogleFonts.cairo(fontWeight: FontWeight.w900)),
                              ),
                          ]),
                        ),
                      ),
                    ]),
        ),
      ),
    );
  }
}
