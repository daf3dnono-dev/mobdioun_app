import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/app_colors.dart';

/// دعوة الأصدقاء: مشاركة رابط التحميل مع يوزرك، وعدّاد من انضم بدعوتك.
class InviteSheet {
  static Future<void> show(BuildContext context, String username) async {
    final prefs = await SharedPreferences.getInstance();
    final t = prefs.getString('access_token');
    int count = 0;
    List recent = [];
    try {
      final r = await http.get(Uri.parse('${AppConstants.apiUrl}/users/me/referrals'), headers: {if (t != null) 'Authorization': 'Bearer $t'}).timeout(const Duration(seconds: 10));
      if (r.statusCode == 200) {
        final d = jsonDecode(utf8.decode(r.bodyBytes));
        count = d['count'] ?? 0;
        recent = d['recent'] ?? [];
      }
    } catch (_) {}
    if (!context.mounted) return;
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.paperWhite,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.card_giftcard, color: AppColors.copper, size: 40),
            const SizedBox(height: 8),
            Text('ادعُ أصدقاءك إلى مبدعون', style: GoogleFonts.amiri(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.darkBrown)),
            const SizedBox(height: 6),
            Text('انضم بدعوتك: $count', style: GoogleFonts.cairo(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.copper)),
            if (recent.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(recent.map((u) => '@${u['username']}').take(5).join('  '), textDirection: TextDirection.ltr, style: GoogleFonts.cairo(fontSize: 12, color: AppColors.mediumBrown)),
              ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: AppColors.darkBrown, padding: const EdgeInsets.symmetric(vertical: 14)),
                icon: Icon(Icons.ios_share, color: AppColors.onAccent),
                label: Text('شارك دعوتك', style: GoogleFonts.cairo(color: AppColors.onAccent, fontWeight: FontWeight.w800)),
                onPressed: () {
                  Navigator.pop(ctx);
                  SharePlus.instance.share(ShareParams(
                    text: 'انضم إلي في مبدعون، منصة الكتّاب والقرّاء العرب ✍️\nحمّل التطبيق: https://kuzan.duckdns.org/download\nوعند التسجيل اكتب في خانة "من دعاك": $username',
                  ));
                },
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
