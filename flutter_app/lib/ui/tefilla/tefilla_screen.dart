import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:super_sliver_list/super_sliver_list.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../data/calendar/israel_mode.dart';
import '../../data/liturgy/liturgy_summary.dart';
import '../../data/liturgy/visible_tefilla.dart';
import '../../data/preferences/app_preferences.dart';
import '../../data/preferences/preferences_repository.dart';
import '../../data/providers.dart';
import '../../data/tefilla/tefilla.dart';
import '../../data/tefilla/tefilla_type.dart';
import '../components/hebrew_text.dart';
import '../navigation.dart';
import '../preferences/optional_passages_screen.dart';
import '../theme/hebrew_typeface.dart';
import 'fast_scroller.dart';
import 'pinch_zoom.dart';
import 'section_drawer.dart';
import 'tefilla_list_model.dart';
import 'tefilla_paragraph_view.dart';

class TefillaScreen extends ConsumerStatefulWidget {
  const TefillaScreen({super.key, required this.type});

  final TefillaType type;

  @override
  ConsumerState<TefillaScreen> createState() => _TefillaScreenState();
}

class _Anchor {
  const _Anchor(this.order, this.top);

  final int order;
  final double top;
}

class _TefillaScreenState extends ConsumerState<TefillaScreen> with WidgetsBindingObserver {
  static const Duration _pinchSettle = Duration(milliseconds: 600);

  final ScrollController _scrollController = ScrollController();
  final ListController _listController = ListController();
  final GlobalKey _viewportKey = GlobalKey();
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final MenuController _paragraphMenu = MenuController();
  final ValueNotifier<bool> _pinching = ValueNotifier(false);
  final ValueNotifier<ScrollSectionLabel?> _currentSectionLabel = ValueNotifier(null);
  late final ValueNotifier<double> _textSize;
  late final PinchLockScrollPhysics _physics = PinchLockScrollPhysics(locked: _pinching);
  final Map<int, BuildContext> _registry = {};
  final Set<int> _revealed = {};
  final Set<TefillaParagraph> _expandedInstructions = Set<TefillaParagraph>.identity();
  final Set<String> _expandedHiddenGroups = {};

  TefillaListModel? _model;
  Object? _layoutSignature;
  int? _menuTarget;
  _Anchor? _lastObservedAnchor;
  int? _currentSectionIndex;
  String? _currentSubSectionId;
  TefillaType? _restoredForType;
  double _pinchStartSize = AppPreferences.defaultTextSize;
  _Anchor? _pinchAnchor;
  double _pinchScale = 1;
  bool _pinchCorrectionPending = false;
  bool _postFrameAnchorPending = false;
  DateTime _pinchEndedAt = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final preferences = ref.read(preferencesProvider);
    _textSize = ValueNotifier(preferences.textSize);
    _syncWakelock(preferences.keepScreenOn);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      _persistCurrentPlace(refreshActive: true);
    }
  }

  void _persistCurrentPlace({required bool refreshActive}) {
    if (!mounted) return;
    final anchor = _captureAnchor() ?? _lastObservedAnchor;
    if (anchor != null) {
      _lastObservedAnchor = anchor;
      try {
        ref.read(tefillaScrollMemoryProvider.notifier).save(widget.type, anchor.order, top: anchor.top);
      } catch (_) {}
    }
    if (refreshActive) {
      try {
        final now = ref.read(clockProvider)();
        unawaited(ref.read(preferencesRepositoryProvider).setActiveTefilla(widget.type, now));
      } catch (_) {}
    }
  }

  void _onPopped() {
    _persistCurrentPlace(refreshActive: false);
    try {
      final repository = ref.read(preferencesRepositoryProvider);
      final now = ref.read(clockProvider)();
      if (repository.readActiveTefilla(now) == widget.type) {
        unawaited(repository.setActiveTefilla(null, now));
      }
    } catch (_) {}
  }

  @override
  void didUpdateWidget(TefillaScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.type != widget.type) {
      final anchor = _lastObservedAnchor;
      if (anchor != null) {
        ref.read(tefillaScrollMemoryProvider.notifier).save(oldWidget.type, anchor.order, top: anchor.top);
      }
      _revealed.clear();
      _expandedInstructions.clear();
      _expandedHiddenGroups.clear();
      _layoutSignature = null;
      _lastObservedAnchor = null;
      _currentSectionIndex = null;
      _currentSubSectionId = null;
      _restoredForType = null;
      if (ref.read(tefillaScrollMemoryProvider.notifier).positionFor(widget.type) == null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _scrollController.hasClients) _scrollController.jumpTo(0);
        });
      }
    }
  }

  @override
  void deactivate() {
    final anchor = _lastObservedAnchor;
    if (anchor != null) {
      try {
        ref.read(tefillaScrollMemoryProvider.notifier).save(widget.type, anchor.order, top: anchor.top);
      } catch (_) {}
    }
    super.deactivate();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _disableWakelock();
    _scrollController.dispose();
    _listController.dispose();
    _pinching.dispose();
    _currentSectionLabel.dispose();
    _textSize.dispose();
    super.dispose();
  }

  Future<void> _syncWakelock(bool enable) async {
    try {
      await WakelockPlus.toggle(enable: enable);
    } catch (_) {}
  }

  Future<void> _disableWakelock() async {
    try {
      await WakelockPlus.disable();
    } catch (_) {}
  }

  RenderBox? get _viewportBox {
    final box = _viewportKey.currentContext?.findRenderObject();
    return box is RenderBox && box.attached && box.hasSize ? box : null;
  }

  double? _topOf(int order) {
    final context = _registry[order];
    final viewport = _viewportBox;
    if (context == null || viewport == null || !context.mounted) return null;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero, ancestor: viewport).dy;
  }

  _Anchor? _captureAnchor() {
    _Anchor? best;
    for (final order in _registry.keys) {
      final top = _topOf(order);
      if (top == null) continue;
      final box = _registry[order]!.findRenderObject()! as RenderBox;
      if (top + box.size.height <= 0) continue;
      if (best == null || top < best.top) best = _Anchor(order, top);
    }
    return best;
  }

  int? _sectionIndexForOrder(TefillaListModel model, int order) {
    if (model.sections.isEmpty) return null;
    var current = 0;
    for (var i = 0; i < model.sections.length; i++) {
      final sectionOrder = model.items[model.sections[i].itemIndex].order;
      if (sectionOrder <= order) {
        current = i;
      } else {
        break;
      }
    }
    return current;
  }

  SectionEntry? _subSectionForOrder(TefillaListModel model, int? sectionIndex, int order) {
    if (sectionIndex == null || sectionIndex < 0 || sectionIndex >= model.sections.length) return null;
    final children = model.sections[sectionIndex].children;
    if (children.isEmpty) return null;
    SectionEntry? current;
    for (final child in children) {
      final childOrder = model.items[child.itemIndex].order;
      if (childOrder <= order) {
        current = child;
      } else {
        break;
      }
    }
    return current;
  }

  String? _subSectionIdForOrder(TefillaListModel model, int? sectionIndex, int order) =>
      _subSectionForOrder(model, sectionIndex, order)?.groupId;

  ScrollSectionLabel? _sectionLabelForOrder(TefillaListModel model, int order) {
    final index = _sectionIndexForOrder(model, order);
    if (index == null || index < 0 || index >= model.sections.length) return null;
    final group = model.sections[index];
    final sub = _subSectionForOrder(model, index, order);
    return ScrollSectionLabel(
      groupTitle: group.title,
      subTitle: sub != null && sub.title != group.title ? sub.title : null,
    );
  }

  void _syncLiveSectionLabel(TefillaListModel model, int order) {
    final next = _sectionLabelForOrder(model, order);
    if (next != _currentSectionLabel.value) {
      _currentSectionLabel.value = next;
    }
  }

  void _onScrubFraction(double fraction) {
    final model = _model;
    if (model == null || model.items.isEmpty || !_listController.isAttached || !_scrollController.hasClients) return;
    final targetIndex = (fraction * (model.items.length - 1)).round().clamp(0, model.items.length - 1);
    final order = model.items[targetIndex].order;
    _listController.jumpToItem(index: targetIndex, scrollController: _scrollController, alignment: 0);
    _lastObservedAnchor = _Anchor(order, 0);
    _syncLiveSectionLabel(model, order);
  }

  void _handleScrollNotification(ScrollNotification notification, TefillaListModel model) {
    if (notification is! ScrollUpdateNotification && notification is! ScrollEndNotification) return;
    final saveOnEnd = notification is ScrollEndNotification;
    void captureAndUpdate() {
      if (!mounted) return;
      final anchor = _captureAnchor();
      if (anchor == null) return;
      _lastObservedAnchor = anchor;
      _syncLiveSectionLabel(model, anchor.order);
      if (saveOnEnd) {
        ref.read(tefillaScrollMemoryProvider.notifier).save(widget.type, anchor.order, top: anchor.top);
      }
    }

    if (SchedulerBinding.instance.schedulerPhase == SchedulerPhase.persistentCallbacks) {
      if (_postFrameAnchorPending && !saveOnEnd) return;
      _postFrameAnchorPending = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _postFrameAnchorPending = false;
        captureAndUpdate();
      });
      return;
    }
    captureAndUpdate();
  }
  void _onScrubEnd() {
    if (SchedulerBinding.instance.schedulerPhase == SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _onScrubEnd();
      });
      return;
    }
    final anchor = _captureAnchor() ?? _lastObservedAnchor;
    if (anchor == null) return;
    _lastObservedAnchor = anchor;
    ref.read(tefillaScrollMemoryProvider.notifier).save(widget.type, anchor.order, top: anchor.top);
    final model = _model;
    if (model != null) _syncLiveSectionLabel(model, anchor.order);
  }

  void _updateCurrentSection() {
    final model = _model;
    if (model == null || model.sections.isEmpty) return;
    final anchor = _captureAnchor();
    final order = anchor?.order ?? _lastObservedAnchor?.order ?? model.items.first.order;
    _syncLiveSectionLabel(model, order);
    final next = _sectionIndexForOrder(model, order);
    final nextSub = _subSectionIdForOrder(model, next, order);
    if (next != _currentSectionIndex || nextSub != _currentSubSectionId) {
      setState(() {
        _currentSectionIndex = next;
        _currentSubSectionId = nextSub;
      });
    }
  }

  void _restoreAnchor(_Anchor anchor, {double scale = 1, int attempts = 4, VoidCallback? onDone}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      void finish() => onDone?.call();
      final model = _model;
      if (!mounted || !_scrollController.hasClients || model == null || model.items.isEmpty) return finish();
      final index = model.indexAtOrAfter(anchor.order);
      final target = model.items[index];
      final clampedTop = anchor.top > 0 ? 0.0 : anchor.top;
      var desired = target.order == anchor.order ? clampedTop * scale : 0.0;
      final top = _topOf(target.order);
      var nextAnchor = anchor;
      if (top == null) {
        if (_listController.isAttached) {
          _listController.jumpToItem(index: index, scrollController: _scrollController, alignment: 0);
        }
        nextAnchor = target.order == anchor.order ? anchor : _Anchor(target.order, 0);
      } else {
        final box = _registry[target.order]?.findRenderObject();
        final itemHeight = box is RenderBox && box.hasSize ? box.size.height : 0.0;
        if (desired < 0 && itemHeight > 0 && desired + itemHeight <= 0) {
          desired = 0.0;
          nextAnchor = _Anchor(target.order, 0);
        }
        final delta = top - desired;
        if (delta.abs() < 0.5) return finish();
        final position = _scrollController.position;
        position.jumpTo((position.pixels + delta).clamp(position.minScrollExtent, position.maxScrollExtent));
      }
      if (attempts <= 0) return finish();
      WidgetsBinding.instance.ensureVisualUpdate();
      _restoreAnchor(
        nextAnchor,
        scale: nextAnchor.top == 0 ? 1 : scale,
        attempts: attempts - 1,
        onDone: onDone,
      );
    });
  }

  void _onPinchStart() {
    _paragraphMenu.close();
    _pinching.value = true;
    _pinchStartSize = _textSize.value;
    _pinchScale = 1;
    _pinchAnchor = _captureAnchor();
  }

  void _onPinchUpdate(double scale) {
    final size = PreferencesRepository.clampTextSize(_pinchStartSize * scale);
    if ((size - _textSize.value).abs() < 0.05) return;
    _textSize.value = size;
    _pinchScale = size / _pinchStartSize;
    final anchor = _pinchAnchor;
    if (anchor == null || _pinchCorrectionPending) return;
    _pinchCorrectionPending = true;
    _restoreAnchor(anchor, scale: _pinchScale, attempts: 0, onDone: () => _pinchCorrectionPending = false);
  }

  void _onPinchEnd() {
    _pinching.value = false;
    _pinchEndedAt = DateTime.now();
    final anchor = _pinchAnchor;
    if (anchor != null) _restoreAnchor(anchor, scale: _pinchScale, attempts: 2);
    _pinchAnchor = null;
    final size = _textSize.value;
    if (size != ref.read(preferencesProvider).textSize) {
      ref.read(preferencesProvider.notifier).setTextSize(size);
    }
  }

  bool get _pinchedRecently => _pinching.value || DateTime.now().difference(_pinchEndedAt) < _pinchSettle;

  void _openParagraphMenu(int order, Offset globalPosition) {
    if (_pinchedRecently) return;
    final viewport = _viewportBox;
    if (viewport == null) return;
    setState(() => _menuTarget = order);
    _paragraphMenu.open(position: viewport.globalToLocal(globalPosition));
  }

  void _toggleReveal(int order) {
    setState(() {
      if (!_revealed.remove(order)) _revealed.add(order);
    });
  }

  void _toggleInstruction(TefillaParagraph paragraph) {
    setState(() {
      if (!_expandedInstructions.remove(paragraph)) _expandedInstructions.add(paragraph);
    });
  }

  void _toggleExpandedHiddenGroup(String groupId) {
    setState(() {
      if (!_expandedHiddenGroups.remove(groupId)) _expandedHiddenGroups.add(groupId);
    });
  }

  void _jumpToSection(SectionEntry entry) {
    _scaffoldKey.currentState?.closeEndDrawer();
    if (!_listController.isAttached || !_scrollController.hasClients) return;
    _listController.jumpToItem(index: entry.itemIndex, scrollController: _scrollController, alignment: 0);
    final model = _model;
    if (model != null && entry.itemIndex < model.items.length) {
      final order = model.items[entry.itemIndex].order;
      _lastObservedAnchor = _Anchor(order, 0);
      ref.read(tefillaScrollMemoryProvider.notifier).save(widget.type, order, top: 0);
      final sectionIndex = _sectionIndexForOrder(model, order);
      final subSectionId = _subSectionIdForOrder(model, sectionIndex, order);
      _syncLiveSectionLabel(model, order);
      if (sectionIndex != _currentSectionIndex || subSectionId != _currentSubSectionId) {
        setState(() {
          _currentSectionIndex = sectionIndex;
          _currentSubSectionId = subSectionId;
        });
      }
      _restoreAnchor(_Anchor(order, 0), attempts: 3);
    }
  }

  void _openOptionalPassages() {
    _scaffoldKey.currentState?.closeEndDrawer();
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const OptionalPassagesScreen()),
    );
  }

  void _showLiturgyInfo() {
    final parentContext = context;
    showModalBottomSheet<void>(
      context: parentContext,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => _TodaysLiturgySheet(
        onOpenPreferences: () => openPreferences(parentContext),
      ),
    );
  }

  TefillaListModel _modelFor(VisibleTefilla visible, AppPreferences preferences) {
    final current = _model;
    if (current != null &&
        current.isFor(
          visible,
          preferences.showInstructions,
          hiddenGroups: preferences.hiddenSections,
          showHiddenStubs: preferences.showHiddenSectionStubs,
          expandedHiddenGroups: _expandedHiddenGroups,
        )) {
      return current;
    }
    if (current != null && !identical(current.visible.tefilla, visible.tefilla)) {
      _revealed.clear();
      _expandedInstructions.clear();
      _expandedHiddenGroups.clear();
    }
    return _model = TefillaListModel.build(
      visible,
      showInstructions: preferences.showInstructions,
      hiddenGroups: preferences.hiddenSections,
      showHiddenStubs: preferences.showHiddenSectionStubs,
      expandedHiddenGroups: _expandedHiddenGroups,
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(preferencesProvider.select((preferences) => preferences.textSize), (_, next) {
      if (!_pinching.value) _textSize.value = next;
    });
    ref.listen(preferencesProvider.select((preferences) => preferences.keepScreenOn), (_, next) {
      _syncWakelock(next);
    });
    final preferences = ref.watch(preferencesProvider);
    final async = ref.watch(visibleTefillaProvider(widget.type));
    final visible = async.value;
    final model = visible == null ? null : _modelFor(visible, preferences);

    if (model != null) {
      if (_restoredForType != widget.type) {
        _restoredForType = widget.type;
        final saved = ref.read(tefillaScrollMemoryProvider.notifier).positionFor(widget.type);
        if (saved != null) {
          final anchor = _Anchor(saved.order, saved.top);
          _lastObservedAnchor = anchor;
          _restoreAnchor(anchor, attempts: 6);
        }
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          final currentModel = _model;
          if (currentModel == null || currentModel.items.isEmpty) return;
          final order = _captureAnchor()?.order ?? _lastObservedAnchor?.order ?? currentModel.items.first.order;
          _syncLiveSectionLabel(currentModel, order);
        });
      }
      final signature = (
        model,
        preferences.showTranslation,
        preferences.showInstructionsInEnglish,
        preferences.translationLayout,
        preferences.hebrewFont,
        preferences.showAmidahCompass,
      );
      final previous = _layoutSignature;
      _layoutSignature = signature;
      if (previous != null && previous != signature) {
        final anchor = _captureAnchor();
        if (anchor != null) _restoreAnchor(anchor);
      }
    }

    final Widget body;
    if (model != null) {
      body = _buildList(model, preferences);
    } else if (async.hasError) {
      body = _ErrorView(onRetry: () {
        ref.invalidate(tefillaProvider(widget.type));
        ref.invalidate(visibleTefillaProvider(widget.type));
      });
    } else {
      body = const Center(child: CircularProgressIndicator());
    }

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _onPopped();
      },
      child: Scaffold(
        key: _scaffoldKey,
        endDrawer: model == null
            ? null
            : SectionDrawer(
                sections: model.sections,
                hebrewFont: preferences.hebrewFont,
                showTranslation: preferences.showTranslation,
                currentSectionIndex: _currentSectionIndex,
                currentSubSectionId: _currentSubSectionId,
                onSelected: _jumpToSection,
                groups: model.groups,
                onToggleGroupHidden: (groupId, hidden) {
                  if (!hidden) {
                    _expandedHiddenGroups.remove(groupId);
                    _expandedHiddenGroups.removeWhere((id) => id.startsWith('$groupId::'));
                  }
                  ref.read(preferencesProvider.notifier).setSectionHidden(groupId, hidden);
                },
                onToggleSubSectionHidden: (parent, child, hidden) {
                  if (!hidden) {
                    _expandedHiddenGroups.remove(parent.groupId);
                    _expandedHiddenGroups.remove(child.groupId);
                  }
                  ref.read(preferencesProvider.notifier).setSubSectionHidden(
                        parentGroupId: parent.groupId,
                        subSectionId: child.groupId,
                        allSubSectionIds: [for (final item in parent.children) item.groupId],
                        hidden: hidden,
                      );
                },
                onOpenOptionalPassages: _openOptionalPassages,
              ),
        onEndDrawerChanged: (isOpen) {
          if (isOpen) _updateCurrentSection();
        },
        appBar: AppBar(
          title: ValueListenableBuilder<ScrollSectionLabel?>(
            valueListenable: _currentSectionLabel,
            builder: (context, label, _) {
              if (label == null) return Text(widget.type.englishName);
              final theme = Theme.of(context);
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(widget.type.englishName),
                  Text(
                    label.combined,
                    key: const ValueKey('tefilla-current-section'),
                    textDirection: TextDirection.rtl,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: preferences.hebrewFont.labelStyle(
                      theme.textTheme.bodySmall!.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        letterSpacing: 0,
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
          actions: [
            IconButton(
              key: const ValueKey('tefilla-sections-button'),
              tooltip: 'Open sections list',
              icon: const Icon(Icons.toc),
              onPressed: model == null
                  ? null
                  : () {
                      _updateCurrentSection();
                      _scaffoldKey.currentState?.openEndDrawer();
                    },
            ),
            _OverflowMenu(
              hasTranslation: visible?.hasTranslation ?? false,
              showTranslation: preferences.showTranslation,
              showInstructions: preferences.showInstructions,
              todaysPrayerLabel: preferences.nusach.todaysPrayerLabel,
              onToggleTranslation: () =>
                  ref.read(preferencesProvider.notifier).setShowTranslation(!preferences.showTranslation),
              onToggleInstructions: () =>
                  ref.read(preferencesProvider.notifier).setShowInstructions(!preferences.showInstructions),
              onShowLiturgyInfo: _showLiturgyInfo,
              onOpenOptionalPassages: _openOptionalPassages,
            ),
          ],
        ),
        body: body,
      ),
    );
  }

  Widget _buildList(TefillaListModel model, AppPreferences preferences) {
    final target = _menuTarget;
    final targetRevealed = target != null && _revealed.contains(target);
    return MenuAnchor(
      controller: _paragraphMenu,
      onClose: () => _menuTarget = null,
      menuChildren: [
        if (target != null)
          MenuItemButton(
            onPressed: () => _toggleReveal(target),
            child: Text(
              preferences.showInstructions
                  ? (targetRevealed ? 'Hide hidden instructions' : 'Show hidden instructions')
                  : (targetRevealed ? 'Hide instructions' : 'Show instructions'),
            ),
          ),
      ],
      child: PinchZoomListener(
        onStart: _onPinchStart,
        onUpdate: _onPinchUpdate,
        onEnd: _onPinchEnd,
        child: SizedBox.expand(
          key: _viewportKey,
          child: TefillaFastScroller(
            scrollController: _scrollController,
            sectionLabel: _currentSectionLabel,
            hebrewFont: preferences.hebrewFont,
            onScrubFraction: _onScrubFraction,
            onScrubEnd: _onScrubEnd,
            child: NotificationListener<ScrollNotification>(
              onNotification: (notification) {
                _handleScrollNotification(notification, model);
                return false;
              },
              child: SuperListView.builder(
                controller: _scrollController,
                listController: _listController,
                physics: _physics,
                padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom + 24),
                itemCount: model.items.length,
                findChildIndexCallback: (key) => key is ValueKey<int> ? model.indexOfOrder(key.value) : null,
                itemBuilder: (context, index) => _buildItem(model.items[index], preferences),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _sized(Widget Function(double size) builder) => ValueListenableBuilder<double>(
        valueListenable: _textSize,
        builder: (context, size, _) => builder(size),
      );

  Widget _buildItem(TefillaListItem item, AppPreferences preferences) {
    final child = switch (item) {
      SectionHeaderItem(:final section, :final collapsibleGroupId, :final isGroupStart, :final groupBannerTitle) => _sized(
          (size) => TefillaSectionHeader(
            section: section,
            textSize: size,
            hebrewFont: preferences.hebrewFont,
            showCompass: preferences.showAmidahCompass,
            isGroupStart: isGroupStart,
            groupBannerTitle: groupBannerTitle,
            collapseKey: collapsibleGroupId == null ? null : ValueKey('collapse-hidden-$collapsibleGroupId'),
            onCollapse: collapsibleGroupId == null ? null : () => _toggleExpandedHiddenGroup(collapsibleGroupId),
          ),
        ),
      OrphanInstructionsItem(:final paragraphs) => _sized(
          (size) => TefillaInstructionParagraphs(
            paragraphs: paragraphs,
            textSize: size,
            showTranslation: preferences.showTranslation,
            showInstructionsInEnglish: preferences.showInstructionsInEnglish,
            layout: preferences.translationLayout,
            hebrewFont: preferences.hebrewFont,
            expandedInstructions: _expandedInstructions,
            onToggleInstruction: _toggleInstruction,
          ),
        ),
      ParagraphItem(:final paragraph) => _buildParagraph(item.order, paragraph, preferences),
      FooterItem(:final text) => TefillaSourceFooter(text: text),
      HiddenGroupStubItem(:final groupId, :final title, :final titleEn) => _sized(
          (size) => HiddenGroupStubBar(
            key: ValueKey('hidden-stub-$groupId'),
            groupId: groupId,
            title: title,
            titleEn: titleEn,
            textSize: size,
            hebrewFont: preferences.hebrewFont,
            showTranslation: preferences.showTranslation,
            onExpand: () => _toggleExpandedHiddenGroup(groupId),
          ),
        ),
      ExpandedHiddenBannerItem(:final groupId, :final title, :final titleEn) => _sized(
          (size) => ExpandedHiddenGroupBar(
            key: ValueKey('collapse-hidden-$groupId'),
            groupId: groupId,
            title: title,
            titleEn: titleEn,
            textSize: size,
            hebrewFont: preferences.hebrewFont,
            showTranslation: preferences.showTranslation,
            onCollapse: () => _toggleExpandedHiddenGroup(groupId),
          ),
        ),
    };
    return _RegisteredItem(
      key: ValueKey<int>(item.order),
      order: item.order,
      registry: _registry,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: SizedBox(width: double.infinity, child: child),
        ),
      ),
    );
  }

  Widget _buildParagraph(int order, VisibleParagraph paragraph, AppPreferences preferences) {
    final canPeek = preferences.showInstructions
        ? paragraph.hasHiddenInstructions
        : paragraph.hasInstructions;
    final revealed = _revealed.contains(order);
    final view = _sized(
      (size) => TefillaParagraphView(
        paragraph: paragraph,
        textSize: size,
        showTranslation: preferences.showTranslation,
        showInstructionsInEnglish: preferences.showInstructionsInEnglish,
        layout: preferences.translationLayout,
        hebrewFont: preferences.hebrewFont,
        showInstructions: preferences.showInstructions || revealed,
        showHiddenInstructions: revealed,
        expandedInstructions: _expandedInstructions,
        onToggleInstruction: _toggleInstruction,
      ),
    );
    if (!canPeek) return view;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onLongPressStart: (details) => _openParagraphMenu(order, details.globalPosition),
      child: view,
    );
  }
}

class _RegisteredItem extends StatefulWidget {
  const _RegisteredItem({super.key, required this.order, required this.registry, required this.child});

  final int order;
  final Map<int, BuildContext> registry;
  final Widget child;

  @override
  State<_RegisteredItem> createState() => _RegisteredItemState();
}

class _RegisteredItemState extends State<_RegisteredItem> {
  @override
  void initState() {
    super.initState();
    widget.registry[widget.order] = context;
  }

  @override
  void didUpdateWidget(_RegisteredItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.order != widget.order) {
      if (identical(oldWidget.registry[oldWidget.order], context)) oldWidget.registry.remove(oldWidget.order);
      widget.registry[widget.order] = context;
    }
  }

  @override
  void activate() {
    super.activate();
    widget.registry[widget.order] = context;
  }

  @override
  void deactivate() {
    if (identical(widget.registry[widget.order], context)) widget.registry.remove(widget.order);
    super.deactivate();
  }

  @override
  void dispose() {
    if (identical(widget.registry[widget.order], context)) widget.registry.remove(widget.order);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _OverflowMenu extends StatelessWidget {
  const _OverflowMenu({
    required this.hasTranslation,
    required this.showTranslation,
    required this.showInstructions,
    required this.todaysPrayerLabel,
    required this.onToggleTranslation,
    required this.onToggleInstructions,
    required this.onShowLiturgyInfo,
    required this.onOpenOptionalPassages,
  });

  final bool hasTranslation;
  final bool showTranslation;
  final bool showInstructions;
  final String todaysPrayerLabel;
  final VoidCallback onToggleTranslation;
  final VoidCallback onToggleInstructions;
  final VoidCallback onShowLiturgyInfo;
  final VoidCallback onOpenOptionalPassages;

  @override
  Widget build(BuildContext context) => MenuAnchor(
        menuChildren: [
          if (hasTranslation)
            MenuItemButton(
              onPressed: onToggleTranslation,
              child: Text(showTranslation ? 'Hide translation' : 'Show translation'),
            ),
          MenuItemButton(
            onPressed: onToggleInstructions,
            child: Text(showInstructions ? 'Hide instructions' : 'Show instructions'),
          ),
          MenuItemButton(
            onPressed: onShowLiturgyInfo,
            child: Text(todaysPrayerLabel),
          ),
          MenuItemButton(
            key: const ValueKey('menu-optional-passages'),
            onPressed: onOpenOptionalPassages,
            child: const Text('Hide / show sections'),
          ),
        ],
        builder: (context, controller, _) => IconButton(
          tooltip: 'Settings menu',
          icon: const Icon(Icons.more_vert),
          onPressed: () => controller.isOpen ? controller.close() : controller.open(),
        ),
      );
}

class _TodaysLiturgySheet extends ConsumerWidget {
  const _TodaysLiturgySheet({required this.onOpenPreferences});

  final VoidCallback onOpenPreferences;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final preferences = ref.watch(preferencesProvider);
    final day = ref.watch(liturgicalDayProvider).value;
    final shacharitRuling = ref.watch(rulingProvider(TefillaType.shacharit)).value;
    final minchaRuling = ref.watch(rulingProvider(TefillaType.mincha)).value;
    final badges = day == null ? const <String>[] : liturgicalBadges(day, shacharitRuling, minchaRuling);
    final locationMode = day == null
        ? preferences.israelMode.displayName
        : preferences.israelMode == IsraelMode.auto
            ? '${preferences.israelMode.displayName} (${day.inIsrael ? 'Israel' : 'Diaspora'})'
            : preferences.israelMode.displayName;
    final bottomPadding = MediaQuery.paddingOf(context).bottom;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(24, 0, 24, 24 + bottomPadding),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(preferences.nusach.todaysPrayerLabel, style: theme.textTheme.titleLarge),
            if (day != null) ...[
              const SizedBox(height: 12),
              HebrewText(day.hebrewDate, style: theme.textTheme.titleMedium),
              const SizedBox(height: 2),
              Text(
                day.parsha.isEmpty ? day.englishDate : '${day.englishDate} · Parashat ${day.parsha}',
                style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ],
            const SizedBox(height: 16),
            _LiturgySummaryRow(label: 'Nusach', value: preferences.nusach.displayName),
            const SizedBox(height: 8),
            _LiturgySummaryRow(label: preferences.nusach.prayerLocationLabel, value: locationMode),
            const SizedBox(height: 8),
            _LiturgySummaryRow(label: 'Smart insertions', value: preferences.smartInsertions ? 'On' : 'Off'),
            if (day != null) ...[
              const SizedBox(height: 16),
              if (badges.isNotEmpty)
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final badge in badges)
                      Chip(
                        label: Text(badge),
                        visualDensity: VisualDensity.compact,
                      ),
                  ],
                )
              else if (preferences.smartInsertions)
                Text(
                  'Regular weekday',
                  style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                ),
            ],
            const SizedBox(height: 20),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: FilledButton.tonalIcon(
                onPressed: () {
                  Navigator.of(context).pop();
                  onOpenPreferences();
                },
                icon: const Icon(Icons.tune),
                label: const Text('Settings'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LiturgySummaryRow extends StatelessWidget {
  const _LiturgySummaryRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ),
        Text(value, style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500)),
      ],
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline, size: 48, color: Theme.of(context).colorScheme.error),
              const SizedBox(height: 16),
              const Text('Could not load tefilla', textAlign: TextAlign.center),
              const SizedBox(height: 8),
              TextButton(onPressed: onRetry, child: const Text('Retry')),
            ],
          ),
        ),
      );
}
