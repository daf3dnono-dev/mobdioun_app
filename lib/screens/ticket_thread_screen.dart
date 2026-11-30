import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/app_colors.dart';

/// محادثة تذكرة الدعم: العضو والإدارة يتبادلان الرسائل حتى تُغلق التذكرة.
class TicketThreadScreen extends StatefulWidget {
  final int ticketId;
  final bool isAdmin;
  const TicketThreadScreen({super.key, required this.ticketId, this.isAdmin = false});

  @override
  State<TicketThreadScreen> createState() => _TicketThreadScreenState();
}

class _TicketThreadScreenState extends State<TicketThreadScreen> {
  Map<String, dynamic>? _t;
  bool _loading = true, _sending = false;
  final _c = TextEditingController();
  final _scroll = ScrollController();
  Timer? _timer;
  int _lastCount = 0;

  @override
  void initState() {
    super.initState();
    _load();
    _timer = Timer.periodic(const Duration(seconds: 8), (_) => _load(silent: true));
  }

  @override
  void dispose() {
    _timer?.cancel();
    _c.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<Map<String, String>> _h() async {
    final p = await SharedPreferences.getInstance();
    return {'Authorization': 'Bearer ${p.getString('access_token')}', 'Content-Type': 'application/json'};
  }

  Future<void> _load({bool silent = false}) async {
    try {
      final r = await http.get(Uri.parse('${AppConstants.apiUrl}/tickets/${widget.ticketId}'), headers: await _h()).timeout(const Duration(seconds: 10));
      if (r.statusCode == 200 && mounted) {
        final d = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
        final n = (d['messages'] as List).length;
        setState(() {
          _t = d;
          _loading = false;
        });
        if (n != _lastCount) {
          _lastCount = n;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (_scroll.hasClients) _scroll.jumpTo(_scroll.position.maxScrollExtent);
          });
        }
      } else if (mounted && !silent) {
        setState(() => _loading = false);
      }
    } catch (_) {
      if (mounted && !silent) setState(() => _loading = false);
    }
  }

  Future<void> _send() async {
    final text = _c.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      final r = await http.post(Uri.parse('${AppConstants.apiUrl}/tickets/${widget.ticketId}/reply'),
          headers: await _h(), body: jsonEncode({'content': text})).timeout(const Duration(seconds: 12));
      if (r.statusCode < 300) {
        _c.clear();
        await _load();
      } else if (mounted) {
        final d = jsonDecode(utf8.decode(r.bodyBytes));
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text((d is Map ? d['detail'] : null)?.toString() ?? 'تعذّر الإرسال')));
      }
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذّر الاتصال')));
    }
    if (mounted) setState(() => _sending = false);
  }

  Future<void> _setStatus(String action) async {
    try {
      await http.post(Uri.parse('${AppConstants.apiUrl}/admin/tickets/${widget.ticketId}/$action'), headers: await _h()).timeout(const Duration(seconds: 10));
      await _load();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final closed = (_t?['status'] ?? 'open') == 'closed';
    final msgs = (_t?['messages'] as List?) ?? [];
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.paperWhite,
        appBar: AppBar(
          backgroundColor: AppColors.paperWhite,
          elevation: 0,
          iconTheme: IconThemeData(color: AppColors.darkBrown),
          title: Text((_t?['title'] ?? 'تذكرة الدعم').toString(), maxLines: 1, overflow: TextOverflow.ellipsis,
              style: GoogleFonts.cairo(fontWeight: FontWeight.w900, fontSize: 16, color: AppColors.darkBrown)),
          actions: [
            if (widget.isAdmin && _t != null)
              TextButton.icon(
                onPressed: () => _setStatus(closed ? 'reopen' : 'close'),
                icon: Icon(closed ? Icons.lock_open : Icons.check_circle_outline, size: 18, color: AppColors.copper),
                label: Text(closed ? 'إعادة فتح' : 'تم الحل وإغلاق', style: GoogleFonts.cairo(color: AppColors.copper, fontWeight: FontWeight.w800, fontSize: 12)),
              ),
          ],
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : Column(children: [
                if (_t != null)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 16),
                    color: closed ? const Color(0x2230A46C) : AppColors.cream,
                    child: Text(
                      closed ? '✓ تم حل المشكلة وأُغلقت التذكرة' : (widget.isAdmin ? 'تذكرة مفتوحة من @${(_t!['user'] ?? {})['username'] ?? ''}' : 'تذكرة مفتوحة، سيردّ عليك الدعم هنا'),
                      style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.mediumBrown),
                    ),
                  ),
                Expanded(
                  child: ListView.builder(
                    controller: _scroll,
                    padding: const EdgeInsets.all(14),
                    itemCount: msgs.length,
                    itemBuilder: (_, i) {
                      final m = msgs[i] as Map;
                      final fromAdmin = m['is_admin'] == true;
                      // من منظور العارض: رسائلي على جهة واحدة والطرف الآخر على الجهة الأخرى
                      final mine = widget.isAdmin ? fromAdmin : !fromAdmin;
                      return Align(
                        alignment: mine ? AlignmentDirectional.centerStart : AlignmentDirectional.centerEnd,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
                          decoration: BoxDecoration(
                            color: mine ? AppColors.copper : AppColors.cream,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(fromAdmin ? 'الدعم' : (widget.isAdmin ? 'العضو' : 'أنت'),
                                style: GoogleFonts.cairo(fontSize: 10, fontWeight: FontWeight.w800, color: mine ? AppColors.onAccent.withValues(alpha: 0.8) : AppColors.mediumBrown)),
                            Text((m['content'] ?? '').toString(), style: GoogleFonts.cairo(fontSize: 14, height: 1.6, color: mine ? AppColors.onAccent : AppColors.darkBrown)),
                          ]),
                        ),
                      );
                    },
                  ),
                ),
                if (!closed || widget.isAdmin)
                  SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
                      child: Row(children: [
                        Expanded(
                          child: TextField(
                            controller: _c,
                            minLines: 1,
                            maxLines: 4,
                            decoration: InputDecoration(
                              hintText: widget.isAdmin ? 'اكتب ردّ الدعم...' : 'اكتب ردّك...',
                              filled: true,
                              fillColor: AppColors.cream,
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        CircleAvatar(
                          backgroundColor: AppColors.copper,
                          child: IconButton(
                            onPressed: _sending ? null : _send,
                            icon: Icon(Icons.send_rounded, color: AppColors.onAccent, size: 20),
                          ),
                        ),
                      ]),
                    ),
                  )
                else
                  SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Text('التذكرة مغلقة. إن ما زالت لديك مشكلة افتح تذكرة جديدة من الدعم.', textAlign: TextAlign.center,
                          style: GoogleFonts.cairo(fontSize: 12, color: AppColors.mediumBrown)),
                    ),
                  ),
              ]),
      ),
    );
  }
}
