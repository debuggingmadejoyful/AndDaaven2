import '../../data/liturgy/visible_tefilla.dart';
import '../../data/tefilla/tefilla.dart';

const int _sectionStride = 100000;
const int _paragraphBase = 10;

sealed class TefillaListItem {
  const TefillaListItem(this.order);

  final int order;
}

class SectionHeaderItem extends TefillaListItem {
  const SectionHeaderItem(
    super.order,
    this.section, {
    this.collapsibleGroupId,
    this.isGroupStart = false,
    this.groupBannerTitle,
  });

  final VisibleSection section;
  final String? collapsibleGroupId;
  final bool isGroupStart;
  final String? groupBannerTitle;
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

class HiddenGroupStubItem extends TefillaListItem {
  const HiddenGroupStubItem(super.order, {required this.groupId, required this.title, this.titleEn});

  final String groupId;
  final String title;
  final String? titleEn;
}

class ExpandedHiddenBannerItem extends TefillaListItem {
  const ExpandedHiddenBannerItem(super.order, {required this.groupId, required this.title, this.titleEn});

  final String groupId;
  final String title;
  final String? titleEn;
}

class SectionEntry {
  const SectionEntry(
    this.title,
    this.itemIndex, {
    this.titleEn,
    this.groupId = '',
    this.children = const [],
  });

  final String title;
  final int itemIndex;
  final String? titleEn;
  final String groupId;
  final List<SectionEntry> children;
}

class SectionGroupEntry {
  const SectionGroupEntry({
    required this.groupId,
    required this.title,
    this.titleEn,
    this.itemIndex,
    required this.hidden,
    this.children = const [],
  });

  final String groupId;
  final String title;
  final String? titleEn;
  final int? itemIndex;
  final bool hidden;
  final List<SectionGroupEntry> children;
}

class _GroupAccumulator {
  _GroupAccumulator({
    required this.groupId,
    required this.title,
    required this.titleEn,
    required this.groupHidden,
  });

  final String groupId;
  final String title;
  final String? titleEn;
  final bool groupHidden;
  int? firstItemIndex;
  bool emittedGroupStub = false;
  bool emittedGroupBanner = false;
  final List<SectionEntry> visibleChildren = [];
  final List<SectionGroupEntry> allChildren = [];
}

bool _sameStrings(Set<String> a, Set<String> b) =>
    identical(a, b) || (a.length == b.length && a.containsAll(b));

class TefillaListModel {
  TefillaListModel._(
    this.visible,
    this.showInstructions,
    this.items,
    this.sections,
    this.groups,
    this.hiddenGroups,
    this.showHiddenStubs,
    this.expandedHiddenGroups,
  ) : _indexByOrder = {for (var i = 0; i < items.length; i++) items[i].order: i};

  factory TefillaListModel.build(
    VisibleTefilla visible, {
    required bool showInstructions,
    Set<String> hiddenGroups = const {},
    bool showHiddenStubs = false,
    Set<String> expandedHiddenGroups = const {},
  }) {
    final sectionIndex = Map<TefillaSection, int>.identity();
    final allSections = visible.tefilla.sections;
    for (var i = 0; i < allSections.length; i++) {
      sectionIndex[allSections[i]] = i;
    }

    final items = <TefillaListItem>[];
    final accumulators = <String, _GroupAccumulator>{};
    final groupOrder = <String>[];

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

      if (!section.section.drawerHidden) {
        final groupId = section.section.effectiveGroupId(visible.tefilla.type);
        final groupTitle = section.section.effectiveGroupTitle;
        final groupTitleEn = section.section.effectiveGroupTitleEn;
        final isGroupHidden = hiddenGroups.contains(groupId);
        final isGroupExpanded = isGroupHidden && expandedHiddenGroups.contains(groupId);
        final acc = accumulators.putIfAbsent(groupId, () {
          groupOrder.add(groupId);
          return _GroupAccumulator(
            groupId: groupId,
            title: groupTitle,
            titleEn: groupTitleEn,
            groupHidden: isGroupHidden,
          );
        });
        final subId = '$groupId::${section.title}';
        final isSubHidden = isGroupHidden || hiddenGroups.contains(subId);
        final isSubExpanded = !isGroupHidden && isSubHidden && expandedHiddenGroups.contains(subId);

        if (isGroupHidden && !isGroupExpanded) {
          if (!acc.emittedGroupStub && showHiddenStubs) {
            acc.firstItemIndex ??= items.length;
            acc.emittedGroupStub = true;
            items.add(HiddenGroupStubItem(base, groupId: groupId, title: groupTitle, titleEn: groupTitleEn));
          }
          acc.allChildren.add(
            SectionGroupEntry(
              groupId: subId,
              title: section.title,
              titleEn: section.titleEn,
              itemIndex: null,
              hidden: true,
            ),
          );
          continue;
        }

        if (!isGroupHidden && isSubHidden && !isSubExpanded) {
          int? stubIndex;
          if (showHiddenStubs) {
            stubIndex = items.length;
            items.add(HiddenGroupStubItem(base, groupId: subId, title: section.title, titleEn: section.titleEn));
          }
          acc.allChildren.add(
            SectionGroupEntry(
              groupId: subId,
              title: section.title,
              titleEn: section.titleEn,
              itemIndex: stubIndex,
              hidden: true,
            ),
          );
          continue;
        }

        final sectionFirstIndex = items.length;
        String? headerCollapsibleId;
        if (isGroupHidden && isGroupExpanded && !acc.emittedGroupBanner) {
          acc.emittedGroupBanner = true;
          if (section.title == groupTitle) {
            headerCollapsibleId = groupId;
          } else {
            items.add(ExpandedHiddenBannerItem(base - 1, groupId: groupId, title: groupTitle, titleEn: groupTitleEn));
          }
        } else if (!isGroupHidden && isSubExpanded) {
          headerCollapsibleId = subId;
        }
        final isFirstInGroup = acc.visibleChildren.isEmpty;
        acc.firstItemIndex ??= sectionFirstIndex;
        acc.visibleChildren.add(
          SectionEntry(section.title, sectionFirstIndex, titleEn: section.titleEn, groupId: subId),
        );
        acc.allChildren.add(
          SectionGroupEntry(
            groupId: subId,
            title: section.title,
            titleEn: section.titleEn,
            itemIndex: sectionFirstIndex,
            hidden: isSubHidden,
          ),
        );
        items.add(
          SectionHeaderItem(
            base,
            section,
            collapsibleGroupId: headerCollapsibleId,
            isGroupStart: isFirstInGroup,
            groupBannerTitle: isFirstInGroup && groupTitle != section.title && !(isGroupHidden && isGroupExpanded)
                ? groupTitle
                : null,
          ),
        );
      } else {
        items.add(SectionHeaderItem(base, section));
      }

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

    final entries = <SectionEntry>[];
    final groups = <SectionGroupEntry>[];
    for (final groupId in groupOrder) {
      final acc = accumulators[groupId]!;
      if (acc.visibleChildren.isNotEmpty) {
        entries.add(
          SectionEntry(
            acc.title,
            acc.firstItemIndex!,
            titleEn: acc.titleEn,
            groupId: acc.groupId,
            children: acc.visibleChildren.length >= 2 ? List.unmodifiable(acc.visibleChildren) : const [],
          ),
        );
      }
      final allChildrenHidden = acc.allChildren.isNotEmpty && acc.allChildren.every((child) => child.hidden);
      groups.add(
        SectionGroupEntry(
          groupId: acc.groupId,
          title: acc.title,
          titleEn: acc.titleEn,
          itemIndex: acc.firstItemIndex,
          hidden: acc.groupHidden || allChildrenHidden,
          children: acc.allChildren.length >= 2 ? List.unmodifiable(acc.allChildren) : const [],
        ),
      );
    }

    final footer = visible.tefilla.sourceDescription;
    if (footer.isNotEmpty) items.add(FooterItem((allSections.length + 1) * _sectionStride, footer));
    return TefillaListModel._(
      visible,
      showInstructions,
      List.unmodifiable(items),
      List.unmodifiable(entries),
      List.unmodifiable(groups),
      Set.unmodifiable(hiddenGroups),
      showHiddenStubs,
      Set.unmodifiable(expandedHiddenGroups),
    );
  }

  final VisibleTefilla visible;
  final bool showInstructions;
  final List<TefillaListItem> items;
  final List<SectionEntry> sections;
  final List<SectionGroupEntry> groups;
  final Set<String> hiddenGroups;
  final bool showHiddenStubs;
  final Set<String> expandedHiddenGroups;
  final Map<int, int> _indexByOrder;

  int? indexOfOrder(int order) => _indexByOrder[order];

  bool isFor(
    VisibleTefilla other,
    bool otherShowInstructions, {
    Set<String> hiddenGroups = const {},
    bool showHiddenStubs = false,
    Set<String> expandedHiddenGroups = const {},
  }) =>
      identical(visible, other) &&
      showInstructions == otherShowInstructions &&
      this.showHiddenStubs == showHiddenStubs &&
      _sameStrings(this.hiddenGroups, hiddenGroups) &&
      _sameStrings(this.expandedHiddenGroups, expandedHiddenGroups);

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
