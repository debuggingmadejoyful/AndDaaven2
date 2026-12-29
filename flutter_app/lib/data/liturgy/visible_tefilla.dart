import '../tefilla/tefilla.dart';
import '../tefilla/tefilla_condition.dart';
import 'liturgy_engine.dart';

final RegExp _inlineInstruction = RegExp(r'<small>.*?</small>', caseSensitive: false, dotAll: true);
final RegExp _repeatedSpaces = RegExp(r'[ \t]{2,}');

bool containsInlineInstructions(String text) => _inlineInstruction.hasMatch(text);

String removeInlineInstructions(String text) =>
    text.replaceAll(_inlineInstruction, '').replaceAll(_repeatedSpaces, ' ').trim();

class VisibleParagraph {
  const VisibleParagraph({
    required this.paragraph,
    required this.condition,
    required this.bold,
    this.instructionsBefore = const [],
    this.instructionsAfter = const [],
  });

  final TefillaParagraph paragraph;
  final TefillaCondition? condition;
  final bool bold;
  final List<TefillaParagraph> instructionsBefore;
  final List<TefillaParagraph> instructionsAfter;

  String get he => paragraph.he;

  String? get en => paragraph.en;

  String get heWithoutInstructions => removeInlineInstructions(paragraph.he);

  String? get enWithoutInstructions {
    final en = paragraph.en;
    if (en == null) return null;
    final stripped = removeInlineInstructions(en);
    return stripped.isEmpty ? null : stripped;
  }

  bool get isHeading => paragraph.heading;

  bool get hasInlineInstructions =>
      containsInlineInstructions(paragraph.he) || containsInlineInstructions(paragraph.en ?? '');

  bool get hasAttachedInstructions => instructionsBefore.isNotEmpty || instructionsAfter.isNotEmpty;

  bool get hasHiddenInstructions =>
      instructionsBefore.any((instruction) => instruction.hidden) ||
      instructionsAfter.any((instruction) => instruction.hidden);

  bool get hasInstructions => hasAttachedInstructions || hasInlineInstructions;

  List<TefillaParagraph> visibleInstructionsBefore({required bool includeHidden}) => includeHidden
      ? instructionsBefore
      : [
          for (final instruction in instructionsBefore)
            if (!instruction.hidden) instruction,
        ];

  List<TefillaParagraph> visibleInstructionsAfter({required bool includeHidden}) => includeHidden
      ? instructionsAfter
      : [
          for (final instruction in instructionsAfter)
            if (!instruction.hidden) instruction,
        ];
}

class VisibleSection {
  const VisibleSection({
    required this.section,
    required this.paragraphs,
    this.orphanInstructions = const [],
    this.omerCount,
    this.omerCountHebrew,
  });

  final TefillaSection section;
  final List<VisibleParagraph> paragraphs;
  final List<TefillaParagraph> orphanInstructions;
  final int? omerCount;
  final String? omerCountHebrew;

  String get title => section.title;

  String? get titleEn => section.titleEn;

  TefillaCondition? get condition => section.condition;

  bool get showCompass => section.compass;

  bool get showsOmerBanner => omerCount != null;

  bool get hasText => paragraphs.isNotEmpty;
}

class VisibleTefilla {
  const VisibleTefilla({required this.tefilla, required this.ruling, required this.sections});

  final Tefilla tefilla;
  final LiturgyRuling? ruling;
  final List<VisibleSection> sections;

  bool get smartInsertionsApplied => ruling != null;

  bool get hasTranslation =>
      sections.any((section) => section.paragraphs.any((paragraph) => paragraph.en != null));

  List<VisibleSection> sectionsWithText() => [
        for (final section in sections)
          if (section.hasText) section,
      ];
}

VisibleTefilla buildVisibleTefilla(Tefilla tefilla, LiturgyRuling? ruling) => VisibleTefilla(
      tefilla: tefilla,
      ruling: ruling,
      sections: [
        for (final section in tefilla.sections) ?visibleSection(section, ruling),
      ],
    );

VisibleSection? visibleSection(TefillaSection section, LiturgyRuling? ruling) {
  bool isConditionShown(TefillaCondition? condition) =>
      ruling == null || condition == null || ruling.isSaid(condition);

  bool isParagraphShown(TefillaParagraph paragraph) {
    if (ruling == null) return true;
    if (!isConditionShown(section.effectiveCondition(paragraph))) return false;
    if (paragraph.weekday != null && ruling.dayOfWeek != null && paragraph.weekday != ruling.dayOfWeek) {
      return false;
    }
    if (paragraph.omerDay != null && ruling.omerCount != null && paragraph.omerDay != ruling.omerCount) {
      return false;
    }
    return true;
  }

  if (!isConditionShown(section.condition)) return null;
  final shown = [
    for (final paragraph in section.paragraphs)
      if (isParagraphShown(paragraph)) paragraph,
  ];
  if (shown.isEmpty) return null;

  final hostIndices = [
    for (var i = 0; i < shown.length; i++)
      if (!shown[i].instruction) i,
  ];
  if (hostIndices.isEmpty) {
    return VisibleSection(section: section, paragraphs: const [], orphanInstructions: shown);
  }

  final before = {for (final index in hostIndices) index: <TefillaParagraph>[]};
  final after = {for (final index in hostIndices) index: <TefillaParagraph>[]};
  for (var i = 0; i < shown.length; i++) {
    if (!shown[i].instruction) continue;
    final next = hostIndices.where((index) => index > i);
    if (next.isNotEmpty) {
      before[next.first]!.add(shown[i]);
    } else {
      after[hostIndices.last]!.add(shown[i]);
    }
  }

  final omerCount = section.condition == TefillaCondition.omer ? ruling?.omerCount : null;
  return VisibleSection(
    section: section,
    paragraphs: [
      for (final index in hostIndices)
        VisibleParagraph(
          paragraph: shown[index],
          condition: section.effectiveCondition(shown[index]),
          bold: ruling != null &&
              section.effectiveCondition(shown[index]) != null &&
              ruling.recentlySwitched.contains(section.effectiveCondition(shown[index])),
          instructionsBefore: List.unmodifiable(before[index]!),
          instructionsAfter: List.unmodifiable(after[index]!),
        ),
    ],
    omerCount: omerCount,
    omerCountHebrew: omerCount == null ? null : ruling?.omerCountHebrew,
  );
}
