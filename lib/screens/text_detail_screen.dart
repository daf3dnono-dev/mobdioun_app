import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/reading_prefs.dart';
import '../utils/app_colors.dart';
import '../widgets/hashtag_text.dart';
import '../widgets/summary_button.dart';
import '../widgets/mention_suggestions.dart';
import 'series_screen.dart';
import '../widgets/report_sheet.dart';
import '../services/auth_service.dart';
import '../widgets/text_options_sheet.dart';
import '../services/interactions_service.dart';
import '../services/repost_service.dart';
import '../services/bookmark_service.dart';
import '../services/text_service.dart';
import 'user_profile_screen.dart';

class TextDetailScreen extends StatefulWidget {
  final Map<String, dynamic> text;

  const TextDetailScreen({super.key, required this.text});

  @override
  State<TextDetailScreen> createState() => _TextDetailScreenState();
}

class _TextDetailScreenState extends State<TextDetailScreen> {
  final _commentController = TextEditingController();
  bool _isLiked = false;
  bool _isBookmarked = false;
  int _likesCount = 0;
  int _commentsCount = 0;
  int? _myId;
  int _viewsCount = 0;
  List<dynamic> _comments = [];
  bool _isLoadingComments = true;
  final Map<int, List<dynamic>> _replies = {};
  final Map<int, bool> _showReplies = {};
  int? _replyingTo;
  String? _replyingToName;
  final TextEditingController _replyController = TextEditingController();
  bool _isReposted = false;
  int _repostsCount = 0;
  bool _isSubmitting = false;

  final ReadingPrefs _reading = ReadingPrefs();

  void _showReadingSettings() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.paperWhite,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(builder: (ctx, setSheet) {
        void upd(VoidCallback f) { setSheet(f); setState(f); _reading.save(); }
        return Directionality(
          textDirection: TextDirection.rtl,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('وضع القراءة', style: GoogleFonts.amiri(fontSize: 20, fontWeight: FontWeight.w900, color: AppColors.darkBrown)),
                const SizedBox(height: 12),
                Text('حجم الخط', style: GoogleFonts.cairo(fontSize: 13, color: AppColors.mediumBrown)),
                Slider(value: _reading.fontSize, min: 14, max: 28, divisions: 14, activeColor: AppColors.copper, onChanged: (v) => upd(() => _reading.fontSize = v)),
                Text('تباعد الأسطر', style: GoogleFonts.cairo(fontSize: 13, color: AppColors.mediumBrown)),
                Slider(value: _reading.lineHeight, min: 1.4, max: 2.6, divisions: 12, activeColor: AppColors.copper, onChanged: (v) => upd(() => _reading.lineHeight = v)),
                Wrap(spacing: 8, children: [
                  for (final e in {0: 'عادي', 1: 'ورقي', 2: 'ليلي'}.entries)
                    ChoiceChip(label: Text(e.value), selected: _reading.theme == e.key, onSelected: (_) => upd(() => _reading.theme = e.key)),
                  ChoiceChip(label: const Text('خط أدبي'), selected: _reading.serif, onSelected: (v) => upd(() => _reading.serif = v)),
                ]),
              ],
            ),
          ),
        );
      }),
    );
  }

  @override
  void initState() {
    super.initState();
    AuthService.getUser().then((u) {
      if (mounted) setState(() => _myId = u?['id']);
    });
    _likesCount = widget.text['likes_count'] ?? 0;
    _commentsCount = widget.text['comments_count'] ?? 0;
    _viewsCount = widget.text['views_count'] ?? 0;
    _reading.load().then((_) { if (mounted) setState(() {}); });
    _loadFullText();
    _loadLikeStatus();
    _loadBookmarkStatus();
    _loadComments();
    _loadRepostStatus();
  }

  Future<void> _loadFullText() async {
    final result = await TextService.getTextById(widget.text['id']);
    if (result['success'] && mounted) {
      setState(() {
        _viewsCount = result['text']['views_count'] ?? _viewsCount;
      });
    }
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _loadLikeStatus() async {
    final status = await InteractionsService.getLikeStatus(widget.text['id']);
    if (mounted) {
      setState(() {
        _isLiked = status['is_liked'] ?? false;
        _likesCount = status['likes_count'] ?? _likesCount;
      });
    }
  }

  Future<void> _loadComments() async {
    setState(() => _isLoadingComments = true);
    final result = await InteractionsService.getComments(widget.text['id']);
    if (mounted) {
      setState(() {
        _comments = result['success'] ? result['comments'] : [];
        _isLoadingComments = false;
      });
    }
  }

  Future<void> _loadBookmarkStatus() async {
    final isBookmarked = await BookmarkService.getBookmarkStatus(widget.text['id']);
    if (mounted) setState(() => _isBookmarked = isBookmarked);
  }

  Future<void> _toggleBookmark() async {
    // Optimistic UI
    setState(() => _isBookmarked = !_isBookmarked);

    final result = await BookmarkService.toggleBookmark(widget.text['id']);
    if (!result['success'] && mounted) {
      // عكس التحديث لو فشل
      setState(() => _isBookmarked = !_isBookmarked);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result['message'] ?? 'خطأ', style: GoogleFonts.cairo()),
          backgroundColor: AppColors.error,
        ),
      );
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isBookmarked ? 'تم الحفظ في المحفوظات 🔖' : 'تم الإزالة من المحفوظات',
            style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
          ),
          backgroundColor: AppColors.darkBrown,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          margin: const EdgeInsets.all(16),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _toggleLike() async {
    // Optimistic Update - نغير فوراً
    final wasLiked = _isLiked;
    final oldCount = _likesCount;
    
    setState(() {
      _isLiked = !wasLiked;
      _likesCount = wasLiked ? (oldCount > 0 ? oldCount - 1 : 0) : oldCount + 1;
    });

    // نرسل للسيرفر في الخلفية
    final result = await InteractionsService.toggleLike(widget.text['id']);
    
    if (!result['success'] && mounted) {
      // لو فشل، نرجع الحالة
      setState(() {
        _isLiked = wasLiked;
        _likesCount = oldCount;
      });
    } else if (result['success'] && mounted) {
      setState(() {
        _likesCount = result['likes_count'];
      });
    }
  }

  Future<void> _submitComment() async {
    final content = _commentController.text.trim();
    if (content.isEmpty) return;

    setState(() => _isSubmitting = true);

    final result = await InteractionsService.addComment(
      textId: widget.text['id'],
      content: content,
    );

    if (mounted) {
      setState(() => _isSubmitting = false);
      if (result['success']) {
        _commentController.clear();
        setState(() {
          _comments.insert(0, result['comment']);
          _commentsCount++;
        });
        FocusScope.of(context).unfocus();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['message'], style: GoogleFonts.cairo()),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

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



  Future<void> _loadRepostStatus() async {
    final status = await RepostService.getStatus(widget.text['id']);
    if (mounted) {
      setState(() {
        _isReposted = status['is_reposted'] ?? false;
        _repostsCount = status['reposts_count'] ?? 0;
      });
    }
  }

  void _showRepostOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.paperWhite,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading:  Icon(Icons.repeat, color: AppColors.copper),
              title: Text(_isReposted ? 'إلغاء إعادة النشر' : 'إعادة نشر', style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
              onTap: () {
                Navigator.pop(sheetContext);
                _toggleRepost();
              },
            ),
            ListTile(
              leading:  Icon(Icons.format_quote, color: AppColors.copper),
              title: Text('اقتباس مع تعليق', style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
              onTap: () {
                Navigator.pop(sheetContext);
                _showQuoteDialog();
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showQuoteDialog() async {
    final controller = TextEditingController();
    final content = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.paperWhite,
        title: Text('اقتباس مع تعليق', style: GoogleFonts.amiri(fontWeight: FontWeight.w900)),
        content: TextField(
          controller: controller,
          maxLength: 500,
          maxLines: 4,
          decoration: const InputDecoration(hintText: 'اكتب تعليقك...'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: Text('إلغاء', style: GoogleFonts.cairo())),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text.trim()),
            child: Text('نشر', style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
    if (content == null || content.isEmpty) return;
    final result = await RepostService.quote(widget.text['id'], content);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(result['success'] == true ? 'تم نشر الاقتباس' : (result['message'] ?? 'خطأ'), style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
        backgroundColor: result['success'] == true ? AppColors.darkBrown : AppColors.error,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _toggleRepost() async {
    setState(() {
      _isReposted = !_isReposted;
      _repostsCount += _isReposted ? 1 : -1;
    });
    final result = await RepostService.toggleRepost(widget.text['id']);
    if (mounted && result['success']) {
      setState(() {
        _isReposted = result['is_reposted'];
        _repostsCount = result['reposts_count'];
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_isReposted ? 'تم إعادة النشر 🔁' : 'تم إلغاء إعادة النشر', style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
          backgroundColor: AppColors.darkBrown,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          margin: const EdgeInsets.all(16),
        ),
      );
    }
  }

  Future<void> _toggleReplies(int commentId) async {
    setState(() {
      _showReplies[commentId] = !(_showReplies[commentId] ?? false);
    });
    if (_showReplies[commentId] == true && _replies[commentId] == null) {
      final result = await InteractionsService.getReplies(commentId);
      final replies = result["success"] == true ? (result["replies"] as List? ?? []) : [];
      if (mounted) {
        setState(() => _replies[commentId] = replies);
      }
    }
  }

  Future<void> _sendReply(int commentId) async {
    final text = _replyController.text.trim();
    if (text.isEmpty) return;

    final result = await InteractionsService.addComment(
      textId: widget.text['id'],
      content: text,
      parentId: commentId,
    );

    if (result['success']) {
      _replyController.clear();
      if (mounted) {
        setState(() {
          _replyingTo = null;
          _replyingToName = null;
          _replies.remove(commentId);
          _showReplies[commentId] = true;
        });
      }
      // أعد تحميل الردود
      final result = await InteractionsService.getReplies(commentId);
      final replies = result["success"] == true ? (result["replies"] as List? ?? []) : [];
      if (mounted) {
        setState(() => _replies[commentId] = replies);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final author = widget.text['author'] ?? {};
    final fullName = author['full_name'] ?? author['username'] ?? 'مستخدم';
    final avatarUrl = author['avatar_url'];
    final isVerified = author['is_verified'] == true;
    final textType = widget.text['text_type'] ?? '';
    final title = widget.text['title'];
    final content = widget.text['content'] ?? '';
    final wordCount = widget.text['word_count'] ?? 0;
    // viewsCount uses _viewsCount state

    return Scaffold(
      backgroundColor: AppColors.paperWhite,
      appBar: AppBar(
        backgroundColor: AppColors.paperWhite,
        elevation: 0,
        iconTheme:  IconThemeData(color: AppColors.darkBrown),
        title: Text(
          textType,
          style: GoogleFonts.amiri(
            fontSize: 20,
            fontWeight: FontWeight.w900,
            color: AppColors.darkBrown,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'وضع القراءة',
            icon:  Icon(Icons.text_fields, color: AppColors.darkBrown),
            onPressed: _showReadingSettings,
          ),
          IconButton(
            icon:  Icon(Icons.more_horiz, color: AppColors.darkBrown),
            onPressed: () {
              final author = widget.text['author'] ?? {};
              final fullName = author['full_name'] ?? author['username'] ?? 'مستخدم';
              TextOptionsSheet.show(
                context,
                textId: widget.text['id'],
                authorId: author['id'] ?? 0,
                authorName: fullName,
                textData: widget.text,
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  // الكاتب
                  GestureDetector(
                    onTap: () {
                      if (author['id'] != null) {
                        Navigator.push(context, MaterialPageRoute(
                          builder: (_) => UserProfileScreen(userId: author['id'], initialUser: author),
                        ));
                      }
                    },
                    behavior: HitTestBehavior.opaque,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (author['is_monthly_star'] == true) ...[
                                  const Icon(Icons.star, color: Color(0xFFFFC107), size: 16),
                                  const SizedBox(width: 4),
                                ],
                                if (isVerified) ...[
                                   Icon(Icons.verified, color: AppColors.copper, size: 16),
                                  const SizedBox(width: 4),
                                ],
                                Text(
                                  fullName,
                                  style: GoogleFonts.cairo(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.darkBrown,
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              _formatDate(widget.text['created_at']),
                              style: GoogleFonts.cairo(
                                fontSize: 11,
                                color: AppColors.copper,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 12),
                        CircleAvatar(
                          radius: 24,
                          backgroundColor: AppColors.darkBeige,
                          backgroundImage: avatarUrl != null ? NetworkImage(avatarUrl) : null,
                          child: avatarUrl == null
                              ?  Icon(Icons.person, color: AppColors.copper, size: 28)
                              : null,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // العنوان + المحتوى (وضع القراءة)
                  Container(
                    width: double.infinity,
                    padding: _reading.isPlain ? EdgeInsets.zero : const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: _reading.isPlain ? Colors.transparent : _reading.background,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        if (title != null && title.toString().isNotEmpty) ...[
                          Text(
                            title,
                            style: _reading.titleStyle().copyWith(color: _reading.isPlain ? AppColors.darkBrown : _reading.textColor),
                            textDirection: TextDirection.rtl,
                            textAlign: TextAlign.right,
                          ),
                          const SizedBox(height: 12),
                        ],
                        if (widget.text['series_id'] != null) ...[
                          GestureDetector(
                            onTap: () => Navigator.push(context,
                                MaterialPageRoute(builder: (_) => SeriesScreen(seriesId: widget.text['series_id']))),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: AppColors.copper.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Row(mainAxisSize: MainAxisSize.min, children: [
                                Icon(Icons.collections_bookmark_outlined, size: 16, color: AppColors.copper),
                                const SizedBox(width: 6),
                                Text('فصل ${widget.text['series_order'] ?? ''} من سلسلة · عرض كل الفصول',
                                    style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.copper)),
                              ]),
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                        HashtagText(
                          text: content,
                          baseStyle: _reading.bodyStyle().copyWith(color: _reading.isPlain ? AppColors.darkBrown : _reading.textColor),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),
                  if (wordCount >= 120) SummaryButton(content: content),

                  // معلومات
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.cream,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.text_fields, size: 14, color: AppColors.copper),
                        const SizedBox(width: 4),
                        Text(
                          '$wordCount كلمة',
                          style: GoogleFonts.cairo(fontSize: 12, color: AppColors.mediumBrown),
                        ),
                        const SizedBox(width: 12),
                        Icon(Icons.visibility_outlined, size: 14, color: AppColors.copper),
                        const SizedBox(width: 4),
                        Text(
                          '$_viewsCount مشاهدة',
                          style: GoogleFonts.cairo(fontSize: 12, color: AppColors.mediumBrown),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // أزرار التفاعل
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                    decoration: BoxDecoration(
                      color: AppColors.cream,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildActionButton(
                          icon: _isLiked ? Icons.favorite : Icons.favorite_border,
                          label: '$_likesCount',
                          color: _isLiked ? AppColors.error : AppColors.copper,
                          onTap: _toggleLike,
                        ),
                        Container(
                          width: 1,
                          height: 30,
                          color: AppColors.copper.withValues(alpha: 0.2),
                        ),
                        _buildActionButton(
                          icon: Icons.chat_bubble_outline,
                          label: '$_commentsCount',
                          color: AppColors.copper,
                          onTap: () {},
                        ),
                        Container(
                          width: 1,
                          height: 30,
                          color: AppColors.copper.withValues(alpha: 0.2),
                        ),
                        _buildActionButton(
                          icon: Icons.repeat,
                          label: '$_repostsCount',
                          color: _isReposted ? AppColors.copper : AppColors.copper.withValues(alpha: 0.6),
                          onTap: _showRepostOptions,
                        ),
                        Container(
                          width: 1,
                          height: 30,
                          color: AppColors.copper.withValues(alpha: 0.2),
                        ),
                        _buildActionButton(
                          icon: _isBookmarked ? Icons.bookmark : Icons.bookmark_border,
                          label: _isBookmarked ? 'محفوظ' : 'حفظ',
                          color: _isBookmarked ? AppColors.darkBrown : AppColors.copper,
                          onTap: _toggleBookmark,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // عنوان التعليقات
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '$_commentsCount',
                        style: GoogleFonts.cairo(
                          fontSize: 13,
                          color: AppColors.copper,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'التعليقات',
                        style: GoogleFonts.amiri(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: AppColors.darkBrown,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // قائمة التعليقات
                  if (_isLoadingComments)
                     Center(
                      child: Padding(
                        padding: EdgeInsets.all(20),
                        child: CircularProgressIndicator(color: AppColors.copper),
                      ),
                    )
                  else if (_comments.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: AppColors.cream,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            Icons.chat_bubble_outline,
                            size: 40,
                            color: AppColors.copper.withValues(alpha: 0.5),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'لا توجد تعليقات بعد',
                            style: GoogleFonts.cairo(
                              fontSize: 14,
                              color: AppColors.mediumBrown,
                            ),
                          ),
                          Text(
                            'كن أول من يعلق!',
                            style: GoogleFonts.cairo(
                              fontSize: 12,
                              color: AppColors.copper,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    ..._comments.map((comment) => _buildComment(comment)),
                ],
              ),
            ),
          ),

          // حقل إضافة تعليق
          MentionSuggestions(controller: _commentController),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.paperWhite,
              border: Border(
                top: BorderSide(color: AppColors.copper.withValues(alpha: 0.2)),
              ),
            ),
            child: SafeArea(
              child: Row(
                children: [
                  Tooltip(
                    message: 'اسأل حكيم (المساعد الذكي)',
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () {
                        final t = _commentController.text;
                        if (!t.contains('@hakeem')) {
                          _commentController.text = '@hakeem $t';
                          _commentController.selection = TextSelection.collapsed(offset: _commentController.text.length);
                        }
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: Icon(Icons.auto_awesome, color: AppColors.copper, size: 22),
                      ),
                    ),
                  ),
                  Material(
                    color: AppColors.darkBrown,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: _isSubmitting ? null : _submitComment,
                      child: SizedBox(
                        width: 44,
                        height: 44,
                        child: _isSubmitting
                            ?  Padding(
                                padding: EdgeInsets.all(12),
                                child: CircularProgressIndicator(
                                  color: AppColors.lightBeige,
                                  strokeWidth: 2,
                                ),
                              )
                            :  Icon(
                                Icons.send,
                                color: AppColors.lightBeige,
                                size: 20,
                              ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppColors.cream,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: TextField(
                        controller: _commentController,
                        textDirection: TextDirection.rtl,
                        maxLines: null,
                        style: GoogleFonts.cairo(color: AppColors.darkBrown),
                        decoration: InputDecoration(
                          hintText: 'اكتب تعليقك...',
                          hintStyle: GoogleFonts.cairo(color: AppColors.copper.withValues(alpha: 0.6)),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          child: Row(
            children: [
              Icon(icon, color: color, size: 24),
              const SizedBox(width: 8),
              Text(
                label,
                style: GoogleFonts.cairo(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: AppColors.darkBrown,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildComment(Map<String, dynamic> comment) {
    final user = comment['user'] ?? {};
    final fullName = user['full_name'] ?? user['username'] ?? 'مستخدم';
    final avatarUrl = user['avatar_url'];
    final isVerified = user['is_verified'] == true;

    return GestureDetector(
      onLongPress: user['id'] == _myId
          ? null
          : () => SafetySheet.show(context, userId: user['id'], userName: fullName, targetType: 'comment', targetId: comment['id'], what: 'التعليق'),
      child: Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.cream,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              GestureDetector(
                onTap: () {
                  if (user['id'] != null) {
                    Navigator.push(context, MaterialPageRoute(
                      builder: (_) => UserProfileScreen(userId: user['id'], initialUser: user),
                    ));
                  }
                },
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isVerified) ...[
                           Icon(Icons.verified, color: AppColors.copper, size: 12),
                          const SizedBox(width: 4),
                        ],
                        Text(
                          fullName,
                          style: GoogleFonts.cairo(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: AppColors.darkBrown,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      _formatDate(comment['created_at']),
                      style: GoogleFonts.cairo(fontSize: 10, color: AppColors.copper),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () {
                  if (user['id'] != null) {
                    Navigator.push(context, MaterialPageRoute(
                      builder: (_) => UserProfileScreen(userId: user['id'], initialUser: user),
                    ));
                  }
                },
                child: CircleAvatar(
                  radius: 16,
                  backgroundColor: AppColors.darkBeige,
                  backgroundImage: avatarUrl != null ? NetworkImage(avatarUrl) : null,
                  child: avatarUrl == null
                      ?  Icon(Icons.person, color: AppColors.copper, size: 18)
                      : null,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            comment['content'] ?? '',
            style: GoogleFonts.cairo(
              fontSize: 14,
              color: AppColors.darkBrown,
              height: 1.6,
            ),
            textDirection: TextDirection.rtl,
            textAlign: TextAlign.right,
          ),
          const SizedBox(height: 6),
          // أزرار: رد + عرض الردود
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if ((comment['replies_count'] ?? 0) > 0) ...[
                TextButton.icon(
                  onPressed: () => _toggleReplies(comment['id']),
                  icon: Icon(
                    _showReplies[comment['id']] == true ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                    color: AppColors.copper, size: 16,
                  ),
                  label: Text(
                    '${comment['replies_count']} رد',
                    style: GoogleFonts.cairo(fontSize: 11, color: AppColors.copper, fontWeight: FontWeight.bold),
                  ),
                  style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0), minimumSize: Size.zero),
                ),
                const SizedBox(width: 4),
              ],
              TextButton.icon(
                onPressed: () {
                  setState(() {
                    _replyingTo = comment['id'];
                    _replyingToName = fullName;
                  });
                },
                icon:  Icon(Icons.reply, color: AppColors.copper, size: 16),
                label: Text('رد', style: GoogleFonts.cairo(fontSize: 11, color: AppColors.copper, fontWeight: FontWeight.bold)),
                style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0), minimumSize: Size.zero),
              ),
              if (user['id'] != _myId)
                TextButton.icon(
                  onPressed: () => SafetySheet.show(context, userId: user['id'], userName: fullName, targetType: 'comment', targetId: comment['id'], what: 'التعليق'),
                  icon: Icon(Icons.flag_outlined, color: AppColors.error, size: 16),
                  label: Text('إبلاغ / حظر', style: GoogleFonts.cairo(fontSize: 11, color: AppColors.error, fontWeight: FontWeight.bold)),
                  style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0), minimumSize: Size.zero),
                ),
            ],
          ),
          
          // عرض حقل الرد لو هذا التعليق محدد
          if (_replyingTo == comment['id']) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.paperWhite,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  IconButton(
                    icon:  Icon(Icons.send, color: AppColors.copper, size: 20),
                    onPressed: () => _sendReply(comment['id']),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _replyController,
                      textDirection: TextDirection.rtl,
                      style: GoogleFonts.cairo(fontSize: 13),
                      decoration: InputDecoration(
                        hintText: 'رد على $_replyingToName...',
                        hintStyle: GoogleFonts.cairo(fontSize: 12, color: AppColors.copper.withValues(alpha: 0.6)),
                        border: InputBorder.none,
                        isDense: true,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          
          // عرض الردود
          if (_showReplies[comment['id']] == true && _replies[comment['id']] != null) ...[
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.only(right: 24),
              child: Column(
                children: [
                  ..._replies[comment['id']]!.map((reply) {
                    final replyUser = reply['user'] ?? {};
                    final replyName = replyUser['full_name'] ?? replyUser['username'] ?? 'مستخدم';
                    final replyAvatar = replyUser['avatar_url'];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 6),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.paperWhite,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Text(replyName, style: GoogleFonts.cairo(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.darkBrown)),
                              const SizedBox(width: 6),
                              CircleAvatar(
                                radius: 12,
                                backgroundColor: AppColors.darkBeige,
                                backgroundImage: replyAvatar != null ? NetworkImage(replyAvatar) : null,
                                child: replyAvatar == null ?  Icon(Icons.person, color: AppColors.copper, size: 12) : null,
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          SizedBox(
                            width: double.infinity,
                            child: Text(
                              reply['content'] ?? '',
                              style: GoogleFonts.cairo(fontSize: 12, color: AppColors.darkBrown, height: 1.5),
                              textDirection: TextDirection.rtl,
                              textAlign: TextAlign.right,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          ],
        ],
      ),
    ),
    );
  }
}
