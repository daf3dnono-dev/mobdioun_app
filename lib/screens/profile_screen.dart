import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';
import '../utils/join_date.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/app_colors.dart';
import '../services/auth_service.dart';
import '../services/bookmark_service.dart';
import '../services/text_service.dart';
import '../services/repost_service.dart';
import '../services/interactions_service.dart';
import 'login_screen.dart';
import 'edit_profile_screen.dart';
import 'admin_screen.dart';
import 'settings_screen.dart';
import 'suggestion_screen.dart';
import 'text_detail_screen.dart';
import '../widgets/quote_card.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Map<String, dynamic>? _user;
  List<dynamic> _myTexts = [];
  List<dynamic> _myReposts = [];
  List<dynamic> _myQuotes = [];
  List<dynamic> _bookmarks = [];
  bool _isLoadingBookmarks = false;
  bool _isLoadingTexts = true;
  int _selectedTab = 0;

  @override
  void initState() {
    super.initState();
    _loadUser();
    _loadMyTexts();
    _loadReposts();
  }

  Future<void> _loadUser() async {
    // أولاً: من المحلي (سريع)
    final localUser = await AuthService.getUser();
    if (mounted) setState(() => _user = localUser);
    
    // ثانياً: من السيرفر (محدّث)
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('access_token');
      if (token == null) return;
      
      final response = await http.get(
        Uri.parse('${AppConstants.apiUrl}/auth/me'),
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(const Duration(seconds: 10));
      
      if (response.statusCode == 200 && mounted) {
        final freshUser = jsonDecode(utf8.decode(response.bodyBytes));
        await prefs.setString('user', jsonEncode(freshUser));
        setState(() => _user = freshUser);
      }
    } catch (e) {
      // تجاهل - عندنا البيانات المحلية
    }
  }

  Future<void> _loadBookmarks() async {
    if (_bookmarks.isNotEmpty) return;
    setState(() => _isLoadingBookmarks = true);
    final bookmarks = await BookmarkService.getMyBookmarks();
    if (mounted) {
      setState(() {
        _bookmarks = bookmarks;
        _isLoadingBookmarks = false;
      });
    }
  }

  Future<void> _loadMyTexts() async {
    setState(() => _isLoadingTexts = true);
    final result = await TextService.getMyTexts();
    if (mounted) {
      setState(() {
        _myTexts = result['success'] ? result['texts'] : [];
        _isLoadingTexts = false;
      });
    }
  }

  Future<void> _logout() async {
    await AuthService.logout();
    if (mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  Future<void> _openEditProfile() async {
    final updated = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const EditProfileScreen()),
    );
    if (updated == true) _loadUser();
  }

  String get _writerLabel {
    final gender = _user?['gender'];
    return gender == 'female' ? 'كاتبة متميزة' : 'كاتب متميز';
  }

  bool get _isVerified => _user?['is_verified'] == true;
  bool get _isMonthlyStar => _user?['is_monthly_star'] == true;
  bool get _isFeatured => _user?['is_featured'] == true;

  // حساب الإحصائيات من النصوص
  int get _totalReads => _myTexts.fold(0, (sum, t) => sum + (t['views_count'] as int? ?? 0));

  String _formatDate(String? dateStr) {
    if (dateStr == null) return '';
    try {
      final date = DateTime.parse(dateStr);
      final now = DateTime.now();
      final diff = now.difference(date);
      if (diff.inMinutes < 1) return 'الآن';
      if (diff.inMinutes < 60) return 'منذ ${diff.inMinutes} دقيقة';
      if (diff.inHours < 24) return 'منذ ${diff.inHours} ساعة';
      if (diff.inDays < 7) return 'منذ ${diff.inDays} يوم';
      return '${date.day}/${date.month}/${date.year}';
    } catch (e) {
      return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.paperWhite,
      body: RefreshIndicator(
        onRefresh: () async {
          await _loadUser();
          await _loadMyTexts();
    _loadReposts();
        },
        color: AppColors.copper,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 24),
          child: Column(
            children: [
              _buildHeader(),
              _buildProfileInfo(),
            ],
          ),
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
            gradient: const LinearGradient(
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
          left: 16,
          child: SafeArea(
            child: Material(
              color: AppColors.lightBeige.withValues(alpha: 0.2),
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: _showOptionsMenu,
                child: const SizedBox(
                  width: 36,
                  height: 36,
                  child: Icon(Icons.more_horiz, color: AppColors.paperWhite),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _showOptionsMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.paperWhite,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 40, height: 4, decoration: BoxDecoration(color: AppColors.darkBeige, borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 20),
            if ((_user?['role']?.toString().toLowerCase()) == 'admin')
              _menuOption(Icons.shield_outlined, 'لوحة الإدارة', () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AdminScreen()),
                );
              }),
            _menuOption(Icons.settings_outlined, 'الإعدادات', () {
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen()));
            }),
            _menuOption(Icons.lightbulb_outline, 'صندوق المقترحات', () {
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(builder: (_) => const SuggestionScreen()));
            }),
            _menuOption(Icons.bookmark_outline, 'المحفوظات', () {
              Navigator.pop(context);
              setState(() => _selectedTab = 1);
              _loadBookmarks();
            }),
            _menuOption(Icons.logout, 'تسجيل الخروج', () {
              Navigator.pop(context);
              _showLogoutDialog();
            }, isDanger: true),
          ],
        ),
      ),
    );
  }

  Widget _menuOption(IconData icon, String label, VoidCallback onTap, {bool isDanger = false}) {
    final color = isDanger ? AppColors.error : AppColors.darkBrown;
    return ListTile(
      leading: Icon(icon, color: color),
      title: Text(label, style: GoogleFonts.cairo(color: color, fontWeight: FontWeight.w500), textDirection: TextDirection.rtl, textAlign: TextAlign.right),
      onTap: onTap,
    );
  }

  void _showLogoutDialog() {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('تسجيل الخروج', style: GoogleFonts.amiri(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.darkBrown)),
              const SizedBox(height: 12),
              Text('هل أنت متأكد من تسجيل الخروج؟', style: GoogleFonts.cairo(color: AppColors.mediumBrown), textAlign: TextAlign.center),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)), side: const BorderSide(color: AppColors.copper)),
                      child: Text('إلغاء', style: GoogleFonts.cairo(color: AppColors.darkBrown)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () { Navigator.pop(context); _logout(); },
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.error, padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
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
  }

  Widget _buildProfileInfo() {
    final fullName = _user?['full_name'] ?? _user?['username'] ?? 'مستخدم';
    final username = _user?['username'] ?? '';
    final bio = _user?['bio'];
    final specialty = _user?['specialty'];
    final avatarUrl = _user?['avatar_url'];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 56),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Material(
                  color: AppColors.darkBrown,
                  elevation: 4,
                  borderRadius: BorderRadius.circular(28),
                  child: InkWell(
                    onTap: _openEditProfile,
                    borderRadius: BorderRadius.circular(28),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      child: Text('تعديل الملف', style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.w900, color: AppColors.lightBeige)),
                    ),
                  ),
                ),
                Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    color: AppColors.cream,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.paperWhite, width: 4),
                    boxShadow: [
                      const BoxShadow(color: AppColors.copper, offset: Offset(0, 0), blurRadius: 0, spreadRadius: 2),
                      BoxShadow(color: AppColors.darkBrown.withValues(alpha: 0.3), blurRadius: 20, offset: const Offset(0, 8)),
                    ],
                  ),
                  child: ClipOval(
                    child: avatarUrl != null
                        ? Image.network(avatarUrl, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.person, size: 50, color: AppColors.copper))
                        : const Icon(Icons.person, size: 50, color: AppColors.copper),
                  ),
                ),
              ],
            ),
          ),
          Transform.translate(
            offset: const Offset(0, -40),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_isMonthlyStar) ...[
                      const Icon(Icons.star, color: Color(0xFFFFC107), size: 18),
                      const SizedBox(width: 4),
                    ],
                    if (_isVerified) ...[
                      const Icon(Icons.verified, color: AppColors.copper, size: 18),
                      const SizedBox(width: 4),
                    ],
                    Text(fullName, style: GoogleFonts.amiri(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.darkBrown)),
                  ],
                ),
                const SizedBox(height: 4),
                Text(specialty ?? '@$username', style: GoogleFonts.cairo(fontSize: 13, color: AppColors.copper)),
                JoinDateRow(createdAt: _user?['created_at']),
                const SizedBox(height: 8),
                Text(bio ?? '✨ شاركنا شذراتٍ من روحك بالكتابة', style: GoogleFonts.cairo(fontSize: 13, color: AppColors.mediumBrown, height: 1.6), textDirection: TextDirection.rtl, textAlign: TextAlign.right),
                const SizedBox(height: 16),
                Row(
                  children: [
                    _buildStat('$_totalReads', 'قراءة'),
                    const SizedBox(width: 8),
                    _buildStat('${_myTexts.length}', 'نصّاً'),
                    const SizedBox(width: 8),
                    _buildStat('0', 'متابع'),
                  ],
                ),
                const SizedBox(height: 16),
                if (_isFeatured) ...[
                  SizedBox(
                    height: 32,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [_buildBadge(Icons.star, _writerLabel)],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.copper.withValues(alpha: 0.2)))),
                  child: Row(
                    children: [
                      _buildTab('نصوصي', 0, count: '${_myTexts.length}'),
                      const SizedBox(width: 16),
                      _buildTab('الإعادات', 3, count: '${_myReposts.length + _myQuotes.length}'),
                      const SizedBox(width: 16),
                      _buildTab('المحفوظات', 1),
                      const SizedBox(width: 16),
                      _buildTab('المسودات', 2),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                _buildTabContent(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStat(String value, String label, {VoidCallback? onTap}) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(color: AppColors.cream, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppColors.darkBeige.withValues(alpha: 0.3))),
          child: Column(
            children: [
              Text(value, style: GoogleFonts.amiri(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.darkBrown)),
              Text(label, style: GoogleFonts.cairo(fontSize: 10, color: AppColors.copper)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBadge(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(color: AppColors.darkBrown, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppColors.copper)),
      child: Row(
        children: [
          Icon(icon, size: 12, color: AppColors.lightBeige),
          const SizedBox(width: 4),
          Text(label, style: GoogleFonts.cairo(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.lightBeige)),
        ],
      ),
    );
  }

  Widget _buildTab(String label, int index, {String? count}) {
    final isActive = _selectedTab == index;
    return GestureDetector(
      onTap: () {
        setState(() => _selectedTab = index);
        if (index == 1) _loadBookmarks();
      },
      child: Container(
        padding: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: isActive ? AppColors.darkBrown : Colors.transparent, width: 2))),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (count != null) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(color: AppColors.darkBrown, borderRadius: BorderRadius.circular(10)),
                child: Text(count, style: GoogleFonts.cairo(fontSize: 9, color: AppColors.lightBeige)),
              ),
              const SizedBox(width: 6),
            ],
            Text(label, style: GoogleFonts.cairo(fontSize: 13, fontWeight: isActive ? FontWeight.w900 : FontWeight.bold, color: isActive ? AppColors.darkBrown : AppColors.copper)),
          ],
        ),
      ),
    );
  }

  Widget _buildTabContent() {
    if (_selectedTab == 0) {
      // نصوصي
      if (_isLoadingTexts) {
        return const Center(child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator(color: AppColors.copper)));
      }
      if (_myTexts.isEmpty) {
        return _emptyTab(Icons.article_outlined, 'لم تنشر أي نص بعد', 'ابدأ بكتابة نصّك الأول!');
      }
      return Column(children: _myTexts.map((text) => _buildTextCard(text)).toList());
    } else if (_selectedTab == 1) {
      if (_isLoadingBookmarks) {
        return const Center(child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator(color: AppColors.copper)));
      }
      if (_bookmarks.isEmpty) {
        return _emptyTab(Icons.bookmark_border, 'لا توجد نصوص محفوظة', 'احفظ النصوص التي تعجبك');
      }
      return Column(children: _bookmarks.map((text) => _buildTextCard(text)).toList());
    } else if (_selectedTab == 3) {
      // الإعادات
      if (_myReposts.isEmpty && _myQuotes.isEmpty) {
        return _emptyTab(Icons.repeat, 'لا توجد إعادات نشر', 'النصوص التي تعيد نشرها ستظهر هنا');
      }
      return Column(children: [
        ..._myQuotes.map((q) => QuoteCard(quote: Map<String, dynamic>.from(q))),
        ..._myReposts.map((text) => _buildTextCard(text)),
      ]);
    } else {
      return _emptyTab(Icons.drafts_outlined, 'لا توجد مسودات', 'احفظ كتاباتك كمسودات');
    }
  }

  Future<void> _loadReposts() async {
    if (_user == null) return;
    final reposts = await RepostService.getUserReposts(_user!['id']);
    final quotes = await RepostService.getUserQuotes(_user!['id']);
    if (mounted) setState(() { _myReposts = reposts; _myQuotes = quotes; });
  }

  Widget _emptyTab(IconData icon, String title, String subtitle) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(40),
      decoration: BoxDecoration(color: AppColors.cream, borderRadius: BorderRadius.circular(28), border: Border.all(color: AppColors.darkBeige.withValues(alpha: 0.3))),
      child: Column(
        children: [
          Icon(icon, size: 60, color: AppColors.copper.withValues(alpha: 0.5)),
          const SizedBox(height: 12),
          Text(title, style: GoogleFonts.cairo(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.mediumBrown)),
          const SizedBox(height: 4),
          Text(subtitle, style: GoogleFonts.cairo(fontSize: 13, color: AppColors.copper)),
        ],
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
    final viewsCount = text['views_count'] ?? 0;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GestureDetector(
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => TextDetailScreen(text: text))),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: AppColors.cream, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppColors.darkBeige.withValues(alpha: 0.3))),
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
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      InkWell(
                        onTap: () async {
                          // Optimistic Update
                          final oldCount = text['likes_count'] ?? 0;
                          setState(() {
                            text['likes_count'] = oldCount + 1;
                          });
                          final result = await InteractionsService.toggleLike(text['id']);
                          if (result['success'] && mounted) {
                            setState(() {
                              text['likes_count'] = result['likes_count'];
                            });
                          } else if (mounted) {
                            setState(() {
                              text['likes_count'] = oldCount;
                            });
                          }
                        },
                        borderRadius: BorderRadius.circular(8),
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: Row(
                            children: [
                              const Icon(Icons.favorite_border, size: 18, color: AppColors.copper),
                              const SizedBox(width: 4),
                              Text('$likesCount', style: GoogleFonts.cairo(fontSize: 12, color: AppColors.mediumBrown, fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Icon(Icons.chat_bubble_outline, size: 16, color: AppColors.copper),
                      const SizedBox(width: 4),
                      Text('$commentsCount', style: GoogleFonts.cairo(fontSize: 11, color: AppColors.mediumBrown, fontWeight: FontWeight.bold)),
                      const SizedBox(width: 12),
                      const Icon(Icons.visibility_outlined, size: 16, color: AppColors.copper),
                      const SizedBox(width: 4),
                      Text('$viewsCount', style: GoogleFonts.cairo(fontSize: 11, color: AppColors.mediumBrown, fontWeight: FontWeight.bold)),
                    ],
                  ),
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
