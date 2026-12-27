import 'package:flutter/material.dart';

import '../../data/liturgy/visible_tefilla.dart';
import '../../data/preferences/preference_enums.dart';
import '../../data/tefilla/tefilla.dart';
import '../theme/hebrew_typeface.dart';
import 'tefilla_markup.dart';

const double translationScale = 0.75;
const double instructionScale = smallMarkupScale;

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
  });

  final String he;
  final String? en;
  final double textSize;
  final bool showTranslation;
  final TranslationLayout layout;
  final HebrewFont hebrewFont;
  final bool bold;
  final bool instruction;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final muted = scheme.onSurfaceVariant;
    final scale = instruction ? instructionScale : 1.0;
    final hebrewStyle = hebrewFont
        .applyTo(_plainStyle(context, textSize * scale, color: instruction ? muted : null))
        .copyWith(fontWeight: bold ? FontWeight.bold : null);
    final translation = en;
    final hasHebrew = he.isNotEmpty;
    final translationSize = instruction && !hasHebrew ? textSize * instructionScale : textSize * translationScale * scale;
    final translationStyle = _plainStyle(context, translationSize, color: muted);
    final hasTranslation = showTranslation && translation != null && translation.isNotEmpty;
    final sideBySide = hasTranslation && hasHebrew && layout != TranslationLayout.below;

    Widget hebrewText() => Text.rich(
          tefillaMarkupSpan(he, style: hebrewStyle, mutedColor: muted),
          style: hebrewStyle,
          textAlign: sideBySide ? TextAlign.start : TextAlign.justify,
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
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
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
            padding: EdgeInsets.fromLTRB(16, 0, 16, hasTranslation ? 4 : 8),
            child: hebrewText(),
          ),
        if (hasTranslation)
          Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 10), child: translationText()),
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
  });

  final List<TefillaParagraph> paragraphs;
  final double textSize;
  final bool showTranslation;
  final bool showInstructionsInEnglish;
  final TranslationLayout layout;
  final HebrewFont hebrewFont;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final paragraph in paragraphs)
            _buildParagraph(paragraph),
        ],
      );

  Widget _buildParagraph(TefillaParagraph paragraph) {
    final hasEnglish = paragraph.en != null && paragraph.en!.isNotEmpty;
    final englishOnly = !showTranslation && showInstructionsInEnglish && hasEnglish;
    return TefillaTextBlock(
      he: englishOnly ? '' : paragraph.he,
      en: showTranslation || englishOnly ? paragraph.en : null,
      textSize: textSize,
      showTranslation: showTranslation || englishOnly,
      layout: layout,
      hebrewFont: hebrewFont,
      instruction: true,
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
  });

  final VisibleParagraph paragraph;
  final double textSize;
  final bool showTranslation;
  final bool showInstructionsInEnglish;
  final TranslationLayout layout;
  final HebrewFont hebrewFont;
  final bool showInstructions;

  @override
  Widget build(BuildContext context) {
    final main = TefillaTextBlock(
      he: showInstructions ? paragraph.he : paragraph.heWithoutInstructions,
      en: showInstructions ? paragraph.en : paragraph.enWithoutInstructions,
      textSize: textSize,
      showTranslation: showTranslation,
      layout: layout,
      hebrewFont: hebrewFont,
      bold: paragraph.bold,
    );
    if (!showInstructions || !paragraph.hasAttachedInstructions) {
      if (!showInstructions && paragraph.hasInstructions) {
        final accent = Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.7);
        return Stack(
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
      return main;
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (paragraph.instructionsBefore.isNotEmpty)
          TefillaInstructionParagraphs(
            paragraphs: paragraph.instructionsBefore,
            textSize: textSize,
            showTranslation: showTranslation,
            showInstructionsInEnglish: showInstructionsInEnglish,
            layout: layout,
            hebrewFont: hebrewFont,
          ),
        main,
        if (paragraph.instructionsAfter.isNotEmpty)
          TefillaInstructionParagraphs(
            paragraphs: paragraph.instructionsAfter,
            textSize: textSize,
            showTranslation: showTranslation,
            showInstructionsInEnglish: showInstructionsInEnglish,
            layout: layout,
            hebrewFont: hebrewFont,
          ),
      ],
    );
  }
}

class TefillaSectionHeader extends StatelessWidget {
  const TefillaSectionHeader({super.key, required this.section, required this.textSize, required this.hebrewFont});

  final VisibleSection section;
  final double textSize;
  final HebrewFont hebrewFont;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Container(
            padding: const EdgeInsets.only(bottom: 6),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: scheme.outlineVariant, width: 1)),
            ),
            child: Text(
              section.title,
              textAlign: TextAlign.start,
              textDirection: TextDirection.rtl,
              style: hebrewFont.applyTo(_plainStyle(context, textSize)),
            ),
          ),
        ),
        if (section.showsOmerBanner)
          OmerBanner(count: section.omerCount!, hebrew: section.omerCountHebrew, hebrewFont: hebrewFont),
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
