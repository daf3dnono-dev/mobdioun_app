import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import '../utils/app_colors.dart';

/// شارات الكاتب (أول نص، 100 قراءة، ...) تظهر تحت النبذة.
class BadgesStrip extends StatefulWidget {
  final dynamic userId;
  const BadgesStrip({super.key, required this.userId});
  @override
  State<BadgesStrip> createState() => _BadgesStripState();
}

class _BadgesStripState extends State<BadgesStrip> {
  List _b = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (widget.userId == null) return;
    try {
      final r = await http.get(Uri.parse('${AppConstants.apiUrl}/users/badges/${widget.userId}')).timeout(const Duration(seconds: 8));
      if (r.statusCode == 200 && mounted) setState(() => _b = jsonDecode(utf8.decode(r.bodyBytes)));
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    if (_b.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 4),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Wrap(spacing: 6, runSpacing: 6, children: [
          for (final b in _b)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(color: AppColors.cream, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.darkBeige.withValues(alpha: 0.5))),
              child: Text('${b['icon']} ${b['label']}', style: GoogleFonts.cairo(fontSize: 11, color: AppColors.darkBrown, fontWeight: FontWeight.w700)),
            ),
        ]),
      ),
    );
  }
}
