import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../screens/write_screen.dart';
import '../services/draft_service.dart';
import '../utils/app_colors.dart';

/// تذكير "كمّل مسودتك" في الرئيسية: آخر مسودة محفوظة، ويمكن إخفاؤه لباقي اليوم.
class DraftReminderCard extends StatefulWidget {
  const DraftReminderCard({super.key});
  @override
  State<DraftReminderCard> createState() => _DraftReminderCardState();
}

class _DraftReminderCardState extends State<DraftReminderCard> {
  Map<String, dynamic>? _d;

  String get _today {
    final n = DateTime.now();
    return '${n.year}-${n.month}-${n.day}';
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    if (p.getString('draft_reminder_hidden') == _today) return;
    final list = await DraftService.list();
    if (list.isEmpty || !mounted) return;
    setState(() => _d = list.first);
  }

  Future<void> _hide() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('draft_reminder_hidden', _today);
    if (mounted) setState(() => _d = null);
  }

  @override
  Widget build(BuildContext context) {
    final d = _d;
    if (d == null) return const SizedBox.shrink();
    final title = ((d['title'] ?? '') as String).trim();
    final content = ((d['content'] ?? '') as String).trim();
    final label = title.isNotEmpty ? title : (content.length > 40 ? '${content.substring(0, 40)}…' : content);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
        child: Material(
          color: AppColors.cream,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () async {
              await Navigator.push(context, MaterialPageRoute(builder: (_) => WriteScreen(draft: d)));
              _load();
            },
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(children: [
                Icon(Icons.edit_note, color: AppColors.copper, size: 28),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('كمّل مسودتك', style: GoogleFonts.cairo(fontWeight: FontWeight.w800, fontSize: 13, color: AppColors.darkBrown)),
                    Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.cairo(fontSize: 12, color: AppColors.mediumBrown)),
                  ]),
                ),
                IconButton(icon: Icon(Icons.close, size: 18, color: AppColors.mediumBrown), onPressed: _hide),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
