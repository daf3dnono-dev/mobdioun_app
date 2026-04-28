import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/app_colors.dart';

class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.paperWhite,
      appBar: AppBar(
        backgroundColor: AppColors.paperWhite,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.darkBrown),
        title: Text(
          'سياسة الخصوصية',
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
              'خصوصيتك تهمّنا',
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

            _section('1. المعلومات التي نجمعها', [
              'عند استخدامك للتطبيق، نجمع المعلومات التالية:\n\n• معلومات الحساب: الاسم، البريد الإلكتروني، اسم المستخدم.\n• المحتوى الذي تنشره: نصوص، تعليقات، إعجابات.\n• البيانات التقنية: نوع الجهاز، نظام التشغيل، عنوان IP (لأغراض الأمان فقط).',
            ]),

            _section('2. كيف نستخدم معلوماتك', [
              'نستخدم معلوماتك لـ:\n\n• توفير خدمات التطبيق وتحسينها\n• إرسال الإشعارات (لايك/تعليق/متابعة)\n• حماية الحساب من الاستخدام غير المصرّح\n• الإحصائيات الداخلية (بدون كشف الهوية)',
            ]),

            _section('3. مشاركة المعلومات', [
              'لا نشارك معلوماتك مع أي طرف ثالث، إلا في الحالات التالية:\n\n• بموافقتك الصريحة\n• للالتزام بالقوانين والأنظمة\n• لحماية حقوق "مبدعون" أو سلامة المستخدمين',
            ]),

            _section('4. حقوقك', [
              'لديك الحق في:\n\n• الوصول إلى بياناتك الشخصية\n• تعديل بياناتك في أي وقت\n• حذف حسابك ومحتواك\n• الاعتراض على معالجة بياناتك\n• طلب نسخة من بياناتك',
            ]),

            _section('5. أمان البيانات', [
              'نتخذ تدابير أمنية صارمة لحماية بياناتك:\n\n• تشفير الاتصالات (SSL/HTTPS)\n• تشفير كلمات المرور\n• حماية الخوادم من الاختراق\n• مراقبة دورية للنشاط المشبوه',
            ]),

            _section('6. ملفات تعريف الارتباط (Cookies)', [
              'نستخدم ملفات تعريف الارتباط لـ:\n\n• الحفاظ على جلسة تسجيل الدخول\n• تذكر تفضيلاتك\n• تحسين تجربة المستخدم',
            ]),

            _section('7. خصوصية القاصرين', [
              'التطبيق مخصص لمن هم في سن 13 عاماً فأكثر. لا نجمع عمداً معلومات من أطفال دون هذا السن. إذا اكتشفنا حساباً لطفل دون السن المسموح، سنحذفه فوراً.',
            ]),

            _section('8. الإشعارات', [
              'نرسل إشعارات للأنشطة التالية:\n\n• إعجابات على نصوصك\n• تعليقات على نصوصك\n• متابعون جدد\n\nيمكنك تعطيل الإشعارات من إعدادات الجهاز في أي وقت.',
            ]),

            _section('9. حذف البيانات', [
              'عند حذف حسابك:\n\n• تُحذف كل بياناتك خلال 30 يوماً\n• تُحذف نصوصك وتعليقاتك بشكل دائم\n• قد نحتفظ ببعض البيانات للالتزام بالقوانين',
            ]),

            _section('10. التواصل معنا', [
              'لأي استفسار حول الخصوصية:\n\n📧 mobdioun.app@gmail.com\n\nسنرد على استفساراتك خلال 7 أيام عمل.',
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
                'نحن ملتزمون بحماية خصوصيتك واحترام بياناتك. شكراً لثقتك بمبدعون.',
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
