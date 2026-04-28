import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/app_colors.dart';
import '../services/tag_service.dart';
import 'text_detail_screen.dart';

class TagTextsScreen extends StatefulWidget {
  final String tagName;

  const TagTextsScreen({super.key, required this.tagName});

  @override
  State<TagTextsScreen> createState() => _TagTextsScreenState();
}

class _TagTextsScreenState extends State<TagTextsScreen> {
  List<dynamic> _texts = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadTexts();
  }

  Future<void> _loadTexts() async {
    setState(() => _isLoading = true);
    final texts = await TagService.getTextsByTag(widget.tagName);
    if (mounted) {
      setState(() {
        _texts = texts;
        _isLoading = false;
      });
    }
  }

  String _formatDate(String? dateStr) {
    if (dateStr == null) return '';
    try {
      final date = DateTime.parse(dateStr);
      final now = DateTime.now();
      final diff = now.difference(date);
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
        iconTheme: const IconThemeData(color: AppColors.darkBrown),
        title: Text(
          '#${widget.tagName}',
          style: GoogleFonts.cairo(
            fontSize: 18,
            fontWeight: FontWeight.w900,
            color: AppColors.darkBrown,
          ),
        ),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.copper))
          : _texts.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.article_outlined, size: 80, color: AppColors.copper.withValues(alpha: 0.3)),
                      const SizedBox(height: 16),
                      Text(
                        'لا توجد نصوص بهذا الهاشتاج',
                        style: GoogleFonts.cairo(fontSize: 14, color: AppColors.mediumBrown),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadTexts,
                  color: AppColors.copper,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: _texts.length,
                    itemBuilder: (context, index) {
                      final text = _texts[index];
                      final author = text['author'] ?? {};
                      final title = text['title'];
                      final content = text['content'] ?? '';
                      final textType = text['text_type'] ?? '';
                      final likesCount = text['likes_count'] ?? 0;
                      final isVerified = author['is_verified'] == true;
                      final isMonthlyStar = author['is_monthly_star'] == true;
                      final avatarUrl = author['avatar_url'];

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Material(
                          color: AppColors.cream,
                          borderRadius: BorderRadius.circular(16),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => TextDetailScreen(text: text)),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: AppColors.darkBrown,
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                        child: Text(
                                          textType,
                                          style: GoogleFonts.cairo(fontSize: 10, color: AppColors.lightBeige),
                                        ),
                                      ),
                                      Row(
                                        children: [
                                          if (isMonthlyStar) ...[
                                            const Icon(Icons.star, color: Color(0xFFFFC107), size: 14),
                                            const SizedBox(width: 4),
                                          ],
                                          if (isVerified) ...[
                                            const Icon(Icons.verified, color: AppColors.copper, size: 14),
                                            const SizedBox(width: 4),
                                          ],
                                          Text(
                                            author['full_name'] ?? author['username'] ?? '',
                                            style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.darkBrown),
                                          ),
                                          const SizedBox(width: 8),
                                          CircleAvatar(
                                            radius: 14,
                                            backgroundColor: AppColors.darkBeige,
                                            backgroundImage: avatarUrl != null ? NetworkImage(avatarUrl) : null,
                                            child: avatarUrl == null ? const Icon(Icons.person, color: AppColors.copper, size: 14) : null,
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                  if (title != null && title.toString().isNotEmpty) ...[
                                    const SizedBox(height: 6),
                                    Text(title, style: GoogleFonts.amiri(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.darkBrown), textDirection: TextDirection.rtl, textAlign: TextAlign.right),
                                  ],
                                  const SizedBox(height: 4),
                                  SizedBox(
                                    width: double.infinity,
                                    child: Text(
                                      content,
                                      style: GoogleFonts.cairo(fontSize: 12, color: AppColors.darkBrown, height: 1.6),
                                      textDirection: TextDirection.rtl,
                                      textAlign: TextAlign.right,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Row(
                                    children: [
                                      const Icon(Icons.favorite, size: 12, color: AppColors.error),
                                      const SizedBox(width: 4),
                                      Text('$likesCount', style: GoogleFonts.cairo(fontSize: 10, color: AppColors.copper)),
                                      const Spacer(),
                                      Text(_formatDate(text['created_at']), style: GoogleFonts.cairo(fontSize: 10, color: AppColors.copper)),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
