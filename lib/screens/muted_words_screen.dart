import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/muted_words.dart';
import '../utils/app_colors.dart';

class MutedWordsScreen extends StatefulWidget {
  const MutedWordsScreen({super.key});
  @override
  State<MutedWordsScreen> createState() => _MutedWordsScreenState();
}

class _MutedWordsScreenState extends State<MutedWordsScreen> {
  List<String> _words = [];
  final _c = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final l = await MutedWords.list();
    if (mounted) setState(() => _words = l);
  }

  Future<void> _add() async {
    await MutedWords.add(_c.text);
    _c.clear();
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.paperWhite,
        appBar: AppBar(
          backgroundColor: AppColors.paperWhite,
          elevation: 0,
          iconTheme: IconThemeData(color: AppColors.darkBrown),
          title: Text('كلمات مكتومة', style: GoogleFonts.amiri(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.darkBrown)),
        ),
        body: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('النصوص التي تحتوي أي كلمة هنا تختفي من فيدك (على جهازك فقط).',
                style: GoogleFonts.cairo(fontSize: 13, color: AppColors.mediumBrown, height: 1.6)),
            const SizedBox(height: 14),
            Row(children: [
              Expanded(
                child: TextField(
                  controller: _c,
                  onSubmitted: (_) => _add(),
                  decoration: InputDecoration(
                    hintText: 'اكتب كلمة أو عبارة',
                    filled: true,
                    fillColor: AppColors.cream,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: AppColors.darkBrown),
                onPressed: _add,
                child: Text('إضافة', style: TextStyle(color: AppColors.paperWhite)),
              ),
            ]),
            const SizedBox(height: 16),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final w in _words)
                Chip(
                  label: Text(w, style: GoogleFonts.cairo(color: AppColors.darkBrown)),
                  backgroundColor: AppColors.cream,
                  onDeleted: () async {
                    await MutedWords.remove(w);
                    _load();
                  },
                ),
            ]),
            if (_words.isEmpty) Text('لا كلمات مكتومة', style: GoogleFonts.cairo(color: AppColors.mediumBrown)),
          ]),
        ),
      ),
    );
  }
}
