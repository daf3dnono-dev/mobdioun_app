import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/admin_service.dart';
import '../utils/app_colors.dart';

/// سجل كل إجراءات الإشراف: من فعل، على من، ماذا، لماذا، ومتى.
class AdminModLogScreen extends StatefulWidget {
  const AdminModLogScreen({super.key});

  @override
  State<AdminModLogScreen> createState() => _AdminModLogScreenState();
}

class _AdminModLogScreenState extends State<AdminModLogScreen> {
  List<dynamic> _rows = [];
  bool _loading = true;

  static const _kinds = {
    'warn': ['تحذير', Icons.warning_amber_rounded],
    'suspend': ['إيقاف مؤقت', Icons.timer_outlined],
    'unsuspend': ['رفع الإيقاف', Icons.lock_open],
    'ban': ['حظر', Icons.block],
    'unban': ['رفع الحظر', Icons.lock_open],
    'voice_ban': ['حظر الغرف الصوتية', Icons.mic_off_outlined],
    'voice_unban': ['رفع حظر الغرف', Icons.mic_none],
    'takedown': ['سحب محتوى', Icons.remove_circle_outline],
    'moderator_grant': ['منح صلاحية المشرف', Icons.shield_outlined],
    'moderator_revoke': ['سحب صلاحية المشرف', Icons.shield_outlined],
  };

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final rows = await AdminService.modLog();
    if (mounted) setState(() { _rows = rows; _loading = false; });
  }

  String _date(String? iso) {
    if (iso == null) return '';
    final d = DateTime.tryParse(iso)?.toLocal();
    if (d == null) return '';
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')} ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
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
          title: Text('سجل الإشراف',
              style: GoogleFonts.amiri(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.darkBrown)),
          centerTitle: true,
        ),
        body: _loading
            ? Center(child: CircularProgressIndicator(color: AppColors.copper))
            : _rows.isEmpty
                ? Center(child: Text('لا إجراءات بعد', style: GoogleFonts.cairo(color: AppColors.mediumBrown)))
                : RefreshIndicator(
                    onRefresh: _load,
                    color: AppColors.copper,
                    child: ListView.separated(
                      padding: const EdgeInsets.all(12),
                      itemCount: _rows.length,
                      separatorBuilder: (_, __) => Divider(color: AppColors.copper.withValues(alpha: 0.2), height: 1),
                      itemBuilder: (context, i) {
                        final r = _rows[i];
                        final k = _kinds[r['kind']];
                        return ListTile(
                          leading: Icon((k?[1] as IconData?) ?? Icons.info_outline, color: AppColors.copper),
                          title: Text(
                            '${k?[0] ?? r['kind']} · @${r['user']}${r['expires_at'] != null ? ' · حتى ${_date(r['expires_at'])}' : ''}',
                            style: GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.darkBrown),
                          ),
                          subtitle: Text(
                            '${r['reason'] ?? ''}\n${_date(r['created_at'])} · بواسطة @${r['admin']}',
                            style: GoogleFonts.cairo(fontSize: 12, color: AppColors.mediumBrown),
                          ),
                          isThreeLine: true,
                        );
                      },
                    ),
                  ),
      ),
    );
  }
}
