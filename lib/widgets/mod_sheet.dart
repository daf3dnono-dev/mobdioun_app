import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/admin_service.dart';
import '../utils/app_colors.dart';

/// أدوات الإشراف على عضو: تحذير، إيقاف مؤقت، حظر، رفع، مع سجل الإجراءات. للأدمن فقط.
class ModSheet extends StatefulWidget {
  final int userId;
  final String username;
  const ModSheet({super.key, required this.userId, required this.username});

  static Future<void> show(BuildContext context, {required int userId, required String username}) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.paperWhite,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => ModSheet(userId: userId, username: username),
    );
  }

  @override
  State<ModSheet> createState() => _ModSheetState();
}

class _ModSheetState extends State<ModSheet> {
  Map<String, dynamic>? _h;
  List<dynamic> _notes = [];
  bool _busy = false;
  final _noteC = TextEditingController();

  @override
  void dispose() {
    _noteC.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final h = await AdminService.modHistory(widget.userId);
    final n = await AdminService.adminNotes(widget.userId);
    if (mounted) setState(() { _h = h; _notes = n; });
  }

  Future<void> _toggleModerator() async {
    final isMod = _h?['role'] == 'moderator';
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: Text(isMod ? 'سحب صلاحية المشرف' : 'منح صلاحية المشرف',
              style: GoogleFonts.cairo(fontWeight: FontWeight.w800)),
          content: Text(
              isMod
                  ? 'سيتم سحب صلاحية المشرف من @${widget.username}.'
                  : 'المشرف يستطيع مراجعة البلاغات وسحب المحتوى المخالف فقط، بلا عقوبات ولا بث. منح @${widget.username} صلاحية المشرف؟',
              style: GoogleFonts.cairo()),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('إلغاء')),
            TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('تأكيد')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    setState(() => _busy = true);
    final r = await AdminService.toggleModerator(widget.userId);
    if (!mounted) return;
    setState(() => _busy = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(r['success'] == true ? 'تم' : (r['message'] ?? 'تعذّر التنفيذ'))));
    _load();
  }

  Future<void> _addNote() async {
    final note = _noteC.text.trim();
    if (note.isEmpty) return;
    setState(() => _busy = true);
    final err = await AdminService.addAdminNote(widget.userId, note);
    if (!mounted) return;
    setState(() => _busy = false);
    if (err == null) _noteC.clear();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err ?? 'تم حفظ الملاحظة')));
    _load();
  }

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

  Future<void> _run(String action, {String? title, bool needReason = true, bool needHours = false}) async {
    final reasonC = TextEditingController();
    int hours = 24;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            title: Text(title ?? '', style: GoogleFonts.cairo(fontWeight: FontWeight.w800)),
            content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (needHours) ...[
                Wrap(spacing: 6, children: [
                  for (final h in const [[1, 'ساعة'], [24, 'يوم'], [72, '3 أيام'], [168, 'أسبوع'], [720, 'شهر']])
                    ChoiceChip(
                      label: Text(h[1] as String, style: GoogleFonts.cairo(fontSize: 12)),
                      selected: hours == h[0],
                      onSelected: (_) => set(() => hours = h[0] as int),
                    ),
                ]),
                const SizedBox(height: 10),
              ],
              TextField(
                controller: reasonC,
                maxLines: 3,
                decoration: InputDecoration(
                  hintText: needReason ? 'السبب (يصل للعضو)' : 'ملاحظة (اختياري)',
                  border: const OutlineInputBorder(),
                ),
              ),
            ]),
            actions: [
              TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('إلغاء')),
              TextButton(
                  onPressed: () {
                    if (needReason && reasonC.text.trim().isEmpty) return;
                    Navigator.pop(c, true);
                  },
                  child: const Text('تأكيد')),
            ],
          ),
        ),
      ),
    );
    if (ok != true) return;
    setState(() => _busy = true);
    final err = await AdminService.modAction(widget.userId, action, reason: reasonC.text.trim(), hours: needHours ? hours : null);
    if (!mounted) return;
    setState(() => _busy = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err ?? 'تم')));
    _load();
  }

  String _date(String? iso) {
    if (iso == null) return '';
    final d = DateTime.tryParse(iso)?.toLocal();
    if (d == null) return '';
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')} ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final h = _h;
    final banned = h?['is_banned'] == true;
    final susp = h?['suspended'] == true;
    final isMod = h?['role'] == 'moderator';
    final isAdminRole = h?['role'] == 'admin';
    final voiceBanned = h?['voice_banned_until'] != null;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.85),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('إشراف · @${widget.username}',
                  style: GoogleFonts.amiri(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.darkBrown)),
              const SizedBox(height: 6),
              if (h == null)
                const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()))
              else ...[
                Text(
                  [
                    banned
                        ? 'محظور · ${h['ban_reason'] ?? ''}'
                        : susp
                            ? 'موقوف حتى ${_date(h['suspended_until'])}'
                            : 'عادي · ${h['warnings']} تحذير',
                    if (isAdminRole) 'أدمن' else if (isMod) 'مشرف',
                    if (voiceBanned) 'محظور من الغرف حتى ${_date(h['voice_banned_until'])}',
                  ].join(' · '),
                  style: GoogleFonts.cairo(
                      fontSize: 13, fontWeight: FontWeight.w700, color: banned || susp ? AppColors.error : AppColors.copper),
                ),
                const SizedBox(height: 12),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  _btn('تحذير', Icons.warning_amber_rounded, () => _run('warn', title: 'تحذير @${widget.username}')),
                  if (!susp && !banned)
                    _btn('إيقاف مؤقت', Icons.timer_outlined, () => _run('suspend', title: 'إيقاف مؤقت', needHours: true)),
                  if (susp)
                    _btn('رفع الإيقاف', Icons.lock_open, () => _run('unsuspend', title: 'رفع الإيقاف', needReason: false)),
                  if (!banned) _btn('حظر', Icons.block, () => _run('ban', title: 'حظر الحساب', ), danger: true),
                  if (banned) _btn('رفع الحظر', Icons.lock_open, () => _run('unban', title: 'رفع الحظر', needReason: false)),
                  if (!voiceBanned)
                    _btn('حظر الغرف الصوتية', Icons.mic_off_outlined,
                        () => _run('voice-ban', title: 'حظر من الغرف الصوتية', needHours: true))
                  else
                    _btn('رفع حظر الغرف', Icons.mic_none,
                        () => _run('voice-unban', title: 'رفع حظر الغرف الصوتية', needReason: false)),
                  if (!isAdminRole)
                    _btn(isMod ? 'سحب صلاحية المشرف' : 'منح صلاحية المشرف', Icons.shield_outlined, _toggleModerator),
                ]),
                if (_busy) const Padding(padding: EdgeInsets.only(top: 8), child: LinearProgressIndicator()),
                const SizedBox(height: 14),
                Text('سجل الإجراءات', style: GoogleFonts.cairo(fontWeight: FontWeight.w800, color: AppColors.darkBrown)),
                const SizedBox(height: 6),
                Flexible(
                  child: (h['actions'] as List).isEmpty
                      ? Text('لا إجراءات سابقة', style: GoogleFonts.cairo(fontSize: 12, color: AppColors.mediumBrown))
                      : ListView(
                          shrinkWrap: true,
                          children: [
                            for (final a in h['actions'] as List)
                              ListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                leading: Icon((_kinds[a['kind']]?[1] as IconData?) ?? Icons.info_outline, color: AppColors.copper, size: 20),
                                title: Text(
                                    '${_kinds[a['kind']]?[0] ?? a['kind']}${a['expires_at'] != null ? ' · حتى ${_date(a['expires_at'])}' : ''}',
                                    style: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.darkBrown)),
                                subtitle: Text('${a['reason'] ?? ''}\n${_date(a['created_at'])} · بواسطة ${a['admin']}',
                                    style: GoogleFonts.cairo(fontSize: 11, color: AppColors.mediumBrown)),
                              ),
                          ],
                        ),
                ),
                const SizedBox(height: 14),
                Text('ملاحظات الإدارة', style: GoogleFonts.cairo(fontWeight: FontWeight.w800, color: AppColors.darkBrown)),
                const SizedBox(height: 6),
                Row(children: [
                  Expanded(
                    child: TextField(
                      controller: _noteC,
                      maxLines: 2,
                      minLines: 1,
                      decoration: const InputDecoration(
                        hintText: 'ملاحظة داخلية عن العضو (لا يراها)',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(onPressed: _busy ? null : _addNote, icon: Icon(Icons.send, color: AppColors.copper)),
                ]),
                const SizedBox(height: 6),
                Flexible(
                  child: _notes.isEmpty
                      ? Text('لا ملاحظات', style: GoogleFonts.cairo(fontSize: 12, color: AppColors.mediumBrown))
                      : ListView(
                          shrinkWrap: true,
                          children: [
                            for (final n in _notes)
                              ListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                leading: Icon(Icons.sticky_note_2_outlined, color: AppColors.copper, size: 20),
                                title: Text('${n['note']}',
                                    style: GoogleFonts.cairo(fontSize: 13, color: AppColors.darkBrown)),
                                subtitle: Text('${_date(n['created_at'])} · بواسطة ${n['admin']}',
                                    style: GoogleFonts.cairo(fontSize: 11, color: AppColors.mediumBrown)),
                                trailing: IconButton(
                                  icon: Icon(Icons.delete_outline, size: 18, color: AppColors.error),
                                  onPressed: _busy
                                      ? null
                                      : () async {
                                          setState(() => _busy = true);
                                          await AdminService.deleteAdminNote(widget.userId, n['id'] as int);
                                          if (!mounted) return;
                                          setState(() => _busy = false);
                                          _load();
                                        },
                                ),
                              ),
                          ],
                        ),
                ),
              ],
            ]),
          ),
        ),
      ),
    );
  }

  Widget _btn(String label, IconData icon, VoidCallback onTap, {bool danger = false}) {
    return OutlinedButton.icon(
      onPressed: _busy ? null : onTap,
      icon: Icon(icon, size: 16, color: danger ? AppColors.error : AppColors.darkBrown),
      label: Text(label, style: GoogleFonts.cairo(fontSize: 12, color: danger ? AppColors.error : AppColors.darkBrown)),
    );
  }
}
