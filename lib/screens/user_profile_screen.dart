import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../utils/app_colors.dart';
import '../services/follow_service.dart';
import '../services/auth_service.dart';
import 'text_detail_screen.dart';

class UserProfileScreen extends StatefulWidget {
  final int userId;
  final Map<String, dynamic>? initialUser;

  const UserProfileScreen({
    super.key,
    required this.userId,
    this.initialUser,
  });

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  Map<String, dynamic>? _user;
  List<dynamic> _texts = [];
  bool _isLoading = true;
  bool _isFollowing = false;
  int _followersCount = 0;
  int _followingCount = 0;
  bool _isFollowLoading = false;
  bool _isOwnProfile = false;

  @override
  void initState() {
    super.initState();
    _user = widget.initialUser;
    _checkOwnProfile();
    _loadUserData();
    _loadFollowStatus();
  }

  Future<void> _checkOwnProfile() async {
    final currentUser = await AuthService.getUser();
    if (currentUser != null && currentUser['id'] == widget.userId) {
      setState(() => _isOwnProfile = true);
    }
  }

  Future<void> _loadFollowStatus() async {
    final status = await FollowService.getFollowStatus(widget.userId);
    if (mounted) {
      setState(() {
        _isFollowing = status['is_following'] ?? false;
        _followersCount = status['followers_count'] ?? 0;
        _followingCount = status['following_count'] ?? 0;
      });
    }
  }

  Future<void> _toggleFollow() async {
    setState(() => _isFollowLoading = true);
    final result = await FollowService.toggleFollow(widget.userId);
    if (mounted) {
      setState(() => _isFollowLoading = false);
      if (result['success']) {
        setState(() {
          _isFollowing = result['is_following'];
          _followersCount = result['followers_count'];
        });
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

  void _openMessages() {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.chat_bubble_outline, size: 60, color: AppColors.copper),
              const SizedBox(height: 16),
              Text(
                'قريباً',
                style: GoogleFonts.amiri(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  color: AppColors.darkBrown,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'نظام المراسلة قيد التطوير\nسيتاح لك قريباً التواصل المباشر مع الكتّاب',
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
                  onPressed: () => Navigator.pop(context),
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
  }

  Future<void> _loadUserData() async {
    setState(() => _isLoading = true);
    try {
      final response = await http.get(
        Uri.parse('${AppConstants.apiUrl}/texts/'),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200 && mounted) {
        final List<dynamic> allTexts = jsonDecode(utf8.decode(response.bodyBytes));
        final userTexts = allTexts.where((t) {
          final author = t['author'] ?? {};
          return author['id'] == widget.userId;
        }).toList();

        setState(() {
          _texts = userTexts;
          if (userTexts.isNotEmpty && _user == null) {
            _user = userTexts[0]['author'];
          }
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _formatDate(String? dateStr) {
    if (dateStr == null) return '';
    try {
      final date = DateTime.parse(dateStr);
      final now = DateTime.now();
      final diff = now.difference(date);
      if (diff.inMinutes < 60) return 'منذ ${diff.inMinutes} دقيقة';
      if (diff.inHours < 24) return 'منذ ${diff.inHours} ساعة';
      if (diff.inDays < 7) return 'منذ ${diff.inDays} يوم';
      return '${date.day}/${date.month}/${date.year}';
    } catch (e) {
      return '';
    }
  }

  int get _totalReads => _texts.fold(0, (sum, t) => sum + (t['views_count'] as int? ?? 0));

  @override
  Widget build(BuildContext context) {
    final fullName = _user?['full_name'] ?? _user?['username'] ?? 'مستخدم';
    final username = _user?['username'] ?? '';
    final bio = _user?['bio'];
    final specialty = _user?['specialty'];
    final avatarUrl = _user?['avatar_url'];
    final coverUrl = _user?['cover_url'];
    final isVerified = _user?['is_verified'] == true;

    return Scaffold(
      backgroundColor: AppColors.paperWhite,
      body: _isLoading && _user == null
          ? const Center(child: CircularProgressIndicator(color: AppColors.copper))
          : CustomScrollView(
              slivers: [
                SliverAppBar(
                  expandedHeight: coverUrl != null ? 150 : 0,
                  pinned: true,
                  backgroundColor: Colors.transparent,
                  surfaceTintColor: Colors.transparent,
                  scrolledUnderElevation: 0,
                  iconTheme: const IconThemeData(color: AppColors.lightBeige),
                  stretch: true,
                  flexibleSpace: FlexibleSpaceBar(
                    collapseMode: CollapseMode.parallax,
                    stretchModes: const [StretchMode.zoomBackground],
                    background: coverUrl != null
                        ? Stack(
                            fit: StackFit.expand,
                            children: [
                              Image.network(
                                coverUrl,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Container(
                                  decoration: const BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [AppColors.darkBrown, AppColors.mediumBrown],
                                    ),
                                  ),
                                ),
                                loadingBuilder: (context, child, loadingProgress) {
                                  if (loadingProgress == null) return child;
                                  return Container(
                                    decoration: const BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [AppColors.darkBrown, AppColors.mediumBrown],
                                      ),
                                    ),
                                  );
                                },
                              ),
                              // طبقة سوداء خفيفة لتحسين قراءة الأيقونات
                              Container(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Colors.black.withValues(alpha: 0.3),
                                      Colors.transparent,
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          )
                        : Container(
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                colors: [AppColors.darkBrown, AppColors.mediumBrown],
                              ),
                            ),
                          ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Transform.translate(
                          offset: const Offset(0, -48),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              // الأزرار (متابعة + مراسلة)
                              if (!_isOwnProfile)
                                Row(
                                  children: [
                                    // زر المراسلة
                                    Material(
                                      color: AppColors.cream,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      elevation: 2,
                                      child: InkWell(
                                        borderRadius: BorderRadius.circular(20),
                                        onTap: _openMessages,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                          decoration: BoxDecoration(
                                            border: Border.all(color: AppColors.darkBrown),
                                            borderRadius: BorderRadius.circular(20),
                                          ),
                                          child: const Icon(
                                            Icons.chat_bubble_outline,
                                            color: AppColors.darkBrown,
                                            size: 20,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    // زر المتابعة
                                    ElevatedButton(
                                      onPressed: _isFollowLoading ? null : _toggleFollow,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: _isFollowing
                                            ? AppColors.cream
                                            : AppColors.darkBrown,
                                        foregroundColor: _isFollowing
                                            ? AppColors.darkBrown
                                            : AppColors.lightBeige,
                                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(20),
                                          side: BorderSide(
                                            color: _isFollowing
                                                ? AppColors.darkBrown
                                                : Colors.transparent,
                                          ),
                                        ),
                                        elevation: _isFollowing ? 0 : 4,
                                      ),
                                      child: _isFollowLoading
                                          ? const SizedBox(
                                              width: 16,
                                              height: 16,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: AppColors.darkBrown,
                                              ),
                                            )
                                          : Text(
                                              _isFollowing ? 'متابَع' : 'متابعة',
                                              style: GoogleFonts.cairo(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w900,
                                              ),
                                            ),
                                    ),
                                  ],
                                ),
                              // الصورة الشخصية
                              Container(
                                width: 96,
                                height: 96,
                                decoration: BoxDecoration(
                                  color: AppColors.cream,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: AppColors.paperWhite, width: 4),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.darkBrown.withValues(alpha: 0.3),
                                      blurRadius: 20,
                                      offset: const Offset(0, 8),
                                    ),
                                  ],
                                ),
                                child: ClipOval(
                                  child: avatarUrl != null
                                      ? Image.network(avatarUrl, fit: BoxFit.cover)
                                      : const Icon(Icons.person, size: 50, color: AppColors.copper),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Transform.translate(
                          offset: const Offset(0, -30),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (isVerified) ...[
                                    const Icon(Icons.verified, color: AppColors.copper, size: 18),
                                    const SizedBox(width: 4),
                                  ],
                                  Text(
                                    fullName,
                                    style: GoogleFonts.amiri(
                                      fontSize: 22,
                                      fontWeight: FontWeight.w900,
                                      color: AppColors.darkBrown,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                specialty ?? '@$username',
                                style: GoogleFonts.cairo(fontSize: 13, color: AppColors.copper),
                              ),
                              if (bio != null) ...[
                                const SizedBox(height: 8),
                                Text(
                                  bio,
                                  style: GoogleFonts.cairo(
                                    fontSize: 13,
                                    color: AppColors.mediumBrown,
                                    height: 1.6,
                                  ),
                                  textDirection: TextDirection.rtl,
                                  textAlign: TextAlign.right,
                                ),
                              ],
                              const SizedBox(height: 16),
                              Row(
                                children: [
                                  _buildStat('$_followersCount', 'متابع'),
                                  const SizedBox(width: 8),
                                  _buildStat('$_followingCount', 'يتابع'),
                                  const SizedBox(width: 8),
                                  _buildStat('${_texts.length}', 'نصّاً'),
                                  const SizedBox(width: 8),
                                  _buildStat('$_totalReads', 'قراءة'),
                                ],
                              ),
                              const SizedBox(height: 24),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  Text(
                                    'النصوص',
                                    style: GoogleFonts.amiri(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w900,
                                      color: AppColors.darkBrown,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (_isLoading)
                  const SliverFillRemaining(
                    child: Center(child: CircularProgressIndicator(color: AppColors.copper)),
                  )
                else if (_texts.isEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(40),
                      child: Center(
                        child: Column(
                          children: [
                            Icon(Icons.article_outlined, size: 60, color: AppColors.copper.withValues(alpha: 0.5)),
                            const SizedBox(height: 12),
                            Text(
                              'لم ينشر نصوصاً بعد',
                              style: GoogleFonts.cairo(fontSize: 14, color: AppColors.mediumBrown),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                else
                  SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) => _buildTextCard(_texts[index]),
                      childCount: _texts.length,
                    ),
                  ),
                const SliverToBoxAdapter(child: SizedBox(height: 24)),
              ],
            ),
    );
  }

  Widget _buildStat(String value, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        decoration: BoxDecoration(
          color: AppColors.cream,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.darkBeige.withValues(alpha: 0.3)),
        ),
        child: Column(
          children: [
            Text(value, style: GoogleFonts.amiri(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.darkBrown)),
            Text(label, style: GoogleFonts.cairo(fontSize: 9, color: AppColors.copper)),
          ],
        ),
      ),
    );
  }

  Widget _buildTextCard(Map<String, dynamic> text) {
    final textType = text['text_type'] ?? '';
    final title = text['title'];
    final content = text['content'] ?? '';
    final wordCount = text['word_count'] ?? 0;
    final likesCount = text['likes_count'] ?? 0;
    final commentsCount = text['comments_count'] ?? 0;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      child: GestureDetector(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => TextDetailScreen(text: text)),
        ),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.cream,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.darkBeige.withValues(alpha: 0.3)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: AppColors.darkBrown, borderRadius: BorderRadius.circular(12)),
                    child: Text(textType, style: GoogleFonts.cairo(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.lightBeige)),
                  ),
                  Text(_formatDate(text['created_at']), style: GoogleFonts.cairo(fontSize: 11, color: AppColors.copper)),
                ],
              ),
              const SizedBox(height: 8),
              if (title != null && title.toString().isNotEmpty) ...[
                Text(
                  title,
                  style: GoogleFonts.amiri(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.darkBrown),
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.right,
                ),
                const SizedBox(height: 6),
              ],
              SizedBox(
                width: double.infinity,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Align(
                      alignment: Alignment.centerRight,
                      child: Text(
                        content,
                        style: GoogleFonts.cairo(fontSize: 13, color: AppColors.darkBrown, height: 1.6),
                        textDirection: TextDirection.rtl,
                        textAlign: TextAlign.right,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (content.length > 150) ...[
                      const SizedBox(height: 6),
                      Text(
                        'عرض المزيد...',
                        style: GoogleFonts.cairo(
                          fontSize: 12,
                          color: AppColors.copper,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(Icons.favorite_border, size: 16, color: AppColors.copper),
                  const SizedBox(width: 4),
                  Text('$likesCount', style: GoogleFonts.cairo(fontSize: 11, color: AppColors.mediumBrown, fontWeight: FontWeight.bold)),
                  const SizedBox(width: 12),
                  const Icon(Icons.chat_bubble_outline, size: 16, color: AppColors.copper),
                  const SizedBox(width: 4),
                  Text('$commentsCount', style: GoogleFonts.cairo(fontSize: 11, color: AppColors.mediumBrown, fontWeight: FontWeight.bold)),
                  const Spacer(),
                  Text('$wordCount كلمة', style: GoogleFonts.cairo(fontSize: 10, color: AppColors.copper)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
