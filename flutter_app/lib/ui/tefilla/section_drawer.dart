import 'package:flutter/material.dart';

import '../../data/preferences/preference_enums.dart';
import '../theme/hebrew_typeface.dart';
import 'tefilla_list_model.dart';

class SectionDrawer extends StatelessWidget {
  const SectionDrawer({super.key, required this.sections, required this.hebrewFont, required this.onSelected});

  final List<SectionEntry> sections;
  final HebrewFont hebrewFont;
  final ValueChanged<SectionEntry> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final labelStyle = hebrewFont.labelStyle(
      theme.textTheme.bodyLarge!.copyWith(color: theme.colorScheme.onSurfaceVariant, letterSpacing: 0),
    );
    return Drawer(
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(left: Radius.circular(16)),
      ),
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: ListView.builder(
          padding: const EdgeInsets.symmetric(vertical: 28),
          itemCount: sections.length,
          itemBuilder: (context, index) {
            final entry = sections[index];
            return SizedBox(
              height: 56,
              child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: () => onSelected(entry),
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(start: 16, end: 24),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      entry.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: labelStyle,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
