import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/app_colors.dart';
import '../services/course_service.dart';

class CreateCourseScreen extends StatefulWidget {
  const CreateCourseScreen({super.key});

  @override
  State<CreateCourseScreen> createState() => _CreateCourseScreenState();
}

class _CreateCourseScreenState extends State<CreateCourseScreen> {
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  String? _selectedCategory;
  String _selectedLevel = 'beginner';
  bool _isCreating = false;

  final List<String> _categories = ['شعر', 'نثر', 'قصة قصيرة', 'مقال', 'خاطرة', 'أساسيات الكتابة', 'أخرى'];
  
  final Map<String, String> _levels = {
    'beginner': 'مبتدئ',
    'intermediate': 'متوسط',
    'advanced': 'متقدم',
  };

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    if (_titleController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('يرجى إدخال عنوان الدورة', style: GoogleFonts.cairo()), backgroundColor: AppColors.error),
      );
      return;
    }

    setState(() => _isCreating = true);

    final result = await CourseService.createCourse(
      title: _titleController.text.trim(),
      description: _descController.text.trim().isNotEmpty ? _descController.text.trim() : null,
      category: _selectedCategory,
      level: _selectedLevel,
    );

    if (mounted) {
      setState(() => _isCreating = false);
      
      if (result['success']) {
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
                    decoration: const BoxDecoration(color: AppColors.cream, shape: BoxShape.circle),
                    child: const Icon(Icons.school, size: 60, color: AppColors.copper),
                  ),
                  const SizedBox(height: 16),
                  Text('تم إنشاء الدورة!', style: GoogleFonts.amiri(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.darkBrown)),
                  const SizedBox(height: 8),
                  Text(
                    'الآن يمكنك إضافة دروس وتفاصيل الدورة.\nستظهر للطلاب بعد نشرها.',
                    style: GoogleFonts.cairo(fontSize: 13, color: AppColors.mediumBrown, height: 1.6),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(context);
                        Navigator.pop(context, true);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.darkBrown,
                        foregroundColor: AppColors.lightBeige,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      ),
                      child: Text('متابعة', style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      } else if (result['no_permission'] == true) {
        Navigator.pop(context);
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
        title: Text('إنشاء دورة', style: GoogleFonts.amiri(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.darkBrown)),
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
                      'ابدأ رحلتك كمدرّب بإنشاء دورتك. ستتمكن لاحقاً من إضافة دروس قصيرة (2-5 دقايق) مع تطبيقات تفاعلية.',
                      style: GoogleFonts.cairo(fontSize: 13, color: AppColors.darkBrown, height: 1.6),
                      textDirection: TextDirection.rtl,
                      textAlign: TextAlign.right,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Icon(Icons.school, color: AppColors.copper, size: 32),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // العنوان
            Text('عنوان الدورة *', style: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.copper)),
            const SizedBox(height: 6),
            TextField(
              controller: _titleController,
              textDirection: TextDirection.rtl,
              maxLength: 100,
              style: GoogleFonts.amiri(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.darkBrown),
              decoration: InputDecoration(
                hintText: 'مثال: أساسيات كتابة الشعر',
                hintStyle: GoogleFonts.amiri(color: AppColors.copper.withValues(alpha: 0.5)),
                filled: true,
                fillColor: AppColors.cream,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 16),

            // الوصف
            Text('وصف الدورة', style: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.copper)),
            const SizedBox(height: 6),
            TextField(
              controller: _descController,
              textDirection: TextDirection.rtl,
              maxLines: 5,
              maxLength: 500,
              style: GoogleFonts.cairo(color: AppColors.darkBrown, height: 1.6),
              decoration: InputDecoration(
                hintText: 'اشرح ما سيتعلمه الطلاب...',
                hintStyle: GoogleFonts.cairo(color: AppColors.copper.withValues(alpha: 0.5)),
                filled: true,
                fillColor: AppColors.cream,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 16),

            // الفئة
            Text('الفئة', style: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.copper)),
            const SizedBox(height: 8),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              runSpacing: 8,
              children: _categories.map((cat) {
                final isSelected = _selectedCategory == cat;
                return GestureDetector(
                  onTap: () => setState(() => _selectedCategory = cat),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: isSelected ? AppColors.darkBrown : AppColors.cream,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: isSelected ? AppColors.darkBrown : AppColors.darkBeige.withValues(alpha: 0.3)),
                    ),
                    child: Text(cat, style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.bold, color: isSelected ? AppColors.lightBeige : AppColors.mediumBrown)),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),

            // المستوى
            Text('المستوى', style: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.copper)),
            const SizedBox(height: 8),
            Row(
              children: _levels.entries.map((entry) {
                final isSelected = _selectedLevel == entry.key;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: GestureDetector(
                      onTap: () => setState(() => _selectedLevel = entry.key),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: isSelected ? AppColors.copper : AppColors.cream,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: isSelected ? AppColors.copper : AppColors.darkBeige.withValues(alpha: 0.3)),
                        ),
                        child: Center(
                          child: Text(entry.value, style: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.bold, color: isSelected ? Colors.white : AppColors.mediumBrown)),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 32),

            // زر النشر
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton.icon(
                onPressed: _isCreating ? null : _create,
                icon: _isCreating
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: AppColors.lightBeige, strokeWidth: 2))
                    : const Icon(Icons.add_circle),
                label: Text(_isCreating ? 'جارٍ الإنشاء...' : 'إنشاء الدورة', style: GoogleFonts.cairo(fontSize: 16, fontWeight: FontWeight.bold)),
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
