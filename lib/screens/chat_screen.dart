import '../widgets/text_link_card.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../services/community_service.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/auth_service.dart';
import '../services/message_service.dart';
import '../utils/app_colors.dart';
import 'user_profile_screen.dart';
import 'call_screen.dart';
import 'voice_rooms_screen.dart';
import '../widgets/report_sheet.dart';

class ChatScreen extends StatefulWidget {
  final int userId;
  final Map<String, dynamic>? user;
  const ChatScreen({super.key, required this.userId, this.user});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _controller = TextEditingController();
  final _scroll = ScrollController();
  final List<Map<String, dynamic>> _messages = [];
  Map<String, dynamic>? _other;
  int? _myId;
  bool _loading = true;
  bool _sending = false;
  Timer? _timer;
  bool _peerTyping = false;
  int _lastPing = 0;
  int _pollCount = 0;
  bool _polling = false;
  WebSocketChannel? _ws;
  StreamSubscription? _wsSub;
  Timer? _pingTimer;
  Timer? _wsRetry;
  Timer? _typingOff;
  bool _wsUp = false;
  int _wsFails = 0;
  DateTime _lastActivity = DateTime.now();
  static const _reactionEmojis = ['👍', '❤️', '😂', '😮', '😢', '🙏'];
  Map<String, dynamic>? _replyTo;
  bool? _peerOnline; // يتحدث لحظياً من WS (presence)
  XFile? _pendingImage;

  @override
  void initState() {
    super.initState();
    _other = widget.user;
    _init();
  }

  Future<void> _init() async {
    final me = await AuthService.getUser();
    _myId = me?['id'];
    await _load();
    _scheduleNext();
    _connectWs();
  }

  // polling تكيّفي: 1.5ث بنشاط، 5ث لما يهدأ، و10ث كشبكة أمان لما الاتصال اللحظي شغال
  void _scheduleNext() {
    _timer?.cancel();
    if (!mounted) return;
    final active = DateTime.now().difference(_lastActivity).inSeconds < 60;
    final ms = _wsUp ? 10000 : (active ? 1500 : 5000);
    _timer = Timer(Duration(milliseconds: ms), () async {
      await _poll();
      _scheduleNext();
    });
  }

  Future<void> _connectWs() async {
    if (!mounted) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('access_token');
      if (token == null || !mounted) return;
      final base = AppConstants.apiUrl.replaceFirst('https://', 'wss://').replaceFirst('http://', 'ws://');
      final ch = WebSocketChannel.connect(Uri.parse('$base/messages/ws?token=${Uri.encodeComponent(token)}'));
      await ch.ready.timeout(const Duration(seconds: 10));
      if (!mounted) {
        ch.sink.close();
        return;
      }
      _ws = ch;
      _wsUp = true;
      _wsFails = 0;
      _wsSub = ch.stream.listen(_onWs, onDone: _wsDown, onError: (_) => _wsDown());
      _pingTimer?.cancel();
      _pingTimer = Timer.periodic(const Duration(seconds: 25), (_) {
        try {
          _ws?.sink.add('ping');
        } catch (_) {}
      });
      _poll(forceFull: true); // لحاق بأي شيء فات أثناء انقطاع الاتصال
      _scheduleNext();
    } catch (_) {
      _wsDown();
    }
  }

  void _wsDown() {
    _wsUp = false;
    _pingTimer?.cancel();
    _wsSub?.cancel();
    try {
      _ws?.sink.close();
    } catch (_) {}
    _ws = null;
    if (!mounted) return;
    _scheduleNext();
    _wsFails++;
    final secs = (2 << (_wsFails > 4 ? 4 : _wsFails)).clamp(2, 30);
    _wsRetry?.cancel();
    _wsRetry = Timer(Duration(seconds: secs), _connectWs);
  }

  void _onWs(dynamic raw) {
    if (!mounted || raw == 'pong') return;
    try {
      final e = jsonDecode(raw as String);
      if (e['frm'] != widget.userId) return;
      final t = e['t'];
      if (t == 'dm') {
        _lastActivity = DateTime.now();
        _poll();
      } else if (t == 'sync') {
        _poll(forceFull: true);
      } else if (t == 'presence') {
        final on = e['on'] == true;
        _peerOnline = on;
        _other?['last_seen'] = DateTime.now().toUtc().toIso8601String();
        setState(() {});
      } else if (t == 'typing') {
        _setTyping();
      }
    } catch (_) {}
  }

  void _setTyping() {
    _lastActivity = DateTime.now();
    if (!_peerTyping) setState(() => _peerTyping = true);
    _typingOff?.cancel();
    _typingOff = Timer(const Duration(seconds: 4), () {
      if (mounted && _peerTyping) setState(() => _peerTyping = false);
    });
  }

  Future<void> _load() async {
    final data = await MessageService.thread(widget.userId);
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (data != null) {
        _other = Map<String, dynamic>.from(data['user']);
        _messages
          ..clear()
          ..addAll(List<Map<String, dynamic>>.from(data['messages']));
      }
    });
    _toBottom();
  }

  Future<void> _poll({bool forceFull = false}) async {
    if (!mounted || _messages.isEmpty && _loading) return;
    if (_polling) {
      if (forceFull) _pollCount = 4; // الدور الجاي full
      return;
    }
    _polling = true;
    try {
      _pollCount++;
      final full = forceFull || _pollCount % 5 == 0;
      final real = _messages.where((m) => m['pending'] != true).toList();
      final last = full || real.isEmpty ? null : real.last['id'] as int;
      final data = await MessageService.thread(widget.userId, afterId: last);
      if (!mounted || data == null) return;
      final fresh = List<Map<String, dynamic>>.from(data['messages']);
      final typing = data['peer_typing'] == true;
      final byId = {for (final m in fresh) m['id']: m};
      final ids = _messages.map((m) => m['id']).toSet();
      final add = fresh.where((m) => !ids.contains(m['id'])).toList();
      var changed = false;
      final ls = data['user']?['last_seen'];
      if (_other != null && ls != _other!['last_seen']) {
        _other!['last_seen'] = ls;
        changed = true;
      }
      if (full) {
        // تحديث الرسائل الموجودة (قراءة/ردود فعل/تعديل/حذف)
        for (final m in _messages) {
          final f = byId[m['id']];
          if (f != null) {
            for (final k in const ['reactions', 'read', 'content', 'edited', 'deleted', 'image_url', 'reply']) {
              if (m[k] != f[k]) {
                m[k] = f[k];
                changed = true;
              }
            }
          }
        }
      }
      // الرسائل الجديدة تُضاف دائماً (كان الـ poll الكامل يتجاهلها فتضيع للأبد)
      if (add.isNotEmpty) {
        _lastActivity = DateTime.now();
        _messages.addAll(add);
        _messages.sort((a, b) => (a['id'] as int).compareTo(b['id'] as int));
        changed = true;
      }
      if (typing && !_peerTyping) {
        _setTyping();
      }
      if (changed && mounted) {
        setState(() {});
        if (add.isNotEmpty) _toBottom();
      }
    } finally {
      _polling = false;
    }
  }

  void _typingPing() {
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now - _lastPing < 2500) return;
    _lastPing = now;
    _lastActivity = DateTime.now();
    MessageService.typingPing(widget.userId);
  }

  Future<void> _toggleReaction(Map<String, dynamic> m, String emoji) async {
    final list = List<Map<String, dynamic>>.from(m['reactions'] ?? const []);
    final idx = list.indexWhere((r) => r['user_id'] == _myId);
    final same = idx >= 0 && list[idx]['emoji'] == emoji;
    final ok = same ? await MessageService.unreact(m['id']) : await MessageService.react(m['id'], emoji);
    if (!ok || !mounted) return;
    setState(() {
      if (idx >= 0) list.removeAt(idx);
      if (!same) list.add({'emoji': emoji, 'user_id': _myId});
      m['reactions'] = list;
    });
  }

  Widget _reactionPill(Map<String, dynamic> m) {
    final list = List<Map<String, dynamic>>.from(m['reactions'] ?? const []);
    if (list.isEmpty) return const SizedBox.shrink();
    final order = <String>[];
    final counts = <String, int>{};
    for (final r in list) {
      final e = r['emoji'].toString();
      if (!counts.containsKey(e)) order.add(e);
      counts[e] = (counts[e] ?? 0) + 1;
    }
    final label = order.map((e) => counts[e]! > 1 ? '$e ${counts[e]}' : e).join('  ');
    return Container(
      margin: const EdgeInsets.only(top: 2),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.darkBeige.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(label, style: const TextStyle(fontSize: 13)),
    );
  }

  void _toBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
      }
    });
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if ((text.isEmpty && _pendingImage == null) || _sending) return;
    setState(() => _sending = true);
    String? url;
    if (_pendingImage != null) {
      url = await MessageService.uploadImage(_pendingImage!);
      if (url == null) {
        if (mounted) {
          setState(() => _sending = false);
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذّر رفع الصورة')));
        }
        return;
      }
    }
    // إرسال متفائل: الرسالة تظهر فوراً وتفرغ خانة الكتابة وشريط الرد
    final replied = _replyTo;
    final tempId = (1 << 40) + DateTime.now().microsecondsSinceEpoch % 1000000;
    final temp = <String, dynamic>{
      'id': tempId,
      'pending': true,
      'sender_id': _myId,
      'content': text,
      'image_url': url,
      'deleted': false,
      'edited': false,
      'read': false,
      'reactions': [],
      'created_at': DateTime.now().toUtc().toIso8601String(),
      if (replied != null)
        'reply': {'id': replied['id'], 'sender_id': replied['sender_id'], 'deleted': false,
          'content': (replied['content'] ?? '').toString().isNotEmpty ? replied['content'] : '📷 صورة'},
    };
    final pendingImg = _pendingImage;
    _controller.clear();
    setState(() {
      _replyTo = null;
      _pendingImage = null;
      _sending = false;
      _messages.add(temp);
    });
    _toBottom();
    final r = await MessageService.send(widget.userId, text, replyToId: replied?['id'], imageUrl: url);
    if (!mounted) return;
    _messages.removeWhere((m) => m['id'] == tempId);
    if (r['success'] == true) {
      _lastActivity = DateTime.now();
      final real = Map<String, dynamic>.from(r['message_obj']);
      if (!_messages.any((m) => m['id'] == real['id'])) _messages.add(real);
      _messages.sort((a, b) => (a['id'] as int).compareTo(b['id'] as int));
      setState(() => _sending = false);
      _toBottom();
    } else {
      // فشل: رجّع النص وشريط الرد
      setState(() {
        _sending = false;
        _controller.text = text;
        _replyTo = replied;
        _pendingImage = pendingImg;
      });
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(r['message'] ?? 'تعذّر الإرسال')));
    }
  }

  Future<void> _pickImage() async {
    final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1600, imageQuality: 85);
    if (x != null && mounted) setState(() => _pendingImage = x);
  }

  void _messageMenu(Map<String, dynamic> m, bool mine) {
    if (m['deleted'] == true) return;
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.paperWhite,
      builder: (c) => Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: _reactionEmojis.map((e) {
                  final mine0 = (m['reactions'] as List? ?? const [])
                      .any((r) => r['user_id'] == _myId && r['emoji'] == e);
                  return InkWell(
                    onTap: () {
                      Navigator.pop(c);
                      _toggleReaction(m, e);
                    },
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: mine0 ? AppColors.darkBeige.withValues(alpha: 0.5) : Colors.transparent,
                      ),
                      child: Text(e, style: const TextStyle(fontSize: 24)),
                    ),
                  );
                }).toList(),
              ),
            ),
            ListTile(
              leading: Icon(Icons.reply, color: AppColors.darkBrown),
              title: Text('رد', style: GoogleFonts.cairo()),
              onTap: () {
                Navigator.pop(c);
                setState(() => _replyTo = m);
              },
            ),
            if ((m['content'] ?? '').toString().isNotEmpty)
              ListTile(
                leading: Icon(Icons.copy, color: AppColors.darkBrown),
                title: Text('نسخ', style: GoogleFonts.cairo()),
                onTap: () {
                  Navigator.pop(c);
                  Clipboard.setData(ClipboardData(text: m['content']));
                },
              ),
            if (mine && (m['content'] ?? '').toString().isNotEmpty && !(m['content'] ?? '').toString().startsWith('[['))
              ListTile(
                leading: Icon(Icons.edit_outlined, color: AppColors.darkBrown),
                title: Text('تعديل', style: GoogleFonts.cairo()),
                onTap: () {
                  Navigator.pop(c);
                  _editMessage(m);
                },
              ),
            if (mine)
              ListTile(
                leading: Icon(Icons.delete_outline, color: AppColors.error),
                title: Text('حذف الرسالة', style: GoogleFonts.cairo(color: AppColors.error)),
                onTap: () async {
                  Navigator.pop(c);
                  if (await MessageService.deleteMessage(m['id'])) {
                    if (mounted) setState(() { m['deleted'] = true; m['content'] = ''; m['image_url'] = null; });
                  }
                },
              )
            else
              ListTile(
                leading: Icon(Icons.flag_outlined, color: AppColors.error),
                title: Text('إبلاغ عن الرسالة', style: GoogleFonts.cairo(color: AppColors.error)),
                onTap: () {
                  Navigator.pop(c);
                  ReportSheet.show(context, targetType: 'message', targetId: m['id'], what: 'الرسالة');
                },
              ),
          ]),
        ),
      ),
    );
  }

  void _editMessage(Map<String, dynamic> m) {
    final ctrl = TextEditingController(text: (m['content'] ?? '').toString());
    showDialog(
      context: context,
      builder: (c) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: AppColors.paperWhite,
          title: Text('تعديل الرسالة', style: GoogleFonts.cairo(fontWeight: FontWeight.bold, color: AppColors.darkBrown)),
          content: TextField(
            controller: ctrl,
            maxLines: null,
            autofocus: true,
            maxLength: 2000,
            style: GoogleFonts.cairo(color: AppColors.darkBrown),
            decoration: InputDecoration(border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c), child: Text('إلغاء', style: GoogleFonts.cairo(color: AppColors.mediumBrown))),
            TextButton(
              onPressed: () async {
                final t = ctrl.text.trim();
                if (t.isEmpty) return;
                Navigator.pop(c);
                if (await MessageService.editMessage(m['id'], t)) {
                  if (mounted) setState(() { m['content'] = t; m['edited'] = true; });
                }
              },
              child: Text('حفظ', style: GoogleFonts.cairo(color: AppColors.copper, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pingTimer?.cancel();
    _wsRetry?.cancel();
    _typingOff?.cancel();
    _wsSub?.cancel();
    try {
      _ws?.sink.close();
    } catch (_) {}
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  String _time(String? iso) {
    if (iso == null) return '';
    final d = DateTime.tryParse(iso)?.toLocal();
    if (d == null) return '';
    return '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  }

  String? _seenText() {
    final raw = _other?['last_seen'];
    if (raw == null) return null;
    final t = DateTime.tryParse(raw.toString())?.toLocal();
    if (t == null) return null;
    final d = DateTime.now().difference(t);
    if (_peerOnline == false) {
      if (d.inSeconds < 60) return 'آخر ظهور الآن';
    } else if (_peerOnline == true ? d.inSeconds < 120 : d.inSeconds < 75) {
      return 'متصل الآن';
    }
    if (d.inMinutes < 60) return 'آخر ظهور قبل ${d.inMinutes} دقيقة';
    if (d.inHours < 24) return 'آخر ظهور قبل ${d.inHours} ساعة';
    if (d.inDays < 7) return 'آخر ظهور قبل ${d.inDays} يوم';
    return null;
  }

  Widget _callCard(String content, bool mine) {
    final mt = RegExp(r'\[\[call:([a-z]+)(?::(\d+))?\]\]').firstMatch(content)!;
    final kind = mt.group(1)!;
    final secs = int.tryParse(mt.group(2) ?? '') ?? 0;
    String title;
    IconData icon;
    Color col;
    if (kind == 'missed') {
      title = mine ? 'لم يردّ' : 'مكالمة فائتة';
      icon = mine ? Icons.call_made_rounded : Icons.call_missed_rounded;
      col = mine ? (mine ? AppColors.lightBeige : AppColors.darkBrown) : const Color(0xFFE5484D);
    } else if (kind == 'declined') {
      title = mine ? 'رفض المكالمة' : 'رفضتَ المكالمة';
      icon = Icons.call_end_rounded;
      col = mine ? AppColors.lightBeige : const Color(0xFFE5484D);
    } else {
      final t = '${(secs ~/ 60).toString().padLeft(2, '0')}:${(secs % 60).toString().padLeft(2, '0')}';
      title = (mine ? 'مكالمة صادرة' : 'مكالمة واردة') + ' • $t';
      icon = mine ? Icons.call_made_rounded : Icons.call_received_rounded;
      col = mine ? AppColors.lightBeige : AppColors.darkBrown;
    }
    final fg = mine ? AppColors.lightBeige : AppColors.darkBrown;
    return GestureDetector(
      onTap: () async {
        final err = await CallWatcher.dial(context, widget.userId);
        if (err != null && mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
      },
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(color: col.withValues(alpha: 0.15), shape: BoxShape.circle),
          child: Icon(icon, size: 19, color: col),
        ),
        const SizedBox(width: 10),
        Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Text(title, style: GoogleFonts.cairo(fontSize: 13.5, fontWeight: FontWeight.w800, color: kind == 'missed' && !mine ? col : fg)),
          Text('اضغط للاتصال مجدداً', style: GoogleFonts.cairo(fontSize: 10.5, color: fg.withValues(alpha: 0.6))),
        ]),
      ]),
    );
  }

  Widget _roomCard(String content) {
    final id = int.parse(RegExp(r'\[\[room:(\d+)\]\]').firstMatch(content)!.group(1)!);
    final title = content.replaceAll(RegExp(r'\s*\[\[room:\d+\]\]'), '').replaceFirst('🎙️ دعوة إلى غرفة صوتية:', '').trim();
    return GestureDetector(
      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => VoiceRoomScreen(roomId: id))),
      child: Container(
        width: 230,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Color(0xFF1B120E), Color(0xFF3A241A)], begin: Alignment.topRight, end: Alignment.bottomLeft),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.mic, color: Color(0xFFC47B4A), size: 18),
            const SizedBox(width: 6),
            Text('دعوة إلى غرفة صوتية', style: GoogleFonts.cairo(fontSize: 12, color: const Color(0xFFC47B4A), fontWeight: FontWeight.w700)),
          ]),
          const SizedBox(height: 6),
          Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: GoogleFonts.cairo(fontSize: 15, color: Colors.white, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(color: const Color(0xFFC47B4A), borderRadius: BorderRadius.circular(10)),
            child: Center(child: Text('انضم الآن', style: GoogleFonts.cairo(fontSize: 13, color: Colors.white, fontWeight: FontWeight.w700))),
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final name = (_other?['full_name'] ?? _other?['username'] ?? '').toString();
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.paperWhite,
        appBar: AppBar(
          backgroundColor: AppColors.paperWhite,
          elevation: 0,
          iconTheme: IconThemeData(color: AppColors.darkBrown),
          actions: [
            IconButton(
              tooltip: 'مكالمة صوتية',
              icon: Icon(Icons.call_outlined, color: AppColors.darkBrown),
              onPressed: () async {
                final err = await CallWatcher.dial(context, widget.userId);
                if (err != null && mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
              },
            ),
            PopupMenuButton<String>(
              icon: Icon(Icons.more_vert, color: AppColors.darkBrown),
              onSelected: (v) {
                if (v == 'block') {
                  CommunityService.toggleBlock(widget.userId).then((r) {
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم تحديث الحظر')));
                  });
                } else if (v == 'report') {
                  ReportSheet.show(context,
                      targetType: 'user',
                      targetId: widget.userId,
                      what: 'المستخدم');
                }
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'report',
                  child: Row(children: [
                    Icon(Icons.flag_outlined, color: AppColors.error, size: 18),
                    const SizedBox(width: 8),
                    Text('إبلاغ عن المستخدم',
                        style: GoogleFonts.cairo(color: AppColors.error)),
                  ]),
                ),
                PopupMenuItem(
                  value: 'block',
                  child: Row(children: [
                    Icon(Icons.block, color: AppColors.error, size: 18),
                    const SizedBox(width: 8),
                    Text('حظر المستخدم', style: GoogleFonts.cairo(color: AppColors.error)),
                  ]),
                ),
              ],
            ),
          ],
          titleSpacing: 0,
          title: InkWell(
            onTap: _other == null
                ? null
                : () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => UserProfileScreen(
                            userId: widget.userId, initialUser: Map<String, dynamic>.from(_other!)))),
            child: Row(children: [
              Stack(children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: AppColors.darkBrown,
                backgroundImage: ((_other?['avatar_url'] ?? '').toString().isNotEmpty)
                    ? NetworkImage(_other!['avatar_url'])
                    : null,
                child: ((_other?['avatar_url'] ?? '').toString().isEmpty)
                    ? Text(name.isNotEmpty ? name[0] : '?', style: TextStyle(color: AppColors.lightBeige))
                    : null,
              ),
              if (_seenText() == 'متصل الآن')
                Positioned(
                  bottom: 0, left: 0,
                  child: Container(
                    width: 11, height: 11,
                    decoration: BoxDecoration(
                      color: Colors.green,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.paperWhite, width: 1.5),
                    ),
                  ),
                ),
              ]),
              const SizedBox(width: 10),
              Flexible(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(name,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.cairo(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.darkBrown)),
                  if ((_other?['username'] ?? '').toString().isNotEmpty)
                    Text('@${_other!['username']}',
                        textDirection: TextDirection.ltr,
                        style: GoogleFonts.cairo(fontSize: 11, color: AppColors.mediumBrown)),
                  if (_peerTyping)
                    Text('يكتب الآن...', style: GoogleFonts.cairo(fontSize: 11, color: AppColors.copper, fontWeight: FontWeight.bold))
                  else if (_seenText() != null)
                    Text(_seenText()!, style: GoogleFonts.cairo(fontSize: 10.5, color: AppColors.copper)),
                ]),
              ),
            ]),
          ),
        ),
        body: Column(
          children: [
            Expanded(
              child: _loading
                  ? Center(
                      child: CircularProgressIndicator(color: AppColors.copper))
                  : _messages.isEmpty
                      ? Center(
                          child: Text('ابدأ المحادثة بكلمة طيبة',
                              style: GoogleFonts.cairo(
                                  color: AppColors.mediumBrown)))
                      : ListView.builder(
                          controller: _scroll,
                          padding: const EdgeInsets.all(16),
                          itemCount: _messages.length,
                          itemBuilder: (_, i) {
                            final m = _messages[i];
                            final mine = m['sender_id'] == _myId;
                            return _SwipeReply(
                              enabled: m['deleted'] != true && m['pending'] != true,
                              leftAligned: !mine,
                              onReply: () => setState(() => _replyTo = m),
                              child: Align(
                              alignment: mine
                                  ? Alignment.centerRight
                                  : Alignment.centerLeft,
                              child: Column(
                                crossAxisAlignment: mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                GestureDetector(
                                onLongPress: m['pending'] == true ? null : () => _messageMenu(m, mine),
                                child: Container(
                                  margin:
                                      const EdgeInsets.symmetric(vertical: 4),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14, vertical: 10),
                                  constraints: BoxConstraints(
                                      maxWidth:
                                          MediaQuery.of(context).size.width *
                                              0.75),
                                  decoration: BoxDecoration(
                                    color: mine
                                        ? AppColors.darkBrown
                                        : AppColors.cream,
                                    borderRadius: BorderRadius.only(
                                      topRight: const Radius.circular(18),
                                      topLeft: const Radius.circular(18),
                                      bottomRight: Radius.circular(mine ? 4 : 18),
                                      bottomLeft: Radius.circular(mine ? 18 : 4),
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      if (m['reply'] != null)
                                        Container(
                                          margin: const EdgeInsets.only(bottom: 6),
                                          padding: const EdgeInsets.all(6),
                                          decoration: BoxDecoration(
                                            color: Colors.black.withValues(alpha: 0.12),
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: Text(
                                              m['reply']['deleted'] == true ? 'رسالة محذوفة' : (m['reply']['content'] ?? '').toString(),
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: GoogleFonts.cairo(
                                                  fontSize: 12,
                                                  color: (mine ? AppColors.lightBeige : AppColors.darkBrown).withValues(alpha: 0.8))),
                                        ),
                                      if ((m['image_url'] ?? '').toString().isNotEmpty)
                                        Padding(
                                          padding: const EdgeInsets.only(bottom: 6),
                                          child: GestureDetector(
                                            onTap: () => showDialog(
                                                context: context,
                                                builder: (_) => Dialog(
                                                    backgroundColor: Colors.black,
                                                    insetPadding: EdgeInsets.zero,
                                                    child: InteractiveViewer(child: Image.network(m['image_url'])))),
                                            child: ClipRRect(
                                              borderRadius: BorderRadius.circular(12),
                                              child: Image.network(m['image_url'], width: 220, fit: BoxFit.cover,
                                                  errorBuilder: (_, __, ___) => const Icon(Icons.broken_image)),
                                            ),
                                          ),
                                        ),
                                      if (m['deleted'] == true)
                                        Text('🚫 تم حذف هذه الرسالة',
                                            style: GoogleFonts.cairo(
                                                fontSize: 13,
                                                fontStyle: FontStyle.italic,
                                                color: (mine ? AppColors.lightBeige : AppColors.mediumBrown).withValues(alpha: 0.7)))
                                      else if (RegExp(r'\[\[call:([a-z]+)(?::(\d+))?\]\]').hasMatch((m['content'] ?? '').toString()))
                                        _callCard(m['content'].toString(), mine)
                                      else if (RegExp(r'\[\[room:(\d+)\]\]').hasMatch((m['content'] ?? '').toString()))
                                        _roomCard(m['content'].toString())
                                      else if ((m['content'] ?? '').toString().isNotEmpty)
                                      Text(m['content'] ?? '',
                                          style: GoogleFonts.cairo(
                                              fontSize: 14,
                                              height: 1.5,
                                              color: mine
                                                  ? AppColors.lightBeige
                                                  : AppColors.darkBrown)),
                                      if (m['deleted'] != true && TextLinkCard.idIn(m['content']) != null)
                                        TextLinkCard(key: ValueKey('tl${m['id']}'), textId: TextLinkCard.idIn(m['content'])!),
                                      const SizedBox(height: 2),
                                      Row(mainAxisSize: MainAxisSize.min, children: [
                                        if (m['edited'] == true && m['deleted'] != true)
                                          Padding(
                                            padding: const EdgeInsets.only(left: 4),
                                            child: Text('معدّل',
                                                style: GoogleFonts.cairo(
                                                    fontSize: 10,
                                                    fontStyle: FontStyle.italic,
                                                    color: (mine ? AppColors.lightBeige : AppColors.mediumBrown).withValues(alpha: 0.7))),
                                          ),
                                        Text(_time(m['created_at']),
                                            style: GoogleFonts.cairo(
                                                fontSize: 10,
                                                color: (mine
                                                        ? AppColors.lightBeige
                                                        : AppColors.mediumBrown)
                                                    .withValues(alpha: 0.7))),
                                        if (mine) ...[
                                          const SizedBox(width: 4),
                                          Icon(m['read'] == true ? Icons.done_all : Icons.done,
                                              size: 13,
                                              color: m['read'] == true
                                                  ? AppColors.darkBeige
                                                  : AppColors.lightBeige.withValues(alpha: 0.6)),
                                        ],
                                      ]),
                                    ],
                                  ),
                                ),
                              ),
                              _reactionPill(m),
                              ],
                              ),
                            ),
                          );
                          },
                        ),
            ),
            if (_replyTo != null)
              Container(
                color: AppColors.cream,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                child: Row(children: [
                  Icon(Icons.reply, size: 16, color: AppColors.copper),
                  const SizedBox(width: 8),
                  Expanded(
                      child: Text((_replyTo!['content'] ?? '').toString().isNotEmpty ? _replyTo!['content'] : '📷 صورة',
                          maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.cairo(fontSize: 12, color: AppColors.mediumBrown))),
                  InkWell(onTap: () => setState(() => _replyTo = null), child: Icon(Icons.close, size: 18, color: AppColors.mediumBrown)),
                ]),
              ),
            if (_pendingImage != null)
              Container(
                color: AppColors.cream,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                child: Row(children: [
                  ClipRRect(borderRadius: BorderRadius.circular(8), child: (kIsWeb ? Image.network(_pendingImage!.path, width: 48, height: 48, fit: BoxFit.cover) : Image.file(File(_pendingImage!.path), width: 48, height: 48, fit: BoxFit.cover))),
                  const SizedBox(width: 10),
                  Expanded(child: Text('صورة مرفقة', style: GoogleFonts.cairo(fontSize: 12, color: AppColors.mediumBrown))),
                  InkWell(onTap: () => setState(() => _pendingImage = null), child: Icon(Icons.close, size: 18, color: AppColors.mediumBrown)),
                ]),
              ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: _sending ? null : _pickImage,
                      icon: Icon(Icons.image_outlined, color: AppColors.darkBrown),
                    ),
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        onChanged: (_) => _typingPing(),
                        minLines: 1,
                        maxLines: 4,
                        maxLength: 2000,
                        style: GoogleFonts.cairo(fontSize: 14),
                        decoration: InputDecoration(
                          counterText: '',
                          hintText: 'اكتب رسالة...',
                          hintStyle:
                              GoogleFonts.cairo(color: AppColors.mediumBrown),
                          filled: true,
                          fillColor: AppColors.cream,
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 10),
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(24),
                              borderSide: BorderSide.none),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: _send,
                      borderRadius: BorderRadius.circular(24),
                      child: Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                            color: AppColors.darkBrown, shape: BoxShape.circle),
                        child: _sending
                            ? Padding(
                                padding: EdgeInsets.all(13),
                                child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.lightBeige))
                            : Transform.flip(
                                flipX: true,
                                child: Icon(Icons.send, color: AppColors.lightBeige, size: 20)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}


class _SwipeReply extends StatefulWidget {
  final Widget child;
  final VoidCallback onReply;
  final bool enabled;
  // الرسايل الواصلة ملزوقة في الطرف الشمال: السحب لليسار من حافة الشاشة
  // بيتخطبو متصفح التلفون (رجوع)، عشان كده بنسحبها لليمين بدل اليسار.
  final bool leftAligned;
  const _SwipeReply({required this.child, required this.onReply, this.enabled = true, this.leftAligned = false});

  @override
  State<_SwipeReply> createState() => _SwipeReplyState();
}

class _SwipeReplyState extends State<_SwipeReply> {
  double _dx = 0;

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return widget.child;
    final la = widget.leftAligned;
    final mag = _dx.abs();
    return GestureDetector(
      onHorizontalDragUpdate: (d) {
        final v = la
            ? (_dx + d.delta.dx).clamp(0.0, 80.0)
            : (_dx + d.delta.dx).clamp(-80.0, 0.0);
        if (v != _dx) setState(() => _dx = v);
      },
      onHorizontalDragEnd: (_) {
        if (_dx.abs() >= 55) widget.onReply();
        setState(() => _dx = 0);
      },
      child: Stack(
        children: [
          if (mag > 8)
            Positioned.fill(
              child: Align(
                alignment: la ? Alignment.centerRight : Alignment.centerLeft,
                child: Padding(
                  padding: EdgeInsets.only(left: la ? 0 : 16, right: la ? 16 : 0),
                  child: Icon(Icons.reply, size: 20 + (mag / 10).clamp(0, 6), color: AppColors.copper),
                ),
              ),
            ),
          Transform.translate(offset: Offset(_dx, 0), child: widget.child),
        ],
      ),
    );
  }
}
