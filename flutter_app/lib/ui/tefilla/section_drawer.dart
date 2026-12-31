import 'package:flutter/material.dart';

import '../../data/preferences/preference_enums.dart';
import '../theme/hebrew_typeface.dart';
import 'tefilla_list_model.dart';

class SectionDrawer extends StatefulWidget {
  const SectionDrawer({
    super.key,
    required this.sections,
    required this.hebrewFont,
    required this.onSelected,
    this.showTranslation = false,
    this.currentSectionIndex,
    this.currentSubSectionId,
    this.groups = const [],
    this.onToggleGroupHidden,
    this.onToggleSubSectionHidden,
    this.onOpenOptionalPassages,
  });

  final List<SectionEntry> sections;
  final HebrewFont hebrewFont;
  final ValueChanged<SectionEntry> onSelected;
  final bool showTranslation;
  final int? currentSectionIndex;
  final String? currentSubSectionId;
  final List<SectionGroupEntry> groups;
  final void Function(String groupId, bool hidden)? onToggleGroupHidden;
  final void Function(SectionGroupEntry parent, SectionGroupEntry child, bool hidden)? onToggleSubSectionHidden;
  final VoidCallback? onOpenOptionalPassages;

  @override
  State<SectionDrawer> createState() => _SectionDrawerState();
}

class _SectionDrawerState extends State<SectionDrawer> {
  bool _editing = false;
  final Set<String> _expandedGroups = {};

  @override
  void didUpdateWidget(SectionDrawer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_editing && (widget.groups.isEmpty || widget.onToggleGroupHidden == null)) {
      _editing = false;
    }
  }

  void _toggleExpanded(String groupId) {
    setState(() {
      if (!_expandedGroups.remove(groupId)) _expandedGroups.add(groupId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final padding = MediaQuery.paddingOf(context);
    final canEdit = widget.groups.isNotEmpty && widget.onToggleGroupHidden != null;
    final editing = _editing && canEdit;

    return Drawer(
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(left: Radius.circular(16)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Directionality(
            textDirection: TextDirection.ltr,
            child: Padding(
              padding: EdgeInsets.fromLTRB(16, padding.top + 4, 8, 2),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 32),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        editing ? 'Edit sections' : 'Sections',
                        style: theme.textTheme.titleSmall?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                    ),
                    if (canEdit)
                      TextButton(
                        key: const ValueKey('section-drawer-edit'),
                        style: TextButton.styleFrom(
                          minimumSize: const Size(0, 32),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        onPressed: () => setState(() => _editing = !_editing),
                        child: Text(editing ? 'Done' : 'Edit'),
                      ),
                  ],
                ),
              ),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: Directionality(
              textDirection: TextDirection.rtl,
              child: editing ? _buildEditList(theme, scheme, padding) : _buildSectionsList(theme, scheme, padding),
            ),
          ),
          if (!editing && widget.onOpenOptionalPassages != null) ...[
            const Divider(height: 1),
            Directionality(
              textDirection: TextDirection.ltr,
              child: Padding(
                padding: EdgeInsets.only(bottom: padding.bottom),
                child: ListTile(
                  key: const ValueKey('section-drawer-optional-passages'),
                  leading: const Icon(Icons.tune),
                  title: const Text('Hide / show sections'),
                  onTap: widget.onOpenOptionalPassages,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSectionsList(ThemeData theme, ColorScheme scheme, EdgeInsets padding) => ListView.builder(
        padding: EdgeInsets.only(
          top: 2,
          bottom: widget.onOpenOptionalPassages != null ? 8 : padding.bottom + 28,
        ),
        itemCount: widget.sections.length,
        itemBuilder: (context, index) {
          final entry = widget.sections[index];
          final selected = index == widget.currentSectionIndex;
          final hasChildren = entry.children.isNotEmpty;
          final expanded = hasChildren && _expandedGroups.contains(entry.groupId);
          final foreground = selected ? scheme.onSecondaryContainer : scheme.onSurfaceVariant;
          final labelStyle = widget.hebrewFont.labelStyle(
            theme.textTheme.bodyLarge!.copyWith(color: foreground, letterSpacing: 0),
          );
          final titleEn = entry.titleEn;
          final showSubtitle = widget.showTranslation && titleEn != null && titleEn.isNotEmpty;
          final subtitleStyle = theme.textTheme.bodySmall?.copyWith(
            color: selected ? scheme.onSecondaryContainer.withValues(alpha: 0.8) : scheme.onSurfaceVariant,
          );
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Material(
                  color: selected ? scheme.secondaryContainer : Colors.transparent,
                  shape: const StadiumBorder(),
                  clipBehavior: Clip.antiAlias,
                  child: Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: () => widget.onSelected(entry),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 52),
                            child: Padding(
                              padding: EdgeInsetsDirectional.only(
                                start: 16,
                                end: hasChildren ? 4 : 24,
                                top: 8,
                                bottom: 8,
                              ),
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
                      if (hasChildren)
                        IconButton(
                          key: ValueKey('section-expand-${entry.groupId}'),
                          tooltip: expanded ? 'Collapse submenu' : 'Expand submenu',
                          icon: Icon(expanded ? Icons.expand_less : Icons.expand_more, color: foreground),
                          onPressed: () => _toggleExpanded(entry.groupId),
                        ),
                    ],
                  ),
                ),
              ),
              if (expanded)
                for (final child in entry.children) _buildSubSectionRow(theme, scheme, child),
            ],
          );
        },
      );

  Widget _buildSubSectionRow(ThemeData theme, ColorScheme scheme, SectionEntry child) {
    final childSelected = widget.currentSubSectionId != null && widget.currentSubSectionId == child.groupId;
    final foreground = childSelected ? scheme.primary : scheme.onSurfaceVariant;
    final labelStyle = widget.hebrewFont.labelStyle(
      theme.textTheme.bodyMedium!.copyWith(
        color: foreground,
        fontWeight: childSelected ? FontWeight.w600 : FontWeight.normal,
        letterSpacing: 0,
      ),
    );
    final titleEn = child.titleEn;
    final showSubtitle = widget.showTranslation && titleEn != null && titleEn.isNotEmpty;
    final subtitleStyle = theme.textTheme.bodySmall?.copyWith(
      color: childSelected ? scheme.primary.withValues(alpha: 0.85) : scheme.onSurfaceVariant,
    );
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 28, end: 12),
      child: Material(
        color: childSelected ? scheme.secondaryContainer.withValues(alpha: 0.5) : Colors.transparent,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: ValueKey('section-sub-${child.groupId}'),
          onTap: () => widget.onSelected(child),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 42),
            child: Padding(
              padding: const EdgeInsetsDirectional.only(start: 14, end: 18, top: 6, bottom: 6),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    child.title,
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
  }

  Widget _buildEditList(ThemeData theme, ColorScheme scheme, EdgeInsets padding) {
    final onToggle = widget.onToggleGroupHidden!;
    final onToggleSub = widget.onToggleSubSectionHidden;
    return ListView.builder(
      padding: EdgeInsets.only(top: 8, bottom: padding.bottom + 28),
      itemCount: widget.groups.length,
      itemBuilder: (context, index) {
        final group = widget.groups[index];
        final hasChildren = group.children.isNotEmpty && onToggleSub != null;
        final expanded = hasChildren && _expandedGroups.contains(group.groupId);
        final foreground = group.hidden ? scheme.onSurfaceVariant.withValues(alpha: 0.55) : scheme.onSurface;
        final labelStyle = widget.hebrewFont.labelStyle(
          theme.textTheme.bodyLarge!.copyWith(color: foreground, letterSpacing: 0),
        );
        final titleEn = group.titleEn;
        final showSubtitle = widget.showTranslation && titleEn != null && titleEn.isNotEmpty;
        final subtitleStyle = theme.textTheme.bodySmall?.copyWith(
          color: group.hidden ? scheme.onSurfaceVariant.withValues(alpha: 0.55) : scheme.onSurfaceVariant,
        );
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              onTap: () => onToggle(group.groupId, !group.hidden),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 52),
                child: Padding(
                  padding: EdgeInsetsDirectional.only(start: hasChildren ? 4 : 16, end: 12, top: 6, bottom: 6),
                  child: Row(
                    children: [
                      if (hasChildren)
                        IconButton(
                          key: ValueKey('drawer-edit-expand-${group.groupId}'),
                          tooltip: expanded ? 'Collapse submenu' : 'Expand submenu',
                          icon: Icon(expanded ? Icons.expand_less : Icons.expand_more, color: foreground),
                          onPressed: () => _toggleExpanded(group.groupId),
                        ),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              group.title,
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
                      const SizedBox(width: 8),
                      Switch(
                        key: ValueKey('drawer-toggle-${group.groupId}'),
                        value: !group.hidden,
                        onChanged: (shown) => onToggle(group.groupId, !shown),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (expanded)
              for (final child in group.children) _buildEditSubRow(theme, scheme, group, child, onToggleSub),
          ],
        );
      },
    );
  }

  Widget _buildEditSubRow(
    ThemeData theme,
    ColorScheme scheme,
    SectionGroupEntry parent,
    SectionGroupEntry child,
    void Function(SectionGroupEntry parent, SectionGroupEntry child, bool hidden) onToggleSub,
  ) {
    final foreground = child.hidden ? scheme.onSurfaceVariant.withValues(alpha: 0.55) : scheme.onSurface;
    final labelStyle = widget.hebrewFont.labelStyle(
      theme.textTheme.bodyMedium!.copyWith(color: foreground, letterSpacing: 0),
    );
    final titleEn = child.titleEn;
    final showSubtitle = widget.showTranslation && titleEn != null && titleEn.isNotEmpty;
    final subtitleStyle = theme.textTheme.bodySmall?.copyWith(
      color: child.hidden ? scheme.onSurfaceVariant.withValues(alpha: 0.55) : scheme.onSurfaceVariant,
    );
    return InkWell(
      onTap: () => onToggleSub(parent, child, !child.hidden),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Padding(
          padding: const EdgeInsetsDirectional.only(start: 40, end: 12, top: 4, bottom: 4),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      child.title,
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
              const SizedBox(width: 8),
              Switch(
                key: ValueKey('drawer-toggle-${child.groupId}'),
                value: !child.hidden,
                onChanged: (shown) => onToggleSub(parent, child, !shown),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
