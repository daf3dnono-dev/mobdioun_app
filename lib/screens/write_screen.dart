import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/app_colors.dart';

class WriteScreen extends StatelessWidget {
  const WriteScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.paperWhite,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    decoration: BoxDecoration(
                      color: AppColors.darkBrown,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'نشر',
                      style: GoogleFonts.tajawal(
                        color: AppColors.lightBeige,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Text(
                    'نص جديد',
                    style: GoogleFonts.amiri(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: AppColors.darkBrown,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.edit_note, size: 80, color: AppColors.copper.withValues(alpha: 0.4)),
                    const SizedBox(height: 16),
                    Text(
                      'قريباً - كتابة نص جديد',
                      style: GoogleFonts.tajawal(
                        fontSize: 18,
                        color: AppColors.mediumBrown,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'ستتمكن من كتابة ونشر نصوصك هنا',
                      style: GoogleFonts.tajawal(
                        fontSize: 14,
                        color: AppColors.copper,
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
}
