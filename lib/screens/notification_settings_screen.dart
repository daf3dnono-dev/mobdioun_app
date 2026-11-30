import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/app_colors.dart';
import '../widgets/quiet_hours_tile.dart';

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() => _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState extends State<NotificationSettingsScreen> {
  bool _allEnabled = true;
  bool _likes = true;
  bool _comments = true;
  bool _follows = true;
  bool _reposts = true;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _allEnabled = prefs.getBool('notif_all') ?? true;
        _likes = prefs.getBool('notif_likes') ?? true;
        _comments = prefs.getBool('notif_comments') ?? true;
        _follows = prefs.getBool('notif_follows') ?? true;
        _reposts = prefs.getBool('notif_reposts') ?? true;
        _isLoading = false;
      });
    }
  }

  Future<void> _saveSetting(String key, bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(key, value);
  }

  Future<void> _toggleAll(bool value) async {
    setState(() {
      _allEnabled = value;
      _likes = value;
      _comments = value;
      _follows = value;
      _reposts = value;
    });
    await _saveSetting('notif_all', value);
    await _saveSetting('notif_likes', value);
    await _saveSetting('notif_comments', value);
    await _saveSetting('notif_follows', value);
    await _saveSetting('notif_reposts', value);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.paperWhite,
      appBar: AppBar(
        backgroundColor: AppColors.paperWhite,
        elevation: 0,
        iconTheme:  IconThemeData(color: AppColors.darkBrown),
        title: Text('الإشعارات', style: GoogleFonts.amiri(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.darkBrown)),
        centerTitle: true,
      ),
      body: _isLoading
          ?  Center(child: CircularProgressIndicator(color: AppColors.copper))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  // وصف
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.cream,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.darkBeige.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'تحكم في الإشعارات التي تستلمها. يمكنك تشغيل أو إيقاف كل نوع على حدة.',
                            style: GoogleFonts.cairo(fontSize: 13, color: AppColors.darkBrown, height: 1.6),
                            textDirection: TextDirection.rtl,
                            textAlign: TextAlign.right,
                          ),
                        ),
                        const SizedBox(width: 12),
                         Icon(Icons.notifications_outlined, color: AppColors.copper, size: 32),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // كل الإشعارات
                  _settingTile(
                    icon: Icons.notifications_active,
                    title: 'تشغيل/إيقاف الكل',
                    subtitle: _allEnabled ? 'كل الإشعارات مفعّلة' : 'كل الإشعارات معطّلة',
                    value: _allEnabled,
                    onChanged: _toggleAll,
                    isMain: true,
                  ),
                  const SizedBox(height: 16),

                  const QuietHoursTile(),
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text(
                      'أنواع الإشعارات',
                      style: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.copper),
                    ),
                  ),
                  const SizedBox(height: 8),

                  // الإعجابات
                  _settingTile(
                    icon: Icons.favorite,
                    iconColor: AppColors.error,
                    title: 'الإعجابات',
                    subtitle: 'عندما يعجب أحدهم بنصك',
                    value: _likes,
                    onChanged: (v) {
                      setState(() => _likes = v);
                      _saveSetting('notif_likes', v);
                    },
                  ),
                  const SizedBox(height: 8),

                  // التعليقات
                  _settingTile(
                    icon: Icons.chat_bubble_outline,
                    title: 'التعليقات',
                    subtitle: 'عندما يعلق أحدهم على نصك',
                    value: _comments,
                    onChanged: (v) {
                      setState(() => _comments = v);
                      _saveSetting('notif_comments', v);
                    },
                  ),
                  const SizedBox(height: 8),

                  // المتابعات
                  _settingTile(
                    icon: Icons.person_add_outlined,
                    title: 'المتابعات الجديدة',
                    subtitle: 'عندما يتابعك مستخدم جديد',
                    value: _follows,
                    onChanged: (v) {
                      setState(() => _follows = v);
                      _saveSetting('notif_follows', v);
                    },
                  ),
                  const SizedBox(height: 8),

                  // الإعادات
                  _settingTile(
                    icon: Icons.repeat,
                    title: 'إعادات النشر',
                    subtitle: 'عندما يعيد أحدهم نشر نصك',
                    value: _reposts,
                    onChanged: (v) {
                      setState(() => _reposts = v);
                      _saveSetting('notif_reposts', v);
                    },
                  ),
                ],
              ),
            ),
    );
  }

  Widget _settingTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
    Color? iconColor,
    bool isMain = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isMain ? AppColors.lightBeige.withValues(alpha: 0.5) : AppColors.cream,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.darkBeige.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: AppColors.darkBrown,
            activeTrackColor: AppColors.copper.withValues(alpha: 0.3),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(title, style: GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.darkBrown), textDirection: TextDirection.rtl),
                Text(subtitle, style: GoogleFonts.cairo(fontSize: 11, color: AppColors.copper), textDirection: TextDirection.rtl),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Icon(icon, color: iconColor ?? AppColors.copper, size: 28),
        ],
      ),
    );
  }
}
