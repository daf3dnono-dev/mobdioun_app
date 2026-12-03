import 'dart:async';
import 'dart:convert';
import 'dart:ui' show FontFeature;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_callkit_incoming/entities/entities.dart';
import 'package:flutter_callkit_incoming/flutter_callkit_incoming.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:livekit_client/livekit_client.dart' as lk;
import 'package:permission_handler/permission_handler.dart';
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
  bool _muted = false, _closing = false, _speaker = false, _dup = false, _connBusy = false;
  static final Set<int> _open = {};
  int _secs = 0;

  @override
  void initState() {
    super.initState();
    if (_open.contains(widget.callId)) {
      // شاشة ثانية لنفس المكالمة (إشعار + استطلاع): تُغلق فوراً دون المساس بالمكالمة
      _dup = true;
      _closing = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.of(context).pop();
      });
      return;
    }
    _open.add(widget.callId);
    _poll = Timer.periodic(const Duration(seconds: 2), (_) => _refresh());
    if (!widget.incoming) _note = 'جارٍ الاتصال...';
    if (widget.autoAccept) WidgetsBinding.instance.addPostFrameCallback((_) => _accept());
  }

  @override
  void dispose() {
    if (_dup) {
      _pulse.dispose();
      super.dispose();
      return;
    }
    _open.remove(widget.callId);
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
    if (_connBusy || _state == 'active' || _state == 'over') return;
    _connBusy = true;
    setState(() => _state = 'connecting');
    Object? lastErr;
    for (var attempt = 0; attempt < 2; attempt++) {
      lk.Room? room;
      try {
        room = lk.Room(
          roomOptions: const lk.RoomOptions(
            adaptiveStream: false,
            dynacast: false,
            defaultAudioCaptureOptions: lk.AudioCaptureOptions(echoCancellation: true, noiseSuppression: true, autoGainControl: true, highPassFilter: true),
            defaultAudioPublishOptions: lk.AudioPublishOptions(dtx: true, red: true, encoding: lk.AudioEncoding(maxBitrate: 32000)),
          ),
        );
        if (!kIsWeb) { try { await Permission.bluetoothConnect.request(); } catch (_) {} }
        await room.connect(c['url'].toString(), c['token'].toString()).timeout(const Duration(seconds: 15));
        if (!mounted || _state == 'over') {
          room.disconnect();
          _connBusy = false;
          return;
        }
        await room.localParticipant?.setMicrophoneEnabled(true).timeout(const Duration(seconds: 8));
        _room = room;
        room.addListener(() {
          if (mounted) setState(() {});
        });
        // السماعة الداخلية افتراضياً (كالمكالمات العادية) مع زر للسماعة الخارجية
        try {
          await lk.AudioManager.instance.setSpeakerOutputPreferred(false);
        } catch (_) {}
        _tick = Timer.periodic(const Duration(seconds: 1), (_) {
          if (mounted) setState(() => _secs++);
        });
        _connBusy = false;
        if (mounted) setState(() {
          _state = 'active';
          _speaker = false;
        });
        return;
      } catch (e) {
        lastErr = e;
        try {
          await room?.disconnect();
        } catch (_) {}
        if (attempt == 0) await Future.delayed(const Duration(milliseconds: 600));
      }
    }
    _connBusy = false;
    debugPrint('call connect failed: $lastErr');
    _finish('تعذّر الاتصال بالصوت');
  }

  String _routeId = 'earpiece';
  bool _camOn = false, _front = true;

  lk.VideoTrack? get _remoteVid {
    for (final p in _room?.remoteParticipants.values ?? <lk.RemoteParticipant>[]) {
      for (final pub in p.videoTrackPublications) {
        final t = pub.track;
        if (pub.subscribed && !pub.muted && !pub.isScreenShare && t is lk.VideoTrack) return t;
      }
    }
    return null;
  }

  lk.LocalVideoTrack? get _localVid {
    for (final pub in _room?.localParticipant?.videoTrackPublications ?? <lk.LocalTrackPublication<lk.LocalVideoTrack>>[]) {
      final t = pub.track;
      if (t != null && !pub.isScreenShare) return t;
    }
    return null;
  }

  Future<void> _toggleCam() async {
    final n = !_camOn;
    try {
      if (n && !kIsWeb) {
        final st = await Permission.camera.request();
        if (!st.isGranted) return;
      }
      await _room?.localParticipant?.setCameraEnabled(n, cameraCaptureOptions: lk.CameraCaptureOptions(cameraPosition: _front ? lk.CameraPosition.front : lk.CameraPosition.back));
      if (n) {
        // الفيديو يستخدم المكبّر افتراضياً (الجهاز أمام الوجه)
        if (_routeId == 'earpiece') {
          try { await lk.AudioManager.instance.setSpeakerOutputPreferred(true); } catch (_) {}
          _routeId = 'speaker';
          _speaker = true;
        }
      }
      if (mounted) setState(() => _camOn = n);
    } catch (e) {
      debugPrint('camera toggle failed: $e');
    }
  }

  Future<void> _flipCam() async {
    final t = _localVid;
    if (t == null) return;
    final n = !_front;
    try {
      await t.setCameraPosition(n ? lk.CameraPosition.front : lk.CameraPosition.back);
      if (mounted) setState(() => _front = n);
    } catch (e) {
      debugPrint('camera flip failed: $e');
    }
  }


  (String, IconData, String) _routeInfo(lk.MediaDevice d) {
    final k = '${d.deviceId} ${d.label}'.toLowerCase();
    if (k.contains('bluetooth')) return ('bluetooth', Icons.bluetooth_audio_rounded, 'بلوتوث');
    if (k.contains('wired') || k.contains('headset') || k.contains('headphone')) return ('wired', Icons.headphones_rounded, 'سماعة الرأس');
    if (k.contains('speaker')) return ('speaker', Icons.volume_up_rounded, 'مكبّر الصوت');
    return ('earpiece', Icons.phone_in_talk_rounded, 'سماعة الأذن');
  }

  Future<void> _pickRoute() async {
    List<lk.MediaDevice> devs = [];
    try {
      devs = await lk.Hardware.instance.audioOutputs();
    } catch (_) {}
    final opts = <String, (lk.MediaDevice?, IconData, String)>{};
    for (final d in devs) {
      final i = _routeInfo(d);
      opts.putIfAbsent(i.$1, () => (d, i.$2, i.$3));
    }
    opts.putIfAbsent('earpiece', () => (null, Icons.phone_in_talk_rounded, 'سماعة الأذن'));
    opts.putIfAbsent('speaker', () => (null, Icons.volume_up_rounded, 'مكبّر الصوت'));
    if (!mounted) return;
    final pick = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: const Color(0xFF1F1511),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (c) => Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const SizedBox(height: 12),
            Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 12),
            Text('مسار الصوت', style: GoogleFonts.cairo(fontSize: 16, fontWeight: FontWeight.w800, color: Colors.white)),
            for (final e in opts.entries)
              ListTile(
                leading: Icon(e.value.$2, color: _routeId == e.key ? const Color(0xFF3DDC84) : Colors.white70),
                title: Text(e.value.$3, style: GoogleFonts.cairo(color: Colors.white, fontWeight: FontWeight.w600)),
                trailing: _routeId == e.key ? const Icon(Icons.check_rounded, color: Color(0xFF3DDC84)) : null,
                onTap: () => Navigator.pop(c, e.key),
              ),
            const SizedBox(height: 8),
          ]),
        ),
      ),
    );
    if (pick == null) return;
    final o = opts[pick]!;
    try {
      if (pick == 'speaker' || pick == 'earpiece') {
        await lk.AudioManager.instance.setSpeakerOutputPreferred(pick == 'speaker');
      } else if (o.$1 != null) {
        await lk.Hardware.instance.selectAudioOutput(o.$1!);
      }
    } catch (_) {}
    if (mounted) setState(() { _routeId = pick; _speaker = pick == 'speaker'; });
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
    Future.delayed(Duration(milliseconds: msg.contains('تعذّر') ? 2600 : 1600), () {
      if (mounted) Navigator.of(context).pop();
    });
  }

  Future<void> _toggleMute() async {
    final n = !_muted;
    await _room?.localParticipant?.setMicrophoneEnabled(!n);
    if (mounted) setState(() => _muted = n);
  }

  String get _timer => '${(_secs ~/ 60).toString().padLeft(2, '0')}:${(_secs % 60).toString().padLeft(2, '0')}';

  Widget _ctl(IconData i, String label, VoidCallback f, {bool on = false, Color? bg, Color? fg, double size = 64}) {
    final b = bg ?? (on ? Colors.white : Colors.white.withValues(alpha: 0.12));
    final c = fg ?? (on ? const Color(0xFF1B120E) : Colors.white);
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Material(
        color: b,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: f,
          child: SizedBox(width: size, height: size, child: Icon(i, color: c, size: size * 0.44)),
        ),
      ),
      const SizedBox(height: 8),
      Text(label, style: GoogleFonts.cairo(fontSize: 12, color: Colors.white70, fontWeight: FontWeight.w600)),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final name = (widget.user['name'] ?? '').toString();
    final url = (widget.user['avatar_url'] ?? '').toString();
    final full = url.isEmpty ? null : (url.startsWith('http') ? url : '${AppConstants.baseUrl}$url');
    final rv = _remoteVid;
    final lv = _localVid;
    final ringingIn = widget.incoming && _state == 'ringing';
    final active = _state == 'active';
    final over = _state == 'over';
    final failed = over && _note.contains('تعذّر');
    final accent = active ? const Color(0xFF3DDC84) : (failed ? const Color(0xFFE5484D) : const Color(0xFFD99A66));
    final status = active ? _timer : (_state == 'connecting' ? 'جارٍ الاتصال بالصوت...' : (ringingIn ? 'مكالمة صوتية واردة' : (_note.isEmpty ? 'يرن...' : _note)));
    return PopScope(
      canPop: over,
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          body: Container(
            width: double.infinity,
            decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF2A1A13), Color(0xFF140D0A)])),
            child: Stack(children: [
              if (rv != null) Positioned.fill(child: lk.VideoTrackRenderer(rv, fit: lk.VideoViewFit.cover)),
              if (rv != null) Positioned.fill(child: Container(color: Colors.black.withValues(alpha: 0.25))),
              SafeArea(
              child: Column(children: [
                const SizedBox(height: 28),
                Text(name, style: GoogleFonts.cairo(fontSize: 26, fontWeight: FontWeight.w800, color: Colors.white)),
                const SizedBox(height: 2),
                Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.lock_outline_rounded, size: 14, color: Colors.white54),
                  const SizedBox(width: 5),
                  Text('مكالمة مشفّرة · مبدعون', style: GoogleFonts.cairo(fontSize: 12, color: Colors.white54)),
                ]),
                const SizedBox(height: 10),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: Row(key: ValueKey(status), mainAxisSize: MainAxisSize.min, children: [
                    if (_state == 'connecting') ...[
                      SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: accent)),
                      const SizedBox(width: 8),
                    ],
                    if (failed) ...[Icon(Icons.error_outline_rounded, size: 18, color: accent), const SizedBox(width: 6)],
                    Text(status, style: GoogleFonts.cairo(fontSize: 16, color: active || failed ? accent : Colors.white70, fontWeight: FontWeight.w700, fontFeatures: const [FontFeature.tabularFigures()])),
                  ]),
                ),
                if (failed)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text('تأكد من الإنترنت وحاول مرة أخرى', style: GoogleFonts.cairo(fontSize: 12, color: Colors.white38)),
                  ),
                Expanded(
                  child: rv != null ? const SizedBox.shrink() : Center(
                    child: AnimatedBuilder(
                      animation: _pulse,
                      builder: (_, __) => Stack(alignment: Alignment.center, children: [
                        if (!over)
                          for (final k in [0.0, 0.5])
                            Builder(builder: (_) {
                              final t = (_pulse.value + k) % 1.0;
                              final d = 230 + 70 * t;
                              return Container(
                                width: d,
                                height: d,
                                decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: accent.withValues(alpha: (1 - t) * (active ? 0.18 : 0.4)), width: 1.5)),
                              );
                            }),
                        CircleAvatar(
                          radius: 118,
                          backgroundColor: const Color(0xFF4A3025),
                          backgroundImage: full != null ? NetworkImage(full) : null,
                          child: full == null ? Text(name.isEmpty ? '?' : name.characters.first, style: GoogleFonts.cairo(fontSize: 90, fontWeight: FontWeight.w900, color: const Color(0xFFE8B48F))) : null,
                        ),
                      ]),
                    ),
                  ),
                ),
                if (!over)
                  Container(
                    margin: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                    padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 12),
                    decoration: BoxDecoration(color: const Color(0xFF1F1511), borderRadius: BorderRadius.circular(36), border: Border.all(color: Colors.white10)),
                    child: ringingIn
                        ? Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                            _ctl(Icons.call_end_rounded, 'رفض', _decline, bg: const Color(0xFFE5484D), fg: Colors.white, size: 76),
                            _ctl(Icons.call_rounded, 'ردّ', _accept, bg: const Color(0xFF2E9E5B), fg: Colors.white, size: 76),
                          ])
                        : Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                            _ctl(_routeId == 'bluetooth' ? Icons.bluetooth_audio_rounded : _routeId == 'wired' ? Icons.headphones_rounded : _speaker ? Icons.volume_up_rounded : Icons.phone_in_talk_rounded, _routeId == 'bluetooth' ? 'بلوتوث' : _routeId == 'wired' ? 'سماعة' : _speaker ? 'مكبّر' : 'الأذن', active ? _pickRoute : () {}, on: _speaker, size: 62),
                            _ctl(_camOn ? Icons.videocam_rounded : Icons.videocam_off_rounded, _camOn ? 'إيقاف' : 'كاميرا', active ? _toggleCam : () {}, on: _camOn, size: 62),
                            _ctl(_muted ? Icons.mic_off_rounded : Icons.mic_rounded, _muted ? 'مكتوم' : 'كتم', active ? _toggleMute : () {}, on: _muted, size: 62),
                            _ctl(Icons.call_end_rounded, 'إنهاء', _hangup, bg: const Color(0xFFE5484D), fg: Colors.white, size: 66),
                          ]),
                  )
                else
                  const SizedBox(height: 120),
              ]),
            ),
              if (_camOn && lv != null)
                Positioned(
                  top: 70,
                  left: 14,
                  child: SafeArea(
                    child: Container(
                      width: 110,
                      height: 150,
                      decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white24), color: Colors.black),
                      clipBehavior: Clip.antiAlias,
                      child: Stack(children: [
                        Positioned.fill(child: lk.VideoTrackRenderer(lv, mirrorMode: _front ? lk.VideoViewMirrorMode.mirror : lk.VideoViewMirrorMode.off, fit: lk.VideoViewFit.cover)),
                        Positioned(
                          bottom: 4,
                          right: 4,
                          child: InkWell(
                            onTap: _flipCam,
                            child: Container(padding: const EdgeInsets.all(6), decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle), child: const Icon(Icons.cameraswitch_rounded, size: 18, color: Colors.white)),
                          ),
                        ),
                      ]),
                    ),
                  ),
                ),
            ]),
          ),
        ),
      ),
    );
  }
}
