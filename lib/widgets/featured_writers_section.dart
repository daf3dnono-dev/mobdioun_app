import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/app_colors.dart';
import '../services/explore_service.dart';
import '../screens/user_profile_screen.dart';

/// قسم "كتّاب مميزون": شريط أفقي لأفضل الكتّاب.
class FeaturedWritersSection extends StatefulWidget {
  const FeaturedWritersSection({super.key});

  @override
  State<FeaturedWritersSection> createState() => _FeaturedWritersSectionState();
}

class _FeaturedWritersSectionState extends State<FeaturedWritersSection> {
  List<dynamic> _writers = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final w = await ExploreService.getFeaturedWriters(limit: 12);
    if (mounted) setState(() => _writers = w);
  }

  @override
  Widget build(BuildContext context) {
    if (_writers.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text('كتّاب مميزون', style: GoogleFonts.amiri(fontSize: 20, fontWeight: FontWeight.w900, color: AppColors.darkBrown)),
              const SizedBox(width: 8),
              const Icon(Icons.auto_awesome, color: AppColors.copper, size: 20),
            ],
          ),
        ),
        SizedBox(
          height: 128,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            reverse: true,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _writers.length,
            itemBuilder: (context, i) => _card(_writers[i]),
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _card(Map<String, dynamic> w) {
    final name = w['full_name'] ?? w['username'] ?? 'مستخدم';
    final avatar = w['avatar_url'];
    final star = w['is_monthly_star'] == true;
    final verified = w['is_verified'] == true;
    return GestureDetector(
      onTap: () {
        if (w['id'] == null) return;
        Navigator.push(context, MaterialPageRoute(builder: (_) => UserProfileScreen(userId: w['id'], initialUser: w)));
      },
      child: Container(
        width: 96,
        margin: const EdgeInsets.symmetric(horizontal: 5),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.cream, AppColors.lightBeige],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: star ? const Color(0xFFFFC107) : AppColors.darkBeige.withValues(alpha: 0.4), width: star ? 1.6 : 1),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor: AppColors.darkBeige,
                  backgroundImage: avatar != null ? NetworkImage(avatar) : null,
                  child: avatar == null ? const Icon(Icons.person, color: AppColors.copper) : null,
                ),
                if (star)
                  const Positioned(bottom: -2, right: -2, child: Icon(Icons.star, color: Color(0xFFFFC107), size: 18)),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.cairo(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.darkBrown)),
                ),
                if (verified) ...[
                  const SizedBox(width: 2),
                  const Icon(Icons.verified, color: AppColors.copper, size: 11),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
