import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/app_colors.dart';
import 'home_screen.dart';
import 'courses_screen.dart';
import 'write_screen.dart';
import 'messages_screen.dart';
import 'profile_screen.dart';
import 'assistant_screen.dart';
import 'account_setup_screen.dart';
import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'chat_screen.dart';
import 'call_screen.dart';
import '../services/message_service.dart';

/// هاشتاق التحدّي المطلوب إنزاله في المحرّر تلقائياً عند الضغط على «اكتب الآن».
final ValueNotifier<String?> challengeTag = ValueNotifier<String?>(null);

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => MainNavigationState();
}

class MainNavigationState extends State<MainNavigation> {
  int _currentIndex = 0;
  int _unread = 0;
  Timer? _unreadTimer;

  final List<Widget> _screens = const [
    HomeScreen(),
    CoursesScreen(),
    WriteScreen(),
    MessagesScreen(),
    ProfileScreen(),
    AssistantScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _refreshUnread();
    CallWatcher.start();
    _unreadTimer = Timer.periodic(const Duration(seconds: 20), (_) => _refreshUnread());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      AccountSetupScreen.maybeShow(context, onWriteNow: () => changeTab(2));
    });
  }

  Future<void> _refreshUnread() async {
    final n = await MessageService.unreadCount();
    if (mounted && n != _unread) setState(() => _unread = n);
  }

  @override
  void dispose() {
    _unreadTimer?.cancel();
    CallWatcher.stop();
    super.dispose();
  }

  // دالة للوصول من الصفحات الأخرى
  void changeTab(int index) {
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButtonLocation: FloatingActionButtonLocation.startFloat,
      floatingActionButton: _currentIndex == 3 ? _hakeemFab() : null,
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppColors.paperWhite,
          boxShadow: [
            BoxShadow(
              color: AppColors.darkBrown.withValues(alpha: 0.1),
              blurRadius: 20,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildNavItem(0, Icons.home_outlined, Icons.home, 'الرئيسية'),
                _buildNavItem(1, Icons.school_outlined, Icons.school, 'الدورات'),
                _buildCenterButton(),
                _buildNavItem(5, Icons.smart_toy_outlined, Icons.smart_toy, 'المرشد'),
                _buildNavItem(3, Icons.chat_bubble_outline, Icons.chat_bubble, 'المحادثات'),
                _buildNavItem(4, Icons.person_outline, Icons.person, 'حسابي'),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _hakeemFab() {
    return FloatingActionButton(
      heroTag: 'hakeemFab',
      mini: true,
      backgroundColor: AppColors.cream,
      elevation: 4,
      tooltip: 'حكيم',
      onPressed: _openHakeem,
      child: ClipOval(child: Image.asset('assets/images/logo.png', width: 36, height: 36, fit: BoxFit.cover)),
    );
  }

  Future<void> _openHakeem() async {
    try {
      final tk = (await SharedPreferences.getInstance()).getString('access_token');
      final r = await http.get(Uri.parse('${AppConstants.apiUrl}/messages/hakeem'), headers: {if (tk != null) 'Authorization': 'Bearer $tk'}).timeout(const Duration(seconds: 10));
      if (r.statusCode == 200) {
        final u = jsonDecode(r.body) as Map<String, dynamic>;
        if (!mounted) return;
        Navigator.push(context, MaterialPageRoute(builder: (_) => ChatScreen(userId: u['id'], user: u)));
        return;
      }
    } catch (_) {}
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذّر فتح حكيم الآن')));
  }

  Widget _buildNavItem(int index, IconData icon, IconData activeIcon, String label) {
    final isActive = _currentIndex == index;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        if (index == 0 && _currentIndex == 0) homeScrollTop.value++;
        setState(() => _currentIndex = index);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Badge(
              isLabelVisible: index == 3 && _unread > 0,
              label: Text('$_unread'),
              backgroundColor: AppColors.copper,
              child: Icon(
                isActive ? activeIcon : icon,
                color: isActive ? AppColors.darkBrown : AppColors.copper.withValues(alpha: 0.5),
                size: 26,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: GoogleFonts.cairo(
                fontSize: 10,
                color: isActive ? AppColors.darkBrown : AppColors.copper.withValues(alpha: 0.5),
                fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCenterButton() {
    final isActive = _currentIndex == 2;
    return GestureDetector(
      onTap: () => setState(() => _currentIndex = 2),
      child: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          color: isActive ? AppColors.copper : AppColors.darkBrown,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: AppColors.darkBrown.withValues(alpha: 0.3),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child:  Icon(
          Icons.edit_outlined,
          color: AppColors.lightBeige,
          size: 28,
        ),
      ),
    );
  }
}
