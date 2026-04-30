import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/app_colors.dart';
import '../services/text_service.dart';

class EditTextScreen extends StatefulWidget {
  final Map<String, dynamic> text;

  const EditTextScreen({super.key, required this.text});

  @override
  State<EditTextScreen> createState() => _EditTextScreenState();
}

class _EditTextScreenState extends State<EditTextScreen> {
  late TextEditingController _titleController;
  late TextEditingController _contentController;
  bool _isSaving = false;
  bool _hasChanges = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.text['title'] ?? '');
    _contentController = TextEditingController(text: widget.text['content'] ?? '');
    
    _titleController.addListener(_checkChanges);
    _contentController.addListener(_checkChanges);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  void _checkChanges() {
    final originalTitle = widget.text['title'] ?? '';
    final originalContent = widget.text['content'] ?? '';
    final changed = _titleController.text != originalTitle ||
                    _contentController.text != originalContent;
    if (changed != _hasChanges) {
      setState(() => _hasChanges = changed);
    }
  }

  Future<bool> _onWillPop() async {
    if (!_hasChanges) return true;
    
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.warning_amber, size: 50, color: AppColors.copper),
              const SizedBox(height: 12),
              Text('تعديلات غير محفوظة', style: GoogleFonts.amiri(fontSize: 20, fontWeight: FontWeight.w900, color: AppColors.darkBrown)),
              const SizedBox(height: 8),
              Text('هل تريد الخروج بدون حفظ؟', style: GoogleFonts.cairo(fontSize: 13, color: AppColors.mediumBrown), textAlign: TextAlign.center),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(context, false), child: Text('البقاء', style: GoogleFonts.cairo(color: AppColors.darkBrown)))),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context, true),
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
                      child: Text('خروج', style: GoogleFonts.cairo(color: Colors.white, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    return result ?? false;
  }

  Future<void> _save() async {
    if (_contentController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('المحتوى لا يمكن أن يكون فارغاً', style: GoogleFonts.cairo()), backgroundColor: AppColors.error),
      );
      return;
    }

    setState(() => _isSaving = true);

    final result = await TextService.updateText(
      textId: widget.text['id'],
      content: _contentController.text.trim(),
      title: _titleController.text.trim(),
    );

    if (mounted) {
      setState(() => _isSaving = false);
      if (result['success']) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('تم حفظ التعديلات', style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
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
    final textType = widget.text['text_type'] ?? '';

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final shouldPop = await _onWillPop();
        if (shouldPop && context.mounted) Navigator.pop(context);
      },
      child: Scaffold(
        backgroundColor: AppColors.paperWhite,
        appBar: AppBar(
          backgroundColor: AppColors.paperWhite,
          elevation: 0,
          iconTheme: const IconThemeData(color: AppColors.darkBrown),
          title: Text(
            'تعديل $textType',
            style: GoogleFonts.amiri(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.darkBrown),
          ),
          centerTitle: true,
          actions: [
            if (_hasChanges)
              TextButton(
                onPressed: _isSaving ? null : _save,
                child: _isSaving
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.copper))
                    : Text('حفظ', style: GoogleFonts.cairo(color: AppColors.copper, fontWeight: FontWeight.w900, fontSize: 14)),
              ),
          ],
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              // العنوان
              Text('العنوان (اختياري)', style: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.copper)),
              const SizedBox(height: 6),
              TextField(
                controller: _titleController,
                textDirection: TextDirection.rtl,
                maxLength: 100,
                style: GoogleFonts.amiri(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.darkBrown),
                decoration: InputDecoration(
                  hintText: 'عنوان النص...',
                  hintStyle: GoogleFonts.amiri(color: AppColors.copper.withValues(alpha: 0.5)),
                  filled: true,
                  fillColor: AppColors.cream,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: AppColors.copper, width: 2)),
                ),
              ),
              const SizedBox(height: 16),

              // المحتوى
              Text('المحتوى', style: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.copper)),
              const SizedBox(height: 6),
              TextField(
                controller: _contentController,
                textDirection: TextDirection.rtl,
                maxLines: 15,
                style: GoogleFonts.cairo(fontSize: 15, color: AppColors.darkBrown, height: 1.8),
                decoration: InputDecoration(
                  hintText: 'اكتب نصك هنا...',
                  hintStyle: GoogleFonts.cairo(color: AppColors.copper.withValues(alpha: 0.5)),
                  filled: true,
                  fillColor: AppColors.cream,
                  alignLabelWithHint: true,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: AppColors.copper, width: 2)),
                ),
              ),
              const SizedBox(height: 16),

              // زر الحفظ الكبير
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton.icon(
                  onPressed: _isSaving || !_hasChanges ? null : _save,
                  icon: _isSaving
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: AppColors.lightBeige, strokeWidth: 2))
                      : const Icon(Icons.save),
                  label: Text(
                    _isSaving ? 'جارٍ الحفظ...' : 'حفظ التعديلات',
                    style: GoogleFonts.cairo(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _hasChanges ? AppColors.darkBrown : AppColors.darkBeige,
                    foregroundColor: AppColors.lightBeige,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
                    elevation: _hasChanges ? 4 : 0,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
