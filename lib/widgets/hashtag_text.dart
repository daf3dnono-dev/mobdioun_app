import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/app_colors.dart';
import '../screens/tag_texts_screen.dart';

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

    final regex = RegExp(r'#([\u0600-\u06FFa-zA-Z0-9_]+)');
    final spans = <InlineSpan>[];
    int lastEnd = 0;

    for (final match in regex.allMatches(text)) {
      if (match.start > lastEnd) {
        spans.add(TextSpan(
          text: text.substring(lastEnd, match.start),
          style: defaultStyle,
        ));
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

    return RichText(
      textDirection: TextDirection.rtl,
      textAlign: TextAlign.right,
      maxLines: maxLines,
      overflow: overflow ?? TextOverflow.clip,
      text: TextSpan(children: spans, style: defaultStyle),
    );
  }
}
