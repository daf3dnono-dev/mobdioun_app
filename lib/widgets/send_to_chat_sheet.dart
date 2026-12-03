import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/message_service.dart';
import '../services/search_service.dart';
import '../utils/app_colors.dart';

/// إرسال رابط نص لمحادثة داخل التطبيق: آخر المحادثات أو بحث عن عضو.
class SendToChatSheet {
  static Future<void> show(BuildContext context, int textId, String authorName) async {
    final link = 'https://kuzan.duckdns.org/text/$textId';
    final msg = '${authorName.isNotEmpty ? 'نص لـ $authorName\n' : ''}$link';
    final recent = ((await MessageService.conversations()) ?? const <Map<String, dynamic>>[]).map((c) => Map<String, dynamic>.from(c['user'])).toList();
    if (!context.mounted) return;
    final c = TextEditingController();
    List<Map<String, dynamic>> res = [];
    Timer? deb;
    String name(Map u) => (u['full_name'] ?? '').toString().trim().isNotEmpty ? u['full_name'].toString() : (u['username'] ?? '').toString();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.paperWhite,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) {
        final list = c.text.trim().isEmpty ? recent : res;
        return Directionality(
          textDirection: TextDirection.rtl,
          child: Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
            child: SizedBox(
              height: MediaQuery.of(ctx).size.height * 0.6,
              child: Column(children: [
                const SizedBox(height: 14),
                Text('إرسال في رسالة', style: GoogleFonts.amiri(fontSize: 20, fontWeight: FontWeight.w900, color: AppColors.darkBrown)),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: TextField(
                    controller: c,
                    decoration: InputDecoration(
                      hintText: 'ابحث بالاسم أو اليوزر',
                      prefixIcon: const Icon(Icons.search),
                      filled: true,
                      fillColor: AppColors.cream,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                    ),
                    onChanged: (v) {
                      setS(() {});
                      deb?.cancel();
                      deb = Timer(const Duration(milliseconds: 300), () async {
                        final r = v.trim().isEmpty ? <Map<String, dynamic>>[] : await MentionApi.search(v.trim());
                        setS(() => res = r);
                      });
                    },
                  ),
                ),
                Expanded(
                  child: ListView(children: [
                    for (final u in list)
                      ListTile(
                        leading: CircleAvatar(
                          backgroundColor: AppColors.darkBeige,
                          backgroundImage: (u['avatar_url'] ?? '').toString().isNotEmpty ? NetworkImage(u['avatar_url']) : null,
                          child: (u['avatar_url'] ?? '').toString().isEmpty ? Icon(Icons.person, color: AppColors.copper) : null,
                        ),
                        title: Text(name(u), style: GoogleFonts.cairo(fontWeight: FontWeight.w700, color: AppColors.darkBrown)),
                        subtitle: Text('@${u['username']}', textDirection: TextDirection.ltr, textAlign: TextAlign.right),
                        onTap: () async {
                          Navigator.pop(ctx);
                          final r = await MessageService.send(u['id'], msg);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                              content: Text(r['success'] == true ? 'تم الإرسال إلى ${name(u)}' : (r['message'] ?? 'تعذّر الإرسال').toString(), style: GoogleFonts.cairo()),
                            ));
                          }
                        },
                      ),
                  ]),
                ),
              ]),
            ),
          ),
        );
      }),
    );
  }
}
