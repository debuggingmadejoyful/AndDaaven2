import 'nusach.dart';
import 'tefilla_condition.dart';
import 'tefilla_type.dart';

class TefillaParagraph {
  const TefillaParagraph({
    required this.he,
    this.en,
    this.shortHe,
    this.shortEn,
    this.condition,
    this.instruction = false,
    this.hidden = false,
    this.heading = false,
    this.weekday,
    this.omerDay,
  });

  factory TefillaParagraph.fromJson(Map<String, dynamic> json) {
    final en = json['en'] as String?;
    final shortHe = json['shortHe'] as String?;
    final shortEn = json['shortEn'] as String?;
    return TefillaParagraph(
      he: json['he'] as String? ?? '',
      en: en == null || en.isEmpty ? null : en,
      shortHe: shortHe == null || shortHe.isEmpty ? null : shortHe,
      shortEn: shortEn == null || shortEn.isEmpty ? null : shortEn,
      condition: TefillaCondition.fromKey(json['condition'] as String?),
      instruction: json['instruction'] as bool? ?? false,
      hidden: json['hidden'] as bool? ?? false,
      heading: json['heading'] as bool? ?? false,
      weekday: json['weekday'] as int?,
      omerDay: json['omerDay'] as int?,
    );
  }

  final String he;
  final String? en;
  final String? shortHe;
  final String? shortEn;
  final TefillaCondition? condition;
  final bool instruction;
  final bool hidden;
  final bool heading;
  final int? weekday;
  final int? omerDay;
}

class TefillaSection {
  const TefillaSection({
    required this.title,
    this.titleEn,
    this.condition,
    this.compass = false,
    this.group,
    this.groupTitle,
    this.groupTitleEn,
    this.drawerHidden = false,
    this.paragraphs = const [],
  });

  factory TefillaSection.fromJson(Map<String, dynamic> json) {
    final paragraphs = json['paragraphs'] as List<dynamic>? ?? const [];
    final group = json['group'] as String?;
    final groupTitle = json['groupTitle'] as String?;
    final groupTitleEn = json['groupTitleEn'] as String?;
    return TefillaSection(
      title: json['title'] as String? ?? '',
      titleEn: json['titleEn'] as String?,
      condition: TefillaCondition.fromKey(json['condition'] as String?),
      compass: json['compass'] as bool? ?? false,
      group: group == null || group.isEmpty ? null : group,
      groupTitle: groupTitle == null || groupTitle.isEmpty ? null : groupTitle,
      groupTitleEn: groupTitleEn == null || groupTitleEn.isEmpty ? null : groupTitleEn,
      drawerHidden: json['drawerHidden'] as bool? ?? false,
      paragraphs: [
        for (final paragraph in paragraphs)
          TefillaParagraph.fromJson(paragraph as Map<String, dynamic>),
      ],
    );
  }

  final String title;
  final String? titleEn;
  final TefillaCondition? condition;
  final bool compass;
  final String? group;
  final String? groupTitle;
  final String? groupTitleEn;
  final bool drawerHidden;
  final List<TefillaParagraph> paragraphs;

  String effectiveGroupId(TefillaType type) => group ?? '${type.key.toLowerCase()}:$title';

  String get effectiveGroupTitle => groupTitle ?? title;

  String? get effectiveGroupTitleEn => groupTitleEn ?? titleEn;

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
