import 'package:flutter/material.dart';

import '../../data/preferences/preference_enums.dart';
import '../theme/hebrew_typeface.dart';
import 'tefilla_list_model.dart';

class SectionDrawer extends StatelessWidget {
  const SectionDrawer({
    super.key,
    required this.sections,
    required this.hebrewFont,
    required this.onSelected,
    this.showTranslation = false,
    this.currentSectionIndex,
  });

  final List<SectionEntry> sections;
  final HebrewFont hebrewFont;
  final ValueChanged<SectionEntry> onSelected;
  final bool showTranslation;
  final int? currentSectionIndex;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final padding = MediaQuery.paddingOf(context);
    return Drawer(
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(left: Radius.circular(16)),
      ),
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: ListView.builder(
          padding: EdgeInsets.only(top: padding.top + 12, bottom: padding.bottom + 28),
          itemCount: sections.length,
          itemBuilder: (context, index) {
            final entry = sections[index];
            final selected = index == currentSectionIndex;
            final foreground = selected ? scheme.onSecondaryContainer : scheme.onSurfaceVariant;
            final labelStyle = hebrewFont.labelStyle(
              theme.textTheme.bodyLarge!.copyWith(color: foreground, letterSpacing: 0),
            );
            final titleEn = entry.titleEn;
            final showSubtitle = showTranslation && titleEn != null && titleEn.isNotEmpty;
            final subtitleStyle = theme.textTheme.bodySmall?.copyWith(
              color: selected ? scheme.onSecondaryContainer.withValues(alpha: 0.8) : scheme.onSurfaceVariant,
            );
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Material(
                color: selected ? scheme.secondaryContainer : Colors.transparent,
                shape: const StadiumBorder(),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => onSelected(entry),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 56),
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(start: 16, end: 24, top: 8, bottom: 8),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            entry.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: labelStyle,
                          ),
                          if (showSubtitle)
                            Text(
                              titleEn,
                              textDirection: TextDirection.ltr,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: subtitleStyle,
                            ),
                        ],
                      ),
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
