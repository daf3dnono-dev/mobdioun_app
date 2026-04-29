import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/app_colors.dart';
import '../services/follow_service.dart';
import 'user_profile_screen.dart';

class FollowersScreen extends StatefulWidget {
  final int userId;
  final String userName;
  final int initialTab; // 0 = followers, 1 = following

  const FollowersScreen({
    super.key,
    required this.userId,
    required this.userName,
    this.initialTab = 0,
  });

  @override
  State<FollowersScreen> createState() => _FollowersScreenState();
}

class _FollowersScreenState extends State<FollowersScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<dynamic> _followers = [];
  List<dynamic> _following = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this, initialIndex: widget.initialTab);
    _load();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    final followers = await FollowService.getFollowers(widget.userId);
    final following = await FollowService.getFollowing(widget.userId);
    if (mounted) {
      setState(() {
        _followers = followers;
        _following = following;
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
        iconTheme: const IconThemeData(color: AppColors.darkBrown),
        title: Text(
          widget.userName,
          style: GoogleFonts.amiri(
            fontSize: 20,
            fontWeight: FontWeight.w900,
            color: AppColors.darkBrown,
          ),
        ),
        centerTitle: true,
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.darkBrown,
          unselectedLabelColor: AppColors.copper,
          indicatorColor: AppColors.darkBrown,
          labelStyle: GoogleFonts.cairo(fontWeight: FontWeight.w900),
          tabs: [
            Tab(text: 'المتابعون (${_followers.length})'),
            Tab(text: 'يتابع (${_following.length})'),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.copper))
          : TabBarView(
              controller: _tabController,
              children: [
                _buildList(_followers, 'لا يوجد متابعون بعد'),
                _buildList(_following, 'لا يتابع أحداً بعد'),
              ],
            ),
    );
  }

  Widget _buildList(List<dynamic> users, String emptyMessage) {
    if (users.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.people_outline, size: 80, color: AppColors.copper.withValues(alpha: 0.3)),
            const SizedBox(height: 16),
            Text(emptyMessage, style: GoogleFonts.cairo(fontSize: 14, color: AppColors.mediumBrown)),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      color: AppColors.copper,
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: users.length,
        itemBuilder: (context, index) {
          final user = users[index];
          final fullName = user['full_name'] ?? user['username'] ?? 'مستخدم';
          final username = user['username'] ?? '';
          final avatarUrl = user['avatar_url'];
          final bio = user['bio'];
          final isVerified = user['is_verified'] == true;

          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Material(
              color: AppColors.cream,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => UserProfileScreen(userId: user['id'], initialUser: user),
                  ),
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
                            if (bio != null && bio.toString().isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                bio,
                                style: GoogleFonts.cairo(fontSize: 11, color: AppColors.mediumBrown, height: 1.4),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textDirection: TextDirection.rtl,
                                textAlign: TextAlign.right,
                              ),
                            ],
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
      ),
    );
  }
}
