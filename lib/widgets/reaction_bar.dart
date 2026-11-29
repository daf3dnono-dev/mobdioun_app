import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/app_colors.dart';

/// تفاعلات سريعة على النص: 😢 👏 ✨ (تفاعل واحد لكل عضو، الضغط مرة ثانية يلغيه).
class ReactionBar extends StatefulWidget {
  final int textId;
  const ReactionBar({super.key, required this.textId});
  @override
  State<ReactionBar> createState() => _ReactionBarState();
}

class _ReactionBarState extends State<ReactionBar> {
  static const _emojis = ['😢', '👏', '✨'];
  Map<String, dynamic> _counts = {};
  String? _mine;
  bool _busy = false;

  Future<Map<String, String>> _h() async {
    final t = (await SharedPreferences.getInstance()).getString('access_token');
    return {if (t != null) 'Authorization': 'Bearer $t', 'Content-Type': 'application/json'};
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _apply(String body) {
    final d = jsonDecode(body);
    if (mounted) setState(() {
      _counts = Map<String, dynamic>.from(d['counts'] ?? {});
      _mine = d['mine'];
    });
  }

  Future<void> _load() async {
    try {
      final r = await http.get(Uri.parse('${AppConstants.apiUrl}/texts/${widget.textId}/reactions'), headers: await _h()).timeout(const Duration(seconds: 10));
      if (r.statusCode == 200) _apply(utf8.decode(r.bodyBytes));
    } catch (_) {}
  }

  Future<void> _tap(String e) async {
    if (_busy) return;
    _busy = true;
    try {
      final r = await http
          .post(Uri.parse('${AppConstants.apiUrl}/texts/${widget.textId}/react'), headers: await _h(), body: jsonEncode({'emoji': e}))
          .timeout(const Duration(seconds: 10));
      if (r.statusCode == 200) {
        _apply(utf8.decode(r.bodyBytes));
      } else if (mounted) {
        final d = jsonDecode(utf8.decode(r.bodyBytes));
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(d['detail'] is String ? d['detail'] : 'تعذّر التفاعل')));
      }
    } catch (_) {}
    _busy = false;
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Padding(
        padding: const EdgeInsets.only(top: 14),
        child: Row(children: [
          for (final e in _emojis)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () => _tap(e),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: _mine == e ? AppColors.copper.withValues(alpha: 0.18) : AppColors.cream,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: _mine == e ? AppColors.copper : Colors.transparent),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Text(e, style: const TextStyle(fontSize: 16)),
                    if ((_counts[e] ?? 0) > 0) ...[
                      const SizedBox(width: 5),
                      Text('${_counts[e]}', style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.darkBrown)),
                    ],
                  ]),
                ),
              ),
            ),
        ]),
      ),
    );
  }
}
