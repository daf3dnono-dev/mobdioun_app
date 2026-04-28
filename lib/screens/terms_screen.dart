import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/app_colors.dart';

class TermsScreen extends StatelessWidget {
  const TermsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.paperWhite,
      appBar: AppBar(
        backgroundColor: AppColors.paperWhite,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.darkBrown),
        title: Text(
          'شروط الاستخدام',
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
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              'مرحباً بك في مبدعون',
              style: GoogleFonts.amiri(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: AppColors.darkBrown,
              ),
              textDirection: TextDirection.rtl,
            ),
            const SizedBox(height: 8),
            Text(
              'آخر تحديث: 28 أبريل 2026',
              style: GoogleFonts.cairo(fontSize: 11, color: AppColors.copper),
            ),
            const SizedBox(height: 20),

            _section('1. القبول بالشروط', [
              'باستخدامك تطبيق "مبدعون" فإنك توافق على الالتزام بهذه الشروط بشكل كامل. إذا كنت لا توافق على أي جزء من هذه الشروط، يُرجى عدم استخدام التطبيق.',
            ]),

            _section('2. الحساب والتسجيل', [
              '• يجب أن يكون عمرك 13 عاماً على الأقل لإنشاء حساب.',
              '• أنت مسؤول عن سرية بيانات تسجيل دخولك.',
              '• يحظر استخدام الحساب لأغراض غير قانونية.',
              '• يحق للإدارة تعليق أو إغلاق أي حساب يخالف الشروط.',
            ]),

            _section('3. المحتوى المنشور', [
              'تحتفظ بالحقوق الكاملة لما تنشره من نصوص.\n\nبنشرك للمحتوى، تمنح "مبدعون" ترخيصاً لاستضافة وعرض المحتوى داخل التطبيق.\n\nأنت مسؤول عن دقة وقانونية ما تنشر.',
            ]),

            _section('4. المحتوى الممنوع', [
              'يحظر نشر أي محتوى يحتوي على:\n\n• إساءة دينية أو عرقية أو طائفية\n• تحريض على العنف أو الكراهية\n• محتوى إباحي أو مخل بالآداب\n• معلومات شخصية لآخرين دون إذنهم\n• مواد مسروقة أو منتحلة\n• إعلانات أو رسائل مزعجة (سبام)',
            ]),

            _section('5. حقوق الملكية الفكرية', [
              'جميع حقوق التطبيق (التصميم، الشعار، الكود) محفوظة لـ "مبدعون".\n\nلا يحق لأي شخص نسخ أو إعادة استخدام أي جزء من التطبيق دون إذن خطي.',
            ]),

            _section('6. حذف الحساب', [
              'يحق لك حذف حسابك في أي وقت من إعدادات التطبيق.\n\nعند حذف الحساب، يتم حذف نصوصك وتعليقاتك بشكل دائم ولا يمكن استرجاعها.',
            ]),

            _section('7. التعديلات على الشروط', [
              'نحتفظ بالحق في تعديل هذه الشروط في أي وقت. سيتم إشعار المستخدمين بأي تغييرات جوهرية.',
            ]),

            _section('8. حدود المسؤولية', [
              'يُقدّم التطبيق "كما هو" دون أي ضمانات.\n\nلا تتحمل "مبدعون" المسؤولية عن أي محتوى ينشره المستخدمون أو عن أي ضرر ناتج عن استخدام التطبيق.',
            ]),

            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.cream,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.darkBeige.withValues(alpha: 0.3)),
              ),
              child: Text(
                'باستخدامك للتطبيق، فإنك تقر بأنك قرأت ووافقت على جميع الشروط أعلاه.',
                style: GoogleFonts.cairo(
                  fontSize: 13,
                  color: AppColors.darkBrown,
                  fontWeight: FontWeight.bold,
                  height: 1.6,
                ),
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.right,
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _section(String title, List<String> paragraphs) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            title,
            style: GoogleFonts.amiri(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: AppColors.darkBrown,
            ),
            textDirection: TextDirection.rtl,
          ),
          const SizedBox(height: 8),
          ...paragraphs.map((text) => Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: SizedBox(
              width: double.infinity,
              child: Text(
                text,
                style: GoogleFonts.cairo(
                  fontSize: 13,
                  color: AppColors.darkBrown,
                  height: 1.8,
                ),
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.right,
              ),
            ),
          )),
        ],
      ),
    );
  }
}
