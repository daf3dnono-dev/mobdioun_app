import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/auth_service.dart';
import '../services/message_service.dart';
import '../utils/app_colors.dart';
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
    _timer = Timer.periodic(const Duration(seconds: 4), (_) => _poll());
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

  Future<void> _poll() async {
    if (!mounted || _messages.isEmpty && _loading) return;
    final last = _messages.isEmpty ? null : _messages.last['id'] as int;
    final data = await MessageService.thread(widget.userId, afterId: last);
    if (!mounted || data == null) return;
    final fresh = List<Map<String, dynamic>>.from(data['messages']);
    final ids = _messages.map((m) => m['id']).toSet();
    final add = fresh.where((m) => !ids.contains(m['id'])).toList();
    if (add.isNotEmpty) {
      setState(() => _messages.addAll(add));
      _toBottom();
    }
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
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    final r = await MessageService.send(widget.userId, text);
    if (!mounted) return;
    setState(() => _sending = false);
    if (r['success'] == true) {
      _controller.clear();
      setState(
          () => _messages.add(Map<String, dynamic>.from(r['message_obj'])));
      _toBottom();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(r['message'] ?? 'تعذّر الإرسال')));
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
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
            PopupMenuButton<String>(
              icon: Icon(Icons.more_vert, color: AppColors.darkBrown),
              onSelected: (v) {
                if (v == 'report') {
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
          title: Text(name,
              style: GoogleFonts.amiri(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: AppColors.darkBrown)),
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
                            return Align(
                              alignment: mine
                                  ? Alignment.centerRight
                                  : Alignment.centerLeft,
                              child: GestureDetector(
                                onLongPress: mine
                                    ? null
                                    : () => ReportSheet.show(context,
                                        targetType: 'message',
                                        targetId: m['id'],
                                        what: 'الرسالة'),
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
                                    borderRadius: BorderRadius.circular(18),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(m['content'] ?? '',
                                          style: GoogleFonts.cairo(
                                              fontSize: 14,
                                              height: 1.5,
                                              color: mine
                                                  ? AppColors.lightBeige
                                                  : AppColors.darkBrown)),
                                      const SizedBox(height: 2),
                                      Text(_time(m['created_at']),
                                          style: GoogleFonts.cairo(
                                              fontSize: 10,
                                              color: (mine
                                                      ? AppColors.lightBeige
                                                      : AppColors.mediumBrown)
                                                  .withValues(alpha: 0.7))),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _controller,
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
                            : Icon(Icons.send,
                                color: AppColors.lightBeige, size: 20),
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
