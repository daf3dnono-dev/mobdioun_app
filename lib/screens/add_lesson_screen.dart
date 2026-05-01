import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/app_colors.dart';
import '../services/course_service.dart';

class AddLessonScreen extends StatefulWidget {
  final int courseId;
  final int currentLessonsCount;

  const AddLessonScreen({
    super.key,
    required this.courseId,
    this.currentLessonsCount = 0,
  });

  @override
  State<AddLessonScreen> createState() => _AddLessonScreenState();
}

class _AddLessonScreenState extends State<AddLessonScreen> {
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  final _contentController = TextEditingController();
  final _videoUrlController = TextEditingController();
  final _audioUrlController = TextEditingController();
  final _durationController = TextEditingController(text: '5');
  final _practicePromptController = TextEditingController(text: 'اكتب نصك الآن');

  bool _hasPractice = true;
  bool _isSaving = false;

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _contentController.dispose();
    _videoUrlController.dispose();
    _audioUrlController.dispose();
    _durationController.dispose();
    _practicePromptController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_titleController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('يرجى إدخال عنوان الدرس', style: GoogleFonts.cairo()), backgroundColor: AppColors.error),
      );
      return;
    }

    setState(() => _isSaving = true);

    final minutes = int.tryParse(_durationController.text.trim()) ?? 5;

    final result = await CourseService.createLesson(
      courseId: widget.courseId,
      title: _titleController.text.trim(),
      description: _descController.text.trim().isNotEmpty ? _descController.text.trim() : null,
      content: _contentController.text.trim().isNotEmpty ? _contentController.text.trim() : null,
      videoUrl: _videoUrlController.text.trim().isNotEmpty ? _videoUrlController.text.trim() : null,
      audioUrl: _audioUrlController.text.trim().isNotEmpty ? _audioUrlController.text.trim() : null,
      durationSeconds: minutes * 60,
      orderIndex: widget.currentLessonsCount + 1,
      hasPractice: _hasPractice,
      practicePrompt: _hasPractice ? _practicePromptController.text.trim() : null,
    );

    if (mounted) {
      setState(() => _isSaving = false);
      if (result['success']) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('تم إضافة الدرس ✓', style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
            backgroundColor: AppColors.darkBrown,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            margin: const EdgeInsets.all(16),
          ),
        );
        Navigator.pop(context, true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result['message'] ?? 'خطأ', style: GoogleFonts.cairo()), backgroundColor: AppColors.error),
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
        title: Text('إضافة درس', style: GoogleFonts.amiri(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.darkBrown)),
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
                      'الدرس الأمثل بين 2-5 دقائق. أضف تطبيقاً تفاعلياً لتحفيز الطلاب.',
                      style: GoogleFonts.cairo(fontSize: 13, color: AppColors.darkBrown, height: 1.6),
                      textDirection: TextDirection.rtl,
                      textAlign: TextAlign.right,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Icon(Icons.lightbulb, color: AppColors.copper, size: 32),
                ],
              ),
            ),
            const SizedBox(height: 24),

            _label('عنوان الدرس *'),
            _textField(_titleController, 'مثال: الدرس الأول - مقدمة عن الشعر', maxLines: 1, maxLength: 100),
            const SizedBox(height: 16),

            _label('وصف قصير'),
            _textField(_descController, 'وصف موجز للدرس...', maxLines: 2, maxLength: 200),
            const SizedBox(height: 16),

            _label('محتوى الدرس النصي'),
            _textField(_contentController, 'محتوى الدرس بالتفصيل...', maxLines: 8, maxLength: 3000),
            const SizedBox(height: 16),

            // المدة
            _label('المدة (بالدقائق)'),
            _textField(_durationController, '5', maxLines: 1, isNumber: true),
            const SizedBox(height: 16),

            // الفيديو والصوت
            _label('رابط الفيديو (اختياري)'),
            _textField(_videoUrlController, 'https://...', maxLines: 1, ltr: true),
            const SizedBox(height: 16),

            _label('رابط الصوت (اختياري)'),
            _textField(_audioUrlController, 'https://...', maxLines: 1, ltr: true),
            const SizedBox(height: 24),

            // التطبيق
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.cream,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Switch(
                        value: _hasPractice,
                        onChanged: (v) => setState(() => _hasPractice = v),
                        activeColor: AppColors.darkBrown,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text('تطبيق فوري', style: GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.darkBrown)),
                            Text('بعد الدرس، الطالب يكتب نصاً', style: GoogleFonts.cairo(fontSize: 11, color: AppColors.copper)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.edit_note, color: AppColors.copper, size: 28),
                    ],
                  ),
                  if (_hasPractice) ...[
                    const SizedBox(height: 12),
                    _textField(_practicePromptController, 'نص توجيهي للطالب', maxLines: 2, maxLength: 200),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 32),

            // زر النشر
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton.icon(
                onPressed: _isSaving ? null : _save,
                icon: _isSaving
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: AppColors.lightBeige, strokeWidth: 2))
                    : const Icon(Icons.add_circle),
                label: Text(_isSaving ? 'جارٍ الحفظ...' : 'إضافة الدرس', style: GoogleFonts.cairo(fontSize: 16, fontWeight: FontWeight.bold)),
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

  Widget _label(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6, right: 4),
      child: Text(text, style: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.copper)),
    );
  }

  Widget _textField(TextEditingController controller, String hint, {int maxLines = 1, int? maxLength, bool isNumber = false, bool ltr = false}) {
    return TextField(
      controller: controller,
      textDirection: ltr ? TextDirection.ltr : TextDirection.rtl,
      maxLines: maxLines,
      maxLength: maxLength,
      keyboardType: isNumber ? TextInputType.number : TextInputType.multiline,
      style: GoogleFonts.cairo(color: AppColors.darkBrown, height: 1.6),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.cairo(color: AppColors.copper.withValues(alpha: 0.5), fontSize: 12),
        filled: true,
        fillColor: AppColors.cream,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: AppColors.copper, width: 2)),
      ),
    );
  }
}
