import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/community_service.dart';
import '../utils/app_colors.dart';
import '../services/mute_service.dart';

/// نافذة إبلاغ موحّدة: نص، تعليق، مستخدم، أو رسالة خاصة.
class ReportSheet {
  static const _reasons = [
    ['spam', 'رسائل مزعجة'],
    ['harassment', 'تحرش أو إساءة'],
    ['inappropriate', 'محتوى غير لائق'],
    ['misinformation', 'معلومات مضللة'],
    ['copyright', 'انتهاك حقوق'],
    ['fake_account', 'حساب وهمي'],
    ['other', 'سبب آخر'],
  ];

  static Future<void> show(BuildContext context,
      {required String targetType, required int targetId, String? what}) {
    final details = TextEditingController();
    String? chosen;
    bool busy = false;
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.paperWhite,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: StatefulBuilder(builder: (ctx, setS) {
          return Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Icon(Icons.flag, color: AppColors.error),
                    const SizedBox(width: 8),
                    Text('إبلاغ${what != null ? ' عن $what' : ''}',
                        style: GoogleFonts.amiri(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.darkBrown)),
                  ]),
                  const SizedBox(height: 4),
                  Text('اختر السبب، وتصل المراجعة للإدارة.',
                      style: GoogleFonts.cairo(fontSize: 12, color: AppColors.mediumBrown)),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _reasons.map((r) {
                      final sel = chosen == r[0];
                      return ChoiceChip(
                        label: Text(r[1], style: GoogleFonts.cairo(fontSize: 12, color: sel ? AppColors.lightBeige : AppColors.darkBrown)),
                        selected: sel,
                        selectedColor: AppColors.darkBrown,
                        backgroundColor: AppColors.cream,
                        showCheckmark: false,
                        onSelected: (_) => setS(() => chosen = r[0]),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: details,
                    maxLines: 2,
                    maxLength: 300,
                    decoration: const InputDecoration(hintText: 'تفاصيل إضافية (اختياري)'),
                  ),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.error,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                      onPressed: chosen == null || busy
                          ? null
                          : () async {
                              setS(() => busy = true);
                              final r = await CommunityService.sendReport(
                                targetType: targetType,
                                targetId: targetId,
                                reason: chosen!,
                                details: details.text.trim().isEmpty ? null : details.text.trim(),
                              );
                              if (ctx.mounted) Navigator.pop(ctx);
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                    content: Text(r['success'] == true ? 'وصلنا بلاغك، شكراً لك' : (r['message'] ?? 'حدث خطأ'))));
                              }
                            },
                      child: Text('إرسال البلاغ', style: GoogleFonts.cairo(color: AppColors.onAccent, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}

/// قائمة أمان موحّدة: إبلاغ + حظر لنفس الشخص (تعليق، رسالة، محادثة).
class SafetySheet {
  static Future<void> show(
    BuildContext context, {
    required int userId,
    required String userName,
    required String targetType,
    required int targetId,
    required String what,
  }) {
    return showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.paperWhite,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const SizedBox(height: 8),
            ListTile(
              leading: Icon(Icons.flag_outlined, color: AppColors.error),
              title: Text('إبلاغ عن $what', style: GoogleFonts.cairo(fontWeight: FontWeight.bold, color: AppColors.error)),
              onTap: () {
                Navigator.pop(ctx);
                ReportSheet.show(context, targetType: targetType, targetId: targetId, what: what);
              },
            ),
            ListTile(
              leading: Icon(Icons.volume_off_outlined, color: AppColors.mediumBrown),
              title: Text('كتم $userName', style: GoogleFonts.cairo(fontWeight: FontWeight.bold, color: AppColors.darkBrown)),
              subtitle: Text('تختفي نصوصه من فيدك دون حظر', style: GoogleFonts.cairo(fontSize: 11, color: AppColors.mediumBrown)),
              onTap: () async {
                Navigator.pop(ctx);
                final ok = await MuteService.mute(userId);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ok ? 'تم كتم $userName' : 'تعذّر الكتم')));
                }
              },
            ),
            ListTile(
              leading: Icon(Icons.block, color: AppColors.error),
              title: Text('حظر $userName', style: GoogleFonts.cairo(fontWeight: FontWeight.bold, color: AppColors.error)),
              onTap: () {
                Navigator.pop(ctx);
                confirmBlock(context, userId, userName);
              },
            ),
            const SizedBox(height: 8),
          ]),
        ),
      ),
    );
  }

  static Future<void> confirmBlock(BuildContext context, int userId, String userName) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: AppColors.paperWhite,
          title: Text('حظر $userName؟', style: GoogleFonts.amiri(fontWeight: FontWeight.w900, color: AppColors.darkBrown)),
          content: Text('لن ترى نصوصه ولن يتمكن من مراسلتك. تقدر تفك الحظر من الإعدادات > المحظورون.',
              style: GoogleFonts.cairo(fontSize: 13, color: AppColors.mediumBrown)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('إلغاء')),
            TextButton(onPressed: () => Navigator.pop(c, true), child: Text('حظر', style: TextStyle(color: AppColors.error))),
          ],
        ),
      ),
    );
    if (ok != true) return;
    final already = await CommunityService.getBlockStatus(userId);
    if (!already) await CommunityService.toggleBlock(userId);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تم حظر $userName')));
    }
  }
}
