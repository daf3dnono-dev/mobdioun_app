import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/app_colors.dart';
import '../screens/tag_texts_screen.dart';
import '../screens/user_profile_screen.dart';
import '../services/search_service.dart';

class HashtagText extends StatelessWidget {
  final String text;
  final TextStyle? baseStyle;
  final int? maxLines;
  final TextOverflow? overflow;

  const HashtagText({
    super.key,
    required this.text,
    this.baseStyle,
    this.maxLines,
    this.overflow,
  });

  @override
  Widget build(BuildContext context) {
    final defaultStyle = baseStyle ?? GoogleFonts.cairo(
      fontSize: 14,
      color: AppColors.darkBrown,
      height: 1.8,
    );

    final hashtagStyle = defaultStyle.copyWith(
      color: AppColors.copper,
      fontWeight: FontWeight.bold,
    );

    final regex = RegExp(r'#([\u0600-\u06FFa-zA-Z0-9_]+)|@([A-Za-z0-9_.]{3,50})');
    final spans = <InlineSpan>[];
    int lastEnd = 0;

    for (final match in regex.allMatches(text)) {
      if (match.start > lastEnd) {
        spans.add(TextSpan(
          text: text.substring(lastEnd, match.start),
          style: defaultStyle,
        ));
      }

      final mention = match.group(2);
      if (mention != null) {
        spans.add(TextSpan(
          text: '@$mention',
          style: hashtagStyle,
          recognizer: TapGestureRecognizer()
            ..onTap = () async {
              final nav = Navigator.of(context);
              final users = await SearchService.searchUsers(mention);
              final u = users.cast<Map<String, dynamic>>().where((x) => x['username'] == mention).toList();
              if (u.isNotEmpty) {
                nav.push(MaterialPageRoute(builder: (_) => UserProfileScreen(userId: u.first['id'], initialUser: u.first)));
              }
            },
        ));
        lastEnd = match.end;
        continue;
      }
      final tagName = match.group(1)!;
      spans.add(TextSpan(
        text: '#$tagName',
        style: hashtagStyle,
        recognizer: TapGestureRecognizer()
          ..onTap = () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => TagTextsScreen(tagName: tagName),
              ),
            );
          },
      ));

      lastEnd = match.end;
    }

    if (lastEnd < text.length) {
      spans.add(TextSpan(
        text: text.substring(lastEnd),
        style: defaultStyle,
      ));
    }

    final fmt = RegExp(r'\*\*(.+?)\*\*|__(.+?)__', dotAll: true);
    final out = <InlineSpan>[];
    for (final sp in spans) {
      if (sp is TextSpan && sp.recognizer == null && sp.text != null && (sp.text!.contains('**') || sp.text!.contains('__'))) {
        final t = sp.text!;
        var last = 0;
        for (final m in fmt.allMatches(t)) {
          if (m.start > last) out.add(TextSpan(text: t.substring(last, m.start), style: defaultStyle));
          if (m.group(1) != null) {
            out.add(TextSpan(text: m.group(1), style: defaultStyle.copyWith(fontWeight: FontWeight.w900)));
          } else {
            out.add(TextSpan(text: m.group(2), style: defaultStyle.copyWith(fontStyle: FontStyle.italic)));
          }
          last = m.end;
        }
        if (last < t.length) out.add(TextSpan(text: t.substring(last), style: defaultStyle));
      } else {
        out.add(sp);
      }
    }

    return RichText(
      textDirection: TextDirection.rtl,
      textAlign: TextAlign.right,
      maxLines: maxLines,
      overflow: overflow ?? TextOverflow.clip,
      text: TextSpan(children: out, style: defaultStyle),
    );
  }
}
