import 'package:flutter/material.dart';

import '../../data/liturgy/visible_tefilla.dart';
import '../../data/preferences/preference_enums.dart';
import '../../data/tefilla/tefilla.dart';
import '../compass/amidah_compass_banner.dart';
import '../theme/hebrew_typeface.dart';
import 'tefilla_markup.dart';

const double translationScale = 0.75;
const double instructionScale = smallMarkupScale;
const double headingScale = 0.92;

TextStyle _plainStyle(BuildContext context, double size, {Color? color}) => TextStyle(
      inherit: false,
      fontFamily: Theme.of(context).textTheme.bodyMedium?.fontFamily,
      fontSize: size,
      color: color ?? Theme.of(context).colorScheme.onSurface,
      textBaseline: TextBaseline.alphabetic,
    );

class TefillaTextBlock extends StatelessWidget {
  const TefillaTextBlock({
    super.key,
    required this.he,
    required this.en,
    required this.textSize,
    required this.showTranslation,
    required this.layout,
    required this.hebrewFont,
    this.bold = false,
    this.instruction = false,
    this.heading = false,
    this.horizontalPadding = 16,
    this.bottomPadding,
  });

  final String he;
  final String? en;
  final double textSize;
  final bool showTranslation;
  final TranslationLayout layout;
  final HebrewFont hebrewFont;
  final bool bold;
  final bool instruction;
  final bool heading;
  final double horizontalPadding;
  final double? bottomPadding;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final muted = scheme.onSurfaceVariant;
    final scale = instruction
        ? instructionScale
        : heading
            ? headingScale
            : 1.0;
    final hebrewColor = instruction
        ? muted
        : heading
            ? scheme.primary
            : null;
    final hebrewWeight = bold
        ? FontWeight.bold
        : heading
            ? FontWeight.w600
            : null;
    final hebrewStyle = hebrewFont
        .applyTo(_plainStyle(context, textSize * scale, color: hebrewColor))
        .copyWith(fontWeight: hebrewWeight);
    final translation = en;
    final hasHebrew = he.isNotEmpty;
    final translationSize = instruction && !hasHebrew
        ? textSize * instructionScale
        : heading
            ? textSize * translationScale * 0.95
            : textSize * translationScale * scale;
    final translationStyle = _plainStyle(
      context,
      translationSize,
      color: heading ? scheme.primary : muted,
    ).copyWith(fontWeight: heading ? FontWeight.w600 : null);
    final hasTranslation = showTranslation && translation != null && translation.isNotEmpty;
    final sideBySide = hasTranslation && hasHebrew && layout != TranslationLayout.below;
    final topPadding = heading ? 10.0 : 0.0;

    Widget hebrewText() => Text.rich(
          tefillaMarkupSpan(he, style: hebrewStyle, mutedColor: muted),
          style: hebrewStyle,
          textAlign: sideBySide || heading ? TextAlign.start : TextAlign.justify,
          textDirection: TextDirection.rtl,
        );

    Widget translationText() => Text.rich(
          tefillaMarkupSpan(translation!, style: translationStyle, mutedColor: muted),
          style: translationStyle,
          textAlign: TextAlign.start,
          textDirection: TextDirection.ltr,
        );

    if (sideBySide) {
      final hebrewColumn = Expanded(child: hebrewText());
      final translationColumn = Expanded(child: translationText());
      return Padding(
        padding: EdgeInsets.fromLTRB(horizontalPadding, topPadding, horizontalPadding, bottomPadding ?? (heading ? 4 : 10)),
        child: Row(
          textDirection: TextDirection.ltr,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: layout == TranslationLayout.sideHebrewRight
              ? [translationColumn, const SizedBox(width: 12), hebrewColumn]
              : [hebrewColumn, const SizedBox(width: 12), translationColumn],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (hasHebrew)
          Padding(
            padding: EdgeInsets.fromLTRB(
              horizontalPadding,
              topPadding,
              horizontalPadding,
              hasTranslation ? 4 : (bottomPadding ?? (heading ? 4 : 8)),
            ),
            child: hebrewText(),
          ),
        if (hasTranslation)
          Padding(
            padding: EdgeInsets.fromLTRB(
              horizontalPadding,
              hasHebrew ? 0 : topPadding,
              horizontalPadding,
              bottomPadding ?? (heading ? 4 : 10),
            ),
            child: translationText(),
          ),
      ],
    );
  }
}

class TefillaInstructionParagraphs extends StatelessWidget {
  const TefillaInstructionParagraphs({
    super.key,
    required this.paragraphs,
    required this.textSize,
    required this.showTranslation,
    required this.showInstructionsInEnglish,
    required this.layout,
    required this.hebrewFont,
    this.expandedInstructions = const {},
    this.onToggleInstruction,
  });

  final List<TefillaParagraph> paragraphs;
  final double textSize;
  final bool showTranslation;
  final bool showInstructionsInEnglish;
  final TranslationLayout layout;
  final HebrewFont hebrewFont;
  final Set<TefillaParagraph> expandedInstructions;
  final ValueChanged<TefillaParagraph>? onToggleInstruction;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final paragraph in paragraphs)
            _InstructionParagraphItem(
              paragraph: paragraph,
              textSize: textSize,
              showTranslation: showTranslation,
              showInstructionsInEnglish: showInstructionsInEnglish,
              layout: layout,
              hebrewFont: hebrewFont,
              expanded: expandedInstructions.contains(paragraph),
              onToggle: onToggleInstruction == null ? null : () => onToggleInstruction!(paragraph),
            ),
        ],
      );
}

class _InstructionParagraphItem extends StatefulWidget {
  const _InstructionParagraphItem({
    required this.paragraph,
    required this.textSize,
    required this.showTranslation,
    required this.showInstructionsInEnglish,
    required this.layout,
    required this.hebrewFont,
    required this.expanded,
    this.onToggle,
  });

  final TefillaParagraph paragraph;
  final double textSize;
  final bool showTranslation;
  final bool showInstructionsInEnglish;
  final TranslationLayout layout;
  final HebrewFont hebrewFont;
  final bool expanded;
  final VoidCallback? onToggle;

  @override
  State<_InstructionParagraphItem> createState() => _InstructionParagraphItemState();
}

class _InstructionParagraphItemState extends State<_InstructionParagraphItem> {
  bool _localExpanded = false;

  bool get _isExpanded => widget.onToggle != null ? widget.expanded : _localExpanded;

  void _handleToggle() {
    final callback = widget.onToggle;
    if (callback != null) {
      callback();
    } else {
      setState(() => _localExpanded = !_localExpanded);
    }
  }

  @override
  Widget build(BuildContext context) {
    final paragraph = widget.paragraph;
    final hasEnglish = paragraph.en != null && paragraph.en!.isNotEmpty;
    final englishOnly = !widget.showTranslation && widget.showInstructionsInEnglish && hasEnglish;
    final hebrewOnly = !widget.showTranslation && !englishOnly;
    final hasShortHe = paragraph.shortHe != null && paragraph.shortHe!.isNotEmpty;
    final hasShortEn = hasEnglish && paragraph.shortEn != null && paragraph.shortEn!.isNotEmpty;
    final expandable = englishOnly
        ? hasShortEn
        : hebrewOnly
            ? hasShortHe
            : (hasShortHe || hasShortEn);

    if (!expandable) {
      return TefillaTextBlock(
        he: englishOnly ? '' : paragraph.he,
        en: widget.showTranslation || englishOnly ? paragraph.en : null,
        textSize: widget.textSize,
        showTranslation: widget.showTranslation || englishOnly,
        layout: widget.layout,
        hebrewFont: widget.hebrewFont,
        instruction: true,
      );
    }

    final expanded = _isExpanded;
    final displayHe = englishOnly ? '' : (expanded ? paragraph.he : (paragraph.shortHe ?? paragraph.he));
    final displayEn = widget.showTranslation || englishOnly
        ? (expanded ? paragraph.en : (paragraph.shortEn ?? paragraph.en))
        : null;
    final scheme = Theme.of(context).colorScheme;
    final iconSize = (widget.textSize * instructionScale * 1.15).clamp(16.0, 24.0);

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
      child: Material(
        color: expanded ? scheme.surfaceContainerLow : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        child: Semantics(
          button: true,
          hint: expanded ? 'Collapse instruction' : 'Expand instruction',
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: _handleToggle,
            child: AnimatedSize(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              alignment: Alignment.topCenter,
              child: Padding(
                padding: EdgeInsets.fromLTRB(4, expanded ? 6 : 2, 4, expanded ? 6 : 2),
                child: Row(
                  textDirection: hebrewOnly ? TextDirection.rtl : TextDirection.ltr,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TefillaTextBlock(
                        he: displayHe,
                        en: displayEn,
                        textSize: widget.textSize,
                        showTranslation: widget.showTranslation || englishOnly,
                        layout: widget.layout,
                        hebrewFont: widget.hebrewFont,
                        instruction: true,
                        horizontalPadding: 0,
                        bottomPadding: 0,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Padding(
                      padding: const EdgeInsets.only(top: 1),
                      child: Icon(
                        expanded ? Icons.expand_less : Icons.expand_more,
                        size: iconSize,
                        color: scheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class TefillaParagraphView extends StatelessWidget {
  const TefillaParagraphView({
    super.key,
    required this.paragraph,
    required this.textSize,
    required this.showTranslation,
    this.showInstructionsInEnglish = false,
    required this.layout,
    required this.hebrewFont,
    required this.showInstructions,
    this.showHiddenInstructions = false,
    this.expandedInstructions = const {},
    this.onToggleInstruction,
  });

  final VisibleParagraph paragraph;
  final double textSize;
  final bool showTranslation;
  final bool showInstructionsInEnglish;
  final TranslationLayout layout;
  final HebrewFont hebrewFont;
  final bool showInstructions;
  final bool showHiddenInstructions;
  final Set<TefillaParagraph> expandedInstructions;
  final ValueChanged<TefillaParagraph>? onToggleInstruction;

  @override
  Widget build(BuildContext context) {
    final before = showInstructions
        ? paragraph.visibleInstructionsBefore(includeHidden: showHiddenInstructions)
        : const <TefillaParagraph>[];
    final after = showInstructions
        ? paragraph.visibleInstructionsAfter(includeHidden: showHiddenInstructions)
        : const <TefillaParagraph>[];
    final hasUnrevealedInstructions = (!showInstructions && paragraph.hasInstructions) ||
        (showInstructions && !showHiddenInstructions && paragraph.hasHiddenInstructions);

    Widget main = TefillaTextBlock(
      he: showInstructions ? paragraph.he : paragraph.heWithoutInstructions,
      en: showInstructions ? paragraph.en : paragraph.enWithoutInstructions,
      textSize: textSize,
      showTranslation: showTranslation,
      layout: layout,
      hebrewFont: hebrewFont,
      bold: paragraph.bold,
      heading: paragraph.isHeading,
    );
    if (hasUnrevealedInstructions) {
      final accent = Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.7);
      main = Stack(
        children: [
          main,
          Positioned(
            top: 2,
            bottom: 10,
            right: 6,
            width: 3,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: accent,
                borderRadius: BorderRadius.circular(1.5),
              ),
            ),
          ),
        ],
      );
    }
    if (before.isEmpty && after.isEmpty) return main;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (before.isNotEmpty)
          TefillaInstructionParagraphs(
            paragraphs: before,
            textSize: textSize,
            showTranslation: showTranslation,
            showInstructionsInEnglish: showInstructionsInEnglish,
            layout: layout,
            hebrewFont: hebrewFont,
            expandedInstructions: expandedInstructions,
            onToggleInstruction: onToggleInstruction,
          ),
        main,
        if (after.isNotEmpty)
          TefillaInstructionParagraphs(
            paragraphs: after,
            textSize: textSize,
            showTranslation: showTranslation,
            showInstructionsInEnglish: showInstructionsInEnglish,
            layout: layout,
            hebrewFont: hebrewFont,
            expandedInstructions: expandedInstructions,
            onToggleInstruction: onToggleInstruction,
          ),
      ],
    );
  }
}

class TefillaSectionHeader extends StatelessWidget {
  const TefillaSectionHeader({
    super.key,
    required this.section,
    required this.textSize,
    required this.hebrewFont,
    this.showCompass = true,
    this.isGroupStart = false,
    this.groupBannerTitle,
    this.collapseKey,
    this.onCollapse,
  });

  final VisibleSection section;
  final double textSize;
  final HebrewFont hebrewFont;
  final bool showCompass;
  final bool isGroupStart;
  final String? groupBannerTitle;
  final Key? collapseKey;
  final VoidCallback? onCollapse;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final iconSize = (textSize * 1.15).clamp(18.0, 28.0);
    final banner = groupBannerTitle;
    final Widget headerContent;
    if (isGroupStart) {
      headerContent = Container(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        decoration: BoxDecoration(
          color: scheme.primaryContainer.withValues(alpha: 0.42),
          borderRadius: BorderRadius.circular(10),
          border: Border(right: BorderSide(color: scheme.primary, width: 3.5)),
        ),
        child: Row(
          textDirection: TextDirection.rtl,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (banner != null && banner.isNotEmpty)
                    Text(
                      banner,
                      textAlign: TextAlign.start,
                      textDirection: TextDirection.rtl,
                      style: hebrewFont
                          .applyTo(_plainStyle(context, textSize * 1.06, color: scheme.primary))
                          .copyWith(fontWeight: FontWeight.w600),
                    ),
                  Text(
                    section.title,
                    textAlign: TextAlign.start,
                    textDirection: TextDirection.rtl,
                    style: banner != null && banner.isNotEmpty
                        ? hebrewFont.applyTo(_plainStyle(context, textSize * 0.88, color: scheme.onSurfaceVariant))
                        : hebrewFont
                            .applyTo(_plainStyle(context, textSize * 1.06, color: scheme.primary))
                            .copyWith(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
            if (onCollapse != null) ...[
              const SizedBox(width: 8),
              Icon(Icons.expand_more, size: iconSize, color: scheme.primary),
            ],
          ],
        ),
      );
    } else {
      headerContent = Container(
        padding: const EdgeInsets.only(bottom: 6),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: scheme.primary.withValues(alpha: 0.35), width: 1.5)),
        ),
        child: Row(
          textDirection: TextDirection.rtl,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Text(
                section.title,
                textAlign: TextAlign.start,
                textDirection: TextDirection.rtl,
                style: hebrewFont
                    .applyTo(_plainStyle(context, textSize, color: scheme.primary))
                    .copyWith(fontWeight: FontWeight.w600),
              ),
            ),
            if (onCollapse != null) ...[
              const SizedBox(width: 8),
              Icon(Icons.expand_more, size: iconSize, color: scheme.primary),
            ],
          ],
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(16, isGroupStart ? 20 : 16, 16, 8),
          child: onCollapse == null
              ? headerContent
              : InkWell(
                  key: collapseKey,
                  borderRadius: BorderRadius.circular(isGroupStart ? 10 : 4),
                  onTap: onCollapse,
                  child: headerContent,
                ),
        ),
        if (section.showsOmerBanner)
          OmerBanner(count: section.omerCount!, hebrew: section.omerCountHebrew, hebrewFont: hebrewFont),
        if (section.showCompass && showCompass) const AmidahCompassBanner(),
      ],
    );
  }
}

class OmerBanner extends StatelessWidget {
  const OmerBanner({super.key, required this.count, this.hebrew, required this.hebrewFont});

  final int count;
  final String? hebrew;
  final HebrewFont hebrewFont;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final style = _plainStyle(context, 14, color: scheme.onSecondaryContainer).copyWith(fontWeight: FontWeight.bold);
    final hebrewCount = hebrew;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text.rich(
        TextSpan(
          text: 'Today is day $count of the Omer',
          children: [
            if (hebrewCount != null && hebrewCount.isNotEmpty) ...[
              const TextSpan(text: ' · '),
              TextSpan(text: hebrewCount, style: hebrewFont.labelStyle(style)),
            ],
          ],
        ),
        style: style,
      ),
    );
  }
}

class TefillaSourceFooter extends StatelessWidget {
  const TefillaSourceFooter({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: _plainStyle(context, 11, color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
      );
}

class HiddenGroupStubBar extends StatelessWidget {
  const HiddenGroupStubBar({
    super.key,
    required this.groupId,
    required this.title,
    this.titleEn,
    required this.textSize,
    required this.hebrewFont,
    required this.showTranslation,
    required this.onExpand,
  });

  final String groupId;
  final String title;
  final String? titleEn;
  final double textSize;
  final HebrewFont hebrewFont;
  final bool showTranslation;
  final VoidCallback onExpand;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final muted = scheme.onSurfaceVariant;
    final subtitle = titleEn;
    final hasSubtitle = showTranslation && subtitle != null && subtitle.isNotEmpty;
    final iconSize = (textSize * 1.15).clamp(18.0, 28.0);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Semantics(
        button: true,
        hint: 'Expand hidden section',
        child: InkWell(
          borderRadius: BorderRadius.circular(4),
          onTap: onExpand,
          child: Container(
            padding: const EdgeInsets.only(bottom: 6),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: scheme.outlineVariant, width: 1)),
            ),
            child: Row(
              textDirection: TextDirection.rtl,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        textDirection: TextDirection.rtl,
                        textAlign: TextAlign.start,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: hebrewFont.applyTo(_plainStyle(context, textSize, color: muted)),
                      ),
                      if (hasSubtitle)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            subtitle,
                            textDirection: TextDirection.ltr,
                            textAlign: TextAlign.start,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _plainStyle(context, textSize * translationScale * 0.9, color: muted),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(Icons.chevron_left, size: iconSize, color: scheme.primary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ExpandedHiddenGroupBar extends StatelessWidget {
  const ExpandedHiddenGroupBar({
    super.key,
    required this.groupId,
    required this.title,
    this.titleEn,
    required this.textSize,
    required this.hebrewFont,
    required this.showTranslation,
    required this.onCollapse,
  });

  final String groupId;
  final String title;
  final String? titleEn;
  final double textSize;
  final HebrewFont hebrewFont;
  final bool showTranslation;
  final VoidCallback onCollapse;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final muted = scheme.onSurfaceVariant;
    final subtitle = titleEn;
    final hasSubtitle = showTranslation && subtitle != null && subtitle.isNotEmpty;
    final iconSize = (textSize * 1.15).clamp(18.0, 28.0);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Semantics(
        button: true,
        hint: 'Collapse hidden section',
        child: InkWell(
          borderRadius: BorderRadius.circular(4),
          onTap: onCollapse,
          child: Container(
            padding: const EdgeInsets.only(bottom: 6),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: scheme.outlineVariant, width: 1)),
            ),
            child: Row(
              textDirection: TextDirection.rtl,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        textDirection: TextDirection.rtl,
                        textAlign: TextAlign.start,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: hebrewFont.applyTo(_plainStyle(context, textSize, color: muted)),
                      ),
                      if (hasSubtitle)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            subtitle,
                            textDirection: TextDirection.ltr,
                            textAlign: TextAlign.start,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _plainStyle(context, textSize * translationScale * 0.9, color: muted),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(Icons.expand_more, size: iconSize, color: scheme.primary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
