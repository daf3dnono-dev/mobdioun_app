import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/list_service.dart';
import '../utils/app_colors.dart';

/// نافذة "إضافة إلى قائمة قراءة": تبديل النص داخل القوائم، وإنشاء قائمة جديدة.
class ListPicker {
  static Future<void> show(BuildContext context, int textId) async {
    var lists = await ListService.mine(textId: textId);
    if (!context.mounted) return;
    final nameC = TextEditingController();
    bool newPublic = false;
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.paperWhite,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Center(child: Text('إضافة إلى قائمة قراءة', style: GoogleFonts.amiri(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.darkBrown))),
                const SizedBox(height: 6),
                if (lists.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text('لا قوائم بعد. أنشئ أول قائمة من الأسفل.', textAlign: TextAlign.center, style: GoogleFonts.cairo(color: AppColors.mediumBrown)),
                  ),
                for (final l in lists)
                  CheckboxListTile(
                    value: l['contains'] == true,
                    activeColor: AppColors.copper,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: Text('${l['name']}', style: GoogleFonts.cairo(fontWeight: FontWeight.w700)),
                    subtitle: Text('${l['texts_count']} نص · ${l['is_public'] == true ? 'عامة' : 'خاصة'}', style: GoogleFonts.cairo(fontSize: 11)),
                    onChanged: (v) async {
                      final want = v == true;
                      setS(() => l['contains'] = want);
                      final ok = want ? await ListService.addText(l['id'], textId) : await ListService.removeText(l['id'], textId);
                      if (!ok) setS(() => l['contains'] = !want);
                    },
                  ),
                const Divider(),
                TextField(controller: nameC, maxLength: 80, decoration: const InputDecoration(hintText: 'اسم قائمة جديدة (مثلاً: شعر حزين)', counterText: '')),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: newPublic,
                  activeColor: AppColors.copper,
                  title: Text('قائمة عامة يراها الآخرون في ملفك', style: GoogleFonts.cairo(fontSize: 12)),
                  onChanged: (v) => setS(() => newPublic = v),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.darkBrown),
                  onPressed: () async {
                    final n = nameC.text.trim();
                    if (n.isEmpty) return;
                    final created = await ListService.create(n, isPublic: newPublic);
                    if (created == null) return;
                    await ListService.addText(created['id'], textId);
                    nameC.clear();
                    final fresh = await ListService.mine(textId: textId);
                    setS(() => lists = fresh);
                  },
                  child: Text('إنشاء وإضافة', style: GoogleFonts.cairo(color: AppColors.paperWhite, fontWeight: FontWeight.bold)),
                ),
              ]),
            ),
          ),
        );
      }),
    );
  }
}
