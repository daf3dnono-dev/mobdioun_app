import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/ai_service.dart';
import '../utils/app_colors.dart';

/// زر "لخّص لي" للنصوص الطويلة (يستخدم الذكاء الاصطناعي).
class SummaryButton extends StatefulWidget {
  final String content;
  const SummaryButton({super.key, required this.content});

  @override
  State<SummaryButton> createState() => _SummaryButtonState();
}

class _SummaryButtonState extends State<SummaryButton> {
  bool _busy = false;
  String? _summary;
  String? _error;

  Future<void> _run() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final r = await AiService.summarize(widget.content);
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (r['success'] == true) {
        _summary = (r['data']['summary'] ?? '').toString().trim();
      } else {
        _error = r['message']?.toString() ?? 'تعذّر التلخيص';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_summary != null && _summary!.isNotEmpty) {
      return Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.cream,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.copper.withValues(alpha: 0.3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(Icons.auto_awesome, size: 16, color: AppColors.copper),
              const SizedBox(width: 6),
              Text('ملخّص بالذكاء الاصطناعي', style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.w900, color: AppColors.copper)),
            ]),
            const SizedBox(height: 8),
            Text(_summary!, style: GoogleFonts.cairo(fontSize: 14, height: 1.7, color: AppColors.darkBrown)),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          OutlinedButton.icon(
            onPressed: _busy ? null : _run,
            icon: _busy
                ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                : Icon(Icons.auto_awesome, size: 16, color: AppColors.copper),
            label: Text(_busy ? 'جارٍ التلخيص...' : 'لخّص لي النص', style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.copper)),
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: AppColors.copper.withValues(alpha: 0.5)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            ),
          ),
          if (_error != null)
            Padding(padding: const EdgeInsets.only(top: 6), child: Text(_error!, style: GoogleFonts.cairo(fontSize: 12, color: AppColors.error))),
        ],
      ),
    );
  }
}
