import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/app_colors.dart';
import '../services/course_service.dart';
import 'support_screen.dart';
import 'create_course_screen.dart';
import '../services/auth_service.dart';
import 'course_detail_screen.dart';

class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key});

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  List<dynamic> _courses = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
    _loadPermission();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    final courses = await CourseService.getCourses();
    if (mounted) {
      setState(() {
        _courses = courses;
        _isLoading = false;
      });
    }
  }

  void _showNoPermissionDialog() {
    showDialog(
      context: context,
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
                  color: AppColors.copper.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child:  Icon(Icons.lock_outline, size: 60, color: AppColors.copper),
              ),
              const SizedBox(height: 16),
              Text(
                'ليس لديك تصريح',
                style: GoogleFonts.amiri(fontSize: 24, fontWeight: FontWeight.w900, color: AppColors.darkBrown),
              ),
              const SizedBox(height: 12),
              Text(
                'إنشاء الدورات يتطلب تصريحاً خاصاً من الإدارة.\nيرجى التواصل مع الدعم الفني للحصول على التصريح.',
                style: GoogleFonts.cairo(fontSize: 13, color: AppColors.mediumBrown, height: 1.8),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const SupportScreen()));
                  },
                  icon: const Icon(Icons.support_agent),
                  label: Text('تواصل مع الدعم', style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 14)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.darkBrown,
                    foregroundColor: AppColors.lightBeige,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text('إغلاق', style: GoogleFonts.cairo(color: AppColors.mediumBrown)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  bool _canCreate = false;

  Future<void> _loadPermission() async {
    final u = await AuthService.refreshUser();
    if (!mounted || u == null) return;
    final isAdmin = (u['role']?.toString().toLowerCase()) == 'admin';
    setState(() => _canCreate = isAdmin || u['can_create_courses'] == true);
  }

  Future<void> _tryCreateCourse() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const CreateCourseScreen()),
    );
    if (result == true) {
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.paperWhite,
      floatingActionButton: !_canCreate ? null : FloatingActionButton.extended(
        onPressed: _tryCreateCourse,
        backgroundColor: AppColors.darkBrown,
        foregroundColor: AppColors.lightBeige,
        icon: const Icon(Icons.add),
        label: Text('إنشاء دورة', style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('الدورات', style: GoogleFonts.amiri(fontSize: 24, fontWeight: FontWeight.w900, color: AppColors.darkBrown)),
                ],
              ),
            ),
            Expanded(
              child: _isLoading
                  ?  Center(child: CircularProgressIndicator(color: AppColors.copper))
                  : _courses.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.school_outlined, size: 80, color: AppColors.copper.withValues(alpha: 0.3)),
                              const SizedBox(height: 16),
                              Text('لا توجد دورات بعد', style: GoogleFonts.cairo(fontSize: 16, color: AppColors.mediumBrown, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 8),
                              Text('تابعنا لمعرفة الدورات الجديدة!', style: GoogleFonts.cairo(fontSize: 12, color: AppColors.copper)),
                            ],
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: _load,
                          color: AppColors.copper,
                          child: ListView.builder(
                            padding: const EdgeInsets.all(16),
                            itemCount: _courses.length,
                            itemBuilder: (context, index) => _courseCard(_courses[index]),
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _courseCard(Map<String, dynamic> course) {
    final instructor = course['instructor'] ?? {};
    
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => CourseDetailScreen(courseId: course['id'], initialCourse: course)),
      ),
      child: Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cream,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.darkBeige.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (course['is_featured'] == true) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFFFFC107).withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('مميزة', style: GoogleFonts.cairo(fontSize: 10, fontWeight: FontWeight.bold, color: const Color(0xFFFFC107))),
                  const SizedBox(width: 4),
                  const Icon(Icons.star, color: Color(0xFFFFC107), size: 12),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
          SizedBox(
            width: double.infinity,
            child: Text(
              course['title'] ?? '',
              style: GoogleFonts.amiri(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.darkBrown),
              textDirection: TextDirection.rtl,
              textAlign: TextAlign.right,
            ),
          ),
          if (course['description'] != null) ...[
            const SizedBox(height: 6),
            SizedBox(
              width: double.infinity,
              child: Text(
                course['description'],
                style: GoogleFonts.cairo(fontSize: 12, color: AppColors.mediumBrown, height: 1.6),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.right,
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(Icons.people, size: 14, color: AppColors.copper),
                  const SizedBox(width: 4),
                  Text('${course['students_count'] ?? 0}', style: GoogleFonts.cairo(fontSize: 11, color: AppColors.copper)),
                  const SizedBox(width: 12),
                  Icon(Icons.menu_book, size: 14, color: AppColors.copper),
                  const SizedBox(width: 4),
                  Text('${course['lessons_count'] ?? 0} دروس', style: GoogleFonts.cairo(fontSize: 11, color: AppColors.copper)),
                ],
              ),
              Row(
                children: [
                  Text(instructor['full_name'] ?? '', style: GoogleFonts.cairo(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.darkBrown)),
                  const SizedBox(width: 6),
                  CircleAvatar(
                    radius: 12,
                    backgroundColor: AppColors.darkBeige,
                    backgroundImage: instructor['avatar_url'] != null ? NetworkImage(instructor['avatar_url']) : null,
                    child: instructor['avatar_url'] == null ?  Icon(Icons.person, color: AppColors.copper, size: 12) : null,
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ),
    );
  }
}
