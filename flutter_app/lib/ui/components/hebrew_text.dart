import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../theme/hebrew_typeface.dart';

class HebrewText extends ConsumerWidget {
  const HebrewText(this.text, {super.key, this.style});

  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final base = DefaultTextStyle.of(context).style.merge(style);
    return Text(
      text,
      textDirection: TextDirection.rtl,
      style: ref.watch(hebrewFontProvider).labelStyle(base),
    );
  }
}
