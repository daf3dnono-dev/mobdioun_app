import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_callkit_incoming/entities/entities.dart';
import 'package:flutter_callkit_incoming/flutter_callkit_incoming.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:livekit_client/livekit_client.dart' as lk;
import 'package:shared_preferences/shared_preferences.dart';
import '../services/auth_client.dart';
import '../services/call_push.dart';
import '../utils/app_colors.dart';

Future<Map<String, String>> _ch() async {
  final t = (await SharedPreferences.getInstance()).getString('access_token');
  return {'Content-Type': 'application/json', 'Authorization': 'Bearer $t'};
}

Future<Map<String, dynamic>> _cReq(String method, String path, [Map body = const {}]) async {
  try {
    final uri = Uri.parse('${AppConstants.apiUrl}$path');
    final h = await _ch();
    final r = method == 'GET'
        ? await http.get(uri, headers: h).timeout(const Duration(seconds: 10))
        : await http.post(uri, headers: h, body: jsonEncode(body)).timeout(const Duration(seconds: 12));
    final d = r.bodyBytes.isEmpty ? {} : jsonDecode(utf8.decode(r.bodyBytes));
    if (r.statusCode < 300) return {'success': true, 'data': d};
    final detail = d is Map ? d['detail'] : null;
    return {'success': false, 'message': detail is String ? detail : 'تعذّر التنفيذ'};
  } catch (_) {
    return {'success': false, 'message': 'تعذّر الاتصال'};
  }
}

/// يراقب المكالمات الواردة ويفتح شاشة الرنين.
class CallWatcher {
  static Timer? _t;
  static int? _shownId;
  static bool _busy = false;

  static StreamSubscription? _ev;

  /// فتح شاشة الرنين من إشعار الدفع (شاشة القفل / الإجراءات).
  static void openFromPush(Map<String, dynamic> extra, {String? action}) {
    final id = int.tryParse('${extra['call_id']}');
    if (id == null) return;
    if (action == 'decline') {
      _cReq('POST', '/calls/$id/decline');
      CallPush.cancelRing(id);
      return;
    }
    if (_shownId == id) return;
    _shownId = id;
    final user = {'id': int.tryParse('${extra['caller_id']}'), 'name': extra['name'], 'avatar_url': extra['avatar_url']};
    appNavigatorKey.currentState?.push(MaterialPageRoute(
        fullscreenDialog: true, builder: (_) => CallScreen(callId: id, user: user, incoming: true, autoAccept: action == 'accept')));
  }

  static void _openAccepted(Map<String, dynamic>? extra) {
    if (extra == null) return;
    final id = int.tryParse('${extra['call_id']}');
    if (id == null) return;
    _shownId = id;
    final user = {'id': int.tryParse('${extra['caller_id']}'), 'name': extra['name'], 'avatar_url': extra['avatar_url']};
    appNavigatorKey.currentState?.push(MaterialPageRoute(
        fullscreenDialog: true, builder: (_) => CallScreen(callId: id, user: user, incoming: true, autoAccept: true)));
  }

  static Future<void> _bindCallkit() async {
    if (kIsWeb) return;
    try {
      _ev?.cancel();
      _ev = FlutterCallkitIncoming.onEvent.listen((e) async {
        if (e is CallEventActionCallAccept) {
          _openAccepted(e.callKitParams.extra);
        } else if (e is CallEventActionCallDecline) {
          final id = e.callKitParams.extra?['call_id'];
          if (id != null) _cReq('POST', '/calls/$id/decline');
        }
      });
      FlutterCallkitIncoming.requestNotificationPermission({}).catchError((_) => false);
      FlutterCallkitIncoming.requestFullIntentPermission().catchError((_) => false);
      final act = await FlutterCallkitIncoming.activeCalls();
      for (final c in act) {
        if (c.isAccepted) {
          _openAccepted(c.extra);
          await FlutterCallkitIncoming.endAllCalls();
        }
      }
    } catch (_) {}
  }

  static void start() {
    _bindCallkit();
    CallPush.checkLaunch();
    _t?.cancel();
    _t = Timer.periodic(const Duration(seconds: 3), (_) => _check());
  }

  static void stop() {
    _t?.cancel();
    _t = null;
  }

  static Future<void> _check() async {
    if (_busy) return;
    _busy = true;
    try {
      final r = await _cReq('GET', '/calls/incoming');
      final c = r['success'] == true ? (r['data'] as Map)['call'] : null;
      if (c is Map && c['id'] != _shownId) {
        _shownId = c['id'] as int;
        final nav = appNavigatorKey.currentState;
        nav?.push(MaterialPageRoute(fullscreenDialog: true, builder: (_) => CallScreen(callId: c['id'] as int, user: c['user'] as Map, incoming: true)));
      }
    } finally {
      _busy = false;
    }
  }

  /// اتصال صادر برقم المستخدم.
  static Future<String?> dial(BuildContext context, int userId) async {
    final r = await _cReq('POST', '/calls', {'user_id': userId});
    if (r['success'] != true) return (r['message'] ?? 'تعذّر الاتصال').toString();
    final d = r['data'] as Map;
    _shownId = d['id'] as int;
    if (!context.mounted) return null;
    Navigator.of(context).push(MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => CallScreen(callId: d['id'] as int, user: d['user'] as Map, incoming: false, creds: d),
    ));
    return null;
  }
}

class CallScreen extends StatefulWidget {
  final int callId;
  final Map user;
  final bool incoming;
  final Map? creds;
  final bool autoAccept;
  const CallScreen({super.key, required this.callId, required this.user, required this.incoming, this.creds, this.autoAccept = false});
  @override
  State<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends State<CallScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))..repeat();
  // ringing | connecting | active | over
  String _state = 'ringing';
  String _note = '';
  lk.Room? _room;
  Timer? _poll, _tick;
  bool _muted = false, _closing = false;
  int _secs = 0;

  @override
  void initState() {
    super.initState();
    _poll = Timer.periodic(const Duration(seconds: 2), (_) => _refresh());
    if (!widget.incoming) _note = 'جارٍ الاتصال...';
    if (widget.autoAccept) WidgetsBinding.instance.addPostFrameCallback((_) => _accept());
  }

  @override
  void dispose() {
    _pulse.dispose();
    CallPush.cancelRing(widget.callId);
    _poll?.cancel();
    _tick?.cancel();
    _room?.disconnect();
    if (!_closing && (_state == 'ringing' || _state == 'active' || _state == 'connecting')) {
      _cReq('POST', '/calls/${widget.callId}/${widget.incoming && _state == 'ringing' ? 'decline' : 'end'}');
    }
    super.dispose();
  }

  Future<void> _refresh() async {
    if (_closing) return;
    final r = await _cReq('GET', '/calls/${widget.callId}');
    if (!mounted || r['success'] != true) return;
    final st = (r['data'] as Map)['status'].toString();
    if (st == 'active' && !widget.incoming && _state == 'ringing') {
      await _connect(widget.creds!);
    } else if (st == 'declined') {
      _finish('رفض المكالمة');
    } else if (st == 'missed') {
      _finish(widget.incoming ? 'مكالمة فائتة' : 'لم يردّ');
    } else if (st == 'ended' && _state != 'over') {
      _finish('انتهت المكالمة');
    }
  }

  Future<void> _connect(Map c) async {
    setState(() => _state = 'connecting');
    try {
      final room = lk.Room();
      await room.connect(c['url'].toString(), c['token'].toString());
      await room.localParticipant?.setMicrophoneEnabled(true);
      _room = room;
      _tick = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() => _secs++);
      });
      if (mounted) setState(() => _state = 'active');
    } catch (_) {
      _finish('تعذّر الاتصال بالصوت');
    }
  }

  Future<void> _accept() async {
    CallPush.cancelRing(widget.callId);
    final r = await _cReq('POST', '/calls/${widget.callId}/accept');
    if (r['success'] != true) {
      _finish((r['message'] ?? 'انتهت المكالمة').toString());
      return;
    }
    await _connect(r['data'] as Map);
  }

  Future<void> _decline() async {
    CallPush.cancelRing(widget.callId);
    _closing = true;
    await _cReq('POST', '/calls/${widget.callId}/decline');
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _hangup() async {
    _closing = true;
    await _cReq('POST', '/calls/${widget.callId}/end');
    _room?.disconnect();
    if (mounted) Navigator.of(context).pop();
  }

  void _finish(String msg) {
    if (_state == 'over') return;
    _closing = true;
    _poll?.cancel();
    _tick?.cancel();
    _room?.disconnect();
    setState(() {
      _state = 'over';
      _note = msg;
    });
    Future.delayed(const Duration(milliseconds: 1600), () {
      if (mounted) Navigator.of(context).pop();
    });
  }

  Future<void> _toggleMute() async {
    final n = !_muted;
    await _room?.localParticipant?.setMicrophoneEnabled(!n);
    if (mounted) setState(() => _muted = n);
  }

  String get _timer => '${(_secs ~/ 60).toString().padLeft(2, '0')}:${(_secs % 60).toString().padLeft(2, '0')}';

  Widget _btn(IconData i, Color bg, VoidCallback f, String label, {Color fg = Colors.white}) => Column(children: [
        GestureDetector(
          onTap: f,
          child: Container(width: 68, height: 68, decoration: BoxDecoration(color: bg, shape: BoxShape.circle), child: Icon(i, color: fg, size: 30)),
        ),
        const SizedBox(height: 8),
        Text(label, style: GoogleFonts.cairo(fontSize: 12, color: Colors.white70)),
      ]);

  @override
  Widget build(BuildContext context) {
    final name = (widget.user['name'] ?? '').toString();
    final url = (widget.user['avatar_url'] ?? '').toString();
    final full = url.isEmpty ? null : (url.startsWith('http') ? url : '${AppConstants.baseUrl}$url');
    final ringingIn = widget.incoming && _state == 'ringing';
    final status = _state == 'active' ? _timer : (_state == 'connecting' ? 'جارٍ الاتصال بالصوت...' : (ringingIn ? 'مكالمة صوتية' : _note));
    return PopScope(
      canPop: _state == 'over',
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          body: Container(
            width: double.infinity,
            decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF3A241A), Color(0xFF1B120E)])),
            child: SafeArea(
              child: Column(children: [
                const SizedBox(height: 28),
                Text('مبدعون', style: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.w800, color: const Color(0xFFC47B4A), letterSpacing: 0.5)),
                const Spacer(flex: 2),
                SizedBox(
                  width: 300,
                  height: 300,
                  child: AnimatedBuilder(
                    animation: _pulse,
                    builder: (_, __) => Stack(alignment: Alignment.center, children: [
                      Container(
                        width: 260,
                        height: 260,
                        decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [(_state == 'active' ? const Color(0xFF3DDC84) : const Color(0xFFC47B4A)).withOpacity(0.38), Colors.transparent])),
                      ),
                      for (final k in [0.0, 0.33, 0.66])
                        Builder(builder: (_) {
                          final t = (_pulse.value + k) % 1.0;
                          final ringColor = _state == 'active' ? const Color(0xFF3DDC84) : const Color(0xFFC47B4A);
                          return Container(
                            width: 140 + 150 * t,
                            height: 140 + 150 * t,
                            decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: ringColor.withOpacity((1 - t) * 0.55), width: 2)),
                          );
                        }),
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: _state == 'active' ? const Color(0xFF3DDC84) : const Color(0xFFC47B4A), width: 3.5),
                          boxShadow: [BoxShadow(color: (_state == 'active' ? const Color(0xFF3DDC84) : const Color(0xFFC47B4A)).withOpacity(0.5), blurRadius: 36)],
                        ),
                        child: CircleAvatar(
                          radius: 62,
                          backgroundColor: const Color(0xFF4A3025),
                          backgroundImage: full != null ? NetworkImage(full) : null,
                          child: full == null ? Text(name.isEmpty ? '?' : name.characters.first, style: GoogleFonts.cairo(fontSize: 50, fontWeight: FontWeight.w900, color: const Color(0xFFE8B48F))) : null,
                        ),
                      ),
                    ]),
                  ),
                ),
                const SizedBox(height: 22),
                Text(name, style: GoogleFonts.cairo(fontSize: 26, fontWeight: FontWeight.w900, color: Colors.white)),
                const SizedBox(height: 6),
                Text(status, style: GoogleFonts.cairo(fontSize: 15, color: Colors.white60)),
                const Spacer(flex: 3),
                Padding(
                  padding: const EdgeInsets.only(bottom: 48),
                  child: _state == 'over'
                      ? const SizedBox(height: 90)
                      : ringingIn
                          ? Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                              _btn(Icons.call_end_rounded, const Color(0xFFE5484D), _decline, 'رفض'),
                              _btn(Icons.call_rounded, const Color(0xFF2E9E5B), _accept, 'ردّ'),
                            ])
                          : Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                              if (_state == 'active') _btn(_muted ? Icons.mic_off_rounded : Icons.mic_rounded, _muted ? Colors.white : Colors.white24, _toggleMute, _muted ? 'مكتوم' : 'كتم', fg: _muted ? const Color(0xFF1B120E) : Colors.white),
                              _btn(Icons.call_end_rounded, const Color(0xFFE5484D), _hangup, widget.incoming || _state == 'active' ? 'إنهاء' : 'إلغاء'),
                            ]),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
