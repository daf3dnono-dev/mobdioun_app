import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/mute_service.dart';
import '../utils/app_colors.dart';

class MutedUsersScreen extends StatefulWidget {
  const MutedUsersScreen({super.key});
  @override
  State<MutedUsersScreen> createState() => _MutedUsersScreenState();
}

class _MutedUsersScreenState extends State<MutedUsersScreen> {
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final r = await MuteService.list();
    if (mounted) setState(() {
      _items = r;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: Text('المكتومون', style: GoogleFonts.amiri(fontWeight: FontWeight.w900)), centerTitle: true),
        body: _loading
            ? Center(child: CircularProgressIndicator(color: AppColors.copper))
            : _items.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Text('لا أحد مكتوم. الكتم يخفي نصوص العضو من فيدك دون حظره.',
                          textAlign: TextAlign.center, style: GoogleFonts.cairo(color: AppColors.mediumBrown)),
                    ),
                  )
                : ListView.builder(
                    itemCount: _items.length,
                    itemBuilder: (_, i) {
                      final u = _items[i];
                      final name = (u['full_name'] ?? u['username']).toString();
                      final url = (u['avatar_url'] ?? '').toString();
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: AppColors.darkBeige,
                          backgroundImage: url.isNotEmpty ? NetworkImage(url) : null,
                          child: url.isEmpty ? Icon(Icons.person, color: AppColors.copper) : null,
                        ),
                        title: Text(name, style: GoogleFonts.cairo(fontWeight: FontWeight.w700)),
                        subtitle: Text('@${u['username']}', textDirection: TextDirection.ltr, textAlign: TextAlign.right),
                        trailing: TextButton(
                          onPressed: () async {
                            if (await MuteService.unmute(u['id'])) _load();
                          },
                          child: Text('إلغاء الكتم', style: GoogleFonts.cairo(color: AppColors.copper)),
                        ),
                      );
                    },
                  ),
      ),
    );
  }
}
