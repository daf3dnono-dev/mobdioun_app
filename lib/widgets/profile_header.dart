import 'package:share_plus/share_plus.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/app_colors.dart';
import '../utils/join_date.dart';
import 'badges_strip.dart';

/// رأس الملف الشخصي على طريقة X: غلاف، صورة متداخلة، أزرار بجانبها،
/// اسم، @اسم_المستخدم، نبذة، تاريخ الانضمام، وإحصائيات سطرية قابلة للضغط.
class ProfileHeader extends StatelessWidget {
  final Widget cover; // ارتفاعه 160
  final Map<String, dynamic>? user;
  final Widget actions;
  final int? followers;
  final int? following;
  final int textsCount;
  final int reads;
  final VoidCallback? onFollowers;
  final VoidCallback? onFollowing;
  final String? emptyBio;

  const ProfileHeader({
    super.key,
    required this.cover,
    required this.user,
    required this.actions,
    required this.textsCount,
    required this.reads,
    this.followers,
    this.following,
    this.onFollowers,
    this.onFollowing,
    this.emptyBio,
  });

  @override
  Widget build(BuildContext context) {
    final fullName = (user?['full_name'] ?? user?['username'] ?? 'مستخدم').toString();
    final username = (user?['username'] ?? '').toString();
    final bio = (user?['bio'] ?? '').toString().trim();
    final specialty = (user?['specialty'] ?? '').toString().trim();
    final avatarUrl = user?['avatar_url'];
    final verified = user?['is_verified'] == true;
    final star = user?['is_monthly_star'] == true;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 160 + 52,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              cover,
              PositionedDirectional(
                top: 160 - 44.0,
                start: 16,
                child: Container(
                  width: 88,
                  height: 88,
                  decoration: BoxDecoration(
                    color: AppColors.cream,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.paperWhite, width: 4),
                  ),
                  child: ClipOval(
                    child: avatarUrl != null
                        ? Image.network(avatarUrl, fit: BoxFit.cover, errorBuilder: (_, __, ___) => Icon(Icons.person, size: 44, color: AppColors.copper))
                        : Icon(Icons.person, size: 44, color: AppColors.copper),
                  ),
                ),
              ),
              PositionedDirectional(
                top: 168,
                end: 16,
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  actions,
                  if ((user?['username'] ?? '').toString().isNotEmpty) ...[
                    const SizedBox(width: 8),
                    InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () {
                        final n = (user?['full_name'] ?? user?['username']).toString();
                        SharePlus.instance.share(ShareParams(
                            text: '$n على مبدعون\nhttps://kuzan.duckdns.org/u/${user!['username']}'));
                      },
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.darkBrown.withValues(alpha: 0.5)),
                        ),
                        child: Icon(Icons.ios_share, size: 18, color: AppColors.darkBrown),
                      ),
                    ),
                  ],
                ]),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (star) ...[
                    const Icon(Icons.star, color: Color(0xFFFFC107), size: 18),
                    const SizedBox(width: 4),
                  ],
                  Flexible(
                    child: Text(fullName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.amiri(fontSize: 24, fontWeight: FontWeight.w900, color: AppColors.darkBrown)),
                  ),
                  if (verified) ...[
                    const SizedBox(width: 4),
                    Icon(Icons.verified, color: AppColors.copper, size: 18),
                  ],
                ],
              ),
              if (username.isNotEmpty)
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text('@$username', style: GoogleFonts.cairo(fontSize: 13, color: AppColors.copper)),
                ),
              if (specialty.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(specialty, style: GoogleFonts.cairo(fontSize: 12, color: AppColors.mediumBrown, fontWeight: FontWeight.bold)),
                ),
              if (bio.isNotEmpty || emptyBio != null)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(bio.isNotEmpty ? bio : emptyBio!,
                      style: GoogleFonts.cairo(fontSize: 14, height: 1.6, color: bio.isNotEmpty ? AppColors.darkBrown : AppColors.copper)),
                ),
              Align(alignment: AlignmentDirectional.centerStart, child: JoinDateRow(createdAt: user?['created_at'])),
              BadgesStrip(key: ValueKey('bd${user?['id']}'), userId: user?['id']),
              const SizedBox(height: 12),
              Wrap(
                spacing: 18,
                runSpacing: 6,
                children: [
                  if (following != null) _stat('$following', 'يتابع', onFollowing),
                  if (followers != null) _stat('$followers', 'متابع', onFollowers),
                  _stat('$textsCount', 'نصوص', null),
                  _stat('$reads', 'قراءة', null),
                ],
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ],
    );
  }

  Widget _stat(String v, String label, VoidCallback? onTap) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(v, style: GoogleFonts.cairo(fontSize: 15, fontWeight: FontWeight.w900, color: AppColors.darkBrown)),
            const SizedBox(width: 4),
            Text(label, style: GoogleFonts.cairo(fontSize: 13, color: AppColors.mediumBrown)),
          ],
        ),
      ),
    );
  }
}

class ProfileCircleBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const ProfileCircleBtn({super.key, required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      customBorder: const CircleBorder(),
      onTap: onTap,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: AppColors.darkBrown.withValues(alpha: 0.4))),
        child: Icon(icon, size: 19, color: AppColors.darkBrown),
      ),
    );
  }
}

class ProfilePillBtn extends StatelessWidget {
  final String label;
  final bool filled;
  final bool loading;
  final VoidCallback? onTap;
  const ProfilePillBtn({super.key, required this.label, required this.filled, required this.onTap, this.loading = false});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: loading ? null : onTap,
      child: Container(
        height: 38,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: filled ? AppColors.darkBrown : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.darkBrown.withValues(alpha: filled ? 1 : 0.5)),
        ),
        child: loading
            ? SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: filled ? AppColors.lightBeige : AppColors.darkBrown))
            : Text(label, style: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.w900, color: filled ? AppColors.lightBeige : AppColors.darkBrown)),
      ),
    );
  }
}
