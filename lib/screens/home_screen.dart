import 'package:flutter/material.dart';
import '../widgets/daily_prompt_card.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/app_colors.dart';
import '../services/feed_service.dart';
import '../services/text_service.dart';
import '../services/interactions_service.dart';
import '../services/notification_service.dart';
import '../services/push_service.dart';
import 'main_navigation.dart';
import 'text_detail_screen.dart';
import 'notifications_screen.dart';
import 'search_screen.dart';
import 'trending_tags_screen.dart';
import 'explore_screen.dart';
import '../widgets/text_options_sheet.dart';
import 'user_profile_screen.dart';
import '../widgets/featured_writers_section.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<dynamic> _texts = [];
  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  final ScrollController _scrollController = ScrollController();
  String _selectedFilter = 'لك';
  final Set<int> _likedTexts = {};
  int _unreadCount = 0;

  final List<String> _filters = ['لك', 'متابعاتي', 'الأحدث', 'خواطر', 'قصائد', 'اقتباسات', 'قصص قصيرة', 'مقالات'];

  @override
  void initState() {
    super.initState();
    _loadTexts();
    _loadUnreadCount();
    _initPushNotifications();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 300) {
      if (!_isLoadingMore && _hasMore && !_isLoading) {
        _loadMoreTexts();
      }
    }
  }

  Future<void> _loadMoreTexts() async {
    if (_isLoadingMore || !_hasMore) return;
    setState(() => _isLoadingMore = true);

    String? typeFilter;
    if (_selectedFilter == 'خواطر') typeFilter = 'خاطرة';
    else if (_selectedFilter == 'قصائد') typeFilter = 'قصيدة';
    else if (_selectedFilter == 'اقتباسات') typeFilter = 'اقتباس';
    else if (_selectedFilter == 'قصص قصيرة') typeFilter = 'قصة قصيرة';
    else if (_selectedFilter == 'مقالات') typeFilter = 'مقال';

    final result = (_selectedFilter == 'لك' || _selectedFilter == 'متابعاتي')
        ? await FeedService.forYou(skip: _texts.length, limit: 20, mode: _selectedFilter == 'متابعاتي' ? 'following' : 'for_you')
        : await TextService.getTexts(
            skip: _texts.length,
            limit: 20,
            textType: typeFilter,
          );

    if (mounted) {
      final newTexts = result['success'] ? result['texts'] as List : [];
      setState(() {
        _texts.addAll(newTexts);
        _hasMore = newTexts.length >= 20;
        _isLoadingMore = false;
      });
    }
  }

  Future<void> _initPushNotifications() async {
    await Future.delayed(const Duration(seconds: 2));
    await PushService.initialize();
  }

  Future<void> _loadUnreadCount() async {
    final count = await NotificationService.getUnreadCount();
    if (mounted) setState(() => _unreadCount = count);
  }

  Future<void> _loadTexts() async {
    setState(() => _isLoading = true);

    String? typeFilter;
    if (_selectedFilter == 'خواطر') typeFilter = 'خاطرة';
    else if (_selectedFilter == 'قصائد') typeFilter = 'قصيدة';
    else if (_selectedFilter == 'اقتباسات') typeFilter = 'اقتباس';
    else if (_selectedFilter == 'قصص قصيرة') typeFilter = 'قصة قصيرة';
    else if (_selectedFilter == 'مقالات') typeFilter = 'مقال';

    final result = (_selectedFilter == 'لك' || _selectedFilter == 'متابعاتي')
        ? await FeedService.forYou(limit: 20, mode: _selectedFilter == 'متابعاتي' ? 'following' : 'for_you')
        : await TextService.getTexts(textType: typeFilter, limit: 20);
    if (mounted) {
      setState(() {
        _texts = result['success'] ? result['texts'] : [];
        _isLoading = false;
        _hasMore = (_texts.length >= 20);
      });
      _checkLikedStatus();
    }
  }

  Future<void> _checkLikedStatus() async {
    for (var text in _texts) {
      final status = await InteractionsService.getLikeStatus(text['id']);
      if (status['is_liked'] == true && mounted) {
        setState(() => _likedTexts.add(text['id']));
      }
    }
  }

  Future<void> _toggleLike(int textId, int index) async {
    // Optimistic Update - نغير الحالة فوراً
    final wasLiked = _likedTexts.contains(textId);
    final oldCount = _texts[index]['likes_count'] ?? 0;
    
    setState(() {
      if (wasLiked) {
        _likedTexts.remove(textId);
        _texts[index]['likes_count'] = oldCount > 0 ? oldCount - 1 : 0;
      } else {
        _likedTexts.add(textId);
        _texts[index]['likes_count'] = oldCount + 1;
      }
    });

    // نرسل للسيرفر في الخلفية
    final result = await InteractionsService.toggleLike(textId);
    
    // لو فشل، نرجع الحالة
    if (!result['success'] && mounted) {
      setState(() {
        if (wasLiked) {
          _likedTexts.add(textId);
        } else {
          _likedTexts.remove(textId);
        }
        _texts[index]['likes_count'] = oldCount;
      });
    } else if (result['success'] && mounted) {
      // نحدث العداد بالقيمة الصحيحة من السيرفر
      setState(() {
        _texts[index]['likes_count'] = result['likes_count'];
      });
    }
  }

  void _goToWrite(BuildContext context) {
    final state = context.findAncestorStateOfType<MainNavigationState>();
    if (state != null) state.changeTab(2);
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
    return Scaffold(
      backgroundColor: AppColors.paperWhite,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadTexts,
          color: AppColors.copper,
          child: CustomScrollView(
            controller: _scrollController,
            slivers: [
              SliverToBoxAdapter(child: _buildHeader(context)),
              SliverToBoxAdapter(child: _buildBanner(context)),
              SliverToBoxAdapter(child: _buildCategoryButtons()),
              SliverToBoxAdapter(child: _buildOrnamentDivider()),
              const SliverToBoxAdapter(child: DailyPromptCard()),
              const SliverToBoxAdapter(child: FeaturedWritersSection()),
              SliverToBoxAdapter(child: _buildRecentTextsSection()),
              SliverToBoxAdapter(child: _buildFilterChips()),
              if (_isLoading)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(child: CircularProgressIndicator(color: AppColors.copper)),
                )
              else if (_texts.isEmpty)
                SliverToBoxAdapter(child: _buildEmptyTextsPlaceholder())
              else
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) => _buildTextCard(_texts[index], index),
                    childCount: _texts.length,
                  ),
                ),
              if (_isLoadingMore)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: Center(child: CircularProgressIndicator(color: AppColors.copper)),
                  ),
                ),
              if (!_hasMore && _texts.isNotEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Center(
                      child: Text(
                        '— نهاية القائمة —',
                        style: GoogleFonts.cairo(fontSize: 12, color: AppColors.copper.withValues(alpha: 0.6)),
                      ),
                    ),
                  ),
                ),
              const SliverToBoxAdapter(child: SizedBox(height: 100)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.paperWhite.withValues(alpha: 0.95),
        border: Border(
          bottom: BorderSide(color: AppColors.mediumBrown.withValues(alpha: 0.1), width: 1),
        ),
      ),
      child: Row(
        children: [
          Row(
            children: [
              _circleButton(Icons.search, () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SearchScreen()),
                );
              }),
              const SizedBox(width: 8),
              _circleButton(Icons.explore, () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ExploreScreen()),
                );
              }),
              const SizedBox(width: 8),
              _circleButton(Icons.tag, () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const TrendingTagsScreen()),
                );
              }),
              const SizedBox(width: 8),
              Stack(
                clipBehavior: Clip.none,
                children: [
                  _circleButton(Icons.notifications_outlined, () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const NotificationsScreen()),
                    );
                    _loadUnreadCount();
                  }),
                  if (_unreadCount > 0)
                    Positioned(
                      top: 0,
                      right: 0,
                      child: Container(
                        constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        decoration: BoxDecoration(
                          color: AppColors.error,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.paperWhite, width: 2),
                        ),
                        child: Center(
                          child: Text(
                            _unreadCount > 9 ? '9+' : '$_unreadCount',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
          const Spacer(),
          Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('مبدعون', style: GoogleFonts.amiri(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.darkBrown)),
                  Text('حيثُ تولدُ النصوص', style: GoogleFonts.cairo(fontSize: 10, color: AppColors.copper)),
                ],
              ),
              const SizedBox(width: 10),
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.cream,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.darkBeige, width: 1.5),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Image.asset('assets/images/logo.png'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _circleButton(IconData icon, VoidCallback onTap) {
    return Material(
      color: AppColors.cream,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(width: 40, height: 40, child: Icon(icon, color: AppColors.mediumBrown, size: 20)),
      ),
    );
  }

  Widget _buildBanner(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.darkBrown,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(color: AppColors.darkBrown.withValues(alpha: 0.3), blurRadius: 20, offset: const Offset(0, 8)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.auto_awesome, size: 16, color: AppColors.lightBeige),
                const SizedBox(width: 6),
                Text('ألهمنا بنصٍّ جديد', style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.lightBeige)),
              ],
            ),
            const SizedBox(height: 8),
            Text('اكتبْ ما يجولُ في خاطرك ✍️', style: GoogleFonts.amiri(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.paperWhite, height: 1.4), textDirection: TextDirection.rtl, textAlign: TextAlign.right),
            const SizedBox(height: 4),
            Text('قصيدة، خاطرة، اقتباس، أو قصة قصيرة', style: GoogleFonts.cairo(fontSize: 13, color: AppColors.paperWhite.withValues(alpha: 0.75))),
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerLeft,
              child: ElevatedButton.icon(
                onPressed: () => _goToWrite(context),
                icon: const Icon(Icons.edit, size: 16, color: AppColors.darkBrown),
                label: Text('ابدأ الكتابة', style: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.darkBrown)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.lightBeige,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
                  elevation: 4,
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryButtons() {
    final categories = [
      {'label': 'خاطرة', 'icon': Icons.description_outlined, 'filter': 'خواطر'},
      {'label': 'قصيدة', 'icon': Icons.format_align_right, 'filter': 'قصائد'},
      {'label': 'اقتباس', 'icon': Icons.format_quote, 'filter': 'اقتباسات'},
      {'label': 'قصة', 'icon': Icons.menu_book_outlined, 'filter': 'قصص قصيرة'},
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      child: Row(
        children: categories.map((cat) {
          return Expanded(
            child: GestureDetector(
              onTap: () {
                setState(() => _selectedFilter = cat['filter'] as String);
                _loadTexts();
              },
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 4),
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.cream,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.darkBeige.withValues(alpha: 0.3)),
                ),
                child: Column(
                  children: [
                    Icon(cat['icon'] as IconData, color: AppColors.copper, size: 22),
                    const SizedBox(height: 4),
                    Text(cat['label'] as String, style: GoogleFonts.cairo(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.darkBrown)),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildOrnamentDivider() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Row(
        children: [
          Expanded(child: Container(height: 1, color: AppColors.copper.withValues(alpha: 0.2))),
          const SizedBox(width: 8),
          const Text('✦', style: TextStyle(color: AppColors.copper, fontSize: 18)),
          const SizedBox(width: 8),
          Expanded(child: Container(height: 1, color: AppColors.copper.withValues(alpha: 0.2))),
        ],
      ),
    );
  }

  Widget _buildRecentTextsSection() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Text('نصوص حديثة', style: GoogleFonts.amiri(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.darkBrown)),
        ],
      ),
    );
  }

  Widget _buildFilterChips() {
    return SizedBox(
      height: 36,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        scrollDirection: Axis.horizontal,
        itemCount: _filters.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final isActive = _filters[index] == _selectedFilter;
          return GestureDetector(
            onTap: () {
              setState(() => _selectedFilter = _filters[index]);
              _loadTexts();
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: isActive ? AppColors.darkBrown : AppColors.cream,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: isActive ? AppColors.darkBrown : AppColors.darkBeige.withValues(alpha: 0.3)),
              ),
              child: Center(
                child: Text(_filters[index], style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.bold, color: isActive ? AppColors.lightBeige : AppColors.mediumBrown)),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmptyTextsPlaceholder() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(40),
        decoration: BoxDecoration(
          color: AppColors.cream,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: AppColors.darkBeige.withValues(alpha: 0.3)),
        ),
        child: Column(
          children: [
            Icon(Icons.article_outlined, size: 60, color: AppColors.copper.withValues(alpha: 0.5)),
            const SizedBox(height: 12),
            Text('لا توجد نصوص بعد', style: GoogleFonts.cairo(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.mediumBrown)),
            const SizedBox(height: 4),
            Text('كن أول من ينشر نصاً!', style: GoogleFonts.cairo(fontSize: 13, color: AppColors.copper)),
          ],
        ),
      ),
    );
  }

  Widget _buildTextCard(Map<String, dynamic> text, int index) {
    final author = text['author'] ?? {};
    final fullName = author['full_name'] ?? author['username'] ?? 'مستخدم';
    final avatarUrl = author['avatar_url'];
    final isVerified = author['is_verified'] == true;
    final textType = text['text_type'] ?? '';
    final title = text['title'];
    final content = text['content'] ?? '';
    final wordCount = text['word_count'] ?? 0;
    final likesCount = text['likes_count'] ?? 0;
    final commentsCount = text['comments_count'] ?? 0;
    final viewsCount = text['views_count'] ?? 0;
    final textId = text['id'];
    final isLiked = _likedTexts.contains(textId);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
      child: GestureDetector(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => TextDetailScreen(text: text)),
        ),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.cream,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppColors.darkBeige.withValues(alpha: 0.3)),
            boxShadow: [BoxShadow(color: AppColors.copper.withValues(alpha: 0.08), blurRadius: 14, offset: const Offset(0, 5))],
          ),
          foregroundDecoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: const Border(right: BorderSide(color: AppColors.copper, width: 4)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (text['quote'] != null) ...[
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.copper.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Directionality(
                    textDirection: TextDirection.rtl,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          const Icon(Icons.format_quote, size: 16, color: AppColors.copper),
                          const SizedBox(width: 6),
                          Text(
                            'اقتباس من ${text['quote']['user']?['full_name'] ?? text['quote']['user']?['username'] ?? ''}',
                            style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.copper),
                          ),
                        ]),
                        const SizedBox(height: 6),
                        Text(
                          (text['quote']['content'] ?? '').toString(),
                          style: GoogleFonts.cairo(fontSize: 14, color: AppColors.darkBrown, height: 1.7),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              if (text['is_pinned'] == true) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.copper.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.copper.withValues(alpha: 0.3)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('مثبت', style: GoogleFonts.cairo(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.copper)),
                          const SizedBox(width: 4),
                          const Icon(Icons.push_pin, size: 12, color: AppColors.copper),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
              ],
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // زر الثلاث نقاط
                  GestureDetector(
                    onTap: () {
                      TextOptionsSheet.show(
                        context,
                        textId: text['id'],
                        authorId: author['id'] ?? 0,
                        authorName: fullName,
                        isPinned: text['is_pinned'] == true,
                        onChanged: () => _loadTexts(),
                        textData: text,
                      );
                    },
                    behavior: HitTestBehavior.opaque,
                    child: const Padding(
                      padding: EdgeInsets.all(4),
                      child: Icon(Icons.more_horiz, color: AppColors.copper, size: 22),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: AppColors.darkBrown, borderRadius: BorderRadius.circular(12)),
                    child: Text(textType, style: GoogleFonts.cairo(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.lightBeige)),
                  ),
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
                      children: [
                        if (isVerified) ...[
                          const Icon(Icons.verified, color: AppColors.copper, size: 14),
                          const SizedBox(width: 4),
                        ],
                        Text(fullName, style: GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.darkBrown)),
                        const SizedBox(width: 8),
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: AppColors.darkBeige,
                          backgroundImage: avatarUrl != null ? NetworkImage(avatarUrl) : null,
                          child: avatarUrl == null ? const Icon(Icons.person, color: AppColors.copper, size: 20) : null,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (title != null && title.toString().isNotEmpty) ...[
                Text(title, style: GoogleFonts.amiri(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.darkBrown), textDirection: TextDirection.rtl, textAlign: TextAlign.right),
                const SizedBox(height: 8),
              ],
              SizedBox(
                width: double.infinity,
                child: Directionality(
                  textDirection: TextDirection.rtl,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        content,
                        style: GoogleFonts.cairo(fontSize: 14, color: AppColors.darkBrown, height: 1.7),
                        textDirection: TextDirection.rtl,
                        textAlign: TextAlign.right,
                        maxLines: 6,
                        overflow: TextOverflow.ellipsis,
                      ),
                    if (content.length > 200) ...[
                      const SizedBox(height: 6),
                      Text(
                        'عرض المزيد...',
                        style: GoogleFonts.cairo(
                          fontSize: 12,
                          color: AppColors.copper,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.only(top: 12),
                decoration: BoxDecoration(border: Border(top: BorderSide(color: AppColors.copper.withValues(alpha: 0.2)))),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        // زر الإعجاب الشغال
                        InkWell(
                          onTap: () => _toggleLike(textId, index),
                          borderRadius: BorderRadius.circular(8),
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: Row(
                              children: [
                                Icon(
                                  isLiked ? Icons.favorite : Icons.favorite_border,
                                  size: 22,
                                  color: isLiked ? AppColors.error : AppColors.copper,
                                ),
                                const SizedBox(width: 6),
                                Text('$likesCount', style: GoogleFonts.cairo(fontSize: 14, color: AppColors.mediumBrown, fontWeight: FontWeight.bold)),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        // زر التعليقات
                        Row(
                          children: [
                            const Icon(Icons.chat_bubble_outline, size: 22, color: AppColors.copper),
                            const SizedBox(width: 6),
                            Text('$commentsCount', style: GoogleFonts.cairo(fontSize: 14, color: AppColors.mediumBrown, fontWeight: FontWeight.bold)),
                          ],
                        ),
                        const SizedBox(width: 16),
                        // عداد المشاهدات
                        Row(
                          children: [
                            const Icon(Icons.visibility_outlined, size: 22, color: AppColors.copper),
                            const SizedBox(width: 6),
                            Text('$viewsCount', style: GoogleFonts.cairo(fontSize: 14, color: AppColors.mediumBrown, fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ],
                    ),
                    Text('$wordCount كلمة • ${_formatDate(text['created_at'])}', style: GoogleFonts.cairo(fontSize: 11, color: AppColors.copper)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
