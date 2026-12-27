import 'nusach.dart';
import 'tefilla_condition.dart';
import 'tefilla_type.dart';

class TefillaParagraph {
  const TefillaParagraph({
    required this.he,
    this.en,
    this.condition,
    this.instruction = false,
    this.weekday,
    this.omerDay,
  });

  factory TefillaParagraph.fromJson(Map<String, dynamic> json) {
    final en = json['en'] as String?;
    return TefillaParagraph(
      he: json['he'] as String? ?? '',
      en: en == null || en.isEmpty ? null : en,
      condition: TefillaCondition.fromKey(json['condition'] as String?),
      instruction: json['instruction'] as bool? ?? false,
      weekday: json['weekday'] as int?,
      omerDay: json['omerDay'] as int?,
    );
  }

  final String he;
  final String? en;
  final TefillaCondition? condition;
  final bool instruction;
  final int? weekday;
  final int? omerDay;
}

class TefillaSection {
  const TefillaSection({
    required this.title,
    this.titleEn,
    this.condition,
    this.paragraphs = const [],
  });

  factory TefillaSection.fromJson(Map<String, dynamic> json) {
    final paragraphs = json['paragraphs'] as List<dynamic>? ?? const [];
    return TefillaSection(
      title: json['title'] as String? ?? '',
      titleEn: json['titleEn'] as String?,
      condition: TefillaCondition.fromKey(json['condition'] as String?),
      paragraphs: [
        for (final paragraph in paragraphs)
          TefillaParagraph.fromJson(paragraph as Map<String, dynamic>),
      ],
    );
  }

  final String title;
  final String? titleEn;
  final TefillaCondition? condition;
  final List<TefillaParagraph> paragraphs;

  TefillaCondition? effectiveCondition(TefillaParagraph paragraph) =>
      paragraph.condition ?? condition;
}

class Tefilla {
  const Tefilla({
    required this.type,
    required this.nusach,
    this.source,
    this.translationSource,
    this.sections = const [],
  });

  factory Tefilla.fromJson(Map<String, dynamic> json, {TefillaType? type, Nusach? nusach}) {
    final sections = json['sections'] as List<dynamic>? ?? const [];
    final resolvedType = type ?? TefillaType.fromKey(json['type'] as String?);
    if (resolvedType == null) {
      throw FormatException('Unknown tefilla type ${json['type']}');
    }
    return Tefilla(
      type: resolvedType,
      nusach: nusach ?? Nusach.fromId(json['nusach'] as String?) ?? Nusach.ashkenaz,
      source: json['source'] as String?,
      translationSource: json['translationSource'] as String?,
      sections: [
        for (final section in sections)
          TefillaSection.fromJson(section as Map<String, dynamic>),
      ],
    );
  }

  final TefillaType type;
  final Nusach nusach;
  final String? source;
  final String? translationSource;
  final List<TefillaSection> sections;

  String get name => type.englishName;

  bool get hasTranslation =>
      sections.any((section) => section.paragraphs.any((paragraph) => paragraph.en != null));

  String get sourceDescription => [
        ?source,
        ?translationSource,
      ].join(' · ');
}
