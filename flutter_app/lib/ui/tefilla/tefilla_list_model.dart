import '../../data/liturgy/visible_tefilla.dart';
import '../../data/tefilla/tefilla.dart';

const int _sectionStride = 100000;
const int _paragraphBase = 10;

sealed class TefillaListItem {
  const TefillaListItem(this.order);

  final int order;
}

class SectionHeaderItem extends TefillaListItem {
  const SectionHeaderItem(super.order, this.section);

  final VisibleSection section;
}

class OrphanInstructionsItem extends TefillaListItem {
  const OrphanInstructionsItem(super.order, this.paragraphs);

  final List<TefillaParagraph> paragraphs;
}

class ParagraphItem extends TefillaListItem {
  const ParagraphItem(super.order, this.paragraph);

  final VisibleParagraph paragraph;
}

class FooterItem extends TefillaListItem {
  const FooterItem(super.order, this.text);

  final String text;
}

class SectionEntry {
  const SectionEntry(this.title, this.itemIndex, {this.titleEn});

  final String title;
  final int itemIndex;
  final String? titleEn;
}

class TefillaListModel {
  TefillaListModel._(this.visible, this.showInstructions, this.items, this.sections)
      : _indexByOrder = {for (var i = 0; i < items.length; i++) items[i].order: i};

  factory TefillaListModel.build(VisibleTefilla visible, {required bool showInstructions}) {
    final sectionIndex = Map<TefillaSection, int>.identity();
    final allSections = visible.tefilla.sections;
    for (var i = 0; i < allSections.length; i++) {
      sectionIndex[allSections[i]] = i;
    }

    final items = <TefillaListItem>[];
    final entries = <SectionEntry>[];
    for (final section in visible.sections) {
      final visibleOrphans = showInstructions
          ? [
              for (final paragraph in section.orphanInstructions)
                if (!paragraph.hidden) paragraph,
            ]
          : const <TefillaParagraph>[];
      final hasOrphans = visibleOrphans.isNotEmpty;
      if (!section.hasText && !hasOrphans) continue;
      final base = (sectionIndex[section.section] ?? 0) * _sectionStride;
      entries.add(SectionEntry(section.title, items.length, titleEn: section.titleEn));
      items.add(SectionHeaderItem(base, section));
      if (hasOrphans) items.add(OrphanInstructionsItem(base + 1, visibleOrphans));
      final paragraphIndex = Map<TefillaParagraph, int>.identity();
      final allParagraphs = section.section.paragraphs;
      for (var j = 0; j < allParagraphs.length; j++) {
        paragraphIndex[allParagraphs[j]] = j;
      }
      for (final paragraph in section.paragraphs) {
        items.add(ParagraphItem(base + _paragraphBase + (paragraphIndex[paragraph.paragraph] ?? 0), paragraph));
      }
    }
    final footer = visible.tefilla.sourceDescription;
    if (footer.isNotEmpty) items.add(FooterItem((allSections.length + 1) * _sectionStride, footer));
    return TefillaListModel._(visible, showInstructions, List.unmodifiable(items), List.unmodifiable(entries));
  }

  final VisibleTefilla visible;
  final bool showInstructions;
  final List<TefillaListItem> items;
  final List<SectionEntry> sections;
  final Map<int, int> _indexByOrder;

  int? indexOfOrder(int order) => _indexByOrder[order];

  bool isFor(VisibleTefilla other, bool otherShowInstructions) =>
      identical(visible, other) && showInstructions == otherShowInstructions;

  int indexAtOrAfter(int order) {
    var low = 0;
    var high = items.length;
    while (low < high) {
      final middle = (low + high) >> 1;
      if (items[middle].order < order) {
        low = middle + 1;
      } else {
        high = middle;
      }
    }
    return low < items.length ? low : items.length - 1;
  }
}
