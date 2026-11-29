import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/message_service.dart';
import '../utils/app_colors.dart';
import 'chat_screen.dart';

class MessagesScreen extends StatefulWidget {
  const MessagesScreen({super.key});

  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _load();
    _timer = Timer.periodic(const Duration(seconds: 15), (_) => _load());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final items = await MessageService.conversations();
    if (!mounted) return;
    setState(() {
      _items = items;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.paperWhite,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(20),
              child: Align(
                alignment: Alignment.centerRight,
                child: Text('المحادثات',
                    style: GoogleFonts.amiri(fontSize: 26, fontWeight: FontWeight.bold, color: AppColors.darkBrown)),
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator(color: AppColors.copper))
                  : _items.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(32),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.chat_bubble_outline, size: 56, color: AppColors.copper),
                                const SizedBox(height: 12),
                                Text('لا محادثات بعد',
                                    style: GoogleFonts.amiri(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.darkBrown)),
                                const SizedBox(height: 6),
                                Text('افتح ملف أي كاتب واضغط زر الرسالة لتبدأ محادثة معه',
                                    textAlign: TextAlign.center,
                                    style: GoogleFonts.cairo(fontSize: 13, color: AppColors.mediumBrown)),
                              ],
                            ),
                          ),
                        )
                      : RefreshIndicator(
                          color: AppColors.copper,
                          onRefresh: _load,
                          child: ListView.separated(
                            itemCount: _items.length,
                            separatorBuilder: (_, __) => Divider(height: 1, color: AppColors.copper.withValues(alpha: 0.15)),
                            itemBuilder: (_, i) {
                              final c = _items[i];
                              final u = Map<String, dynamic>.from(c['user']);
                              final unread = (c['unread'] ?? 0) as int;
                              final name = (u['full_name'] ?? u['username'] ?? '').toString();
                              return ListTile(
                                onTap: () async {
                                  await Navigator.push(context,
                                      MaterialPageRoute(builder: (_) => ChatScreen(userId: u['id'], user: u)));
                                  _load();
                                },
                                leading: CircleAvatar(
                                  backgroundColor: AppColors.darkBrown,
                                  backgroundImage: (u['avatar_url'] != null && u['avatar_url'].toString().isNotEmpty)
                                      ? NetworkImage(u['avatar_url'])
                                      : null,
                                  child: (u['avatar_url'] == null || u['avatar_url'].toString().isEmpty)
                                      ? Text(name.isNotEmpty ? name[0] : '?',
                                          style: const TextStyle(color: AppColors.lightBeige))
                                      : null,
                                ),
                                title: Text(name,
                                    style: GoogleFonts.cairo(
                                        fontWeight: unread > 0 ? FontWeight.w800 : FontWeight.w600,
                                        color: AppColors.darkBrown)),
                                subtitle: Text(c['last_message']['content'] ?? '',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.cairo(fontSize: 12, color: AppColors.mediumBrown)),
                                trailing: unread > 0
                                    ? Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                        decoration: BoxDecoration(color: AppColors.copper, borderRadius: BorderRadius.circular(12)),
                                        child: Text('$unread', style: const TextStyle(color: Colors.white, fontSize: 11)),
                                      )
                                    : null,
                              );
                            },
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
