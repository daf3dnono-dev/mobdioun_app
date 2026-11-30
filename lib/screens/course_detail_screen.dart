import 'package:share_plus/share_plus.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/app_colors.dart';
import '../services/course_service.dart';
import '../services/auth_service.dart';
import 'user_profile_screen.dart';
import 'add_lesson_screen.dart';
import 'lesson_screen.dart';

class CourseDetailScreen extends StatefulWidget {
  final int courseId;
  final Map<String, dynamic>? initialCourse;

  const CourseDetailScreen({
    super.key,
    required this.courseId,
    this.initialCourse,
  });

  @override
  State<CourseDetailScreen> createState() => _CourseDetailScreenState();
}

class _CourseDetailScreenState extends State<CourseDetailScreen> {
  Map<String, dynamic>? _course;
  List<dynamic> _lessons = [];
  bool _isLoading = true;
  bool _isOwner = false;
  bool _isEnrolling = false;

  @override
  void initState() {
    super.initState();
    _course = widget.initialCourse;
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    final results = await Future.wait([
      CourseService.getCourse(widget.courseId),
      CourseService.getLessons(widget.courseId),
      AuthService.getUser(),
    ]);
    
    if (mounted) {
      final course = results[0] as Map<String, dynamic>?;
      final lessons = results[1] as List<dynamic>;
      final user = results[2] as Map<String, dynamic>?;
      
      setState(() {
        _course = course;
        _lessons = lessons;
        _isOwner = course != null && user != null && course['instructor']?['id'] == user['id'];
        _isLoading = false;
      });
    }
  }

  Future<void> _claimCertificate() async {
    final r = await CourseService.claimCertificate(widget.courseId);
    if (!mounted) return;
    if (r['success'] == true) {
      await SharePlus.instance.share(ShareParams(text: 'شهادة إتمام دورة على مبدعون: ${r['url']}'));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text((r['message'] ?? 'خطأ').toString())));
    }
  }

  Future<void> _enroll() async {
    setState(() => _isEnrolling = true);
    final success = await CourseService.enroll(widget.courseId);
    if (mounted) {
      setState(() => _isEnrolling = false);
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('تم التسجيل في الدورة! 🎓', style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
            backgroundColor: AppColors.darkBrown,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            margin: const EdgeInsets.all(16),
          ),
        );
        _load();
      }
    }
  }

  String _getLevelLabel(String? level) {
    switch (level) {
      case 'beginner': return 'مبتدئ';
      case 'intermediate': return 'متوسط';
      case 'advanced': return 'متقدم';
      default: return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading && _course == null) {
      return Scaffold(
        backgroundColor: AppColors.paperWhite,
        body:  Center(child: CircularProgressIndicator(color: AppColors.copper)),
      );
    }

    final course = _course ?? {};
    final instructor = course['instructor'] ?? {};
    final isEnrolled = course['is_enrolled'] == true;

    return Scaffold(
      backgroundColor: AppColors.paperWhite,
      appBar: AppBar(
        backgroundColor: AppColors.paperWhite,
        elevation: 0,
        iconTheme:  IconThemeData(color: AppColors.darkBrown),
        title: Text('الدورة', style: GoogleFonts.amiri(fontSize: 20, fontWeight: FontWeight.w900, color: AppColors.darkBrown)),
        centerTitle: true,
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        color: AppColors.copper,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              // العنوان والمعلومات
              if (course['is_featured'] == true) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFC107).withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('دورة مميزة', style: GoogleFonts.cairo(fontSize: 11, fontWeight: FontWeight.bold, color: const Color(0xFFFFC107))),
                      const SizedBox(width: 4),
                      const Icon(Icons.star, color: Color(0xFFFFC107), size: 14),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],

              SizedBox(
                width: double.infinity,
                child: Text(
                  course['title'] ?? '',
                  style: GoogleFonts.amiri(fontSize: 26, fontWeight: FontWeight.w900, color: AppColors.darkBrown),
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.right,
                ),
              ),
              if (course['description'] != null) ...[
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: Text(
                    course['description'],
                    style: GoogleFonts.cairo(fontSize: 14, color: AppColors.mediumBrown, height: 1.8),
                    textDirection: TextDirection.rtl,
                    textAlign: TextAlign.right,
                  ),
                ),
              ],
              const SizedBox(height: 16),

              // المعلومات السريعة
              Row(
                children: [
                  _statChip(Icons.people, '${course['students_count'] ?? 0} طالب'),
                  const SizedBox(width: 8),
                  _statChip(Icons.menu_book, '${course['lessons_count'] ?? 0} دروس'),
                  const SizedBox(width: 8),
                  if (course['level'] != null)
                    _statChip(Icons.signal_cellular_alt, _getLevelLabel(course['level'])),
                ],
              ),
              const SizedBox(height: 20),

              // المدرب
              GestureDetector(
                onTap: () {
                  if (instructor['id'] != null) {
                    Navigator.push(context, MaterialPageRoute(
                      builder: (_) => UserProfileScreen(userId: instructor['id'], initialUser: instructor),
                    ));
                  }
                },
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.cream,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text('المدرّب', style: GoogleFonts.cairo(fontSize: 11, color: AppColors.copper, fontWeight: FontWeight.bold)),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                if (instructor['is_verified'] == true) ...[
                                   Icon(Icons.verified, color: AppColors.copper, size: 14),
                                  const SizedBox(width: 4),
                                ],
                                Text(instructor['full_name'] ?? instructor['username'] ?? '', style: GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.darkBrown)),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      CircleAvatar(
                        radius: 24,
                        backgroundColor: AppColors.darkBeige,
                        backgroundImage: instructor['avatar_url'] != null ? NetworkImage(instructor['avatar_url']) : null,
                        child: instructor['avatar_url'] == null ?  Icon(Icons.person, color: AppColors.copper) : null,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // زر الاشتراك / المدرب
              if (_isOwner) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.copper.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.copper.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    children: [
                       Icon(Icons.school, color: AppColors.copper),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'هذه دورتك. يمكنك إضافة دروس وتعديلها.',
                          style: GoogleFonts.cairo(fontSize: 12, color: AppColors.darkBrown, fontWeight: FontWeight.bold),
                          textDirection: TextDirection.rtl,
                          textAlign: TextAlign.right,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      final result = await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => AddLessonScreen(
                            courseId: widget.courseId,
                            currentLessonsCount: _lessons.length,
                          ),
                        ),
                      );
                      if (result == true) _load();
                    },
                    icon: const Icon(Icons.add),
                    label: Text('إضافة درس', style: GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.darkBrown,
                      foregroundColor: AppColors.lightBeige,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    ),
                  ),
                ),
              ] else if (isEnrolled) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.copper.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                       Icon(Icons.check_circle, color: AppColors.copper),
                      const SizedBox(width: 8),
                      Text('أنت مسجّل في هذه الدورة', style: GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.copper)),
                    ],
                  ),
                ),
                if (!_isOwner)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _claimCertificate,
                        icon: const Icon(Icons.workspace_premium),
                        label: Text('شهادة الإتمام', style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ),
              ] else ...[
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _isEnrolling ? null : _enroll,
                    icon: _isEnrolling
                        ?  SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.lightBeige))
                        : const Icon(Icons.school),
                    label: Text(_isEnrolling ? 'جارٍ التسجيل...' : 'سجّل في الدورة', style: GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.darkBrown,
                      foregroundColor: AppColors.lightBeige,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 24),

              // قائمة الدروس
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  'الدروس (${_lessons.length})',
                  style: GoogleFonts.amiri(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.darkBrown),
                ),
              ),
              const SizedBox(height: 12),

              if (_lessons.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(40),
                  decoration: BoxDecoration(
                    color: AppColors.cream,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    children: [
                      Icon(Icons.menu_book, size: 60, color: AppColors.copper.withValues(alpha: 0.4)),
                      const SizedBox(height: 12),
                      Text('لا توجد دروس بعد', style: GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.mediumBrown)),
                    ],
                  ),
                )
              else
                ..._lessons.asMap().entries.map((entry) => _lessonCard(entry.value, entry.key + 1, isEnrolled || _isOwner)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.cream,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: GoogleFonts.cairo(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.darkBrown)),
          const SizedBox(width: 4),
          Icon(icon, size: 12, color: AppColors.copper),
        ],
      ),
    );
  }

  Widget _lessonCard(Map<String, dynamic> lesson, int number, bool canAccess) {
    final duration = lesson['duration_seconds'] ?? 0;
    final minutes = (duration / 60).ceil();
    
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: AppColors.cream,
        borderRadius: BorderRadius.circular(16),
      ),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: canAccess ? AppColors.copper : AppColors.darkBeige,
          child: canAccess
              ? Text('$number', style: GoogleFonts.cairo(fontWeight: FontWeight.bold, color: AppColors.onAccent))
              :  Icon(Icons.lock, color: AppColors.mediumBrown, size: 16),
        ),
        title: Text(
          lesson['title'] ?? '',
          style: GoogleFonts.cairo(fontWeight: FontWeight.bold, color: AppColors.darkBrown),
          textDirection: TextDirection.rtl,
        ),
        subtitle: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text(
              minutes > 0 ? '$minutes د' : '',
              style: GoogleFonts.cairo(fontSize: 11, color: AppColors.copper),
            ),
            if (lesson['has_practice'] == true) ...[
              const SizedBox(width: 8),
              Text('• تطبيق', style: GoogleFonts.cairo(fontSize: 11, color: AppColors.copper, fontWeight: FontWeight.bold)),
            ],
          ],
        ),
        onTap: canAccess
            ? () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => LessonScreen(
                      lesson: lesson,
                      lessonNumber: number,
                      courseInstructorId: _course?['instructor']?['id'],
                    ),
                  ),
                );
              }
            : null,
      ),
    );
  }
}
