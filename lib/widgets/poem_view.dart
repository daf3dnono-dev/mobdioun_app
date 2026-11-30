import 'package:flutter/material.dart';

/// عرض القصيدة: السطر الذي فيه " * " يُعرض بشطرين (صدر وعجز) متقابلين، وغيره كسطر عادي.
class PoemView extends StatelessWidget {
  final String text;
  final TextStyle style;
  const PoemView({super.key, required this.text, required this.style});

  static bool hasVerses(String t) => t.split('\n').any((l) => l.contains(' * '));

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final line in text.split('\n'))
          if (line.contains(' * '))
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(children: [
                Expanded(child: Text(line.split(' * ').first.trim(), textAlign: TextAlign.center, style: style)),
                const SizedBox(width: 14),
                Expanded(child: Text(line.split(' * ').sublist(1).join(' ').trim(), textAlign: TextAlign.center, style: style)),
              ]),
            )
          else
            Text(line, textAlign: TextAlign.center, style: style),
      ],
    );
  }
}
