import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/app_colors.dart';
import '../services/course_service.dart';
import 'course_detail_screen.dart';
import 'create_course_screen.dart';

class MyCoursesScreen extends StatefulWidget {
  const MyCoursesScreen({super.key});

  @override
  State<MyCoursesScreen> createState() => _MyCoursesScreenState();
}

class _MyCoursesScreenState extends State<MyCoursesScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<dynamic> _enrolledCourses = [];
  List<dynamic> _teachingCourses = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadPermission();
    _load();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  bool _canCreate = false;

  Future<void> _loadPermission() async {
    final u = await AuthService.refreshUser();
    if (!mounted || u == null) return;
    final isAdmin = (u['role']?.toString().toLowerCase()) == 'admin';
    setState(() => _canCreate = isAdmin || u['can_create_courses'] == true);
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    final results = await Future.wait([
      CourseService.getMyEnrolled(),
      CourseService.getMyTeaching(),
    ]);
    if (mounted) {
      setState(() {
        _enrolledCourses = results[0];
        _teachingCourses = results[1];
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.paperWhite,
      appBar: AppBar(
        backgroundColor: AppColors.paperWhite,
        elevation: 0,
        iconTheme:  IconThemeData(color: AppColors.darkBrown),
        title: Text('دوراتي', style: GoogleFonts.amiri(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.darkBrown)),
        centerTitle: true,
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.darkBrown,
          unselectedLabelColor: AppColors.copper,
          indicatorColor: AppColors.darkBrown,
          labelStyle: GoogleFonts.cairo(fontWeight: FontWeight.w900),
          tabs: [
            Tab(text: 'مسجّل (${_enrolledCourses.length})'),
            Tab(text: 'أُعلّم (${_teachingCourses.length})'),
          ],
        ),
      ),
      floatingActionButton: (_tabController.index == 1 && _canCreate)
          ? FloatingActionButton.extended(
              onPressed: () async {
                final result = await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const CreateCourseScreen()),
                );
                if (result == true) _load();
              },
              backgroundColor: AppColors.darkBrown,
              foregroundColor: AppColors.lightBeige,
              icon: const Icon(Icons.add),
              label: Text('دورة جديدة', style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
            )
          : null,
      body: _isLoading
          ?  Center(child: CircularProgressIndicator(color: AppColors.copper))
          : TabBarView(
              controller: _tabController,
              children: [
                _buildList(_enrolledCourses, '📚', 'لم تسجّل في أي دورة بعد', 'استكشف الدورات وابدأ التعلّم!'),
                _buildList(_teachingCourses, '🎓', 'لا توجد دورات أنشأتها', 'إنشاء الدورات متاح للمدرّبين المعتمدين من الإدارة'),
              ],
            ),
    );
  }

  Widget _buildList(List<dynamic> courses, String emoji, String title, String subtitle) {
    if (courses.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 60)),
            const SizedBox(height: 16),
            Text(title, style: GoogleFonts.cairo(fontSize: 16, color: AppColors.mediumBrown, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(subtitle, style: GoogleFonts.cairo(fontSize: 12, color: AppColors.copper)),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      color: AppColors.copper,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: courses.length,
        itemBuilder: (context, index) => _courseCard(courses[index]),
      ),
    );
  }

  Widget _courseCard(Map<String, dynamic> course) {
    final instructor = course['instructor'] ?? {};

    return GestureDetector(
      onTap: () async {
        await Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => CourseDetailScreen(courseId: course['id'], initialCourse: course)),
        );
        _load();
      },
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
            // حالة النشر (لو مش منشورة)
            if (course['is_published'] != true) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.copper.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text('مسودّة', style: GoogleFonts.cairo(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.copper)),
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
            // التقدم (لو مسجل)
            if (course['completed_lessons'] != null && course['lessons_count'] != null && course['lessons_count'] > 0) ...[
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: course['completed_lessons'] / course['lessons_count'],
                  backgroundColor: AppColors.darkBeige.withValues(alpha: 0.3),
                  color: AppColors.copper,
                  minHeight: 6,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${course['completed_lessons']}/${course['lessons_count']} مكتمل',
                style: GoogleFonts.cairo(fontSize: 10, color: AppColors.copper, fontWeight: FontWeight.bold),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
