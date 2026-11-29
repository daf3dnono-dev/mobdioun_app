import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/app_colors.dart';
import '../services/admin_service.dart';

class AdminStatsScreen extends StatefulWidget {
  const AdminStatsScreen({super.key});

  @override
  State<AdminStatsScreen> createState() => _AdminStatsScreenState();
}

class _AdminStatsScreenState extends State<AdminStatsScreen> {
  Map<String, dynamic>? _stats;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    final stats = await AdminService.getStats();
    if (mounted) {
      setState(() {
        _stats = stats;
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
        title: Text('الإحصائيات', style: GoogleFonts.amiri(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.darkBrown)),
        centerTitle: true,
      ),
      body: _isLoading
          ?  Center(child: CircularProgressIndicator(color: AppColors.copper))
          : _stats == null
              ? Center(child: Text('فشل التحميل', style: GoogleFonts.cairo(color: AppColors.error)))
              : RefreshIndicator(
                  onRefresh: _load,
                  color: AppColors.copper,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        if (_stats!['today'] != null) ...[
                          _sectionTitle('آخر ٢٤ ساعة', Icons.today),
                          const SizedBox(height: 8),
                          Row(children: [
                            _statCard('${_stats!['today']['new_users']}', 'أعضاء جدد', Icons.person_add, AppColors.copper),
                            const SizedBox(width: 12),
                            _statCard('${_stats!['today']['new_texts']}', 'نصوص جديدة', Icons.edit_note, AppColors.darkBrown),
                          ]),
                          const SizedBox(height: 12),
                          Row(children: [
                            _statCard('${_stats!['today']['likes']}', 'إعجاب', Icons.favorite, AppColors.error),
                            const SizedBox(width: 12),
                            _statCard('${_stats!['today']['comments']}', 'تعليق', Icons.comment, AppColors.copper),
                            const SizedBox(width: 12),
                            _statCard('${_stats!['today']['reports']}', 'بلاغ', Icons.flag, AppColors.error),
                          ]),
                          const SizedBox(height: 8),
                          Text('آخر ٧ أيام: ${_stats!['today']['week_users']} عضو جديد · ${_stats!['today']['week_texts']} نص',
                              style: GoogleFonts.cairo(fontSize: 12, color: AppColors.mediumBrown)),
                          const SizedBox(height: 20),
                        ],
                        // المستخدمون
                        _sectionTitle('المستخدمون', Icons.people),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            _statCard('${_stats!['users']['active']}', 'نشط', Icons.check_circle, AppColors.copper),
                            const SizedBox(width: 8),
                            _statCard('${_stats!['users']['disabled']}', 'معطّل', Icons.block, AppColors.error),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            _statCard('${_stats!['users']['total']}', 'الإجمالي', Icons.group, AppColors.darkBrown),
                            const SizedBox(width: 8),
                            _statCard('${_stats!['users']['verified']}', 'موثّق', Icons.verified, AppColors.copper),
                          ],
                        ),
                        const SizedBox(height: 24),

                        // النصوص
                        _sectionTitle('النصوص', Icons.article),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            _statCard('${_stats!['texts']['total']}', 'إجمالي', Icons.article_outlined, AppColors.darkBrown),
                            const SizedBox(width: 8),
                            _statCard('${_stats!['texts']['pinned']}', 'مثبت', Icons.push_pin, AppColors.copper),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            _statCard('${_stats!['texts']['featured']}', 'مميّز', Icons.star, const Color(0xFFFFC107)),
                            const SizedBox(width: 8),
                            const Spacer(),
                          ],
                        ),
                        const SizedBox(height: 24),

                        // التفاعل
                        _sectionTitle('التفاعل', Icons.favorite),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            _statCard('${_stats!['engagement']['likes']}', 'إعجاب', Icons.favorite, AppColors.error),
                            const SizedBox(width: 8),
                            _statCard('${_stats!['engagement']['comments']}', 'تعليق', Icons.comment, AppColors.copper),
                          ],
                        ),
                        const SizedBox(height: 8),
                        _statCard('${_stats!['engagement']['reads']}', 'قراءة', Icons.visibility, AppColors.darkBrown, fullWidth: true),
                        const SizedBox(height: 24),

                        // الإدارة
                        _sectionTitle('الإدارة', Icons.security),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            _statCard('${_stats!['moderation']['pending_reports']}', 'بلاغ جديد', Icons.flag, AppColors.error),
                            const SizedBox(width: 8),
                            _statCard('${_stats!['moderation']['total_reports']}', 'إجمالي البلاغات', Icons.flag_outlined, AppColors.darkBrown),
                          ],
                        ),
                        const SizedBox(height: 8),
                        _statCard('${_stats!['moderation']['suggestions']}', 'مقترحات', Icons.lightbulb, AppColors.copper, fullWidth: true),
                        const SizedBox(height: 24),

                        // أفضل الكتّاب
                        _sectionTitle('أكثر الكتّاب نشاطاً', Icons.emoji_events),
                        const SizedBox(height: 8),
                        ..._stats!['top_writers'].map<Widget>((w) => _topItem(
                          w['avatar_url'],
                          w['full_name'] ?? w['username'],
                          '${w['texts_count']} نص',
                          isVerified: w['is_verified'] == true,
                        )),
                        const SizedBox(height: 24),

                        // أكثر النصوص قراءة
                        _sectionTitle('أكثر النصوص قراءة', Icons.trending_up),
                        const SizedBox(height: 8),
                        ..._stats!['top_texts'].map<Widget>((t) => _topItem(
                          null,
                          t['title'] ?? 'بدون عنوان',
                          '${t['views_count']} قراءة - ${t['author_name'] ?? ''}',
                          icon: Icons.article,
                        )),
                      ],
                    ),
                  ),
                ),
    );
  }

  Widget _sectionTitle(String title, IconData icon) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Text(title, style: GoogleFonts.amiri(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.darkBrown)),
        const SizedBox(width: 8),
        Icon(icon, color: AppColors.copper, size: 22),
      ],
    );
  }

  Widget _statCard(String value, String label, IconData icon, Color color, {bool fullWidth = false}) {
    final card = Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cream,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: 6),
          Text(value, style: GoogleFonts.amiri(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.darkBrown)),
          Text(label, style: GoogleFonts.cairo(fontSize: 11, color: AppColors.copper, fontWeight: FontWeight.bold)),
        ],
      ),
    );
    return fullWidth ? SizedBox(width: double.infinity, child: card) : Expanded(child: card);
  }

  Widget _topItem(String? avatarUrl, String title, String subtitle, {bool isVerified = false, IconData? icon}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.cream,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (isVerified) ...[
                       Icon(Icons.verified, color: AppColors.copper, size: 14),
                      const SizedBox(width: 4),
                    ],
                    Text(title, style: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.darkBrown), maxLines: 1, overflow: TextOverflow.ellipsis),
                  ],
                ),
                Text(subtitle, style: GoogleFonts.cairo(fontSize: 11, color: AppColors.copper)),
              ],
            ),
          ),
          const SizedBox(width: 10),
          if (avatarUrl != null)
            CircleAvatar(
              radius: 22,
              backgroundColor: AppColors.darkBeige,
              backgroundImage: NetworkImage(avatarUrl),
            )
          else
            CircleAvatar(
              radius: 22,
              backgroundColor: AppColors.darkBeige,
              child: Icon(icon ?? Icons.person, color: AppColors.copper),
            ),
        ],
      ),
    );
  }
}
