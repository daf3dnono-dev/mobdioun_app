import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/app_colors.dart';
import '../services/search_service.dart';
import 'text_detail_screen.dart';
import 'user_profile_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> with SingleTickerProviderStateMixin {
  final _searchController = TextEditingController();
  late TabController _tabController;
  
  List<dynamic> _texts = [];
  List<dynamic> _users = [];
  bool _isSearching = false;
  String _lastQuery = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _performSearch(String query) async {
    if (query.trim().length < 2) {
      setState(() {
        _texts = [];
        _users = [];
      });
      return;
    }

    if (query == _lastQuery) return;
    _lastQuery = query;
    setState(() => _isSearching = true);

    final texts = await SearchService.searchTexts(query);
    final users = await SearchService.searchUsers(query);

    if (mounted && _lastQuery == query) {
      setState(() {
        _texts = texts;
        _users = users;
        _isSearching = false;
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
        iconTheme: const IconThemeData(color: AppColors.darkBrown),
        title: Container(
          height: 44,
          decoration: BoxDecoration(
            color: AppColors.cream,
            borderRadius: BorderRadius.circular(22),
          ),
          child: TextField(
            controller: _searchController,
            textDirection: TextDirection.rtl,
            style: GoogleFonts.cairo(color: AppColors.darkBrown, fontSize: 14),
            autofocus: true,
            onChanged: (value) {
              Future.delayed(const Duration(milliseconds: 500), () {
                if (_searchController.text == value) _performSearch(value);
              });
            },
            decoration: InputDecoration(
              hintText: 'ابحث عن نص أو كاتب...',
              hintStyle: GoogleFonts.cairo(color: AppColors.copper.withValues(alpha: 0.6), fontSize: 13),
              prefixIcon: const Icon(Icons.search, color: AppColors.copper, size: 20),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.close, color: AppColors.copper, size: 18),
                      onPressed: () {
                        _searchController.clear();
                        setState(() {
                          _texts = [];
                          _users = [];
                          _lastQuery = '';
                        });
                      },
                    )
                  : null,
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
        ),
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.darkBrown,
          unselectedLabelColor: AppColors.copper,
          indicatorColor: AppColors.darkBrown,
          labelStyle: GoogleFonts.cairo(fontWeight: FontWeight.w900),
          tabs: [
            Tab(text: 'نصوص (${_texts.length})'),
            Tab(text: 'كتاب (${_users.length})'),
          ],
        ),
      ),
      body: _isSearching
          ? const Center(child: CircularProgressIndicator(color: AppColors.copper))
          : _searchController.text.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.search, size: 80, color: AppColors.copper.withValues(alpha: 0.3)),
                      const SizedBox(height: 16),
                      Text(
                        'ابحث عن نصوص أو كتاب',
                        style: GoogleFonts.cairo(fontSize: 16, color: AppColors.mediumBrown, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'أدخل كلمتين على الأقل',
                        style: GoogleFonts.cairo(fontSize: 12, color: AppColors.copper),
                      ),
                    ],
                  ),
                )
              : TabBarView(
                  controller: _tabController,
                  children: [
                    _buildTextsTab(),
                    _buildUsersTab(),
                  ],
                ),
    );
  }

  Widget _buildTextsTab() {
    if (_texts.isEmpty) {
      return Center(
        child: Text('لا توجد نصوص مطابقة', style: GoogleFonts.cairo(color: AppColors.mediumBrown)),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: _texts.length,
      itemBuilder: (context, index) {
        final text = _texts[index];
        final author = text['author'] ?? {};
        final title = text['title'];
        final content = text['content'] ?? '';
        final textType = text['text_type'] ?? '';
        final likesCount = text['likes_count'] ?? 0;

        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Material(
            color: AppColors.cream,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => TextDetailScreen(text: text))),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(color: AppColors.darkBrown, borderRadius: BorderRadius.circular(10)),
                          child: Text(textType, style: GoogleFonts.cairo(fontSize: 10, color: AppColors.lightBeige)),
                        ),
                        Text(
                          author['full_name'] ?? author['username'] ?? '',
                          style: GoogleFonts.cairo(fontSize: 12, color: AppColors.copper, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    if (title != null && title.toString().isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(title, style: GoogleFonts.amiri(fontSize: 15, fontWeight: FontWeight.w900, color: AppColors.darkBrown), textDirection: TextDirection.rtl, textAlign: TextAlign.right),
                    ],
                    const SizedBox(height: 4),
                    SizedBox(
                      width: double.infinity,
                      child: Text(
                        content,
                        style: GoogleFonts.cairo(fontSize: 12, color: AppColors.darkBrown, height: 1.5),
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
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildUsersTab() {
    if (_users.isEmpty) {
      return Center(
        child: Text('لا يوجد كتاب مطابقون', style: GoogleFonts.cairo(color: AppColors.mediumBrown)),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: _users.length,
      itemBuilder: (context, index) {
        final user = _users[index];
        final fullName = user['full_name'] ?? user['username'] ?? 'مستخدم';
        final username = user['username'] ?? '';
        final specialty = user['specialty'];
        final avatarUrl = user['avatar_url'];
        final isVerified = user['is_verified'] == true;
        final followersCount = user['followers_count'] ?? 0;

        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Material(
            color: AppColors.cream,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => UserProfileScreen(userId: user['id'], initialUser: user)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: AppColors.darkBeige,
                      backgroundImage: avatarUrl != null ? NetworkImage(avatarUrl) : null,
                      child: avatarUrl == null ? const Icon(Icons.person, color: AppColors.copper) : null,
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
                                const Icon(Icons.verified, color: AppColors.copper, size: 14),
                                const SizedBox(width: 4),
                              ],
                              Text(fullName, style: GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.darkBrown)),
                            ],
                          ),
                          Text('@$username', style: GoogleFonts.cairo(fontSize: 11, color: AppColors.copper)),
                          if (specialty != null && specialty.toString().isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(specialty, style: GoogleFonts.cairo(fontSize: 11, color: AppColors.mediumBrown)),
                          ],
                          const SizedBox(height: 4),
                          Text('$followersCount متابع', style: GoogleFonts.cairo(fontSize: 10, color: AppColors.copper)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
