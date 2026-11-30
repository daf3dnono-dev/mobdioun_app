import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/app_colors.dart';

/// ساعات الهدوء: لا إشعارات push في هذه الفترة (تبقى داخل التطبيق). تُحفظ على السيرفر بتوقيت UTC.
class QuietHoursTile extends StatefulWidget {
  const QuietHoursTile({super.key});
  @override
  State<QuietHoursTile> createState() => _QuietHoursTileState();
}

class _QuietHoursTileState extends State<QuietHoursTile> {
  int? _start; // ساعة محلية
  int? _end;
  bool _loaded = false;

  int get _off => DateTime.now().timeZoneOffset.inHours;
  int _toUtc(int h) => ((h - _off) % 24 + 24) % 24;
  int _toLocal(int h) => ((h + _off) % 24 + 24) % 24;

  Future<Map<String, String>> _h() async {
    final t = (await SharedPreferences.getInstance()).getString('access_token');
    return {if (t != null) 'Authorization': 'Bearer $t', 'Content-Type': 'application/json'};
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await http.get(Uri.parse('${AppConstants.apiUrl}/users/me/quiet-hours'), headers: await _h()).timeout(const Duration(seconds: 10));
      if (r.statusCode == 200) {
        final d = jsonDecode(r.body);
        if (mounted) setState(() {
          _start = d['start'] == null ? null : _toLocal(d['start']);
          _end = d['end'] == null ? null : _toLocal(d['end']);
          _loaded = true;
        });
      }
    } catch (_) {}
  }

  Future<void> _save(int? s, int? e) async {
    try {
      final r = await http
          .put(Uri.parse('${AppConstants.apiUrl}/users/me/quiet-hours'),
              headers: await _h(), body: jsonEncode({'start': s == null ? null : _toUtc(s), 'end': e == null ? null : _toUtc(e)}))
          .timeout(const Duration(seconds: 10));
      if (r.statusCode == 200 && mounted) setState(() { _start = s; _end = e; });
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذّر الحفظ')));
    }
  }

  String _fmt(int h) => '${h.toString().padLeft(2, '0')}:00';

  Future<int?> _pick(int initial) async {
    final t = await showTimePicker(context: context, initialTime: TimeOfDay(hour: initial, minute: 0));
    return t?.hour;
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) return const SizedBox.shrink();
    final on = _start != null && _end != null;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: AppColors.cream, borderRadius: BorderRadius.circular(16)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(Icons.bedtime_outlined, color: AppColors.copper),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('ساعات الهدوء', style: GoogleFonts.cairo(fontWeight: FontWeight.w800, color: AppColors.darkBrown)),
                Text('بلا إشعارات منبّهة في هذه الفترة', style: GoogleFonts.cairo(fontSize: 11, color: AppColors.mediumBrown)),
              ]),
            ),
            Switch(
              value: on,
              activeColor: AppColors.copper,
              onChanged: (v) => v ? _save(23, 7) : _save(null, null),
            ),
          ]),
          if (on)
            Row(children: [
              TextButton(
                onPressed: () async {
                  final h = await _pick(_start!);
                  if (h != null) _save(h, _end);
                },
                child: Text('من ${_fmt(_start!)}', style: GoogleFonts.cairo(color: AppColors.darkBrown)),
              ),
              TextButton(
                onPressed: () async {
                  final h = await _pick(_end!);
                  if (h != null) _save(_start, h);
                },
                child: Text('إلى ${_fmt(_end!)}', style: GoogleFonts.cairo(color: AppColors.darkBrown)),
              ),
            ]),
        ]),
      ),
    );
  }
}
