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
        child: Column(
          children: [
            // AppBar مخصص
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Row(
                children: [
                  // الجرس (إشعارات)
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: AppColors.cream,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: IconButton(
                          icon: const Icon(Icons.notifications_outlined, color: AppColors.darkBrown),
                          onPressed: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'قريباً - الإشعارات',
                                  style: GoogleFonts.tajawal(),
                                ),
                                backgroundColor: AppColors.mediumBrown,
                              ),
                            );
                          },
                        ),
                      ),
                      // نقطة حمراء للإشعارات الجديدة
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            color: Colors.red,
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.paperWhite, width: 2),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 12),
                  // البحث
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppColors.cream,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.search, color: AppColors.darkBrown),
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'قريباً - البحث',
                              style: GoogleFonts.tajawal(),
                            ),
                            backgroundColor: AppColors.mediumBrown,
                          ),
                        );
                      },
                    ),
                  ),
                  const Spacer(),
                  // اسم التطبيق والشعار
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'مبدعون',
                        style: GoogleFonts.amiri(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: AppColors.darkBrown,
                        ),
                      ),
                      Text(
                        'حيثُ تولدُ النصوص',
                        style: GoogleFonts.tajawal(
                          fontSize: 11,
                          color: AppColors.copper,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 12),
                  Image.asset('assets/images/logo.png', width: 48, height: 48),
                ],
              ),
            ),

            // المحتوى
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    // البانر الكبير
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(28),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topRight,
                          end: Alignment.bottomLeft,
                          colors: [AppColors.darkBrown, AppColors.mediumBrown],
                        ),
                        borderRadius: BorderRadius.circular(32),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.darkBrown.withValues(alpha: 0.3),
                            blurRadius: 20,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '✨ ألهمنا بنصٍّ جديد',
                            style: GoogleFonts.tajawal(
                              color: AppColors.lightBeige,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'اكتبْ ما يجولُ في خاطرك',
                            style: GoogleFonts.amiri(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                            textAlign: TextAlign.right,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'قصيدة، خاطرة، اقتباس، أو قصة قصيرة',
                            style: GoogleFonts.tajawal(
                              color: AppColors.lightBeige.withValues(alpha: 0.9),
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 20),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                            decoration: BoxDecoration(
                              color: AppColors.cream,
                              borderRadius: BorderRadius.circular(24),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'ابدأ الكتابة',
                                  style: GoogleFonts.tajawal(
                                    color: AppColors.darkBrown,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                const Icon(Icons.edit, color: AppColors.darkBrown, size: 18),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // أنواع النصوص
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildCategoryButton(Icons.auto_stories, 'خاطرة'),
                        _buildCategoryButton(Icons.format_quote, 'قصيدة'),
                        _buildCategoryButton(Icons.format_quote_outlined, 'اقتباس'),
                        _buildCategoryButton(Icons.book_outlined, 'قصة'),
                      ],
                    ),
                    const SizedBox(height: 32),

                    // قسم "النصوص الحديثة"
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'الكل >',
                          style: GoogleFonts.tajawal(
                            color: AppColors.copper,
                            fontSize: 13,
                          ),
                        ),
                        Text(
                          '✨ نصوص حديثة',
                          style: GoogleFonts.tajawal(
                            color: AppColors.darkBrown,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Placeholder للنصوص
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(32),
                      decoration: BoxDecoration(
                        color: AppColors.cream,
                        borderRadius: BorderRadius.circular(28),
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
                              color: AppColors.mediumBrown,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'كن أول من ينشر نصاً!',
                            style: GoogleFonts.tajawal(
                              color: AppColors.copper,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryButton(IconData icon, String label) {
    return Container(
      width: 72,
      height: 72,
      decoration: BoxDecoration(
        color: AppColors.cream,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: AppColors.copper, size: 26),
          const SizedBox(height: 4),
          Text(
            label,
            style: GoogleFonts.tajawal(
              color: AppColors.darkBrown,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
