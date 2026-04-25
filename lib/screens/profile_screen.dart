import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/app_colors.dart';
import '../services/auth_service.dart';
import 'login_screen.dart';
import 'edit_profile_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Map<String, dynamic>? _user;
  int _selectedTab = 0;

  @override
  void initState() {
    super.initState();
    _loadUser();
  }

  Future<void> _loadUser() async {
    final user = await AuthService.getUser();
    if (mounted) setState(() => _user = user);
  }

  Future<void> _openEditProfile() async {
    final updated = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const EditProfileScreen()),
    );
    if (updated == true) {
      _loadUser();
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

  // النصوص حسب الجنس
  String get _writerLabel {
    final gender = _user?['gender'];
    return gender == 'female' ? 'كاتبة متميزة' : 'كاتب متميز';
  }

  String get _starLabel {
    final gender = _user?['gender'];
    return gender == 'female' ? 'نجمة الشهر' : 'نجم الشهر';
  }

  bool get _isVerified => _user?['is_verified'] == true;
  bool get _isFeatured => _user?['is_featured'] == true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.paperWhite,
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 24),
        child: Column(
          children: [
            _buildHeader(),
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
            gradient: const LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [AppColors.darkBrown, AppColors.mediumBrown],
            ),
            image: coverUrl != null
                ? DecorationImage(
                    image: NetworkImage(coverUrl),
                    fit: BoxFit.cover,
                  )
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
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.darkBeige,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            _menuOption(Icons.settings_outlined, 'الإعدادات', () {}),
            _menuOption(Icons.lightbulb_outline, 'صندوق المقترحات', () {}),
            _menuOption(Icons.bookmark_outline, 'المحفوظات', () {}),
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
      title: Text(
        label,
        style: GoogleFonts.tajawal(color: color, fontWeight: FontWeight.w500),
        textAlign: TextAlign.right,
      ),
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
              Text(
                'تسجيل الخروج',
                style: GoogleFonts.amiri(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: AppColors.darkBrown,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'هل أنت متأكد من تسجيل الخروج؟',
                style: GoogleFonts.tajawal(color: AppColors.mediumBrown),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                        side: const BorderSide(color: AppColors.copper),
                      ),
                      child: Text(
                        'إلغاء',
                        style: GoogleFonts.tajawal(color: AppColors.darkBrown),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(context);
                        _logout();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.error,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      ),
                      child: Text(
                        'خروج',
                        style: GoogleFonts.tajawal(color: Colors.white, fontWeight: FontWeight.bold),
                      ),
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
          Transform.translate(
            offset: const Offset(0, -56),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                ElevatedButton(
                  onPressed: _openEditProfile,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.darkBrown,
                    foregroundColor: AppColors.lightBeige,
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
                    elevation: 4,
                  ),
                  child: Text(
                    'تعديل الملف',
                    style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.w900),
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
                      BoxShadow(
                        color: AppColors.copper,
                        offset: const Offset(0, 0),
                        blurRadius: 0,
                        spreadRadius: 2,
                      ),
                      BoxShadow(
                        color: AppColors.darkBrown.withValues(alpha: 0.3),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: ClipOval(
                    child: avatarUrl != null
                        ? Image.network(
                            avatarUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Center(
                              child: Icon(Icons.person, size: 50, color: AppColors.copper),
                            ),
                          )
                        : Center(
                            child: Icon(Icons.person, size: 50, color: AppColors.copper),
                          ),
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
                // الاسم وعلامة التوثيق - فقط لو is_verified
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_isVerified) ...[
                      Icon(Icons.verified, color: AppColors.copper, size: 18),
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
                  style: GoogleFonts.tajawal(fontSize: 13, color: AppColors.copper),
                ),
                const SizedBox(height: 8),
                Text(
                  bio ?? '✨ شاركنا شذراتٍ من روحك بالكتابة',
                  style: GoogleFonts.tajawal(
                    fontSize: 13,
                    color: AppColors.mediumBrown,
                    height: 1.6,
                  ),
                  textAlign: TextAlign.right,
                ),

                const SizedBox(height: 16),

                Row(
                  children: [
                    _buildStat('0', 'قراءة'),
                    const SizedBox(width: 8),
                    _buildStat('0', 'نصّاً'),
                    const SizedBox(width: 8),
                    _buildStat('0', 'متابع'),
                  ],
                ),

                const SizedBox(height: 16),

                // الشارات - تظهر فقط حسب الحالة
                if (_isFeatured) ...[
                  SizedBox(
                    height: 32,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        _buildBadge(Icons.star, _writerLabel),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                const SizedBox(height: 8),

                // التبويبات
                Container(
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: AppColors.copper.withValues(alpha: 0.2)),
                    ),
                  ),
                  child: Row(
                    children: [
                      _buildTab('نصوصي', 0, count: '0'),
                      const SizedBox(width: 24),
                      _buildTab('المحفوظات', 1),
                      const SizedBox(width: 24),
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

  Widget _buildStat(String value, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.cream,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.darkBeige.withValues(alpha: 0.3)),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: GoogleFonts.amiri(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: AppColors.darkBrown,
              ),
            ),
            Text(
              label,
              style: GoogleFonts.tajawal(fontSize: 10, color: AppColors.copper),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBadge(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.darkBrown,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.copper),
      ),
      child: Row(
        children: [
          Icon(icon, size: 12, color: AppColors.lightBeige),
          const SizedBox(width: 4),
          Text(
            label,
            style: GoogleFonts.tajawal(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: AppColors.lightBeige,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTab(String label, int index, {String? count}) {
    final isActive = _selectedTab == index;
    return GestureDetector(
      onTap: () => setState(() => _selectedTab = index),
      child: Container(
        padding: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: isActive ? AppColors.darkBrown : Colors.transparent,
              width: 2,
            ),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (count != null) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: AppColors.darkBrown,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  count,
                  style: GoogleFonts.tajawal(fontSize: 9, color: AppColors.lightBeige),
                ),
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: GoogleFonts.tajawal(
                fontSize: 13,
                fontWeight: isActive ? FontWeight.w900 : FontWeight.bold,
                color: isActive ? AppColors.darkBrown : AppColors.copper,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabContent() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(40),
      decoration: BoxDecoration(
        color: AppColors.cream,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.darkBeige.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          Icon(
            _selectedTab == 0
                ? Icons.article_outlined
                : _selectedTab == 1
                    ? Icons.bookmark_border
                    : Icons.drafts_outlined,
            size: 60,
            color: AppColors.copper.withValues(alpha: 0.5),
          ),
          const SizedBox(height: 12),
          Text(
            _selectedTab == 0
                ? 'لم تنشر أي نص بعد'
                : _selectedTab == 1
                    ? 'لا توجد نصوص محفوظة'
                    : 'لا توجد مسودات',
            style: GoogleFonts.tajawal(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.mediumBrown,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _selectedTab == 0
                ? 'ابدأ بكتابة نصّك الأول!'
                : _selectedTab == 1
                    ? 'احفظ النصوص التي تعجبك'
                    : 'احفظ كتاباتك كمسودات',
            style: GoogleFonts.tajawal(fontSize: 13, color: AppColors.copper),
          ),
        ],
      ),
    );
  }
}
