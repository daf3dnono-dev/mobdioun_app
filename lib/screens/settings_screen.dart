import '../widgets/last_seen_tile.dart';
import 'package:flutter/material.dart';
import 'muted_words_screen.dart';
import '../main.dart' show ThemeController;
import 'package:google_fonts/google_fonts.dart';
import '../utils/app_colors.dart';
import 'about_screen.dart';
import 'account_settings_screen.dart';
import 'muted_users_screen.dart';
import 'reading_lists_screen.dart';
import 'assistant_screen.dart';
import 'terms_screen.dart';
import 'privacy_screen.dart';
import 'support_screen.dart';
import 'my_tickets_screen.dart';
import 'my_courses_screen.dart';
import 'blocked_users_screen.dart';
import 'notification_settings_screen.dart';
import 'login_screen.dart';
import '../services/auth_service.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.paperWhite,
      appBar: AppBar(
        backgroundColor: AppColors.paperWhite,
        elevation: 0,
        iconTheme:  IconThemeData(color: AppColors.darkBrown),
        title: Text(
          'الإعدادات',
          style: GoogleFonts.amiri(
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: AppColors.darkBrown,
          ),
        ),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // قسم: المظهر والتفضيلات
          _sectionTitle('الحساب'),
          const SizedBox(height: 8),
          _settingItem(
            icon: Icons.manage_accounts_outlined,
            title: 'إعدادات الحساب',
            subtitle: 'اليوزر، الإيميل، كلمة السر، الملف الشخصي',
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AccountSettingsScreen())),
          ),
          const SizedBox(height: 16),
          _sectionTitle('التفضيلات'),
          const SizedBox(height: 8),
          const LastSeenTile(),
          _settingItem(
            icon: Icons.palette_outlined,
            title: 'المظهر',
            subtitle: AppColors.isDark ? 'داكن' : 'فاتح',
            onTap: () => ThemeController.set(!AppColors.isDark),
          ),
          const SizedBox(height: 8),
          _settingItem(
            icon: Icons.language,
            title: 'اللغة',
            subtitle: 'العربية',
            onTap: () => _showComingSoon(context, 'تغيير اللغة'),
          ),
          const SizedBox(height: 8),
          _settingItem(
            icon: Icons.notifications_outlined,
            title: 'الإشعارات',
            subtitle: 'تحكم في أنواع الإشعارات',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const NotificationSettingsScreen()),
            ),
          ),
          const SizedBox(height: 8),
          _settingItem(
            icon: Icons.bookmarks_outlined,
            title: 'قوائم القراءة',
            subtitle: 'رتّب ما تحب قراءته في قوائم',
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ReadingListsScreen())),
          ),
          const SizedBox(height: 8),
          _settingItem(
            icon: Icons.volume_off_outlined,
            title: 'المكتومون',
            subtitle: 'أعضاء مخفيّة نصوصهم من فيدك',
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MutedUsersScreen())),
          ),
          const SizedBox(height: 8),
          _settingItem(
            icon: Icons.speaker_notes_off_outlined,
            title: 'كلمات مكتومة',
            subtitle: 'أخفِ النصوص التي تحتوي كلمات تختارها',
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MutedWordsScreen())),
          ),
          const SizedBox(height: 8),
          _settingItem(
            icon: Icons.block,
            title: 'المحظورون',
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BlockedUsersScreen())),
          ),
          
          const SizedBox(height: 24),
          
          // قسم: عن التطبيق
          _sectionTitle('عن التطبيق'),
          const SizedBox(height: 8),
          _settingItem(
            icon: Icons.smart_toy_outlined,
            title: 'مرشد مبدعون',
            subtitle: 'اسأل المساعد عن أي شيء في التطبيق',
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AssistantScreen())),
          ),
          const SizedBox(height: 8),
          _settingItem(
            icon: Icons.support_agent,
            title: 'الدعم الفني',
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SupportScreen())),
          ),
          const SizedBox(height: 8),
          _settingItem(
            icon: Icons.school_outlined,
            title: 'دوراتي',
            subtitle: 'الدورات المسجّلة والمدرّسة',
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MyCoursesScreen())),
          ),
          const SizedBox(height: 8),
          _settingItem(
            icon: Icons.confirmation_number_outlined,
            title: 'تذاكري',
            subtitle: 'متابعة طلبات الدعم والمقترحات',
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MyTicketsScreen())),
          ),
          const SizedBox(height: 8),
          _settingItem(
            icon: Icons.info_outline,
            title: 'حول التطبيق',
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AboutScreen())),
          ),
          const SizedBox(height: 8),
          _settingItem(
            icon: Icons.description_outlined,
            title: 'شروط الاستخدام',
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TermsScreen())),
          ),
          const SizedBox(height: 8),
          _settingItem(
            icon: Icons.privacy_tip_outlined,
            title: 'سياسة الخصوصية',
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PrivacyScreen())),
          ),
          const SizedBox(height: 8),
          _settingItem(
            icon: Icons.delete_forever_outlined,
            title: 'حذف الحساب',
            subtitle: 'حذف حسابك ونصوصك نهائياً',
            onTap: () => _confirmDelete(context),
          ),
          const SizedBox(height: 8),
          _settingItem(
            icon: Icons.logout,
            title: 'تسجيل الخروج',
            onTap: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (c) => Directionality(
                  textDirection: TextDirection.rtl,
                  child: AlertDialog(
                    backgroundColor: AppColors.paperWhite,
                    title: Text('تسجيل الخروج؟', style: GoogleFonts.amiri(fontWeight: FontWeight.w900, color: AppColors.darkBrown)),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('إلغاء')),
                      TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('خروج')),
                    ],
                  ),
                ),
              );
              if (ok != true) return;
              await AuthService.logout();
              if (context.mounted) {
                Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (_) => const LoginScreen()), (_) => false);
              }
            },
          ),
          
          const SizedBox(height: 32),
          
          Center(
            child: Text(
              'مبدعون - الإصدار 1.0.0',
              style: GoogleFonts.cairo(
                fontSize: 11,
                color: AppColors.copper,
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(right: 8, bottom: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Text(
            title,
            style: GoogleFonts.cairo(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: AppColors.copper,
            ),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(BuildContext context) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) {
        String? error;
        bool busy = false;
        return Directionality(
          textDirection: TextDirection.rtl,
          child: StatefulBuilder(builder: (ctx, setD) {
            return AlertDialog(
              backgroundColor: AppColors.paperWhite,
              title: Text('حذف الحساب نهائياً', style: GoogleFonts.amiri(fontWeight: FontWeight.w900, color: AppColors.error)),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('سيُحذف حسابك وكل نصوصك وتعليقاتك ورسائلك ولا يمكن استرجاعها. أدخل كلمة المرور للتأكيد.',
                      style: GoogleFonts.cairo(fontSize: 13, color: AppColors.mediumBrown)),
                  const SizedBox(height: 12),
                  TextField(
                    controller: controller,
                    obscureText: true,
                    decoration: InputDecoration(hintText: 'كلمة المرور', errorText: error),
                  ),
                ],
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(ctx), child: Text('إلغاء', style: GoogleFonts.cairo())),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
                  onPressed: busy
                      ? null
                      : () async {
                          setD(() => busy = true);
                          final r = await AuthService.deleteAccount(controller.text);
                          if (r['success'] == true) {
                            if (ctx.mounted) {
                              Navigator.of(ctx).pushAndRemoveUntil(
                                  MaterialPageRoute(builder: (_) => const LoginScreen()), (_) => false);
                            }
                          } else {
                            setD(() {
                              busy = false;
                              error = r['message'];
                            });
                          }
                        },
                  child: Text('حذف نهائياً', style: GoogleFonts.cairo(color: AppColors.onAccent, fontWeight: FontWeight.bold)),
                ),
              ],
            );
          }),
        );
      },
    );
  }

  Widget _settingItem({
    required IconData icon,
    required String title,
    String? subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: AppColors.cream,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
               Icon(Icons.arrow_back_ios, size: 14, color: AppColors.copper),
              const Spacer(),
              if (subtitle != null) ...[
                Text(
                  subtitle,
                  style: GoogleFonts.cairo(fontSize: 12, color: AppColors.copper),
                ),
                const SizedBox(width: 8),
              ],
              Text(
                title,
                style: GoogleFonts.cairo(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppColors.darkBrown,
                ),
              ),
              const SizedBox(width: 12),
              Icon(icon, color: AppColors.copper, size: 22),
            ],
          ),
        ),
      ),
    );
  }

  void _showComingSoon(BuildContext context, String feature) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
               Icon(Icons.access_time, size: 50, color: AppColors.copper),
              const SizedBox(height: 12),
              Text(
                'قريباً',
                style: GoogleFonts.amiri(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: AppColors.darkBrown,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '$feature قيد التطوير',
                style: GoogleFonts.cairo(fontSize: 13, color: AppColors.mediumBrown),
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
}
