import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'home_screen.dart';
import 'main_navigation.dart';
import '../widgets/mention_suggestions.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/app_colors.dart';
import '../services/text_service.dart';
import '../services/ai_service.dart';
import '../services/draft_service.dart';

class WriteScreen extends StatefulWidget {
  final Map<String, dynamic>? draft;
  const WriteScreen({super.key, this.draft});

  @override
  State<WriteScreen> createState() => _WriteScreenState();
}

class _WriteScreenState extends State<WriteScreen> {
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();
  String _selectedType = 'خاطرة';
  bool _isPublishing = false;
  int _wordCount = 0;
  int? _draftId;

  final List<Map<String, dynamic>> _types = [
    {'label': 'خاطرة', 'icon': Icons.description_outlined},
    {'label': 'قصيدة', 'icon': Icons.format_align_right},
    {'label': 'اقتباس', 'icon': Icons.format_quote},
    {'label': 'قصة قصيرة', 'icon': Icons.menu_book_outlined},
    {'label': 'مقال', 'icon': Icons.article_outlined},
  ];

  @override
  void initState() {
    super.initState();
    final d = widget.draft;
    if (d != null) {
      _draftId = d['id'];
      _titleController.text = (d['title'] ?? '').toString();
      _contentController.text = (d['content'] ?? '').toString();
      _selectedType = (d['text_type'] ?? 'خاطرة').toString();
    }
    _contentController.addListener(_updateWordCount);
    _contentController.addListener(_scheduleAutosave);
    _titleController.addListener(_scheduleAutosave);
    _restoreAutosave();
    challengeTag.addListener(_insertChallengeTag);
    WidgetsBinding.instance.addPostFrameCallback((_) => _insertChallengeTag());
  }

  /// هاشتاق التحدّي ينزل تلقائياً أسفل النص عند القدوم من بطاقة التحدّي.
  void _insertChallengeTag() {
    final t = challengeTag.value;
    if (t == null || !mounted) return;
    challengeTag.value = null;
    final c = _contentController.text;
    if (c.contains(t)) return;
    final next = c.trim().isEmpty ? '$t\n' : '${c.trimRight()}\n\n$t';
    _contentController.value = TextEditingValue(
      text: next,
      selection: TextSelection.collapsed(offset: next.length),
    );
  }

  Timer? _autosaveTimer;

  void _scheduleAutosave() {
    _autosaveTimer?.cancel();
    _autosaveTimer = Timer(const Duration(seconds: 2), _autosaveNow);
  }

  Future<void> _autosaveNow() async {
    final p = await SharedPreferences.getInstance();
    final c = _contentController.text;
    if (c.trim().isEmpty && _titleController.text.trim().isEmpty) {
      await p.remove('write_autosave');
    } else {
      await p.setString('write_autosave', jsonEncode({'title': _titleController.text, 'content': c, 'type': _selectedType}));
    }
  }

  Future<void> _restoreAutosave() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('write_autosave');
    if (raw == null || _contentController.text.isNotEmpty) return;
    try {
      final d = jsonDecode(raw);
      if ((d['content'] ?? '').toString().trim().isEmpty && (d['title'] ?? '').toString().trim().isEmpty) return;
      if (!mounted) return;
      setState(() {
        _titleController.text = d['title'] ?? '';
        _contentController.text = d['content'] ?? '';
        if (d['type'] != null) _selectedType = d['type'];
      });
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('استعدنا آخر ما كتبته تلقائياً')));
    } catch (_) {}
  }

  @override
  void dispose() {
    _autosaveTimer?.cancel();
    challengeTag.removeListener(_insertChallengeTag);
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  void _updateWordCount() {
    final text = _contentController.text.trim();
    setState(() {
      _wordCount = text.isEmpty ? 0 : text.split(RegExp(r'\s+')).length;
    });
  }

  Future<void> _publish() async {
    if (_contentController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('اكتب نصاً قبل النشر', style: GoogleFonts.cairo()),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    setState(() => _isPublishing = true);

    final result = await TextService.createText(
      title: _titleController.text.trim().isEmpty ? null : _titleController.text.trim(),
      content: _contentController.text.trim(),
      textType: _selectedType,
    );

    if (mounted) {
      setState(() => _isPublishing = false);
      if (result['success']) {
        if (_draftId != null) {
          DraftService.delete(_draftId!);
          _draftId = null;
        }
        _titleController.clear();
        _contentController.clear();
        SharedPreferences.getInstance().then((p) => p.remove('write_autosave'));
        setState(() {
          _selectedType = 'خاطرة';
          _wordCount = 0;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'تم نشر النص بنجاح',
              style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
            ),
            backgroundColor: AppColors.darkBrown,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            margin: const EdgeInsets.all(16),
          ),
        );
        // العودة للرئيسية وتحديثها ليظهر النص الجديد في الأعلى
        final nav = context.findAncestorStateOfType<MainNavigationState>();
        if (nav != null) {
          nav.changeTab(0);
        } else if (Navigator.canPop(context)) {
          Navigator.pop(context);
        }
        homeRefresh.value++;
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['message'], style: GoogleFonts.cairo()),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _saveDraft() async {
    final content = _contentController.text.trim();
    final title = _titleController.text.trim();
    if (content.isEmpty && title.isEmpty) return _toast('لا شيء لحفظه بعد');
    final r = await DraftService.save(id: _draftId, title: title.isEmpty ? null : title, content: content, type: _selectedType);
    if (r['success'] == true) {
      _draftId = r['draft']['id'];
      _toast('حُفظت المسودة');
    } else {
      _toast(r['message'] ?? 'تعذّر الحفظ');
    }
  }

  Future<void> _openDrafts() async {
    final drafts = await DraftService.list();
    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.paperWhite,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: StatefulBuilder(builder: (ctx, setSheet) {
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text('مسوداتي', style: GoogleFonts.amiri(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.darkBrown)),
              const SizedBox(height: 8),
              if (drafts.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text('لا مسودات محفوظة', style: GoogleFonts.cairo(color: AppColors.mediumBrown)),
                )
              else
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: drafts.map((d) {
                      final title = (d['title'] ?? '').toString();
                      final content = (d['content'] ?? '').toString();
                      return ListTile(
                        title: Text(title.isNotEmpty ? title : (content.isEmpty ? 'بدون عنوان' : content),
                            maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.cairo(fontWeight: FontWeight.w700)),
                        subtitle: Text('${d['text_type']} · ${d['word_count']} كلمة', style: GoogleFonts.cairo(fontSize: 11)),
                        trailing: IconButton(
                          icon:  Icon(Icons.delete_outline, color: AppColors.mediumBrown),
                          onPressed: () async {
                            await DraftService.delete(d['id']);
                            if (_draftId == d['id']) _draftId = null;
                            setSheet(() => drafts.remove(d));
                          },
                        ),
                        onTap: () {
                          Navigator.pop(ctx);
                          setState(() {
                            _draftId = d['id'];
                            _titleController.text = title;
                            _contentController.text = content;
                            _selectedType = d['text_type'];
                          });
                        },
                      );
                    }).toList(),
                  ),
                ),
            ]),
          );
        }),
      ),
    );
  }

  bool _aiBusy = false;

  void _toast(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m, textDirection: TextDirection.rtl)));
  }

  Future<void> _aiTitles() async {
    final text = _contentController.text.trim();
    if (text.length < 10) return _toast('اكتب نصاً أطول قليلاً أولاً');
    setState(() => _aiBusy = true);
    final r = await AiService.suggestTitles(text);
    if (!mounted) return;
    setState(() => _aiBusy = false);
    if (r['success'] != true) return _toast(r['message']);
    final titles = List<String>.from((r['data']['titles'] ?? []) as List);
    if (titles.isEmpty) return _toast('لم أجد عناوين مناسبة');
    final picked = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: ListView(
            shrinkWrap: true,
            children: [
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text('اختر عنواناً', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ),
              for (final t in titles) ListTile(title: Text(t), onTap: () => Navigator.pop(ctx, t)),
            ],
          ),
        ),
      ),
    );
    if (picked != null) setState(() => _titleController.text = picked);
  }

  Future<void> _aiFix() async {
    final text = _contentController.text.trim();
    if (text.length < 10) return _toast('اكتب نصاً أطول قليلاً أولاً');
    setState(() => _aiBusy = true);
    final r = await AiService.fixGrammar(text);
    if (!mounted) return;
    setState(() => _aiBusy = false);
    if (r['success'] != true) return _toast(r['message']);
    final fixed = (r['data']['corrected'] ?? '').toString().trim();
    if (fixed.isEmpty) return _toast('تعذّر التصحيح');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('النص بعد التصحيح'),
          content: SingleChildScrollView(child: Text(fixed)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('استبدال')),
          ],
        ),
      ),
    );
    if (ok == true) setState(() => _contentController.text = fixed);
  }

  Future<void> _aiTashkeel() async {
    final text = _contentController.text.trim();
    if (text.length < 5) return _toast('اكتب نصاً أولاً');
    setState(() => _aiBusy = true);
    final r = await AiService.tashkeel(text);
    if (!mounted) return;
    setState(() => _aiBusy = false);
    if (r['success'] != true) return _toast(r['message']);
    final out = (r['data']['vowelled'] ?? '').toString().trim();
    if (out.isEmpty) return _toast('تعذّر التشكيل');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('النص بعد التشكيل'),
          content: SingleChildScrollView(child: Text(out, style: const TextStyle(fontSize: 18, height: 1.9))),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('استبدال')),
          ],
        ),
      ),
    );
    if (ok == true) setState(() => _contentController.text = out);
  }

  void _wrapSel(String m) {
    final c = _contentController;
    final sel = c.selection;
    if (!sel.isValid || sel.isCollapsed) return _toast('حدّد الكلمات أولاً');
    final inner = c.text.substring(sel.start, sel.end);
    c.value = TextEditingValue(
      text: c.text.replaceRange(sel.start, sel.end, '$m$inner$m'),
      selection: TextSelection(baseOffset: sel.start, extentOffset: sel.end + m.length * 2),
    );
  }

  void _insertVerse() {
    final c = _contentController;
    final sel = c.selection;
    final at = sel.isValid ? sel.start : c.text.length;
    final prefix = (at > 0 && c.text[at - 1] != '\n') ? '\n' : '';
    const t = 'صدر البيت * عجز البيت\n';
    c.value = TextEditingValue(
      text: c.text.replaceRange(at, at, prefix + t),
      selection: TextSelection.collapsed(offset: at + prefix.length + t.length),
    );
  }

  Widget _aiBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
        children: [
          if (_aiBusy)
            const Padding(
              padding: EdgeInsets.only(left: 8),
              child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
            ),
          ActionChip(
            avatar: const Icon(Icons.auto_awesome, size: 16),
            label: const Text('اقتراح عنوان'),
            onPressed: _aiBusy ? null : _aiTitles,
          ),
          const SizedBox(width: 8),
          ActionChip(
            avatar: const Icon(Icons.spellcheck, size: 16),
            label: const Text('تصحيح لغوي'),
            onPressed: _aiBusy ? null : _aiFix,
          ),
          const SizedBox(width: 8),
          ActionChip(
            avatar: const Icon(Icons.text_fields, size: 16),
            label: const Text('تشكيل'),
            onPressed: _aiBusy ? null : _aiTashkeel,
          ),
          const SizedBox(width: 8),
          ActionChip(
            avatar: const Icon(Icons.format_bold, size: 16),
            label: const Text('عريض'),
            onPressed: () => _wrapSel('**'),
          ),
          const SizedBox(width: 8),
          ActionChip(
            avatar: const Icon(Icons.format_italic, size: 16),
            label: const Text('مائل'),
            onPressed: () => _wrapSel('__'),
          ),
          if (_selectedType == 'قصيدة') ...[
            const SizedBox(width: 8),
            ActionChip(
              avatar: const Icon(Icons.view_column_outlined, size: 16),
              label: const Text('بيت بشطرين'),
              onPressed: _insertVerse,
            ),
          ],
        ],
      ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.paperWhite,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  ElevatedButton(
                    onPressed: _isPublishing ? null : _publish,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.darkBrown,
                      foregroundColor: AppColors.lightBeige,
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
                      elevation: 4,
                    ),
                    child: _isPublishing
                        ?  SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              color: AppColors.lightBeige,
                              strokeWidth: 2,
                            ),
                          )
                        : Text(
                            'نشر',
                            style: GoogleFonts.cairo(
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                  ),
                  Row(children: [
                    IconButton(tooltip: 'حفظ كمسودة', onPressed: _saveDraft, icon:  Icon(Icons.bookmark_add_outlined, color: AppColors.darkBrown)),
                    IconButton(tooltip: 'مسوداتي', onPressed: _openDrafts, icon:  Icon(Icons.folder_open_outlined, color: AppColors.darkBrown)),
                  ]),
                  Text(
                    'نص جديد',
                    style: GoogleFonts.amiri(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: AppColors.darkBrown,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              height: 80,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                scrollDirection: Axis.horizontal,
                itemCount: _types.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final type = _types[index];
                  final isSelected = _selectedType == type['label'];
                  return GestureDetector(
                    onTap: () => setState(() => _selectedType = type['label']),
                    child: Container(
                      width: 80,
                      decoration: BoxDecoration(
                        color: isSelected ? AppColors.darkBrown : AppColors.cream,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isSelected
                              ? AppColors.darkBrown
                              : AppColors.darkBeige.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            type['icon'],
                            color: isSelected ? AppColors.lightBeige : AppColors.copper,
                            size: 22,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            type['label'],
                            style: GoogleFonts.cairo(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: isSelected ? AppColors.lightBeige : AppColors.darkBrown,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: TextField(
                controller: _titleController,
                textDirection: TextDirection.rtl,
                style: GoogleFonts.amiri(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.darkBrown,
                ),
                decoration: InputDecoration(
                  hintText: 'العنوان (اختياري)',
                  hintStyle: GoogleFonts.amiri(
                    fontSize: 20,
                    color: AppColors.copper.withValues(alpha: 0.5),
                  ),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                height: 1,
                color: AppColors.copper.withValues(alpha: 0.2),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                child: TextField(
                  controller: _contentController,
                  textDirection: TextDirection.rtl,
                  maxLines: null,
                  expands: true,
                  textAlignVertical: TextAlignVertical.top,
                  style: GoogleFonts.cairo(
                    fontSize: 16,
                    color: AppColors.darkBrown,
                    height: 1.8,
                  ),
                  decoration: InputDecoration(
                    hintText: 'اكتب ما يجولُ في خاطرك...',
                    hintStyle: GoogleFonts.cairo(
                      fontSize: 16,
                      color: AppColors.copper.withValues(alpha: 0.5),
                    ),
                    border: InputBorder.none,
                  ),
                ),
              ),
            ),
            MentionSuggestions(controller: _contentController),
            _aiBar(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.cream,
                border: Border(
                  top: BorderSide(color: AppColors.copper.withValues(alpha: 0.2)),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _selectedType,
                    style: GoogleFonts.cairo(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: AppColors.copper,
                    ),
                  ),
                  Row(
                    children: [
                       Icon(Icons.text_fields, size: 16, color: AppColors.copper),
                      const SizedBox(width: 6),
                      Text(
                        '$_wordCount كلمة',
                        style: GoogleFonts.cairo(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppColors.darkBrown,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
