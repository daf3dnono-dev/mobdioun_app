import 'ask_writer_screen.dart';
import 'package:flutter/material.dart';
import '../widgets/mod_sheet.dart';
import '../utils/join_date.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../utils/app_colors.dart';
import '../services/mute_service.dart';
import '../widgets/series_strip.dart';
import '../widgets/lists_strip.dart';
import '../services/follow_service.dart';
import '../services/auth_service.dart';
import '../services/community_service.dart';
import 'text_detail_screen.dart';
import 'followers_screen.dart';
import '../widgets/profile_header.dart';
import 'chat_screen.dart';
import '../widgets/report_sheet.dart';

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

  bool _viewerIsAdmin = false;

  // تاريخ الانضمام عام: نجلبه إن لم يكن في بيانات المستخدم الأولية
  Future<void> _ensureJoinDate() async {
    if (_user != null && _user!['created_at'] != null) return;
    try {
      final r = await http.get(Uri.parse('${AppConstants.apiUrl}/users/${widget.userId}/joined')).timeout(const Duration(seconds: 8));
      if (r.statusCode == 200 && mounted) {
        final d = jsonDecode(r.body);
        setState(() => _user = {...?_user, 'created_at': d['created_at']});
      }
    } catch (_) {}
  }

  Future<void> _checkOwnProfile() async {
    final currentUser = await AuthService.getUser();
    if (currentUser != null && currentUser['id'] == widget.userId) {
      setState(() => _isOwnProfile = true);
    }
    if (currentUser != null && '${currentUser['role']}'.toLowerCase().contains('admin') && mounted) {
      setState(() => _viewerIsAdmin = true);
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
      }
    }
  }

  void _openMessages() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ChatScreen(userId: widget.userId, user: _user)),
    );
  }

  Future<void> _loadUserData() async {
    setState(() => _isLoading = true);
    try {
      final response = await http.get(
        Uri.parse('${AppConstants.apiUrl}/texts/?author_id=${widget.userId}&limit=100'),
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
        _ensureJoinDate();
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
    return Scaffold(
      backgroundColor: AppColors.paperWhite,
      body: _isLoading && _user == null
          ?  Center(child: CircularProgressIndicator(color: AppColors.copper))
          : SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 24),
              child: Column(
                children: [
                  ProfileHeader(
                    cover: _buildHeader(),
                    user: _user,
                    followers: _followersCount,
                    following: _followingCount,
                    textsCount: _texts.length,
                    reads: _totalReads,
                    onFollowers: () => _openFollowers(0),
                    onFollowing: () => _openFollowers(1),
                    actions: _isOwnProfile
                        ? const SizedBox.shrink()
                        : Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              ProfileCircleBtn(icon: Icons.chat_bubble_outline, onTap: _openMessages),
                              const SizedBox(width: 8),
                              ProfilePillBtn(
                                label: _isFollowing ? 'متابَع' : 'متابعة',
                                filled: !_isFollowing,
                                loading: _isFollowLoading,
                                onTap: _toggleFollow,
                              ),
                            ],
                          ),
                  ),
                  SeriesStrip(userId: widget.userId),
                  ListsStrip(userId: widget.userId),
                  _buildProfileInfo(),
                ],
              ),
            ),
    );
  }

  Widget _buildHeader() {
    final coverUrl = _user?['cover_url'];
    return Stack(
      children: [
        Container(
          height: 160,
          decoration: BoxDecoration(
            gradient:  LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [AppColors.darkBrown, AppColors.mediumBrown],
            ),
            image: coverUrl != null
                ? DecorationImage(image: NetworkImage(coverUrl), fit: BoxFit.cover)
                : null,
          ),
        ),
        Positioned(
          top: 16,
          right: 16,
          child: SafeArea(
            child: Material(
              color: AppColors.lightBeige.withValues(alpha: 0.2),
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => Navigator.pop(context),
                child:  SizedBox(
                  width: 40,
                  height: 40,
                  child: Icon(Icons.arrow_forward, color: AppColors.paperWhite),
                ),
              ),
            ),
          ),
        ),
        // زر الخيارات (يسار) - فقط للمستخدمين الآخرين
        if (!_isOwnProfile)
          Positioned(
            top: 16,
            left: 16,
            child: SafeArea(
              child: Material(
                color: AppColors.lightBeige.withValues(alpha: 0.2),
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: _showUserOptions,
                  child:  SizedBox(
                    width: 40,
                    height: 40,
                    child: Icon(Icons.more_horiz, color: AppColors.paperWhite),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  void _showUserOptions() {
    final fullName = _user?['full_name'] ?? _user?['username'] ?? 'مستخدم';
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        decoration:  BoxDecoration(
          color: AppColors.paperWhite,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 12, bottom: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.darkBeige,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 8),
              ListTile(
                leading: Icon(Icons.question_answer_outlined, color: AppColors.copper),
                title: Text('اسأل $fullName', style: GoogleFonts.cairo(fontWeight: FontWeight.bold, color: AppColors.darkBrown)),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute(builder: (_) => AskWriterScreen(userId: widget.userId, name: fullName.toString(), isMe: false)));
                },
              ),
              Divider(height: 1, color: AppColors.darkBeige),
              ListTile(
                leading:  Icon(Icons.flag_outlined, color: AppColors.error),
                title: Text(
                  'تبليغ عن المستخدم',
                  style: GoogleFonts.cairo(fontWeight: FontWeight.bold, color: AppColors.error),
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.right,
                ),
                onTap: () {
                  Navigator.pop(context);
                  ReportSheet.show(context, targetType: 'user', targetId: widget.userId, what: 'المستخدم');
                },
              ),
               Divider(height: 1, color: AppColors.darkBeige),
              ListTile(
                leading: Icon(Icons.volume_off_outlined, color: AppColors.mediumBrown),
                title: Text('كتم $fullName', style: GoogleFonts.cairo(fontWeight: FontWeight.bold, color: AppColors.darkBrown)),
                onTap: () async {
                  Navigator.pop(context);
                  final ok = await MuteService.mute(widget.userId);
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ok ? 'تم كتم $fullName' : 'تعذّر الكتم')));
                  }
                },
              ),
               Divider(height: 1, color: AppColors.darkBeige),
              ListTile(
                leading:  Icon(Icons.block, color: AppColors.error),
                title: Text(
                  'حظر $fullName',
                  style: GoogleFonts.cairo(fontWeight: FontWeight.bold, color: AppColors.error),
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.right,
                ),
                onTap: () {
                  Navigator.pop(context);
                  _confirmBlockUser();
                },
              ),
              if (_viewerIsAdmin) ...[
                Divider(height: 1, color: AppColors.darkBeige),
                ListTile(
                  leading: Icon(Icons.gavel, color: AppColors.error),
                  title: Text('إشراف (تحذير / إيقاف / حظر)', style: GoogleFonts.cairo(fontWeight: FontWeight.bold, color: AppColors.error)),
                  onTap: () {
                    Navigator.pop(context);
                    ModSheet.show(context, userId: widget.userId, username: '${_user?['username'] ?? ''}');
                  },
                ),
              ],
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  void _reportUser() {
    final reasons = [
      {'value': 'spam', 'label': '📧 رسائل مزعجة'},
      {'value': 'harassment', 'label': '😡 تحرش'},
      {'value': 'inappropriate', 'label': '🚫 محتوى غير لائق'},
      {'value': 'fake_account', 'label': '🎭 حساب وهمي'},
      {'value': 'other', 'label': '⚠️ سبب آخر'},
    ];

    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('سبب التبليغ', style: GoogleFonts.amiri(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.darkBrown)),
              const SizedBox(height: 16),
              ...reasons.map((r) => InkWell(
                onTap: () async {
                  Navigator.pop(context);
                  final result = await CommunityService.sendReport(
                    targetType: 'user',
                    targetId: widget.userId,
                    reason: r['value']!,
                  );
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          result['success'] ? 'تم إرسال البلاغ' : 'حدث خطأ',
                          style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                        ),
                        backgroundColor: result['success'] ? AppColors.darkBrown : AppColors.error,
                      ),
                    );
                  }
                },
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  margin: const EdgeInsets.only(bottom: 6),
                  decoration: BoxDecoration(
                    color: AppColors.cream,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    r['label']!,
                    style: GoogleFonts.cairo(fontSize: 13, color: AppColors.darkBrown),
                    textDirection: TextDirection.rtl,
                    textAlign: TextAlign.right,
                  ),
                ),
              )),
            ],
          ),
        ),
      ),
    );
  }

  void _confirmBlockUser() {
    final fullName = _user?['full_name'] ?? _user?['username'] ?? 'مستخدم';
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
               Icon(Icons.block, size: 50, color: AppColors.error),
              const SizedBox(height: 12),
              Text('حظر $fullName؟', style: GoogleFonts.amiri(fontSize: 20, fontWeight: FontWeight.w900, color: AppColors.darkBrown), textAlign: TextAlign.center),
              const SizedBox(height: 8),
              Text('لن ترى نصوصه أو تعليقاته بعد الحظر.', style: GoogleFonts.cairo(fontSize: 13, color: AppColors.mediumBrown), textAlign: TextAlign.center),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(context), child: Text('إلغاء', style: GoogleFonts.cairo(color: AppColors.darkBrown)))),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () async {
                        Navigator.pop(context);
                        final result = await CommunityService.toggleBlock(widget.userId);
                        if (mounted && result['success']) {
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('تم حظر $fullName', style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
                              backgroundColor: AppColors.darkBrown,
                            ),
                          );
                        }
                      },
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
                      child: Text('حظر', style: GoogleFonts.cairo(color: AppColors.onAccent, fontWeight: FontWeight.bold)),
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

  void _openFollowers(int tab) {
    final name = _user?['full_name'] ?? _user?['username'] ?? 'مستخدم';
    Navigator.push(context, MaterialPageRoute(
      builder: (_) => FollowersScreen(userId: widget.userId, userName: name, initialTab: tab),
    ));
  }

  Widget _buildProfileInfo() {
    final fullName = _user?['full_name'] ?? _user?['username'] ?? 'مستخدم';
    final username = _user?['username'] ?? '';
    final bio = _user?['bio'];
    final specialty = _user?['specialty'];
    final avatarUrl = _user?['avatar_url'];
    final isVerified = _user?['is_verified'] == true;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              Text('النصوص', style: GoogleFonts.amiri(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.darkBrown)),
            ],
          ),
          const SizedBox(height: 12),
          if (_isLoading)
             Center(child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator(color: AppColors.copper)))
          else if (_texts.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(40),
                child: Column(
                  children: [
                    Icon(Icons.article_outlined, size: 60, color: AppColors.copper.withValues(alpha: 0.5)),
                    const SizedBox(height: 12),
                    Text('لم ينشر نصوصاً بعد', style: GoogleFonts.cairo(fontSize: 14, color: AppColors.mediumBrown)),
                  ],
                ),
              ),
            )
          else
            ..._texts.map((text) => _withPin(text, _buildTextCard(text))),
        ],
      ),
    );
  }

  Widget _buildStat(String value, String label, {VoidCallback? onTap}) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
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
      ),
    );
  }

  Widget _withPin(Map<String, dynamic> text, Widget card) {
    if (text['pinned_on_profile'] != true) return card;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(4, 0, 4, 4),
        child: Row(children: [
          Icon(Icons.push_pin, size: 14, color: AppColors.copper),
          const SizedBox(width: 4),
          Text('مثبّت', style: GoogleFonts.cairo(fontSize: 11, color: AppColors.copper, fontWeight: FontWeight.bold)),
        ]),
      ),
      card,
    ]);
  }

  Widget _buildTextCard(Map<String, dynamic> text) {
    final textType = text['text_type'] ?? '';
    final title = text['title'];
    final content = text['content'] ?? '';
    final wordCount = text['word_count'] ?? 0;
    final likesCount = text['likes_count'] ?? 0;
    final commentsCount = text['comments_count'] ?? 0;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GestureDetector(
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => TextDetailScreen(text: text))),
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
                Text(title, style: GoogleFonts.amiri(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.darkBrown), textDirection: TextDirection.rtl, textAlign: TextAlign.right),
                const SizedBox(height: 6),
              ],
              SizedBox(
                width: double.infinity,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(content, style: GoogleFonts.cairo(fontSize: 13, color: AppColors.darkBrown, height: 1.6), textDirection: TextDirection.rtl, textAlign: TextAlign.right, maxLines: 3, overflow: TextOverflow.ellipsis),
                    if (content.length > 150) ...[
                      const SizedBox(height: 6),
                      Text('عرض المزيد...', style: GoogleFonts.cairo(fontSize: 12, color: AppColors.copper, fontWeight: FontWeight.bold)),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                   Icon(Icons.favorite_border, size: 16, color: AppColors.copper),
                  const SizedBox(width: 4),
                  Text('$likesCount', style: GoogleFonts.cairo(fontSize: 11, color: AppColors.mediumBrown, fontWeight: FontWeight.bold)),
                  const SizedBox(width: 12),
                   Icon(Icons.chat_bubble_outline, size: 16, color: AppColors.copper),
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
