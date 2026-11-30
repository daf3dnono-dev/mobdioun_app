import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/app_colors.dart';
import '../widgets/suggested_writers_section.dart';
import '../services/explore_service.dart';
import 'user_profile_screen.dart';
import 'text_detail_screen.dart';
import 'tag_texts_screen.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  List<dynamic> _topTexts = [];
  List<dynamic> _trendingTexts = [];
  List<dynamic> _featuredWriters = [];
  List<dynamic> _topWriters = [];
  List<dynamic> _newWriters = [];
  List<dynamic> _trendingTags = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    final results = await Future.wait([
      ExploreService.getTopTexts(limit: 5),
      ExploreService.getFeaturedWriters(limit: 5),
      ExploreService.getTopWriters(),
      ExploreService.getTrendingTags(),
      ExploreService.getTrendingTexts(limit: 5),
      ExploreService.getNewWriters(limit: 10),
    ]);
    if (mounted) {
      setState(() {
        _topTexts = results[0];
        _featuredWriters = results[1];
        _topWriters = results[2];
        _trendingTags = results[3];
        _trendingTexts = results[4];
        _newWriters = results[5];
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
        title: Text('استكشف', style: GoogleFonts.amiri(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.darkBrown)),
        centerTitle: true,
      ),
      body: _isLoading
          ?  Center(child: CircularProgressIndicator(color: AppColors.copper))
          : RefreshIndicator(
              onRefresh: _load,
              color: AppColors.copper,
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 12),
                children: [
                  const SuggestedWritersSection(),
                  // الكتّاب المميزون
                  if (_featuredWriters.isNotEmpty) ...[
                    _sectionTitle('كتّاب مميزون', Icons.star, const Color(0xFFFFC107)),
                    SizedBox(
                      height: 130,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        reverse: true,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: _featuredWriters.length,
                        itemBuilder: (context, index) => _writerCard(_featuredWriters[index], showStar: true),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                  
                  if (_newWriters.isNotEmpty) ...[
                    _sectionTitle('كتّاب جدد', Icons.fiber_new, AppColors.copper),
                    SizedBox(
                      height: 130,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        reverse: true,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: _newWriters.length,
                        itemBuilder: (context, index) => _writerCard(_newWriters[index]),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],

                  // أكثر الكتّاب نشاطاً
                  if (_topWriters.isNotEmpty) ...[
                    _sectionTitle('أكثر الكتّاب نشاطاً', Icons.emoji_events, AppColors.copper),
                    SizedBox(
                      height: 130,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        reverse: true,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: _topWriters.length,
                        itemBuilder: (context, index) => _writerCard(_topWriters[index]),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],

                  // الأكثر تفاعلاً هذا الأسبوع
                  if (_trendingTexts.isNotEmpty) ...[
                    _sectionTitle('الأكثر تفاعلاً هذا الأسبوع', Icons.local_fire_department, AppColors.copper),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        children: _trendingTexts.take(5).map<Widget>((t) => _textCard(t)).toList(),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],

                  // الأكثر قراءة
                  if (_topTexts.isNotEmpty) ...[
                    _sectionTitle('الأكثر قراءة', Icons.trending_up, AppColors.darkBrown),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        children: _topTexts.take(5).map<Widget>((t) => _textCard(t)).toList(),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],

                  // الهاشتاجات الشائعة
                  if (_trendingTags.isNotEmpty) ...[
                    _sectionTitle('الهاشتاجات الشائعة', Icons.tag, AppColors.copper),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Wrap(
                        alignment: WrapAlignment.end,
                        spacing: 8,
                        runSpacing: 8,
                        children: _trendingTags.map<Widget>((t) => _tagChip(t)).toList(),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ],
              ),
            ),
    );
  }

  Widget _sectionTitle(String title, IconData icon, Color color) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Text(title, style: GoogleFonts.amiri(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.darkBrown)),
          const SizedBox(width: 8),
          Icon(icon, color: color, size: 22),
        ],
      ),
    );
  }

  Widget _writerCard(Map<String, dynamic> writer, {bool showStar = false}) {
    final fullName = writer['full_name'] ?? writer['username'] ?? 'مستخدم';
    final avatarUrl = writer['avatar_url'];
    final isVerified = writer['is_verified'] == true;
    final isMonthlyStar = writer['is_monthly_star'] == true;

    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => UserProfileScreen(userId: writer['id'], initialUser: writer)),
      ),
      child: Container(
        width: 100,
        margin: const EdgeInsets.only(left: 8),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: AppColors.cream,
          borderRadius: BorderRadius.circular(16),
          border: showStar ? Border.all(color: const Color(0xFFFFC107), width: 1.5) : null,
        ),
        child: Column(
          children: [
            Stack(
              children: [
                CircleAvatar(
                  radius: 32,
                  backgroundColor: AppColors.darkBeige,
                  backgroundImage: avatarUrl != null ? NetworkImage(avatarUrl) : null,
                  child: avatarUrl == null ?  Icon(Icons.person, color: AppColors.copper) : null,
                ),
                if (isMonthlyStar)
                  const Positioned(
                    bottom: 0, right: 0,
                    child: Icon(Icons.star, color: Color(0xFFFFC107), size: 18),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    fullName,
                    style: GoogleFonts.cairo(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.darkBrown),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (isVerified) ...[
                  const SizedBox(width: 2),
                   Icon(Icons.verified, color: AppColors.copper, size: 10),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _textCard(Map<String, dynamic> text) {
    final author = text['author'] ?? {};
    final fullName = author['full_name'] ?? author['username'] ?? 'مستخدم';
    final title = text['title'];
    final content = text['content'];

    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => TextDetailScreen(text: text)),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.cream,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (title != null && title.toString().isNotEmpty) ...[
              SizedBox(
                width: double.infinity,
                child: Text(
                  title,
                  style: GoogleFonts.amiri(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.darkBrown),
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.right,
                ),
              ),
              const SizedBox(height: 4),
            ],
            if (content != null) ...[
              SizedBox(
                width: double.infinity,
                child: Text(
                  content,
                  style: GoogleFonts.cairo(fontSize: 12, color: AppColors.mediumBrown, height: 1.6),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.right,
                ),
              ),
              const SizedBox(height: 6),
            ],
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Text('${text['views_count'] ?? 0}', style: GoogleFonts.cairo(fontSize: 11, color: AppColors.copper, fontWeight: FontWeight.bold)),
                    const SizedBox(width: 3),
                     Icon(Icons.visibility, size: 12, color: AppColors.copper),
                  ],
                ),
                Text('— $fullName', style: GoogleFonts.cairo(fontSize: 11, color: AppColors.mediumBrown)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _tagChip(Map<String, dynamic> tag) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => TagTextsScreen(tagName: tag['name'])),
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.cream,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.copper.withValues(alpha: 0.3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('${tag['texts_count'] ?? 0}', style: GoogleFonts.cairo(fontSize: 10, color: AppColors.mediumBrown)),
            const SizedBox(width: 4),
            Text('#${tag['name']}', style: GoogleFonts.cairo(fontSize: 12, color: AppColors.copper, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}
