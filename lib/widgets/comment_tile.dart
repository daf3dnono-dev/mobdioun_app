import 'text_link_card.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../screens/user_profile_screen.dart';
import '../services/interactions_service.dart';
import '../utils/app_colors.dart';
import 'report_sheet.dart';

/// تعليق أو رد: إعجاب، تعديل/حذف لصاحبه، إبلاغ/حظر لغيره، وعلامة "معدّل".
class CommentTile extends StatefulWidget {
  final Map<String, dynamic> comment;
  final int? myId;
  final bool isReply;
  final VoidCallback? onReply;
  final VoidCallback? onToggleReplies;
  final bool repliesOpen;
  final VoidCallback onDeleted;
  final Widget? extra; // حقل الرد والردود المتداخلة
  const CommentTile({
    super.key,
    required this.comment,
    required this.myId,
    required this.onDeleted,
    this.isReply = false,
    this.onReply,
    this.onToggleReplies,
    this.repliesOpen = false,
    this.extra,
  });

  @override
  State<CommentTile> createState() => _CommentTileState();
}

class _CommentTileState extends State<CommentTile> {
  late Map<String, dynamic> c;
  bool _likeBusy = false;

  @override
  void initState() {
    super.initState();
    c = widget.comment;
  }

  @override
  void didUpdateWidget(covariant CommentTile old) {
    super.didUpdateWidget(old);
    if (old.comment['id'] != widget.comment['id'] || old.comment['content'] != widget.comment['content']) {
      c = widget.comment;
    }
  }

  Map get _user => (c['user'] ?? {}) as Map;
  bool get _mine => _user['id'] == widget.myId;
  String get _name => (_user['full_name'] ?? _user['username'] ?? 'مستخدم').toString();

  String _date(String? s) {
    if (s == null) return '';
    try {
      final d = DateTime.parse(s).toLocal();
      final diff = DateTime.now().difference(d);
      if (diff.inMinutes < 1) return 'الآن';
      if (diff.inMinutes < 60) return 'منذ ${diff.inMinutes} دقيقة';
      if (diff.inHours < 24) return 'منذ ${diff.inHours} ساعة';
      if (diff.inDays < 7) return 'منذ ${diff.inDays} يوم';
      return '${d.day}/${d.month}/${d.year}';
    } catch (_) {
      return '';
    }
  }

  Future<void> _like() async {
    if (_likeBusy) return;
    _likeBusy = true;
    final wasLiked = c['liked'] == true;
    final wasCount = (c['likes_count'] ?? 0) as int;
    setState(() {
      c['liked'] = !wasLiked;
      c['likes_count'] = wasLiked ? (wasCount > 0 ? wasCount - 1 : 0) : wasCount + 1;
    });
    final r = await InteractionsService.likeComment(c['id']);
    if (!mounted) return;
    setState(() {
      if (r == null) {
        c['liked'] = wasLiked;
        c['likes_count'] = wasCount;
      } else {
        c['liked'] = r['liked'];
        c['likes_count'] = r['likes_count'];
      }
    });
    _likeBusy = false;
  }

  Future<void> _edit() async {
    final ctrl = TextEditingController(text: (c['content'] ?? '').toString());
    final text = await showDialog<String>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: Text('تعديل التعليق', style: GoogleFonts.amiri(fontWeight: FontWeight.w900)),
          content: TextField(controller: ctrl, maxLines: null, minLines: 2, maxLength: 2000, autofocus: true),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
            TextButton(onPressed: () => Navigator.pop(ctx, ctrl.text.trim()), child: const Text('حفظ')),
          ],
        ),
      ),
    );
    if (text == null || text.isEmpty || text == c['content']) return;
    final r = await InteractionsService.updateComment(c['id'], text);
    if (!mounted) return;
    if (r != null) {
      setState(() {
        c['content'] = r['content'];
        c['edited'] = true;
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذّر حفظ التعديل')));
    }
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: Text('حذف التعليق؟', style: GoogleFonts.amiri(fontWeight: FontWeight.w900)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text('حذف', style: TextStyle(color: AppColors.error))),
          ],
        ),
      ),
    );
    if (ok != true) return;
    final done = await InteractionsService.deleteComment(c['id']);
    if (!mounted) return;
    if (done) {
      widget.onDeleted();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذّر الحذف')));
    }
  }

  void _safety() => SafetySheet.show(context,
      userId: _user['id'], userName: _name, targetType: 'comment', targetId: c['id'], what: 'التعليق');

  void _openProfile() {
    if (_user['id'] != null) {
      Navigator.push(context,
          MaterialPageRoute(builder: (_) => UserProfileScreen(userId: _user['id'], initialUser: Map<String, dynamic>.from(_user))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final avatarUrl = _user['avatar_url'];
    final liked = c['liked'] == true;
    final likes = (c['likes_count'] ?? 0) as int;
    final replies = (c['replies_count'] ?? 0) as int;
    final small = widget.isReply;
    return Container(
      margin: EdgeInsets.only(bottom: small ? 6 : 12),
      padding: EdgeInsets.all(small ? 10 : 12),
      decoration: BoxDecoration(
        color: small ? AppColors.paperWhite : AppColors.cream,
        borderRadius: BorderRadius.circular(small ? 14 : 20),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          GestureDetector(
            onTap: _openProfile,
            child: CircleAvatar(
              radius: small ? 12 : 16,
              backgroundColor: AppColors.darkBeige,
              backgroundImage: (avatarUrl != null && avatarUrl.toString().isNotEmpty) ? NetworkImage(avatarUrl) : null,
              child: (avatarUrl == null || avatarUrl.toString().isEmpty)
                  ? Icon(Icons.person, color: AppColors.copper, size: small ? 12 : 18)
                  : null,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: GestureDetector(
              onTap: _openProfile,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(mainAxisSize: MainAxisSize.min, children: [
                  Flexible(
                    child: Text(_name,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.cairo(fontSize: small ? 11 : 13, fontWeight: FontWeight.bold, color: AppColors.darkBrown)),
                  ),
                  if (_user['is_verified'] == true) ...[
                    const SizedBox(width: 4),
                    Icon(Icons.verified, color: AppColors.copper, size: 12),
                  ],
                ]),
                Text('${_date(c['created_at']?.toString())}${c['edited'] == true ? ' · معدّل' : ''}',
                    style: GoogleFonts.cairo(fontSize: 10, color: AppColors.copper)),
              ]),
            ),
          ),
          PopupMenuButton<String>(
            padding: EdgeInsets.zero,
            icon: Icon(Icons.more_horiz, size: 18, color: AppColors.mediumBrown),
            onSelected: (v) {
              if (v == 'edit') _edit();
              if (v == 'delete') _delete();
              if (v == 'report') _safety();
            },
            itemBuilder: (_) => _mine
                ? [
                    PopupMenuItem(value: 'edit', child: Text('تعديل', style: GoogleFonts.cairo())),
                    PopupMenuItem(value: 'delete', child: Text('حذف', style: GoogleFonts.cairo(color: AppColors.error))),
                  ]
                : [PopupMenuItem(value: 'report', child: Text('إبلاغ / حظر', style: GoogleFonts.cairo(color: AppColors.error)))],
          ),
        ]),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: SelectableText(
            (c['content'] ?? '').toString(),
            style: GoogleFonts.cairo(fontSize: small ? 12 : 14, color: AppColors.darkBrown, height: 1.6),
            textDirection: TextDirection.rtl,
            textAlign: TextAlign.right,
          ),
        ),
        if (TextLinkCard.idIn(c['content']) != null)
          TextLinkCard(textId: TextLinkCard.idIn(c['content'])!),
        const SizedBox(height: 6),
        Row(children: [
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: _like,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(liked ? Icons.favorite : Icons.favorite_border, size: 16, color: liked ? AppColors.error : AppColors.copper),
                if (likes > 0) ...[
                  const SizedBox(width: 4),
                  Text('$likes', style: GoogleFonts.cairo(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.copper)),
                ],
              ]),
            ),
          ),
          if (!small && widget.onReply != null)
            TextButton.icon(
              onPressed: widget.onReply,
              icon: Icon(Icons.reply, color: AppColors.copper, size: 16),
              label: Text('رد', style: GoogleFonts.cairo(fontSize: 11, color: AppColors.copper, fontWeight: FontWeight.bold)),
              style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8), minimumSize: Size.zero),
            ),
          if (!small && replies > 0)
            TextButton.icon(
              onPressed: widget.onToggleReplies,
              icon: Icon(widget.repliesOpen ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down, color: AppColors.copper, size: 16),
              label: Text('$replies رد', style: GoogleFonts.cairo(fontSize: 11, color: AppColors.copper, fontWeight: FontWeight.bold)),
              style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8), minimumSize: Size.zero),
            ),
        ]),
        if (widget.extra != null) widget.extra!,
      ]),
    );
  }
}
