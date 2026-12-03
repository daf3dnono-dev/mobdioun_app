import 'voice_rooms_screen.dart';
import 'ask_writer_screen.dart';
import '../services/auth_service.dart';
import 'package:flutter/material.dart';
import 'admin_reports_screen.dart';
import 'admin_suggestions_screen.dart';
import 'my_tickets_screen.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/app_colors.dart';
import '../services/notification_service.dart';
import 'text_detail_screen.dart';
import 'user_profile_screen.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<dynamic> _notifications = [];
  List<dynamic> _display = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    setState(() => _isLoading = true);
    final notifs = await NotificationService.getNotifications();
    if (mounted) {
      setState(() {
        _notifications = notifs;
        _display = _collapse(notifs);
        _isLoading = false;
      });
    }
  }

  /// دمج إشعارات الإعجاب/إعادة النشر لنفس النص (والمتابعة) في نفس اليوم: "فلان و5 آخرين ...".
  List<dynamic> _collapse(List<dynamic> src) {
    final out = <dynamic>[];
    final index = <String, Map<String, dynamic>>{};
    for (final n in src) {
      final type = n['type'];
      if (type != 'like' && type != 'repost' && type != 'follow') {
        out.add(n);
        continue;
      }
      final key = '$type|${type == 'follow' ? '' : n['text_id']}|${_group(n['created_at'])}';
      final head = index[key];
      if (head == null) {
        final m = Map<String, dynamic>.from(n);
        m['_count'] = 1;
        m['_all_read'] = n['is_read'] == true;
        index[key] = m;
        out.add(m);
      } else {
        head['_count'] = (head['_count'] as int) + 1;
        if (n['is_read'] != true) head['_all_read'] = false;
      }
    }
    for (final m in index.values) {
      m['is_read'] = m['_all_read'];
    }
    return out;
  }

  Future<void> _markAllAsRead() async {
    final success = await NotificationService.markAllAsRead();
    if (success && mounted) {
      setState(() {
        for (var notif in _notifications) {
          notif['is_read'] = true;
        }
        _display = _collapse(_notifications);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('تم تحديد الكل كمقروءة', style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
          backgroundColor: AppColors.darkBrown,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          margin: const EdgeInsets.all(16),
        ),
      );
    }
  }

  Future<void> _onNotificationTap(Map<String, dynamic> notif) async {
    // تحديد كمقروءة
    if (notif['is_read'] != true) {
      await NotificationService.markAsRead(notif['id']);
      setState(() => notif['is_read'] = true);
    }

    if (!mounted) return;

    final type = notif['type'];
    final actor = notif['actor'];

    if (type == 'admin_report') {
      Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminReportsScreen()));
    } else if (type == 'ticket_reply' || type == 'ticket_closed') {
      Navigator.push(context, MaterialPageRoute(builder: (_) => const MyTicketsScreen()));
    } else if (type == 'admin_ticket') {
      Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminSuggestionsScreen()));
    } else if (type == 'admin_signup' || type == 'admin_spam') {
      Navigator.push(context, MaterialPageRoute(builder: (_) => UserProfileScreen(userId: actor['id'], initialUser: actor)));
    } else if (type == 'room_scheduled') {
      Navigator.push(context, MaterialPageRoute(builder: (_) => const VoiceRoomsScreen()));
    } else if (type == 'room_live' || type == 'room_invite') {
      final m = RegExp(r'room:(\d+)').firstMatch((notif['note'] ?? '').toString());
      if (m != null) {
        Navigator.push(context, MaterialPageRoute(builder: (_) => VoiceRoomScreen(roomId: int.parse(m.group(1)!))));
      }
    } else if (type == 'question' || type == 'answer') {
      final me = await AuthService.getUser();
      if (!mounted) return;
      final isQ = type == 'question';
      Navigator.push(context, MaterialPageRoute(
        builder: (_) => AskWriterScreen(
          userId: isQ ? (me?['id'] ?? 0) : actor['id'],
          name: (isQ ? (me?['full_name'] ?? '') : (actor['full_name'] ?? actor['username'] ?? '')).toString(),
          isMe: isQ,
        ),
      ));
    } else if (type == 'follow') {
      // فتح بروفايل المتابِع
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => UserProfileScreen(
            userId: actor['id'],
            initialUser: actor,
          ),
        ),
      );
    } else if (type == 'like' || type == 'comment' || type == 'reply' || type == 'quote' || type == 'repost' || type == 'mention' || type == 'series_chapter') {
      // فتح النص
      final textId = notif['text_id'];
      if (textId != null) {
        // نمرر بيانات وهمية للنص (سيتم تحميل التفاصيل)
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => TextDetailScreen(text: {'id': textId, 'author': actor}, focusCommentId: notif['comment_id'] is int ? notif['comment_id'] : null),
          ),
        );
      }
    }
  }

  String _getMessage(Map<String, dynamic> notif) {
    final actor = notif['actor'];
    final name = actor['full_name'] ?? actor['username'] ?? 'مستخدم';
    final type = notif['type'];
    final extra = ((notif['_count'] as int?) ?? 1) - 1;
    if (extra > 0) {
      final who = '$name و$extra ${extra == 1 ? 'آخر' : 'آخرين'}';
      if (type == 'like') return '$who أعجبوا بنصك';
      if (type == 'repost') return '$who أعادوا نشر نصك';
      if (type == 'follow') return '$who بدأوا بمتابعتك';
    }

    switch (type) {
      case 'like':
        return '$name أعجب بنصك';
      case 'comment':
        return '$name علّق على نصك';
      case 'follow':
        return '$name بدأ بمتابعتك';
      case 'reply':
        return '$name رد على تعليقك';
      case 'quote':
        return '$name اقتبس نصك';
      case 'repost':
        return '$name أعاد نشر نصك';
      case 'mention':
        return '$name ذكرك في نص';
      case 'room_scheduled':
        return '$name جدول غرفة صوتية قادمة';
      case 'room_live':
        return '$name بدأ غرفة صوتية مباشرة';
      case 'room_invite':
        return '$name يدعوك للانضمام إلى غرفته الصوتية';
      case 'question':
        return '$name وجّه لك سؤالاً';
      case 'answer':
        return '$name أجاب عن سؤالك';
      case 'series_chapter':
        return '$name أضاف فصلاً جديداً إلى سلسلة';
      case 'mod_warn':
        return 'تحذير من الإدارة';
      case 'mod_suspend':
        return 'تم إيقاف حسابك مؤقتاً';
      case 'mod_lift':
        return 'رفعت الإدارة القيد عن حسابك';
      case 'admin_report':
        return 'بلاغ جديد من $name';
      case 'ticket_reply':
        return 'ردّ الدعم على تذكرتك';
      case 'ticket_closed':
        return 'تم إغلاق تذكرتك بعد حل المشكلة';
      case 'admin_ticket':
        return 'رسالة دعم أو اقتراح جديد من $name';
      case 'admin_signup':
        return 'عضو جديد انضم: $name';
      case 'admin_spam':
        return '$name تجاوز حدود النشر (احتمال سبام)';
      case 'announcement':
        return 'إعلان من إدارة مبدعون';
      case 'report_resolved':
        return 'تمت مراجعة بلاغك';
      case 'mod_takedown':
        return 'سحبت الإدارة أحد نصوصك لمخالفة القواعد';
      case 'mod_voiceban':
        return 'تم حظرك مؤقتاً من الغرف الصوتية';
      case 'mod_voiceban_lift':
        return 'رُفع حظر الغرف الصوتية عنك';
      case 'mod_moderator':
        return 'منحتك الإدارة صلاحية المشرف';
      case 'mod_moderator_off':
        return 'سُحبت عنك صلاحية المشرف';
      default:
        return 'إشعار جديد';
    }
  }

  IconData _getIcon(String type) {
    switch (type) {
      case 'like':
        return Icons.favorite;
      case 'comment':
        return Icons.chat_bubble;
      case 'follow':
        return Icons.person_add;
      case 'reply':
        return Icons.reply;
      case 'quote':
        return Icons.format_quote;
      case 'repost':
        return Icons.repeat;
      case 'mention':
        return Icons.alternate_email;
      case 'room_scheduled':
        return Icons.schedule;
      case 'room_live':
      case 'room_invite':
        return Icons.mic;
      case 'question':
      case 'answer':
        return Icons.question_answer;
      case 'series_chapter':
        return Icons.menu_book;
      case 'mod_warn':
        return Icons.warning_amber_rounded;
      case 'mod_suspend':
        return Icons.timer_outlined;
      case 'mod_lift':
        return Icons.lock_open;
      case 'announcement':
        return Icons.campaign_outlined;
      case 'report_resolved':
        return Icons.task_alt;
      case 'mod_takedown':
        return Icons.remove_circle_outline;
      case 'mod_voiceban':
        return Icons.mic_off_outlined;
      case 'mod_voiceban_lift':
        return Icons.mic_none;
      case 'mod_moderator':
      case 'mod_moderator_off':
        return Icons.shield_outlined;
      case 'admin_report':
        return Icons.flag;
      case 'ticket_reply':
      case 'ticket_closed':
      case 'admin_ticket':
        return Icons.support_agent;
      case 'admin_signup':
        return Icons.person_add_alt_1;
      case 'admin_spam':
        return Icons.warning_amber_rounded;
      default:
        return Icons.notifications;
    }
  }

  Color _getIconColor(String type) {
    switch (type) {
      case 'like':
        return AppColors.error;
      case 'comment':
        return AppColors.copper;
      case 'follow':
        return AppColors.darkBrown;
      case 'admin_report':
      case 'admin_spam':
      case 'mod_warn':
      case 'mod_suspend':
        return AppColors.error;
      default:
        return AppColors.copper;
    }
  }

  String _formatDate(String? dateStr) {
    if (dateStr == null) return '';
    try {
      final date = DateTime.parse(dateStr);
      final now = DateTime.now();
      final diff = now.difference(date);
      if (diff.inMinutes < 1) return 'الآن';
      if (diff.inMinutes < 60) return 'منذ ${diff.inMinutes} د';
      if (diff.inHours < 24) return 'منذ ${diff.inHours} س';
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
      appBar: AppBar(
        backgroundColor: AppColors.paperWhite,
        elevation: 0,
        iconTheme:  IconThemeData(color: AppColors.darkBrown),
        title: Text(
          'الإشعارات',
          style: GoogleFonts.amiri(
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: AppColors.darkBrown,
          ),
        ),
        centerTitle: true,
        actions: [
          if (_notifications.any((n) => n['is_read'] != true))
            TextButton(
              onPressed: _markAllAsRead,
              child: Text(
                'قراءة الكل',
                style: GoogleFonts.cairo(
                  fontSize: 12,
                  color: AppColors.copper,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
      ),
      body: _isLoading
          ?  Center(child: CircularProgressIndicator(color: AppColors.copper))
          : _notifications.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.notifications_none, size: 80, color: AppColors.copper.withValues(alpha: 0.5)),
                      const SizedBox(height: 16),
                      Text(
                        'لا توجد إشعارات',
                        style: GoogleFonts.cairo(
                          fontSize: 16,
                          color: AppColors.mediumBrown,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'ستظهر هنا الإشعارات الجديدة',
                        style: GoogleFonts.cairo(fontSize: 13, color: AppColors.copper),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadNotifications,
                  color: AppColors.copper,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: _display.length,
                    itemBuilder: (context, index) {
                      final card = _buildNotificationCard(_display[index]);
                      final g = _group(_display[index]['created_at']);
                      final prev = index == 0 ? null : _group(_display[index - 1]['created_at']);
                      if (g == prev) return card;
                      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(6, 10, 6, 8),
                          child: Text(g,
                              style: GoogleFonts.amiri(fontSize: 17, fontWeight: FontWeight.w900, color: AppColors.darkBrown)),
                        ),
                        card,
                      ]);
                    },
                  ),
                ),
    );
  }

  String _group(dynamic iso) {
    var t = (iso ?? '').toString();
    if (t.isNotEmpty && !t.endsWith('Z') && !t.contains('+')) t = '${t}Z';
    final d = DateTime.tryParse(t)?.toLocal();
    if (d == null) return 'أقدم';
    final now = DateTime.now();
    final days = DateTime(now.year, now.month, now.day).difference(DateTime(d.year, d.month, d.day)).inDays;
    if (days <= 0) return 'اليوم';
    if (days == 1) return 'أمس';
    if (days < 7) return 'هذا الأسبوع';
    return 'أقدم';
  }

  Widget _buildNotificationCard(Map<String, dynamic> notif) {
    final actor = notif['actor'];
    final avatarUrl = actor['avatar_url'];
    final isVerified = actor['is_verified'] == true;
    final isRead = notif['is_read'] == true;
    final type = notif['type'];

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: isRead ? AppColors.cream : AppColors.lightBeige,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: () => _onNotificationTap(notif),
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Stack(
                  children: [
                    CircleAvatar(
                      radius: 24,
                      backgroundColor: AppColors.darkBeige,
                      backgroundImage: avatarUrl != null ? NetworkImage(avatarUrl) : null,
                      child: avatarUrl == null
                          ?  Icon(Icons.person, color: AppColors.copper)
                          : null,
                    ),
                    Positioned(
                      bottom: -2,
                      right: -2,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: AppColors.paperWhite,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          _getIcon(type),
                          size: 12,
                          color: _getIconColor(type),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 12),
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
                          Expanded(
                            child: Text(
                              _getMessage(notif),
                              style: GoogleFonts.cairo(
                                fontSize: 13,
                                color: AppColors.darkBrown,
                                fontWeight: isRead ? FontWeight.normal : FontWeight.bold,
                              ),
                              textAlign: TextAlign.right,
                            ),
                          ),
                        ],
                      ),
                      if ((notif['note'] ?? '').toString().isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text('السبب: ${notif['note']}',
                            style: GoogleFonts.cairo(fontSize: 12, height: 1.5, color: AppColors.mediumBrown),
                            textAlign: TextAlign.right),
                      ],
                      const SizedBox(height: 4),
                      Text(
                        _formatDate(notif['created_at']),
                        style: GoogleFonts.cairo(
                          fontSize: 11,
                          color: AppColors.copper,
                        ),
                      ),
                    ],
                  ),
                ),
                if (!isRead)
                  Container(
                    margin: const EdgeInsets.only(left: 4),
                    width: 8,
                    height: 8,
                    decoration:  BoxDecoration(
                      color: AppColors.copper,
                      shape: BoxShape.circle,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
