import 'package:flutter/material.dart';
import '../widgets/mod_sheet.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/app_colors.dart';
import '../services/admin_service.dart';
import 'admin_suggestions_screen.dart';
import 'admin_reports_screen.dart';
import 'admin_stats_screen.dart';
import 'admin_broadcast_screen.dart';
import 'admin_mod_log_screen.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  List<dynamic> _users = [];
  bool _isLoading = true;
  String _searchQuery = '';
  String _filter = 'all'; // all, verified, featured, inactive

  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadUsers() async {
    setState(() => _isLoading = true);

    bool? isVerified;
    bool? isFeatured;
    bool? isActive;

    if (_filter == 'verified') isVerified = true;
    if (_filter == 'featured') isFeatured = true;
    if (_filter == 'inactive') isActive = false;

    final users = await AdminService.getUsers(
      search: _searchQuery.isEmpty ? null : _searchQuery,
      isVerified: isVerified,
      isFeatured: isFeatured,
      isActive: isActive,
    );

    if (mounted) {
      setState(() {
        _users = users;
        _isLoading = false;
      });
    }
  }

  Future<void> _toggleVerified(int index) async {
    final user = _users[index];
    final result = await AdminService.updateUser(
      user['id'],
      isVerified: !(user['is_verified'] ?? false),
    );

    if (mounted) {
      if (result['success']) {
        setState(() => _users[index] = result['user']);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              result['user']['is_verified'] ? 'تم التوثيق' : 'تم إلغاء التوثيق',
              style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
            ),
            backgroundColor: AppColors.darkBrown,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            margin: const EdgeInsets.all(16),
          ),
        );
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

  Future<void> _toggleFeatured(int index) async {
    final user = _users[index];
    final result = await AdminService.updateUser(
      user['id'],
      isFeatured: !(user['is_featured'] ?? false),
    );

    if (mounted && result['success']) {
      setState(() => _users[index] = result['user']);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result['user']['is_featured'] ? 'تم تمييز الحساب' : 'تم إلغاء التمييز',
            style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
          ),
          backgroundColor: AppColors.darkBrown,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          margin: const EdgeInsets.all(16),
        ),
      );
    }
  }

  Future<void> _confirmDelete(int index) async {
    final user = _users[index];
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
               Icon(Icons.warning_amber, size: 50, color: AppColors.error),
              const SizedBox(height: 16),
              Text(
                'حذف المستخدم',
                style: GoogleFonts.amiri(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.darkBrown),
              ),
              const SizedBox(height: 8),
              Text(
                'هل أنت متأكد من حذف "${user['full_name'] ?? user['username']}"؟\nلا يمكن التراجع.',
                style: GoogleFonts.cairo(color: AppColors.mediumBrown, height: 1.6),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context, false),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      ),
                      child: Text('إلغاء', style: GoogleFonts.cairo(color: AppColors.darkBrown)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context, true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.error,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      ),
                      child: Text('حذف', style: GoogleFonts.cairo(color: AppColors.onAccent, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    if (confirmed == true && mounted) {
      final success = await AdminService.deleteUser(user['id']);
      if (success && mounted) {
        setState(() => _users.removeAt(index));
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('تم الحذف', style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
            backgroundColor: AppColors.darkBrown,
          ),
        );
      }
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
        title: Text(
          'لوحة الإدارة',
          style: GoogleFonts.amiri(
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: AppColors.darkBrown,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon:  Icon(Icons.bar_chart, color: AppColors.darkBrown),
            tooltip: 'الإحصائيات',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AdminStatsScreen()),
            ),
          ),
          IconButton(
            icon:  Icon(Icons.flag_outlined, color: AppColors.error),
            tooltip: 'البلاغات',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AdminReportsScreen()),
            ),
          ),
          IconButton(
            icon:  Icon(Icons.lightbulb_outline, color: AppColors.copper),
            tooltip: 'المقترحات',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AdminSuggestionsScreen()),
            ),
          ),
          IconButton(
            icon:  Icon(Icons.campaign_outlined, color: AppColors.darkBrown),
            tooltip: 'البث الجماعي',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AdminBroadcastScreen()),
            ),
          ),
          IconButton(
            icon:  Icon(Icons.receipt_long_outlined, color: AppColors.darkBrown),
            tooltip: 'سجل الإشراف',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AdminModLogScreen()),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // البحث
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.cream,
                borderRadius: BorderRadius.circular(20),
              ),
              child: TextField(
                controller: _searchController,
                textDirection: TextDirection.rtl,
                style: GoogleFonts.cairo(color: AppColors.darkBrown),
                onChanged: (value) {
                  setState(() => _searchQuery = value);
                  Future.delayed(const Duration(milliseconds: 500), () {
                    if (_searchQuery == value) _loadUsers();
                  });
                },
                decoration: InputDecoration(
                  hintText: 'بحث (اسم، إيميل، username)...',
                  hintStyle: GoogleFonts.cairo(color: AppColors.copper.withValues(alpha: 0.6)),
                  prefixIcon:  Icon(Icons.search, color: AppColors.copper),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
          ),
          // الفلاتر
          SizedBox(
            height: 40,
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              scrollDirection: Axis.horizontal,
              children: [
                _filterChip('الكل', 'all'),
                _filterChip('موثقون', 'verified'),
                _filterChip('متميزون', 'featured'),
                _filterChip('معطلون', 'inactive'),
              ],
            ),
          ),
          const Divider(),
          // قائمة المستخدمين
          Expanded(
            child: _isLoading
                ?  Center(child: CircularProgressIndicator(color: AppColors.copper))
                : _users.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.people_outline, size: 60, color: AppColors.copper.withValues(alpha: 0.5)),
                            const SizedBox(height: 12),
                            Text('لا يوجد مستخدمون', style: GoogleFonts.cairo(color: AppColors.mediumBrown)),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _loadUsers,
                        color: AppColors.copper,
                        child: ListView.builder(
                          padding: const EdgeInsets.all(12),
                          itemCount: _users.length,
                          itemBuilder: (context, index) => _buildUserCard(_users[index], index),
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _filterChip(String label, String value) {
    final isActive = _filter == value;
    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: GestureDetector(
        onTap: () {
          setState(() => _filter = value);
          _loadUsers();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: isActive ? AppColors.darkBrown : AppColors.cream,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isActive ? AppColors.darkBrown : AppColors.darkBeige.withValues(alpha: 0.3),
            ),
          ),
          child: Center(
            child: Text(
              label,
              style: GoogleFonts.cairo(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: isActive ? AppColors.lightBeige : AppColors.mediumBrown,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _toggleActive(int index) async {
    final user = _users[index];
    final isActive = user['is_active'] == true;
    final name = user['full_name'] ?? user['username'] ?? '';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (c) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: Text(isActive ? 'تعطيل الحساب' : 'رفع التعطيل عن الحساب',
              style: GoogleFonts.cairo(fontWeight: FontWeight.w800)),
          content: Text(
            isActive
                ? 'لن يستطيع «$name» تسجيل الدخول حتى يُرفع التعطيل.'
                : 'سيتمكن «$name» من تسجيل الدخول واستخدام التطبيق من جديد.',
            style: GoogleFonts.cairo(fontSize: 13),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('إلغاء')),
            TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(isActive ? 'تعطيل' : 'رفع التعطيل',
                  style: TextStyle(color: isActive ? AppColors.error : AppColors.copper)),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true) return;
    final result = await AdminService.toggleUserActive(user['id']);
    if (!mounted) return;
    if (result['success'] == true) {
      setState(() => _users[index]['is_active'] = result['is_active']);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(result['is_active'] == true ? 'تم رفع التعطيل' : 'تم تعطيل الحساب',
            style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
        backgroundColor: AppColors.darkBrown,
      ));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('تعذّر تنفيذ الإجراء', style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
        backgroundColor: AppColors.error,
      ));
    }
  }

  Future<void> _toggleCoursePermission(int index) async {
    final user = _users[index];
    final result = await AdminService.toggleCoursePermission(user['id']);
    if (mounted && result['success']) {
      setState(() => _users[index]['can_create_courses'] = result['can_create_courses']);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result['can_create_courses'] ? 'تم منح صلاحية الدورات' : 'تم سحب صلاحية الدورات',
            style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
          ),
          backgroundColor: AppColors.darkBrown,
        ),
      );
    }
  }

  Future<void> _toggleAdmin(int index) async {
    final user = _users[index];
    final fullName = user['full_name'] ?? user['username'] ?? 'المستخدم';
    final isAdmin = (user['role']?.toString().toUpperCase()) == 'ADMIN';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(isAdmin ? Icons.remove_moderator : Icons.admin_panel_settings, size: 50, color: AppColors.darkBrown),
              const SizedBox(height: 12),
              Text(
                isAdmin ? 'إلغاء أدمنية $fullName؟' : 'منح $fullName أدمنية؟',
                style: GoogleFonts.amiri(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.darkBrown),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                isAdmin ? 'سيفقد كل صلاحيات الإدارة' : 'سيحصل على كامل صلاحيات الإدارة',
                style: GoogleFonts.cairo(fontSize: 12, color: AppColors.mediumBrown),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(context, false), child: Text('إلغاء', style: GoogleFonts.cairo(color: AppColors.darkBrown)))),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context, true),
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.darkBrown, foregroundColor: AppColors.lightBeige),
                      child: Text('تأكيد', style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    
    if (confirmed == true && mounted) {
      final result = await AdminService.toggleAdmin(user['id']);
      if (mounted && result['success']) {
        setState(() => _users[index]['role'] = result['role']);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('تم التحديث', style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
            backgroundColor: AppColors.darkBrown,
          ),
        );
      }
    }
  }

  Future<void> _toggleModerator(int index) async {
    final user = _users[index];
    final fullName = user['full_name'] ?? user['username'] ?? '';
    final isMod = (user['role']?.toString().toUpperCase()) == 'MODERATOR';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.paperWhite,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          isMod ? 'سحب صلاحية المشرف من $fullName؟' : 'منح $fullName صلاحية المشرف؟',
          style: GoogleFonts.cairo(fontWeight: FontWeight.w800, color: AppColors.darkBrown),
          textAlign: TextAlign.center,
        ),
        content: Text(
          'المشرف يراجع البلاغات ويسحب المحتوى المخالف فقط، بلا عقوبات ولا بث.',
          style: GoogleFonts.cairo(color: AppColors.mediumBrown, fontSize: 13),
          textAlign: TextAlign.center,
        ),
        actions: [
          Row(children: [
            Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(context, false), child: Text('إلغاء', style: GoogleFonts.cairo(color: AppColors.darkBrown)))),
            const SizedBox(width: 8),
            Expanded(
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.copper),
                onPressed: () => Navigator.pop(context, true),
                child: Text('تأكيد', style: GoogleFonts.cairo(color: AppColors.onAccent)),
              ),
            ),
          ]),
        ],
      ),
    );
    if (confirmed != true) return;
    final result = await AdminService.toggleModerator(user['id']);
    if (!mounted) return;
    if (result['success'] == true) {
      setState(() => _users[index]['role'] = result['role']);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تم', style: GoogleFonts.cairo())));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(result['message'] ?? 'تعذّر التنفيذ', style: GoogleFonts.cairo())));
    }
  }

  Widget _buildUserCard(Map<String, dynamic> user, int index) {
    final isVerified = user['is_verified'] == true;
    final isFeatured = user['is_featured'] == true;
    final isActive = user['is_active'] == true;
    final avatarUrl = user['avatar_url'];
    final isAdmin = (user['role']?.toString().toUpperCase()) == 'ADMIN';
    final isMod = (user['role']?.toString().toUpperCase()) == 'MODERATOR';

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.cream,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.darkBeige.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: AppColors.darkBeige,
                backgroundImage: avatarUrl != null ? NetworkImage(avatarUrl) : null,
                child: avatarUrl == null
                    ?  Icon(Icons.person, color: AppColors.copper)
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            user['full_name'] ?? user['username'] ?? 'مستخدم',
                            style: GoogleFonts.cairo(
                              fontWeight: FontWeight.bold,
                              color: AppColors.darkBrown,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (isVerified)  Icon(Icons.verified, color: AppColors.copper, size: 16),
                        if (isFeatured) const Padding(
                          padding: EdgeInsets.only(right: 4),
                          child: Icon(Icons.star, color: Colors.amber, size: 16),
                        ),
                        if (isAdmin) Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.darkBrown,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'ADMIN',
                            style: GoogleFonts.cairo(
                              fontSize: 9,
                              color: AppColors.lightBeige,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Text(
                      '@${user['username']}',
                      style: GoogleFonts.cairo(fontSize: 11, color: AppColors.copper),
                    ),
                    Text(
                      user['email'] ?? '',
                      style: GoogleFonts.cairo(fontSize: 10, color: AppColors.mediumBrown),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Divider(height: 1),
          const SizedBox(height: 8),
          if (!isAdmin) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _adminAction(
                  icon: isVerified ? Icons.verified : Icons.verified_outlined,
                  label: isVerified ? 'موثق' : 'توثيق',
                  color: isVerified ? AppColors.copper : AppColors.mediumBrown,
                  onTap: () => _toggleVerified(index),
                ),
                _adminAction(
                  icon: isFeatured ? Icons.star : Icons.star_outline,
                  label: isFeatured ? 'متميز' : 'تمييز',
                  color: isFeatured ? Colors.amber.shade700 : AppColors.mediumBrown,
                  onTap: () => _toggleFeatured(index),
                ),
                _adminAction(
                  icon: Icons.gavel,
                  label: user['is_banned'] == true ? 'محظور' : 'إشراف',
                  color: AppColors.error,
                  onTap: () => ModSheet.show(context, userId: user['id'], username: '${user['username']}'),
                ),
                _adminAction(
                  icon: Icons.delete_outline,
                  label: 'حذف',
                  color: AppColors.error,
                  onTap: () => _confirmDelete(index),
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              if (!isAdmin)
                _adminAction(
                  icon: isActive ? Icons.block : Icons.check_circle_outline,
                  label: isActive ? 'تعطيل' : 'رفع التعطيل',
                  color: isActive ? AppColors.error : AppColors.copper,
                  onTap: () => _toggleActive(index),
                ),
              _adminAction(
                icon: user['can_create_courses'] == true ? Icons.school : Icons.school_outlined,
                label: user['can_create_courses'] == true ? 'مدرّب' : 'منح صلاحية دورات',
                color: user['can_create_courses'] == true ? AppColors.copper : AppColors.mediumBrown,
                onTap: () => _toggleCoursePermission(index),
              ),
              _adminAction(
                icon: isAdmin ? Icons.admin_panel_settings : Icons.admin_panel_settings_outlined,
                label: isAdmin ? 'إلغاء أدمن' : 'منح أدمن',
                color: isAdmin ? AppColors.darkBrown : AppColors.mediumBrown,
                onTap: () => _toggleAdmin(index),
              ),
              if (!isAdmin)
                _adminAction(
                  icon: isMod ? Icons.shield : Icons.shield_outlined,
                  label: isMod ? 'إلغاء مشرف' : 'منح مشرف',
                  color: isMod ? AppColors.copper : AppColors.mediumBrown,
                  onTap: () => _toggleModerator(index),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _adminAction({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 2),
            Text(label, style: GoogleFonts.cairo(fontSize: 10, color: color, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}
