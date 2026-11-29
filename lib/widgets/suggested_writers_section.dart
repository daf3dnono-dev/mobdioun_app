import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../screens/user_profile_screen.dart';
import '../services/explore_service.dart';
import '../services/follow_service.dart';
import '../utils/app_colors.dart';

/// "اقتراحات للمتابعة": كتّاب قد يعجبونك مع زر متابعة مباشر وسبب الاقتراح.
class SuggestedWritersSection extends StatefulWidget {
  const SuggestedWritersSection({super.key});
  @override
  State<SuggestedWritersSection> createState() => _SuggestedWritersSectionState();
}

class _SuggestedWritersSectionState extends State<SuggestedWritersSection> {
  List<Map<String, dynamic>> _items = [];
  final Set<int> _followed = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final r = await ExploreService.getSuggestedWriters(limit: 10);
    if (mounted) setState(() => _items = r);
  }

  Future<void> _follow(Map<String, dynamic> w) async {
    final id = w['id'] as int;
    setState(() => _followed.add(id));
    final r = await FollowService.toggleFollow(id);
    if (!mounted) return;
    if (r['success'] != true || r['is_following'] != true) {
      setState(() => _followed.remove(id));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_items.isEmpty) return const SizedBox.shrink();
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
          child: Row(children: [
            Icon(Icons.person_add_alt_1, color: AppColors.copper, size: 20),
            const SizedBox(width: 8),
            Text('اقتراحات للمتابعة', style: GoogleFonts.amiri(fontSize: 20, fontWeight: FontWeight.w900, color: AppColors.darkBrown)),
          ]),
        ),
        SizedBox(
          height: 196,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            itemCount: _items.length,
            itemBuilder: (_, i) => _card(_items[i]),
          ),
        ),
        const SizedBox(height: 8),
      ]),
    );
  }

  Widget _card(Map<String, dynamic> w) {
    final name = (w['full_name'] ?? w['username'] ?? '').toString();
    final avatar = (w['avatar_url'] ?? '').toString();
    final following = _followed.contains(w['id']);
    final reason = (w['reason'] ?? '').toString();
    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => UserProfileScreen(userId: w['id'], initialUser: w))),
      child: Container(
        width: 150,
        margin: const EdgeInsets.symmetric(horizontal: 5),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.cream,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.darkBeige.withValues(alpha: 0.4)),
        ),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: AppColors.darkBeige,
            backgroundImage: avatar.isNotEmpty ? NetworkImage(avatar) : null,
            child: avatar.isEmpty ? Icon(Icons.person, color: AppColors.copper) : null,
          ),
          const SizedBox(height: 8),
          Row(mainAxisSize: MainAxisSize.min, children: [
            Flexible(
              child: Text(name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.darkBrown)),
            ),
            if (w['is_verified'] == true) ...[
              const SizedBox(width: 3),
              Icon(Icons.verified, color: AppColors.copper, size: 12),
            ],
          ]),
          const SizedBox(height: 2),
          SizedBox(
            height: 28,
            child: Text(reason.isEmpty ? '${w['texts_count'] ?? 0} نص' : reason,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.cairo(fontSize: 10, color: AppColors.mediumBrown)),
          ),
          const SizedBox(height: 6),
          SizedBox(
            width: double.infinity,
            height: 32,
            child: following
                ? OutlinedButton(
                    onPressed: null,
                    style: OutlinedButton.styleFrom(padding: EdgeInsets.zero),
                    child: Text('تتابعه', style: GoogleFonts.cairo(fontSize: 12)),
                  )
                : FilledButton(
                    onPressed: () => _follow(w),
                    style: FilledButton.styleFrom(backgroundColor: AppColors.darkBrown, padding: EdgeInsets.zero),
                    child: Text('متابعة', style: GoogleFonts.cairo(fontSize: 12, color: AppColors.paperWhite, fontWeight: FontWeight.w800)),
                  ),
          ),
        ]),
      ),
    );
  }
}
