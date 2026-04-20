import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/app_colors.dart';

class RegisterScreen extends StatelessWidget {
  const RegisterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.paperWhite,
      appBar: AppBar(
        backgroundColor: AppColors.darkBrown,
        title: Text(
          'إنشاء حساب',
          style: GoogleFonts.tajawal(color: AppColors.lightBeige, fontSize: 20),
        ),
        centerTitle: true,
        iconTheme: const IconThemeData(color: AppColors.lightBeige),
      ),
      body: Center(
        child: Text(
          'قريباً - شاشة التسجيل',
          style: GoogleFonts.tajawal(fontSize: 20, color: AppColors.copper),
        ),
      ),
    );
  }
}
