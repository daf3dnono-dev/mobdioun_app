import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/app_colors.dart';

/// بانر إشعار داخل التطبيق يظهر أعلى الشاشة (يشبه إشعارات النظام).
class InAppBanner {
  static OverlayEntry? _entry;

  static void show(OverlayState overlay, {required String title, required String body, VoidCallback? onTap}) {
    _entry?.remove();
    _entry = null;
    late OverlayEntry entry;
    entry = OverlayEntry(builder: (_) => _BannerView(title: title, body: body, onTap: onTap, onDone: () {
          if (_entry == entry) {
            entry.remove();
            _entry = null;
          }
        }));
    _entry = entry;
    overlay.insert(entry);
  }
}

class _BannerView extends StatefulWidget {
  final String title, body;
  final VoidCallback? onTap, onDone;
  const _BannerView({required this.title, required this.body, this.onTap, this.onDone});
  @override
  State<_BannerView> createState() => _BannerViewState();
}

class _BannerViewState extends State<_BannerView> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 280));
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    _c.forward();
    Future.delayed(const Duration(seconds: 4), _close);
  }

  Future<void> _close() async {
    if (_closing || !mounted) return;
    _closing = true;
    await _c.reverse();
    widget.onDone?.call();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SlideTransition(
        position: Tween<Offset>(begin: const Offset(0, -1.2), end: Offset.zero).animate(CurvedAnimation(parent: _c, curve: Curves.easeOutCubic)),
        child: Padding(
          padding: EdgeInsets.fromLTRB(12, top + 8, 12, 0),
          child: Dismissible(
            key: UniqueKey(),
            direction: DismissDirection.up,
            onDismissed: (_) => widget.onDone?.call(),
            child: Material(
              color: Colors.transparent,
              child: GestureDetector(
                onTap: () {
                  _close();
                  widget.onTap?.call();
                },
                child: Directionality(
                  textDirection: TextDirection.rtl,
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.cream,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.darkBeige.withValues(alpha: 0.5)),
                      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.18), blurRadius: 18, offset: const Offset(0, 6))],
                    ),
                    child: Row(children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.asset('assets/images/logo.png', width: 42, height: 42, fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(width: 42, height: 42, color: AppColors.copper, child: const Icon(Icons.notifications, color: Colors.white))),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                          Row(children: [
                            Text(widget.title, style: GoogleFonts.cairo(fontWeight: FontWeight.w800, fontSize: 13, color: AppColors.darkBrown)),
                            const Spacer(),
                            Text('الآن', style: GoogleFonts.cairo(fontSize: 10, color: AppColors.mediumBrown)),
                          ]),
                          Text(widget.body, maxLines: 2, overflow: TextOverflow.ellipsis, style: GoogleFonts.cairo(fontSize: 12.5, color: AppColors.darkBrown, height: 1.4)),
                        ]),
                      ),
                    ]),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
