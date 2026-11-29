import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/search_service.dart';
import '../utils/app_colors.dart';

/// قائمة اقتراحات @ تظهر فوق حقل الكتابة: تتابع الـ controller وتبحث بعد @
class MentionSuggestions extends StatefulWidget {
  final TextEditingController controller;
  const MentionSuggestions({super.key, required this.controller});

  @override
  State<MentionSuggestions> createState() => _MentionSuggestionsState();
}

class _MentionSuggestionsState extends State<MentionSuggestions> {
  List<Map<String, dynamic>> _items = [];
  Timer? _timer;
  int _start = -1; // موضع @
  String _lastQuery = '';

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onChange);
  }

  @override
  void dispose() {
    _timer?.cancel();
    widget.controller.removeListener(_onChange);
    super.dispose();
  }

  void _onChange() {
    final v = widget.controller.value;
    final pos = v.selection.baseOffset;
    if (pos < 0 || pos > v.text.length) return _clear();
    final before = v.text.substring(0, pos);
    final m = RegExp(r'(?:^|\s)@([A-Za-z0-9_\u0600-\u06FF]{0,30})$').firstMatch(before);
    if (m == null) return _clear();
    final q = m.group(1)!;
    _start = pos - q.length - 1;
    if (q == _lastQuery && _items.isNotEmpty) return;
    _lastQuery = q;
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 250), () async {
      final r = await MentionApi.search(q);
      if (!mounted || _start < 0) return;
      setState(() => _items = r);
    });
  }

  void _clear() {
    _timer?.cancel();
    _start = -1;
    _lastQuery = '';
    if (_items.isNotEmpty) setState(() => _items = []);
  }

  void _pick(Map<String, dynamic> u) {
    final c = widget.controller;
    final pos = c.selection.baseOffset;
    if (_start < 0 || pos < _start) return;
    final text = c.text;
    final ins = '@${u['username']} ';
    c.value = TextEditingValue(
      text: text.replaceRange(_start, pos, ins),
      selection: TextSelection.collapsed(offset: _start + ins.length),
    );
    _clear();
  }

  @override
  Widget build(BuildContext context) {
    if (_items.isEmpty) return const SizedBox.shrink();
    return Container(
      constraints: const BoxConstraints(maxHeight: 230),
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 6),
      decoration: BoxDecoration(
        color: AppColors.paperWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.copper.withValues(alpha: 0.25)),
        boxShadow: [BoxShadow(color: AppColors.darkBrown.withValues(alpha: 0.08), blurRadius: 10)],
      ),
      child: ListView.separated(
        shrinkWrap: true,
        padding: EdgeInsets.zero,
        itemCount: _items.length,
        separatorBuilder: (_, __) => Divider(height: 1, color: AppColors.darkBeige.withValues(alpha: 0.4)),
        itemBuilder: (_, i) {
          final u = _items[i];
          final name = (u['full_name'] ?? u['username']).toString();
          final av = u['avatar_url'];
          return ListTile(
            dense: true,
            onTap: () => _pick(u),
            leading: CircleAvatar(
              radius: 16,
              backgroundColor: AppColors.cream,
              backgroundImage: av != null ? NetworkImage(av) : null,
              child: av == null ? Icon(Icons.person, size: 18, color: AppColors.copper) : null,
            ),
            title: Row(children: [
              Flexible(child: Text(name, overflow: TextOverflow.ellipsis, style: GoogleFonts.cairo(fontWeight: FontWeight.w800, fontSize: 13, color: AppColors.darkBrown))),
              if (u['is_verified'] == true) ...[
                const SizedBox(width: 4),
                Icon(Icons.verified, size: 13, color: AppColors.copper),
              ],
            ]),
            subtitle: Directionality(
              textDirection: TextDirection.ltr,
              child: Align(alignment: AlignmentDirectional.centerStart, child: Text('@${u['username']}', style: GoogleFonts.cairo(fontSize: 11, color: AppColors.copper))),
            ),
          );
        },
      ),
    );
  }
}
