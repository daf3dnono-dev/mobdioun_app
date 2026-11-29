import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/app_colors.dart';
import '../services/auth_service.dart';
import '../services/follow_service.dart';
import '../services/onboarding_service.dart';

/// إعداد الحساب لأول مرة: الاهتمامات، كتّاب مقترحون، وأول نص.
class AccountSetupScreen extends StatefulWidget {
  final VoidCallback? onWriteNow;
  const AccountSetupScreen({super.key, this.onWriteNow});

  /// يفتح الشاشة مرة واحدة لكل حساب (إن لم يحدد اهتمامات ولم يتخط).
  static Future<void> maybeShow(BuildContext context, {VoidCallback? onWriteNow}) async {
    final user = await AuthService.getUser();
    final uid = user?['id'];
    if (uid == null) return;
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool('setup_done_$uid') == true) return;
    final interests = await OnboardingService.getInterests();
    if (interests == null) return; // لا اتصال: نحاول لاحقاً
    if (interests.isNotEmpty) {
      await prefs.setBool('setup_done_$uid', true);
      return;
    }
    if (!context.mounted) return;
    await Navigator.of(context).push(MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => AccountSetupScreen(onWriteNow: onWriteNow),
    ));
    await prefs.setBool('setup_done_$uid', true);
  }

  @override
  State<AccountSetupScreen> createState() => _AccountSetupScreenState();
}

class _AccountSetupScreenState extends State<AccountSetupScreen> {
  int _step = 0;
  List<String> _options = [];
  final Set<String> _picked = {};
  List<dynamic> _writers = [];
  final Set<int> _followed = {};
  bool _loading = true;

  static const _prompts = [
    'اكتب عن أول ذكرى تعود إليك مع رائحة القهوة.',
    'ما الذي تتمنى لو قاله لك أحدهم هذا الأسبوع؟',
    'صف مدينتك في ثلاثة أسطر كأنك تودعها.',
    'اكتب رسالة قصيرة لنفسك بعد عشر سنوات.',
    'خاطرة عن شيء صغير أسعدك اليوم.',
  ];

  @override
  void initState() {
    super.initState();
    _loadOptions();
  }

  Future<void> _loadOptions() async {
    final o = await OnboardingService.options();
    if (!mounted) return;
    setState(() {
      _options = [...List<String>.from(o['types'] ?? []), ...List<String>.from(o['tags'] ?? [])];
      _loading = false;
    });
  }

  Future<void> _toWriters() async {
    setState(() => _loading = true);
    if (_picked.isNotEmpty) await OnboardingService.saveInterests(_picked.toList());
    final w = await OnboardingService.suggestedWriters();
    if (!mounted) return;
    setState(() {
      _writers = w;
      _loading = false;
      _step = w.isEmpty ? 2 : 1;
    });
  }

  Future<void> _follow(int id) async {
    final r = await FollowService.toggleFollow(id);
    if (!mounted || r['success'] != true) return;
    setState(() => r['is_following'] == true ? _followed.add(id) : _followed.remove(id));
  }

  Widget _title(String t, String sub) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(t, style: GoogleFonts.amiri(fontSize: 28, fontWeight: FontWeight.w900, color: AppColors.darkBrown)),
        const SizedBox(height: 6),
        Text(sub, style: GoogleFonts.cairo(fontSize: 14, color: AppColors.mediumBrown, height: 1.6)),
        const SizedBox(height: 20),
      ]);

  Widget _primary(String label, VoidCallback onTap) => SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: onTap,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.darkBrown,
            foregroundColor: AppColors.lightBeige,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
          ),
          child: Text(label, style: GoogleFonts.cairo(fontWeight: FontWeight.w900, fontSize: 15)),
        ),
      );

  @override
  Widget build(BuildContext context) {
    Widget body;
    if (_loading) {
      body = const Center(child: CircularProgressIndicator(color: AppColors.copper));
    } else if (_step == 0) {
      body = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _title('ماذا تحب أن تقرأ؟', 'اختر ما يعجبك لنرتب لك الصفحة الرئيسية ونقترح عليك كتّاباً.'),
        Expanded(
          child: SingleChildScrollView(
            child: Wrap(spacing: 8, runSpacing: 8, children: [
              for (final o in _options)
                FilterChip(
                  label: Text(o, style: GoogleFonts.cairo(fontWeight: FontWeight.w700)),
                  selected: _picked.contains(o),
                  selectedColor: AppColors.copper.withValues(alpha: 0.25),
                  onSelected: (v) => setState(() => v ? _picked.add(o) : _picked.remove(o)),
                ),
            ]),
          ),
        ),
        _primary(_picked.isEmpty ? 'تخطي' : 'متابعة', _toWriters),
      ]);
    } else if (_step == 1) {
      body = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _title('كتّاب قد يعجبونك', 'تابع بعضهم لتظهر نصوصهم في صفحتك.'),
        Expanded(
          child: ListView(children: [
            for (final w in _writers)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  backgroundColor: AppColors.darkBeige,
                  backgroundImage: (w['avatar_url'] != null && w['avatar_url'].toString().isNotEmpty)
                      ? NetworkImage(w['avatar_url'].toString().startsWith('http') ? w['avatar_url'] : '${AppConstants.baseUrl}${w['avatar_url']}')
                      : null,
                  child: (w['avatar_url'] == null || w['avatar_url'].toString().isEmpty)
                      ? Text(((w['full_name'] ?? w['username'] ?? '؟') as String).characters.first)
                      : null,
                ),
                title: Text(w['full_name'] ?? w['username'], style: GoogleFonts.cairo(fontWeight: FontWeight.w800)),
                subtitle: Text(
                  (w['bio'] ?? '').toString().isNotEmpty ? w['bio'] : '${w['texts_count']} نصاً · ${w['followers_count']} متابع',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.cairo(fontSize: 12),
                ),
                trailing: OutlinedButton(
                  onPressed: () => _follow(w['id']),
                  child: Text(_followed.contains(w['id']) ? 'تتابعه' : 'متابعة', style: GoogleFonts.cairo(fontSize: 12)),
                ),
              ),
          ]),
        ),
        _primary('التالي', () => setState(() => _step = 2)),
      ]);
    } else {
      final prompt = _prompts[DateTime.now().day % _prompts.length];
      body = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _title('ابدأ بأول نص ✍️', 'لا يلزم أن يكون طويلاً. هذه فكرة لتبدأ:'),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.cream,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.darkBeige.withValues(alpha: 0.4)),
          ),
          child: Text(prompt, style: GoogleFonts.amiri(fontSize: 20, height: 1.8, color: AppColors.darkBrown)),
        ),
        const Spacer(),
        _primary('اكتب الآن', () {
          Navigator.pop(context);
          widget.onWriteNow?.call();
        }),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('لاحقاً', style: GoogleFonts.cairo(color: AppColors.mediumBrown)),
        ),
      ]);
    }
    return Scaffold(
      backgroundColor: AppColors.paperWhite,
      body: SafeArea(
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: Padding(padding: const EdgeInsets.all(24), child: body),
        ),
      ),
    );
  }
}
