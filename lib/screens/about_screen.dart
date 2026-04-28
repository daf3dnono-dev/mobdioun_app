import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/app_colors.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.paperWhite,
      appBar: AppBar(
        backgroundColor: AppColors.paperWhite,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.darkBrown),
        title: Text(
          'حول التطبيق',
          style: GoogleFonts.amiri(
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: AppColors.darkBrown,
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const SizedBox(height: 16),
            // الشعار
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: AppColors.cream,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.copper, width: 3),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.darkBrown.withValues(alpha: 0.2),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ClipOval(
                child: Image.asset(
                  'assets/icon/icon.png',
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const Icon(Icons.menu_book, size: 50, color: AppColors.copper),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'مبدعون',
              style: GoogleFonts.amiri(
                fontSize: 32,
                fontWeight: FontWeight.w900,
                color: AppColors.darkBrown,
              ),
            ),
            Text(
              'الإصدار 1.0.0',
              style: GoogleFonts.cairo(fontSize: 13, color: AppColors.copper),
            ),
            const SizedBox(height: 24),

            // الوصف
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.cream,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.darkBeige.withValues(alpha: 0.3)),
              ),
              child: Column(
                children: [
                  Text(
                    'منصة الكتّاب العرب',
                    style: GoogleFonts.amiri(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: AppColors.darkBrown,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'مبدعون منصة عربية تجمع الكتّاب والمؤلفين في فضاء إبداعي واحد لمشاركة النصوص الأدبية من خواطر وقصائد وقصص قصيرة وفكر ومقالات.',
                    style: GoogleFonts.cairo(
                      fontSize: 14,
                      color: AppColors.darkBrown,
                      height: 1.8,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // المميزات
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.cream,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.darkBeige.withValues(alpha: 0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'المميزات',
                    style: GoogleFonts.amiri(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: AppColors.darkBrown,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _feature(Icons.edit, 'نشر النصوص الأدبية بأنواعها'),
                  _feature(Icons.favorite, 'الإعجاب والتعليق'),
                  _feature(Icons.people, 'متابعة الكتاب المفضلين'),
                  _feature(Icons.bookmark, 'حفظ النصوص للقراءة لاحقاً'),
                  _feature(Icons.search, 'البحث في النصوص والكتاب'),
                  _feature(Icons.notifications, 'إشعارات فورية'),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // التواصل
            Text(
              'للتواصل والاقتراحات',
              style: GoogleFonts.cairo(
                fontSize: 13,
                color: AppColors.copper,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'mobdioun.app@gmail.com',
              style: GoogleFonts.cairo(
                fontSize: 13,
                color: AppColors.darkBrown,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              '© 2026 مبدعون - جميع الحقوق محفوظة',
              style: GoogleFonts.cairo(fontSize: 11, color: AppColors.copper),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _feature(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Text(text, style: GoogleFonts.cairo(fontSize: 13, color: AppColors.darkBrown)),
          const SizedBox(width: 8),
          Icon(icon, size: 18, color: AppColors.copper),
        ],
      ),
    );
  }
}
