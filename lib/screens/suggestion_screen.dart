import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/app_colors.dart';
import '../services/community_service.dart';

class SuggestionScreen extends StatefulWidget {
  const SuggestionScreen({super.key});

  @override
  State<SuggestionScreen> createState() => _SuggestionScreenState();
}

class _SuggestionScreenState extends State<SuggestionScreen> {
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();
  bool _isSending = false;

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_titleController.text.trim().isEmpty || _contentController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('يرجى ملء الحقول', style: GoogleFonts.cairo()),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    setState(() => _isSending = true);
    final result = await CommunityService.sendSuggestion(
      _titleController.text.trim(),
      _contentController.text.trim(),
    );

    if (mounted) {
      setState(() => _isSending = false);
      if (result['success']) {
        // عرض رسالة شكر
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => Dialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.cream,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.check_circle, size: 60, color: AppColors.copper),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'شكراً لك!',
                    style: GoogleFonts.amiri(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      color: AppColors.darkBrown,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'تم استلام اقتراحك بنجاح، وسنقوم بدراسته بعناية.',
                    style: GoogleFonts.cairo(
                      fontSize: 13,
                      color: AppColors.mediumBrown,
                      height: 1.6,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(context);
                        Navigator.pop(context);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.darkBrown,
                        foregroundColor: AppColors.lightBeige,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      ),
                      child: Text('حسناً', style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['message'] ?? 'خطأ', style: GoogleFonts.cairo()),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.paperWhite,
      appBar: AppBar(
        backgroundColor: AppColors.paperWhite,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.darkBrown),
        title: Text(
          'صندوق المقترحات',
          style: GoogleFonts.amiri(
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: AppColors.darkBrown,
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            // وصف
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.cream,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.darkBeige.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'شاركنا اقتراحك لتطوير التطبيق. كل اقتراح يُقرأ بعناية ويساعدنا في التحسين.',
                      style: GoogleFonts.cairo(
                        fontSize: 13,
                        color: AppColors.darkBrown,
                        height: 1.6,
                      ),
                      textDirection: TextDirection.rtl,
                      textAlign: TextAlign.right,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Icon(Icons.lightbulb_outline, color: AppColors.copper, size: 32),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // العنوان
            Text(
              'العنوان',
              style: GoogleFonts.cairo(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: AppColors.copper,
              ),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _titleController,
              textDirection: TextDirection.rtl,
              maxLength: 100,
              style: GoogleFonts.cairo(color: AppColors.darkBrown),
              decoration: InputDecoration(
                hintText: 'عنوان مختصر للاقتراح',
                hintStyle: GoogleFonts.cairo(color: AppColors.copper.withValues(alpha: 0.6)),
                filled: true,
                fillColor: AppColors.cream,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: AppColors.copper, width: 2),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // المحتوى
            Text(
              'تفاصيل الاقتراح',
              style: GoogleFonts.cairo(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: AppColors.copper,
              ),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _contentController,
              textDirection: TextDirection.rtl,
              maxLines: 8,
              maxLength: 1000,
              style: GoogleFonts.cairo(color: AppColors.darkBrown, height: 1.6),
              decoration: InputDecoration(
                hintText: 'اشرح اقتراحك بالتفصيل...',
                hintStyle: GoogleFonts.cairo(color: AppColors.copper.withValues(alpha: 0.6)),
                filled: true,
                fillColor: AppColors.cream,
                alignLabelWithHint: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: AppColors.copper, width: 2),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // زر الإرسال
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton.icon(
                onPressed: _isSending ? null : _send,
                icon: _isSending
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: AppColors.lightBeige, strokeWidth: 2))
                    : const Icon(Icons.send),
                label: Text(
                  _isSending ? 'جارٍ الإرسال...' : 'إرسال الاقتراح',
                  style: GoogleFonts.cairo(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.darkBrown,
                  foregroundColor: AppColors.lightBeige,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
                  elevation: 4,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
