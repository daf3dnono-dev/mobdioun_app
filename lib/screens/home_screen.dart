at > lib/screens/home_screen.dart << 'ENDOFFILE'
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/app_colors.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.paperWhite,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // AppBar مع الشعار والإشعارات
            SliverToBoxAdapter(child: _buildHeader(context)),

            // البانر الكبير
            SliverToBoxAdapter(child: _buildBanner(context)),

            // أنواع النصوص
            SliverToBoxAdapter(child: _buildCategoryButtons()),

            // كتّاب مميزون
            SliverToBoxAdapter(child: _buildFeaturedWritersSection()),

            // فاصل زخرفي
            SliverToBoxAdapter(child: _buildOrnamentDivider()),

            // قسم نصوص حديثة
            SliverToBoxAdapter(child: _buildRecentTextsSection()),

            // فلاتر التبويبات
            SliverToBoxAdapter(child: _buildFilterChips()),

            // Placeholder للنصوص
            SliverToBoxAdapter(child: _buildEmptyTextsPlaceholder()),

            const SliverToBoxAdapter(child: SizedBox(height: 100)),
          ],
        ),
      ),
    );
  }

  // ============= HEADER =============
  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.paperWhite.withValues(alpha: 0.95),
        border: Border(
          bottom: BorderSide(
            color: AppColors.mediumBrown.withValues(alpha: 0.1),
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          // أزرار البحث والإشعارات
          Row(
            children: [
              _circleButton(Icons.search, () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('قريباً - البحث', style: GoogleFonts.tajawal()),
                    backgroundColor: AppColors.mediumBrown,
                  ),
                );
              }),
              const SizedBox(width: 8),
              Stack(
                clipBehavior: Clip.none,
                children: [
                  _circleButton(Icons.notifications_outlined, () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('قريباً - الإشعارات', style: GoogleFonts.tajawal()),
                        backgroundColor: AppColors.mediumBrown,
                      ),
                    );
                  }),
                  Positioned(
                    top: 6,
                    right: 6,
                    child: Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: AppColors.copper,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.paperWhite, width: 2),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const Spacer(),
          // اسم التطبيق والشعار
          Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'مبدعون',
                    style: GoogleFonts.amiri(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: AppColors.darkBrown,
                    ),
                  ),
                  Text(
                    'حيثُ تولدُ النصوص',
                    style: GoogleFonts.tajawal(
                      fontSize: 10,
                      color: AppColors.copper,
                    ),
                  ),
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
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.darkBrown.withValues(alpha: 0.1),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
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
        child: SizedBox(
          width: 40,
          height: 40,
          child: Icon(icon, color: AppColors.mediumBrown, size: 20),
        ),
      ),
    );
  }

  // ============= BANNER =============
  Widget _buildBanner(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.darkBrown,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: AppColors.darkBrown.withValues(alpha: 0.3),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.auto_awesome, size: 16, color: AppColors.lightBeige),
                const SizedBox(width: 6),
                Text(
                  'ألهمنا بنصٍّ جديد',
                  style: GoogleFonts.tajawal(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.lightBeige,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'اكتبْ ما يجولُ في خاطرك ✍️',
              style: GoogleFonts.amiri(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: AppColors.paperWhite,
                height: 1.4,
              ),
              textAlign: TextAlign.right,
            ),
            const SizedBox(height: 4),
            Text(
              'قصيدة، خاطرة، اقتباس، أو قصة قصيرة',
              style: GoogleFonts.tajawal(
                fontSize: 13,
                color: AppColors.paperWhite.withValues(alpha: 0.75),
              ),
            ),
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerLeft,
              child: ElevatedButton.icon(
                onPressed: () {},
                icon: const Icon(Icons.edit, size: 16, color: AppColors.darkBrown),
                label: Text(
                  'ابدأ الكتابة',
                  style: GoogleFonts.tajawal(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppColors.darkBrown,
                  ),
                ),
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

  // ============= CATEGORIES =============
  Widget _buildCategoryButtons() {
    final categories = [
      {'label': 'خاطرة', 'icon': Icons.description_outlined},
      {'label': 'قصيدة', 'icon': Icons.format_align_right},
      {'label': 'اقتباس', 'icon': Icons.format_quote},
      {'label': 'قصة', 'icon': Icons.menu_book_outlined},
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      child: Row(
        children: categories.map((cat) {
          return Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 4),
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.cream,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: AppColors.darkBeige.withValues(alpha: 0.3),
                  width: 1,
                ),
              ),
              child: Column(
                children: [
                  Icon(cat['icon'] as IconData, color: AppColors.copper, size: 22),
                  const SizedBox(height: 4),
                  Text(
                    cat['label'] as String,
                    style: GoogleFonts.tajawal(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: AppColors.darkBrown,
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // ============= FEATURED WRITERS =============
  Widget _buildFeaturedWritersSection() {
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Text(
                      'الكل',
                      style: GoogleFonts.tajawal(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: AppColors.copper,
                      ),
                    ),
                    Icon(Icons.chevron_left, size: 16, color: AppColors.copper),
                  ],
                ),
                Row(
                  children: [
                    Text(
                      '✦',
                      style: TextStyle(color: AppColors.copper, fontSize: 14),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'كتّاب مميزون',
                      style: GoogleFonts.amiri(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: AppColors.darkBrown,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // قائمة الكتاب المميزين (فارغة)
          SizedBox(
            height: 130,
            child: Center(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 20),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.cream,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: AppColors.darkBeige.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.people_outline, color: AppColors.copper, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      'لا يوجد كتّاب مميزون بعد',
                      style: GoogleFonts.tajawal(
                        fontSize: 13,
                        color: AppColors.mediumBrown,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============= DIVIDER =============
  Widget _buildOrnamentDivider() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 1,
              color: AppColors.copper.withValues(alpha: 0.2),
            ),
          ),
          const SizedBox(width: 8),
          Text('✦', style: TextStyle(color: AppColors.copper, fontSize: 18)),
          const SizedBox(width: 8),
          Expanded(
            child: Container(
              height: 1,
              color: AppColors.copper.withValues(alpha: 0.2),
            ),
          ),
        ],
      ),
    );
  }

  // ============= RECENT TEXTS HEADER =============
  Widget _buildRecentTextsSection() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Text(
            'نصوص حديثة',
            style: GoogleFonts.amiri(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: AppColors.darkBrown,
            ),
          ),
        ],
      ),
    );
  }

  // ============= FILTER CHIPS =============
  Widget _buildFilterChips() {
    final filters = ['الكل', 'خواطر', 'قصائد', 'اقتباسات', 'قصص قصيرة', 'مقالات'];
    return SizedBox(
      height: 36,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        scrollDirection: Axis.horizontal,
        itemCount: filters.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final isActive = index == 0;
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: isActive ? AppColors.darkBrown : AppColors.cream,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isActive
                    ? AppColors.darkBrown
                    : AppColors.darkBeige.withValues(alpha: 0.3),
              ),
            ),
            child: Center(
              child: Text(
                filters[index],
                style: GoogleFonts.tajawal(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: isActive ? AppColors.lightBeige : AppColors.mediumBrown,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ============= EMPTY PLACEHOLDER =============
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
            Icon(
              Icons.article_outlined,
              size: 60,
              color: AppColors.copper.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 12),
            Text(
              'لا توجد نصوص بعد',
              style: GoogleFonts.tajawal(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.mediumBrown,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'كن أول من ينشر نصاً!',
              style: GoogleFonts.tajawal(
                fontSize: 13,
                color: AppColors.copper,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
ENDOFFILE
echo "✅ home_screen.dart done"
