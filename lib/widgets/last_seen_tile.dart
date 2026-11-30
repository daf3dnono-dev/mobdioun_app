import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/app_colors.dart';

/// إظهار/إخفاء "آخر ظهور" للآخرين.
class LastSeenTile extends StatefulWidget {
  const LastSeenTile({super.key});
  @override
  State<LastSeenTile> createState() => _LastSeenTileState();
}

class _LastSeenTileState extends State<LastSeenTile> {
  bool? _show;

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
      final r = await http.get(Uri.parse('${AppConstants.apiUrl}/users/me/last-seen-visibility'), headers: await _h()).timeout(const Duration(seconds: 10));
      if (r.statusCode == 200 && mounted) setState(() => _show = jsonDecode(r.body)['show'] == true);
    } catch (_) {}
  }

  Future<void> _set(bool v) async {
    setState(() => _show = v);
    try {
      final r = await http.put(Uri.parse('${AppConstants.apiUrl}/users/me/last-seen-visibility'), headers: await _h(), body: jsonEncode({'show': v})).timeout(const Duration(seconds: 10));
      if (r.statusCode != 200 && mounted) setState(() => _show = !v);
    } catch (_) {
      if (mounted) setState(() => _show = !v);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_show == null) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(color: AppColors.cream, borderRadius: BorderRadius.circular(16)),
      child: Row(children: [
        Icon(Icons.visibility_outlined, color: AppColors.copper),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('إظهار آخر ظهور', style: GoogleFonts.cairo(fontWeight: FontWeight.w800, color: AppColors.darkBrown)),
            Text('يرى الآخرون متى كنت متصلاً في المحادثات', style: GoogleFonts.cairo(fontSize: 11, color: AppColors.mediumBrown)),
          ]),
        ),
        Switch(value: _show!, activeColor: AppColors.copper, onChanged: _set),
      ]),
    );
  }
}
