import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/list_service.dart';
import '../utils/app_colors.dart';
import 'reading_list_screen.dart';

/// قوائم القراءة الخاصة بي.
class ReadingListsScreen extends StatefulWidget {
  const ReadingListsScreen({super.key});
  @override
  State<ReadingListsScreen> createState() => _ReadingListsScreenState();
}

class _ReadingListsScreenState extends State<ReadingListsScreen> {
  List<Map<String, dynamic>> _lists = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final l = await ListService.mine();
    if (mounted) setState(() {
      _lists = l;
      _loading = false;
    });
  }

  Future<void> _create() async {
    final c = TextEditingController();
    bool pub = false;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            title: Text('قائمة جديدة', style: GoogleFonts.amiri(fontWeight: FontWeight.w900)),
            content: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(controller: c, autofocus: true, maxLength: 80, decoration: const InputDecoration(hintText: 'اسم القائمة')),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: pub,
                title: Text('عامة', style: GoogleFonts.cairo(fontSize: 13)),
                onChanged: (v) => setD(() => pub = v),
              ),
            ]),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
              TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('إنشاء')),
            ],
          ),
        ),
      ),
    );
    if (ok == true && c.text.trim().isNotEmpty) {
      await ListService.create(c.text.trim(), isPublic: pub);
      _load();
    }
  }

  Future<void> _menu(Map<String, dynamic> l) async {
    final v = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.paperWhite,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            ListTile(leading: const Icon(Icons.edit_outlined), title: const Text('إعادة تسمية'), onTap: () => Navigator.pop(ctx, 'rename')),
            ListTile(
                leading: Icon(l['is_public'] == true ? Icons.lock_outline : Icons.public),
                title: Text(l['is_public'] == true ? 'جعلها خاصة' : 'جعلها عامة (تظهر في ملفي)'),
                onTap: () => Navigator.pop(ctx, 'toggle')),
            ListTile(leading: Icon(Icons.delete_outline, color: AppColors.error), title: Text('حذف القائمة', style: TextStyle(color: AppColors.error)), onTap: () => Navigator.pop(ctx, 'delete')),
          ]),
        ),
      ),
    );
    if (v == 'toggle') {
      await ListService.update(l['id'], isPublic: l['is_public'] != true);
    } else if (v == 'delete') {
      await ListService.delete(l['id']);
    } else if (v == 'rename') {
      final c = TextEditingController(text: l['name']);
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            content: TextField(controller: c, autofocus: true, maxLength: 80),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
              TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حفظ')),
            ],
          ),
        ),
      );
      if (ok == true && c.text.trim().isNotEmpty) await ListService.update(l['id'], name: c.text.trim());
    }
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: Text('قوائم القراءة', style: GoogleFonts.amiri(fontWeight: FontWeight.w900)), centerTitle: true),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _create,
          backgroundColor: AppColors.darkBrown,
          icon: Icon(Icons.add, color: AppColors.paperWhite),
          label: Text('قائمة جديدة', style: GoogleFonts.cairo(color: AppColors.paperWhite, fontWeight: FontWeight.bold)),
        ),
        body: _loading
            ? Center(child: CircularProgressIndicator(color: AppColors.copper))
            : _lists.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Text('رتّب ما تحب قراءته في قوائم: "شعر حزين"، "قصص قصيرة"... وأضف أي نص من ⋯ ثم "إضافة إلى قائمة قراءة".',
                          textAlign: TextAlign.center, style: GoogleFonts.cairo(color: AppColors.mediumBrown, height: 1.8)),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 90),
                    itemCount: _lists.length,
                    itemBuilder: (_, i) {
                      final l = _lists[i];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          leading: Icon(l['is_public'] == true ? Icons.public : Icons.lock_outline, color: AppColors.copper),
                          title: Text('${l['name']}', style: GoogleFonts.cairo(fontWeight: FontWeight.w800)),
                          subtitle: Text('${l['texts_count']} نص · ${l['is_public'] == true ? 'عامة' : 'خاصة'}', style: GoogleFonts.cairo(fontSize: 11)),
                          trailing: IconButton(icon: const Icon(Icons.more_horiz), onPressed: () => _menu(l)),
                          onTap: () async {
                            await Navigator.push(context, MaterialPageRoute(builder: (_) => ReadingListScreen(listId: l['id'], editable: true)));
                            _load();
                          },
                        ),
                      );
                    },
                  ),
      ),
    );
  }
}
