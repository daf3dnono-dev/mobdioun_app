import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/app_colors.dart';
import '../widgets/hashtag_text.dart';
import '../widgets/text_options_sheet.dart';
import '../services/interactions_service.dart';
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
  int _viewsCount = 0;
  List<dynamic> _comments = [];
  bool _isLoadingComments = true;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _likesCount = widget.text['likes_count'] ?? 0;
    _commentsCount = widget.text['comments_count'] ?? 0;
    _viewsCount = widget.text['views_count'] ?? 0;
    _loadFullText();
    _loadLikeStatus();
    _loadBookmarkStatus();
    _loadComments();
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
        iconTheme: const IconThemeData(color: AppColors.darkBrown),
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
            icon: const Icon(Icons.more_horiz, color: AppColors.darkBrown),
            onPressed: () {
              final author = widget.text['author'] ?? {};
              final fullName = author['full_name'] ?? author['username'] ?? 'مستخدم';
              TextOptionsSheet.show(
                context,
                textId: widget.text['id'],
                authorId: author['id'] ?? 0,
                authorName: fullName,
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
                                  const Icon(Icons.verified, color: AppColors.copper, size: 16),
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
                              ? const Icon(Icons.person, color: AppColors.copper, size: 28)
                              : null,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // العنوان
                  if (title != null && title.toString().isNotEmpty) ...[
                    Text(
                      title,
                      style: GoogleFonts.amiri(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        color: AppColors.darkBrown,
                      ),
                      textDirection: TextDirection.rtl,
                      textAlign: TextAlign.right,
                    ),
                    const SizedBox(height: 12),
                  ],

                  // المحتوى
                  HashtagText(
                    text: content,
                    baseStyle: GoogleFonts.cairo(
                      fontSize: 16,
                      color: AppColors.darkBrown,
                      height: 1.9,
                    ),
                  ),

                  const SizedBox(height: 16),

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
                    const Center(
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
                            ? const Padding(
                                padding: EdgeInsets.all(12),
                                child: CircularProgressIndicator(
                                  color: AppColors.lightBeige,
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(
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

    return Container(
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
                          const Icon(Icons.verified, color: AppColors.copper, size: 12),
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
                      ? const Icon(Icons.person, color: AppColors.copper, size: 18)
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
        ],
      ),
    );
  }
}
