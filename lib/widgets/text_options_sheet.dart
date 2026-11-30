import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/app_colors.dart';
import 'list_picker.dart';
import '../services/community_service.dart';
import '../services/admin_service.dart';
import '../services/auth_service.dart';
import '../services/text_service.dart';
import '../screens/edit_text_screen.dart';
import 'package:share_plus/share_plus.dart';
import 'share_card.dart';
import 'send_to_chat_sheet.dart';
import 'report_sheet.dart';
import '../services/series_service.dart';

class TextOptionsSheet extends StatelessWidget {
  final int textId;
  final int authorId;
  final String authorName;
  final bool isPinned;
  final VoidCallback? onChanged;
  final Map<String, dynamic>? textData;

  const TextOptionsSheet({
    super.key,
    required this.textId,
    required this.authorId,
    required this.authorName,
    this.isPinned = false,
    this.onChanged,
    this.textData,
  });

  static Future<void> show(
    BuildContext context, {
    required int textId,
    required int authorId,
    required String authorName,
    bool isPinned = false,
    VoidCallback? onChanged,
    Map<String, dynamic>? textData,
  }) async {
    final user = await AuthService.getUser();
    final isAdmin = (user?['role']?.toString().toLowerCase()) == 'admin';
    final isOwnText = user?['id'] != null && user!['id'].toString() == authorId.toString() && authorId != 0;

    if (!context.mounted) return;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _OptionsSheet(
        textId: textId,
        authorId: authorId,
        authorName: authorName,
        isPinned: isPinned,
        isOwnText: isOwnText,
        isAdmin: isAdmin,
        onChanged: onChanged,
        textData: textData,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

class _OptionsSheet extends StatelessWidget {
  final int textId;
  final int authorId;
  final String authorName;
  final bool isPinned;
  final bool isOwnText;
  final bool isAdmin;
  final VoidCallback? onChanged;
  final Map<String, dynamic>? textData;

  const _OptionsSheet({
    required this.textId,
    required this.authorId,
    required this.authorName,
    required this.isPinned,
    required this.isOwnText,
    required this.isAdmin,
    this.onChanged,
    this.textData,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration:  BoxDecoration(
        color: AppColors.paperWhite,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        child: SingleChildScrollView(
         child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              margin: const EdgeInsets.only(top: 12, bottom: 8),
              width: 40,
              height: 4,
              decoration: BoxDecoration(color: AppColors.darkBeige, borderRadius: BorderRadius.circular(2)),
            ),
            const SizedBox(height: 8),

            // نسخ الرابط (للجميع)
            _option(
              context,
              icon: Icons.link,
              title: 'نسخ الرابط',
              onTap: () {
                Clipboard.setData(ClipboardData(text: 'https://kuzan.duckdns.org/text/$textId'));
                Navigator.pop(context);
                _showSnack(context, 'تم نسخ الرابط');
              },
            ),

            Divider(height: 1, color: AppColors.darkBeige),
            _option(
              context,
              icon: Icons.send_outlined,
              title: 'إرسال في رسالة',
              onTap: () {
                Navigator.pop(context);
                SendToChatSheet.show(context, textId, authorName);
              },
            ),
            Divider(height: 1, color: AppColors.darkBeige),
            _option(
              context,
              icon: Icons.ios_share,
              title: 'مشاركة الرابط',
              onTap: () {
                Navigator.pop(context);
                SharePlus.instance.share(ShareParams(
                  text: '${authorName.isNotEmpty ? 'نص لـ $authorName على مبدعون\n' : ''}https://kuzan.duckdns.org/text/$textId',
                ));
              },
            ),
            Divider(height: 1, color: AppColors.darkBeige),
            _option(
              context,
              icon: Icons.bookmarks_outlined,
              title: 'إضافة إلى قائمة قراءة',
              onTap: () {
                Navigator.pop(context);
                ListPicker.show(context, textId);
              },
            ),
            if (textData != null) ...[
              Divider(height: 1, color: AppColors.darkBeige),
              _option(
                context,
                icon: Icons.image_outlined,
                title: 'مشاركة كصورة',
                onTap: () {
                  Navigator.pop(context);
                  ShareCardDialog.show(context, textData!);
                },
              ),
            ],

            if (!isOwnText) ...[
              Divider(height: 1, color: AppColors.darkBeige),
              _option(
                context,
                icon: Icons.flag_outlined,
                title: 'إبلاغ عن النص',
                color: AppColors.error,
                onTap: () {
                  Navigator.pop(context);
                  ReportSheet.show(context, targetType: 'text', targetId: textId, what: 'النص');
                },
              ),
            ],

            // خيارات الكاتب نفسه (تعديل + حذف)
            if (isOwnText) ...[
               Divider(height: 1, color: AppColors.darkBeige),
              _option(
                context,
                icon: Icons.collections_bookmark_outlined,
                title: 'إضافة إلى سلسلة',
                onTap: () {
                  Navigator.pop(context);
                  _pickSeries(context);
                },
              ),
              Divider(height: 1, color: AppColors.darkBeige),
              _option(
                context,
                icon: textData?['pinned_on_profile'] == true ? Icons.push_pin : Icons.push_pin_outlined,
                title: textData?['pinned_on_profile'] == true ? 'إلغاء التثبيت من ملفي' : 'تثبيت في أعلى ملفي',
                onTap: () async {
                  Navigator.pop(context);
                  final r = await TextService.pinOnProfile(textId);
                  if (!context.mounted) return;
                  if (r == null) {
                    _showSnack(context, 'تعذّر التثبيت');
                  } else {
                    _showSnack(context, r ? 'تم التثبيت في ملفك 📌' : 'تم إلغاء التثبيت');
                    if (onChanged != null) onChanged!();
                  }
                },
              ),
              Divider(height: 1, color: AppColors.darkBeige),
              _option(
                context,
                icon: Icons.edit_outlined,
                title: 'تعديل النص',
                color: AppColors.copper,
                onTap: () {
                  Navigator.pop(context);
                  if (textData == null) {
                    _showSnack(context, 'تعذّر فتح التعديل، حاول مرة أخرى');
                  } else {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => EditTextScreen(text: textData!)),
                    ).then((updated) {
                      if (updated == true && onChanged != null) onChanged!();
                    });
                  }
                },
              ),
               Divider(height: 1, color: AppColors.darkBeige),
              _option(
                context,
                icon: Icons.delete_outline,
                title: 'حذف النص',
                color: AppColors.error,
                onTap: () {
                  Navigator.pop(context);
                  _confirmDeleteOwnText(context);
                },
              ),
            ],

            // خيارات الأدمن
            if (isAdmin) ...[
               Divider(height: 1, color: AppColors.darkBeige),
              _option(
                context,
                icon: isPinned ? Icons.push_pin : Icons.push_pin_outlined,
                title: isPinned ? 'إلغاء التثبيت' : 'تثبيت في الأعلى',
                color: AppColors.copper,
                onTap: () async {
                  Navigator.pop(context);
                  final result = await AdminService.togglePinText(textId);
                  if (context.mounted && result['success']) {
                    _showSnack(context, result['is_pinned'] ? 'تم تثبيت النص 📌' : 'تم إلغاء التثبيت');
                    if (onChanged != null) onChanged!();
                  }
                },
              ),
               Divider(height: 1, color: AppColors.darkBeige),
              _option(
                context,
                icon: Icons.delete_outline,
                title: 'حذف النص (إدارة)',
                color: AppColors.error,
                onTap: () {
                  Navigator.pop(context);
                  _confirmDeleteText(context);
                },
              ),
            ],

            // خيارات للمستخدمين الآخرين
            if (!isOwnText) ...[
               Divider(height: 1, color: AppColors.darkBeige),
               Divider(height: 1, color: AppColors.darkBeige),
              _option(
                context,
                icon: Icons.block,
                title: 'حظر $authorName',
                color: AppColors.error,
                onTap: () {
                  Navigator.pop(context);
                  _confirmBlock(context);
                },
              ),
            ],

            const SizedBox(height: 16),
          ],
        ),
        ),
      ),
    );
  }

  Future<void> _pickSeries(BuildContext context) async {
    final list = await SeriesService.mine();
    if (!context.mounted) return;
    final titleCtrl = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.paperWhite,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('اختر سلسلة', style: GoogleFonts.amiri(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.darkBrown)),
            ...list.map((s) => ListTile(
                  title: Text(s['title'], style: GoogleFonts.cairo(fontWeight: FontWeight.w700)),
                  subtitle: Text('${s['texts_count']} فصل', style: GoogleFonts.cairo(fontSize: 11)),
                  onTap: () async {
                    Navigator.pop(ctx);
                    final ok = await SeriesService.addText(s['id'], textId);
                    if (context.mounted) _showSnack(context, ok ? 'أُضيف النص إلى السلسلة' : 'تعذّرت الإضافة');
                  },
                )),
            const Divider(),
            TextField(controller: titleCtrl, decoration: const InputDecoration(hintText: 'أو أنشئ سلسلة جديدة بعنوان...')),
            const SizedBox(height: 8),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.darkBrown),
              onPressed: () async {
                final t = titleCtrl.text.trim();
                if (t.length < 2) return;
                Navigator.pop(ctx);
                final created = await SeriesService.create(t, null);
                final ok = created != null && await SeriesService.addText(created['id'], textId);
                if (context.mounted) _showSnack(context, ok ? 'أُنشئت السلسلة وأُضيف النص' : 'تعذّر الإنشاء');
              },
              child: Text('إنشاء وإضافة', style: GoogleFonts.cairo(color: AppColors.lightBeige, fontWeight: FontWeight.bold)),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _option(BuildContext context, {required IconData icon, required String title, required VoidCallback onTap, Color? color}) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Row(
          children: [
            Icon(icon, color: color ?? AppColors.darkBrown, size: 24),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                title,
                style: GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.bold, color: color ?? AppColors.darkBrown),
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.right,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showSnack(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
        backgroundColor: AppColors.darkBrown,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  void _showReportDialog(BuildContext context) {
    final reasons = [
      {'value': 'spam', 'label': '📧 رسائل مزعجة'},
      {'value': 'harassment', 'label': '😡 تحرش'},
      {'value': 'inappropriate', 'label': '🚫 محتوى غير لائق'},
      {'value': 'misinformation', 'label': '❌ معلومات مضللة'},
      {'value': 'copyright', 'label': '📋 انتهاك حقوق'},
      {'value': 'other', 'label': '⚠️ سبب آخر'},
    ];

    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('سبب التبليغ', style: GoogleFonts.amiri(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.darkBrown)),
              const SizedBox(height: 16),
              ...reasons.map((r) => Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () async {
                    Navigator.pop(context);
                    final result = await CommunityService.sendReport(
                      targetType: 'text',
                      targetId: textId,
                      reason: r['value']!,
                    );
                    if (context.mounted) {
                      _showSnack(context, result['success'] ? 'تم إرسال البلاغ' : 'حدث خطأ');
                    }
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    margin: const EdgeInsets.only(bottom: 6),
                    decoration: BoxDecoration(color: AppColors.cream, borderRadius: BorderRadius.circular(12)),
                    child: Text(
                      r['label']!,
                      style: GoogleFonts.cairo(fontSize: 13, color: AppColors.darkBrown),
                      textDirection: TextDirection.rtl,
                      textAlign: TextAlign.right,
                    ),
                  ),
                ),
              )),
            ],
          ),
        ),
      ),
    );
  }

  void _confirmBlock(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
               Icon(Icons.block, size: 50, color: AppColors.error),
              const SizedBox(height: 12),
              Text('حظر $authorName؟', style: GoogleFonts.amiri(fontSize: 20, fontWeight: FontWeight.w900, color: AppColors.darkBrown), textAlign: TextAlign.center),
              const SizedBox(height: 8),
              Text('لن ترى نصوصه أو تعليقاته.', style: GoogleFonts.cairo(fontSize: 13, color: AppColors.mediumBrown), textAlign: TextAlign.center),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(context), child: Text('إلغاء', style: GoogleFonts.cairo(color: AppColors.darkBrown)))),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () async {
                        Navigator.pop(context);
                        final result = await CommunityService.toggleBlock(authorId);
                        if (context.mounted && result['success']) {
                          _showSnack(context, 'تم حظر $authorName');
                          if (onChanged != null) onChanged!();
                        }
                      },
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
                      child: Text('حظر', style: GoogleFonts.cairo(color: AppColors.onAccent, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _confirmDeleteOwnText(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
               Icon(Icons.warning, size: 50, color: AppColors.error),
              const SizedBox(height: 12),
              Text('حذف نصك؟', style: GoogleFonts.amiri(fontSize: 20, fontWeight: FontWeight.w900, color: AppColors.error)),
              const SizedBox(height: 8),
              Text('لا يمكن التراجع', style: GoogleFonts.cairo(fontSize: 13, color: AppColors.mediumBrown), textAlign: TextAlign.center),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(context), child: Text('إلغاء', style: GoogleFonts.cairo(color: AppColors.darkBrown)))),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () async {
                        Navigator.pop(context);
                        final success = await TextService.deleteText(textId);
                        if (context.mounted && success) {
                          _showSnack(context, 'تم حذف النص');
                          if (onChanged != null) onChanged!();
                        } else if (context.mounted) {
                          _showSnack(context, 'تعذّر حذف النص');
                        }
                      },
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
                      child: Text('حذف', style: GoogleFonts.cairo(color: AppColors.onAccent, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _confirmDeleteText(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
               Icon(Icons.warning, size: 50, color: AppColors.error),
              const SizedBox(height: 12),
              Text('حذف النص نهائياً؟', style: GoogleFonts.amiri(fontSize: 20, fontWeight: FontWeight.w900, color: AppColors.error)),
              const SizedBox(height: 8),
              Text('لا يمكن التراجع', style: GoogleFonts.cairo(fontSize: 13, color: AppColors.mediumBrown), textAlign: TextAlign.center),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(context), child: Text('إلغاء', style: GoogleFonts.cairo(color: AppColors.darkBrown)))),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () async {
                        Navigator.pop(context);
                        final success = await AdminService.deleteText(textId);
                        if (context.mounted && success) {
                          _showSnack(context, 'تم الحذف');
                          if (onChanged != null) onChanged!();
                        }
                      },
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
                      child: Text('حذف', style: GoogleFonts.cairo(color: AppColors.onAccent, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
