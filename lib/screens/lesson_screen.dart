import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/app_colors.dart';
import '../services/course_service.dart';
import '../services/auth_service.dart';
import 'user_profile_screen.dart';

class LessonScreen extends StatefulWidget {
  final Map<String, dynamic> lesson;
  final int lessonNumber;
  final int? courseInstructorId;

  const LessonScreen({
    super.key,
    required this.lesson,
    required this.lessonNumber,
    this.courseInstructorId,
  });

  @override
  State<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends State<LessonScreen> {
  final _practiceController = TextEditingController();
  List<dynamic> _submissions = [];
  bool _isLoadingSubmissions = true;
  bool _isSubmitting = false;
  final Map<int, bool> _likedSubmissions = {};
  Map<String, dynamic> _reviewsCountInfo = {'count': 0, 'required': 2, 'can_proceed': false};
  int? _currentUserId;
  bool _isInstructor = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final user = await AuthService.getUser();
    if (mounted) {
      setState(() {
        _currentUserId = user?['id'];
        _isInstructor = widget.courseInstructorId == _currentUserId;
      });
    }
    await _loadSubmissions();
    await _loadReviewsCount();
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

  Future<void> _loadReviewsCount() async {
    final info = await CourseService.getMyReviewsCount(widget.lesson['id']);
    if (mounted) setState(() => _reviewsCountInfo = info);
  }

  Future<void> _submit() async {
    final text = _practiceController.text.trim();
    if (text.isEmpty) return;

    setState(() => _isSubmitting = true);
    final result = await CourseService.submitPractice(lessonId: widget.lesson['id'], content: text);

    if (mounted) {
      setState(() => _isSubmitting = false);
      if (result['success']) {
        _practiceController.clear();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('تم إرسال تطبيقك! 🎉', style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
            backgroundColor: AppColors.darkBrown,
          ),
        );
        _loadSubmissions();
      }
    }
  }

  Future<void> _toggleLike(int submissionId, int index) async {
    setState(() {
      final wasLiked = _likedSubmissions[submissionId] ?? false;
      _likedSubmissions[submissionId] = !wasLiked;
      _submissions[index]['likes_count'] = (_submissions[index]['likes_count'] ?? 0) + (wasLiked ? -1 : 1);
    });
    final result = await CourseService.toggleSubmissionLike(submissionId);
    if (mounted && result['success']) {
      setState(() {
        _likedSubmissions[submissionId] = result['is_liked'];
        _submissions[index]['likes_count'] = result['likes_count'];
      });
    }
  }

  Future<void> _writeFeedback(Map<String, dynamic> submission) async {
    final c = TextEditingController(text: (submission['teacher_feedback'] ?? '').toString());
    final v = await showDialog<String>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('ملاحظتك على التطبيق'),
          content: TextField(controller: c, maxLines: 5, maxLength: 1500, decoration: const InputDecoration(hintText: 'اكتب ملاحظة بنّاءة للطالب')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
            TextButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: const Text('حفظ')),
          ],
        ),
      ),
    );
    if (v == null) return;
    final ok = await CourseService.teacherFeedback(submission['id'], v);
    if (!mounted) return;
    if (ok) {
      setState(() => submission['teacher_feedback'] = v.isEmpty ? null : v);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذّر الحفظ')));
    }
  }

  Future<void> _markBest(int submissionId) async {
    final result = await CourseService.markBestSubmission(submissionId);
    if (mounted && result['success']) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result['is_best'] ? 'تم تحديد كأفضل تطبيق ⭐' : 'تم إلغاء التحديد', style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
          backgroundColor: AppColors.darkBrown,
        ),
      );
      _loadSubmissions();
    }
  }

  Future<void> _showReviewDialog(int submissionId) async {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('نقد بنّاء', style: GoogleFonts.amiri(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.darkBrown)),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                textDirection: TextDirection.rtl,
                maxLines: 5,
                maxLength: 500,
                style: GoogleFonts.cairo(color: AppColors.darkBrown),
                decoration: InputDecoration(
                  hintText: 'اكتب نقدك هنا...',
                  hintStyle: GoogleFonts.cairo(color: AppColors.copper.withValues(alpha: 0.6)),
                  filled: true,
                  fillColor: AppColors.cream,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(context), child: Text('إلغاء', style: GoogleFonts.cairo(color: AppColors.darkBrown)))),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () async {
                        final text = controller.text.trim();
                        if (text.isEmpty) return;
                        Navigator.pop(context);
                        final result = await CourseService.createPeerReview(submissionId, text);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(result['success'] ? 'تم إرسال النقد ✓' : (result['message'] ?? 'خطأ'), style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
                              backgroundColor: result['success'] ? AppColors.darkBrown : AppColors.error,
                            ),
                          );
                          if (result['success']) _loadReviewsCount();
                        }
                      },
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.darkBrown, foregroundColor: AppColors.lightBeige),
                      child: Text('إرسال', style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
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

  String _formatDate(String? dateStr) {
    if (dateStr == null) return '';
    try {
      final date = DateTime.parse(dateStr);
      final diff = DateTime.now().difference(date);
      if (diff.inMinutes < 60) return 'منذ ${diff.inMinutes} د';
      if (diff.inHours < 24) return 'منذ ${diff.inHours} س';
      return 'منذ ${diff.inDays} يوم';
    } catch (e) {
      return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final lesson = widget.lesson;
    final hasPractice = lesson['has_practice'] == true;
    final reviewsCount = _reviewsCountInfo['count'] ?? 0;
    final canProceed = _reviewsCountInfo['can_proceed'] == true;

    return Scaffold(
      backgroundColor: AppColors.paperWhite,
      appBar: AppBar(
        backgroundColor: AppColors.paperWhite,
        elevation: 0,
        iconTheme:  IconThemeData(color: AppColors.darkBrown),
        title: Text('الدرس ${widget.lessonNumber}', style: GoogleFonts.amiri(fontSize: 20, fontWeight: FontWeight.w900, color: AppColors.darkBrown)),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            SizedBox(
              width: double.infinity,
              child: Text(
                lesson['title'] ?? '',
                style: GoogleFonts.amiri(fontSize: 26, fontWeight: FontWeight.w900, color: AppColors.darkBrown),
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.right,
              ),
            ),
            const SizedBox(height: 16),

            if (lesson['content'] != null && lesson['content'].toString().isNotEmpty) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: AppColors.cream, borderRadius: BorderRadius.circular(20)),
                child: Text(
                  lesson['content'],
                  style: GoogleFonts.cairo(fontSize: 14, color: AppColors.darkBrown, height: 1.8),
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.right,
                ),
              ),
              const SizedBox(height: 24),
            ],

            if (hasPractice) ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.copper.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.copper.withValues(alpha: 0.3)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      lesson['practice_prompt'] ?? '✍️ اكتب نصك الآن',
                      style: GoogleFonts.amiri(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.darkBrown),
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
                        icon: const Icon(Icons.send),
                        label: Text(_isSubmitting ? 'جارٍ...' : 'إرسال تطبيقي', style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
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
              const SizedBox(height: 16),

              // شريط النقد
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: canProceed ? AppColors.copper.withValues(alpha: 0.15) : AppColors.lightBeige.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Icon(canProceed ? Icons.check_circle : Icons.handshake, color: canProceed ? AppColors.copper : AppColors.mediumBrown),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('النقد المتبادل', style: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.darkBrown)),
                          Text(
                            canProceed ? 'تم! يمكنك التقدم ✓' : 'انقد $reviewsCount/2 من تطبيقات زملائك',
                            style: GoogleFonts.cairo(fontSize: 11, color: canProceed ? AppColors.copper : AppColors.mediumBrown),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              if (_submissions.isNotEmpty) ...[
                Text('تطبيقات الزملاء (${_submissions.length})', style: GoogleFonts.amiri(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.darkBrown)),
                const SizedBox(height: 12),
                ..._submissions.asMap().entries.map((e) => _submissionCard(e.value, e.key)),
              ] else if (!_isLoadingSubmissions) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(color: AppColors.cream, borderRadius: BorderRadius.circular(16)),
                  child: Text('لا توجد تطبيقات بعد. كن أول!', style: GoogleFonts.cairo(fontSize: 13, color: AppColors.mediumBrown), textAlign: TextAlign.center),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _submissionCard(Map<String, dynamic> submission, int index) {
    final user = submission['user'] ?? {};
    final isBest = submission['is_best'] == true;
    final submissionId = submission['id'];
    final isOwn = user['id'] == _currentUserId;
    final isLiked = _likedSubmissions[submissionId] ?? false;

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
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(color: const Color(0xFFFFC107), borderRadius: BorderRadius.circular(10)),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('أفضل تطبيق', style: GoogleFonts.cairo(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.onAccent)),
                  const SizedBox(width: 4),
                  Icon(Icons.star, color: AppColors.onAccent, size: 12),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
          GestureDetector(
            onTap: () {
              if (user['id'] != null) {
                Navigator.push(context, MaterialPageRoute(
                  builder: (_) => UserProfileScreen(userId: user['id'], initialUser: user),
                ));
              }
            },
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(user['full_name'] ?? user['username'] ?? '', style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.darkBrown)),
                const SizedBox(width: 6),
                CircleAvatar(
                  radius: 14,
                  backgroundColor: AppColors.darkBeige,
                  backgroundImage: user['avatar_url'] != null ? NetworkImage(user['avatar_url']) : null,
                  child: user['avatar_url'] == null ?  Icon(Icons.person, color: AppColors.copper, size: 14) : null,
                ),
              ],
            ),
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
          if ((submission['teacher_feedback'] ?? '').toString().isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.copper.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text('ملاحظة المدرّب: ${submission['teacher_feedback']}',
                  textDirection: TextDirection.rtl,
                  style: GoogleFonts.cairo(fontSize: 12, height: 1.7, fontWeight: FontWeight.bold, color: AppColors.darkBrown)),
            ),
          ],
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(_formatDate(submission['created_at']), style: GoogleFonts.cairo(fontSize: 10, color: AppColors.copper)),
              Row(
                children: [
                  GestureDetector(
                    onTap: () => _toggleLike(submissionId, index),
                    child: Row(
                      children: [
                        Icon(isLiked ? Icons.favorite : Icons.favorite_border, size: 18, color: isLiked ? AppColors.error : AppColors.copper),
                        const SizedBox(width: 4),
                        Text('${submission['likes_count'] ?? 0}', style: GoogleFonts.cairo(fontSize: 11, color: AppColors.copper)),
                      ],
                    ),
                  ),
                  if (!isOwn) ...[
                    const SizedBox(width: 12),
                    GestureDetector(
                      onTap: () => _showReviewDialog(submissionId),
                      child: Row(
                        children: [
                           Icon(Icons.rate_review_outlined, size: 18, color: AppColors.copper),
                          const SizedBox(width: 4),
                          Text('نقد', style: GoogleFonts.cairo(fontSize: 11, color: AppColors.copper, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ],
                  if (_isInstructor) ...[
                    const SizedBox(width: 12),
                    GestureDetector(
                      onTap: () => _writeFeedback(submission),
                      child: Row(
                        children: [
                          Icon(Icons.edit_note, size: 18, color: AppColors.copper),
                          const SizedBox(width: 4),
                          Text('ملاحظة', style: GoogleFonts.cairo(fontSize: 11, color: AppColors.copper, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    GestureDetector(
                      onTap: () => _markBest(submissionId),
                      child: Row(
                        children: [
                          Icon(isBest ? Icons.star : Icons.star_outline, size: 18, color: const Color(0xFFFFC107)),
                          const SizedBox(width: 4),
                          Text(isBest ? 'إلغاء' : 'الأفضل', style: GoogleFonts.cairo(fontSize: 11, color: const Color(0xFFFFC107), fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
