import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/app_colors.dart';
import '../services/community_service.dart';

class TextOptionsSheet extends StatelessWidget {
  final int textId;
  final int authorId;
  final String authorName;
  final bool isOwnText;
  final VoidCallback? onBlocked;

  const TextOptionsSheet({
    super.key,
    required this.textId,
    required this.authorId,
    required this.authorName,
    this.isOwnText = false,
    this.onBlocked,
  });

  static void show(
    BuildContext context, {
    required int textId,
    required int authorId,
    required String authorName,
    bool isOwnText = false,
    VoidCallback? onBlocked,
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => TextOptionsSheet(
        textId: textId,
        authorId: authorId,
        authorName: authorName,
        isOwnText: isOwnText,
        onBlocked: onBlocked,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.paperWhite,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle
            Container(
              margin: const EdgeInsets.only(top: 12, bottom: 8),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.darkBeige,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 8),
            
            // نسخ الرابط
            _option(
              context,
              icon: Icons.link,
              title: 'نسخ الرابط',
              onTap: () {
                Clipboard.setData(ClipboardData(text: 'https://mobdioun.duckdns.org/text/$textId'));
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('تم نسخ الرابط', style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
                    backgroundColor: AppColors.darkBrown,
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    margin: const EdgeInsets.all(16),
                  ),
                );
              },
            ),
            
            if (!isOwnText) ...[
              const Divider(height: 1, color: AppColors.darkBeige),
              
              // تبليغ
              _option(
                context,
                icon: Icons.flag_outlined,
                title: 'تبليغ عن النص',
                color: AppColors.error,
                onTap: () {
                  Navigator.pop(context);
                  _showReportDialog(context, 'text', textId);
                },
              ),
              const Divider(height: 1, color: AppColors.darkBeige),
              
              // حظر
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
                style: GoogleFonts.cairo(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: color ?? AppColors.darkBrown,
                ),
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.right,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showReportDialog(BuildContext context, String targetType, int targetId) {
    final reasons = [
      {'value': 'spam', 'label': '📧 رسائل مزعجة (سبام)'},
      {'value': 'harassment', 'label': '😡 تحرش أو تنمر'},
      {'value': 'inappropriate', 'label': '🚫 محتوى غير لائق'},
      {'value': 'misinformation', 'label': '❌ معلومات مضللة'},
      {'value': 'copyright', 'label': '📋 انتهاك حقوق ملكية'},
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
              Text(
                'سبب التبليغ',
                style: GoogleFonts.amiri(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.darkBrown),
              ),
              const SizedBox(height: 16),
              ...reasons.map((r) => Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () async {
                    Navigator.pop(context);
                    final result = await CommunityService.sendReport(
                      targetType: targetType,
                      targetId: targetId,
                      reason: r['value']!,
                    );
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            result['success'] ? 'تم إرسال البلاغ، شكراً لك' : 'حدث خطأ',
                            style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                          ),
                          backgroundColor: result['success'] ? AppColors.darkBrown : AppColors.error,
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                          margin: const EdgeInsets.all(16),
                        ),
                      );
                    }
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    margin: const EdgeInsets.only(bottom: 6),
                    decoration: BoxDecoration(
                      color: AppColors.cream,
                      borderRadius: BorderRadius.circular(12),
                    ),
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
              const Icon(Icons.block, size: 50, color: AppColors.error),
              const SizedBox(height: 12),
              Text(
                'حظر $authorName؟',
                style: GoogleFonts.amiri(fontSize: 20, fontWeight: FontWeight.w900, color: AppColors.darkBrown),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'لن ترى نصوصه أو تعليقاته بعد الحظر.',
                style: GoogleFonts.cairo(fontSize: 13, color: AppColors.mediumBrown, height: 1.6),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text('إلغاء', style: GoogleFonts.cairo(color: AppColors.darkBrown)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () async {
                        Navigator.pop(context);
                        final result = await CommunityService.toggleBlock(authorId);
                        if (context.mounted && result['success']) {
                          if (onBlocked != null) onBlocked!();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'تم حظر $authorName',
                                style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                              ),
                              backgroundColor: AppColors.darkBrown,
                              behavior: SnackBarBehavior.floating,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                              margin: const EdgeInsets.all(16),
                            ),
                          );
                        }
                      },
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
                      child: Text('حظر', style: GoogleFonts.cairo(color: Colors.white, fontWeight: FontWeight.bold)),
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
