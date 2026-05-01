import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/app_colors.dart';
import '../services/course_service.dart';
import 'user_profile_screen.dart';

class LessonScreen extends StatefulWidget {
  final Map<String, dynamic> lesson;
  final int lessonNumber;

  const LessonScreen({
    super.key,
    required this.lesson,
    required this.lessonNumber,
  });

  @override
  State<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends State<LessonScreen> {
  final _practiceController = TextEditingController();
  List<dynamic> _submissions = [];
  bool _isLoadingSubmissions = true;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _loadSubmissions();
  }

  @override
  void dispose() {
    _practiceController.dispose();
    super.dispose();
  }

  Future<void> _loadSubmissions() async {
    final list = await CourseService.getSubmissions(widget.lesson['id']);
    if (mounted) {
      setState(() {
        _submissions = list;
        _isLoadingSubmissions = false;
      });
    }
  }

  Future<void> _submit() async {
    final text = _practiceController.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('اكتب نصك أولاً', style: GoogleFonts.cairo()), backgroundColor: AppColors.error),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    final result = await CourseService.submitPractice(
      lessonId: widget.lesson['id'],
      content: text,
    );

    if (mounted) {
      setState(() => _isSubmitting = false);
      if (result['success']) {
        _practiceController.clear();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('تم إرسال تطبيقك! 🎉', style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
            backgroundColor: AppColors.darkBrown,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            margin: const EdgeInsets.all(16),
          ),
        );
        _loadSubmissions();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result['message'] ?? 'خطأ', style: GoogleFonts.cairo()), backgroundColor: AppColors.error),
        );
      }
    }
  }

  String _formatDate(String? dateStr) {
    if (dateStr == null) return '';
    try {
      final date = DateTime.parse(dateStr);
      final diff = DateTime.now().difference(date);
      if (diff.inMinutes < 60) return 'منذ ${diff.inMinutes} د';
      if (diff.inHours < 24) return 'منذ ${diff.inHours} س';
      if (diff.inDays < 7) return 'منذ ${diff.inDays} يوم';
      return '${date.day}/${date.month}/${date.year}';
    } catch (e) {
      return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final lesson = widget.lesson;
    final hasPractice = lesson['has_practice'] == true;
    final duration = lesson['duration_seconds'] ?? 0;
    final minutes = (duration / 60).ceil();

    return Scaffold(
      backgroundColor: AppColors.paperWhite,
      appBar: AppBar(
        backgroundColor: AppColors.paperWhite,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.darkBrown),
        title: Text('الدرس ${widget.lessonNumber}', style: GoogleFonts.amiri(fontSize: 20, fontWeight: FontWeight.w900, color: AppColors.darkBrown)),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            // العنوان
            SizedBox(
              width: double.infinity,
              child: Text(
                lesson['title'] ?? '',
                style: GoogleFonts.amiri(fontSize: 26, fontWeight: FontWeight.w900, color: AppColors.darkBrown),
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.right,
              ),
            ),
            if (lesson['description'] != null) ...[
              const SizedBox(height: 6),
              SizedBox(
                width: double.infinity,
                child: Text(
                  lesson['description'],
                  style: GoogleFonts.cairo(fontSize: 14, color: AppColors.mediumBrown, height: 1.6),
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.right,
                ),
              ),
            ],
            const SizedBox(height: 12),

            if (minutes > 0) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.cream,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('$minutes د', style: GoogleFonts.cairo(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.darkBrown)),
                    const SizedBox(width: 4),
                    const Icon(Icons.timer, size: 12, color: AppColors.copper),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            // فيديو/صوت
            if (lesson['video_url'] != null) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.cream,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  children: [
                    const Icon(Icons.play_circle_outline, size: 60, color: AppColors.copper),
                    const SizedBox(height: 8),
                    Text('فيديو الدرس', style: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.darkBrown)),
                    const SizedBox(height: 4),
                    Text(lesson['video_url'], style: GoogleFonts.cairo(fontSize: 11, color: AppColors.copper), maxLines: 1, overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            if (lesson['audio_url'] != null) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.cream,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.headphones, size: 32, color: AppColors.copper),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('الصوت', style: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.darkBrown)),
                          Text(lesson['audio_url'], style: GoogleFonts.cairo(fontSize: 10, color: AppColors.copper), maxLines: 1, overflow: TextOverflow.ellipsis),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            // المحتوى
            if (lesson['content'] != null && lesson['content'].toString().isNotEmpty) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.cream,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  lesson['content'],
                  style: GoogleFonts.cairo(fontSize: 14, color: AppColors.darkBrown, height: 1.8),
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.right,
                ),
              ),
              const SizedBox(height: 24),
            ],

            // التطبيق
            if (hasPractice) ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.copper.withValues(alpha: 0.1), AppColors.cream],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.copper.withValues(alpha: 0.3)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          lesson['practice_prompt'] ?? '✍️ اكتب نصك الآن',
                          style: GoogleFonts.amiri(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.darkBrown),
                          textDirection: TextDirection.rtl,
                        ),
                        const SizedBox(width: 8),
                        const Icon(Icons.edit_note, color: AppColors.copper, size: 28),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _practiceController,
                      textDirection: TextDirection.rtl,
                      maxLines: 8,
                      maxLength: 2000,
                      style: GoogleFonts.cairo(fontSize: 14, color: AppColors.darkBrown, height: 1.8),
                      decoration: InputDecoration(
                        hintText: 'اكتب نصك هنا...',
                        hintStyle: GoogleFonts.cairo(color: AppColors.copper.withValues(alpha: 0.5)),
                        filled: true,
                        fillColor: AppColors.paperWhite,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _isSubmitting ? null : _submit,
                        icon: _isSubmitting
                            ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: AppColors.lightBeige, strokeWidth: 2))
                            : const Icon(Icons.send),
                        label: Text(_isSubmitting ? 'جارٍ الإرسال...' : 'إرسال تطبيقي', style: GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.bold)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.darkBrown,
                          foregroundColor: AppColors.lightBeige,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // تطبيقات الزملاء
              if (_submissions.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text('تطبيقات الزملاء (${_submissions.length})', style: GoogleFonts.amiri(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.darkBrown)),
                ),
                const SizedBox(height: 12),
                ..._submissions.map((s) => _submissionCard(s)),
              ] else if (!_isLoadingSubmissions) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.cream,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    'لا توجد تطبيقات بعد. كن أول من يرسل!',
                    style: GoogleFonts.cairo(fontSize: 13, color: AppColors.mediumBrown),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _submissionCard(Map<String, dynamic> submission) {
    final user = submission['user'] ?? {};
    final isBest = submission['is_best'] == true;
    
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isBest ? const Color(0xFFFFF8E1) : AppColors.cream,
        borderRadius: BorderRadius.circular(16),
        border: isBest ? Border.all(color: const Color(0xFFFFC107), width: 1.5) : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (isBest) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFC107),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('أفضل تطبيق', style: GoogleFonts.cairo(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white)),
                      const SizedBox(width: 4),
                      const Icon(Icons.star, color: Colors.white, size: 12),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.favorite_border, size: 14, color: AppColors.copper),
                  const SizedBox(width: 4),
                  Text('${submission['likes_count'] ?? 0}', style: GoogleFonts.cairo(fontSize: 11, color: AppColors.copper)),
                ],
              ),
              GestureDetector(
                onTap: () {
                  if (user['id'] != null) {
                    Navigator.push(context, MaterialPageRoute(
                      builder: (_) => UserProfileScreen(userId: user['id'], initialUser: user),
                    ));
                  }
                },
                child: Row(
                  children: [
                    Text(user['full_name'] ?? user['username'] ?? '', style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.darkBrown)),
                    const SizedBox(width: 6),
                    CircleAvatar(
                      radius: 14,
                      backgroundColor: AppColors.darkBeige,
                      backgroundImage: user['avatar_url'] != null ? NetworkImage(user['avatar_url']) : null,
                      child: user['avatar_url'] == null ? const Icon(Icons.person, color: AppColors.copper, size: 14) : null,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: Text(
              submission['content'] ?? '',
              style: GoogleFonts.cairo(fontSize: 13, color: AppColors.darkBrown, height: 1.7),
              textDirection: TextDirection.rtl,
              textAlign: TextAlign.right,
            ),
          ),
          const SizedBox(height: 4),
          Text(_formatDate(submission['created_at']), style: GoogleFonts.cairo(fontSize: 10, color: AppColors.copper)),
        ],
      ),
    );
  }
}
