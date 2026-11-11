import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:super_sliver_list/super_sliver_list.dart';

import '../../data/liturgy/visible_tefilla.dart';
import '../../data/preferences/app_preferences.dart';
import '../../data/preferences/preferences_repository.dart';
import '../../data/providers.dart';
import '../../data/tefilla/tefilla_type.dart';
import '../components/app_drawer.dart';
import '../components/book_glyph.dart';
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

class _TefillaScreenState extends ConsumerState<TefillaScreen> {
  static const Duration _pinchSettle = Duration(milliseconds: 600);

  final ScrollController _scrollController = ScrollController();
  final ListController _listController = ListController();
  final GlobalKey _viewportKey = GlobalKey();
  final GlobalKey<ScaffoldState> _sectionsScaffoldKey = GlobalKey<ScaffoldState>();
  final MenuController _paragraphMenu = MenuController();
  final ValueNotifier<bool> _pinching = ValueNotifier(false);
  late final ValueNotifier<double> _textSize;
  late final PinchLockScrollPhysics _physics = PinchLockScrollPhysics(locked: _pinching);
  final Map<int, BuildContext> _registry = {};
  final Set<int> _revealed = {};

  TefillaListModel? _model;
  Object? _layoutSignature;
  int? _menuTarget;
  double _pinchStartSize = AppPreferences.defaultTextSize;
  _Anchor? _pinchAnchor;
  double _pinchScale = 1;
  bool _pinchCorrectionPending = false;
  DateTime _pinchEndedAt = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  void initState() {
    super.initState();
    _textSize = ValueNotifier(ref.read(preferencesProvider).textSize);
  }

  @override
  void didUpdateWidget(TefillaScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.type != widget.type) {
      _revealed.clear();
      _layoutSignature = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _scrollController.hasClients) _scrollController.jumpTo(0);
      });
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _listController.dispose();
    _pinching.dispose();
    _textSize.dispose();
    super.dispose();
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

  void _restoreAnchor(_Anchor anchor, {double scale = 1, int attempts = 4, VoidCallback? onDone}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      void finish() => onDone?.call();
      final model = _model;
      if (!mounted || !_scrollController.hasClients || model == null || model.items.isEmpty) return finish();
      final index = model.indexAtOrAfter(anchor.order);
      final target = model.items[index];
      final desired = target.order == anchor.order ? anchor.top * scale : 0.0;
      final top = _topOf(target.order);
      if (top == null) {
        if (_listController.isAttached) {
          _listController.jumpToItem(index: index, scrollController: _scrollController, alignment: 0);
        }
      } else {
        final delta = top - desired;
        if (delta.abs() < 0.5) return finish();
        final position = _scrollController.position;
        position.jumpTo((position.pixels + delta).clamp(position.minScrollExtent, position.maxScrollExtent));
      }
      if (attempts <= 0) return finish();
      WidgetsBinding.instance.ensureVisualUpdate();
      _restoreAnchor(anchor, scale: scale, attempts: attempts - 1, onDone: onDone);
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

  void _jumpToSection(SectionEntry entry) {
    _sectionsScaffoldKey.currentState?.closeEndDrawer();
    if (!_listController.isAttached || !_scrollController.hasClients) return;
    _listController.jumpToItem(index: entry.itemIndex, scrollController: _scrollController, alignment: 0);
    final model = _model;
    if (model != null && entry.itemIndex < model.items.length) {
      _restoreAnchor(_Anchor(model.items[entry.itemIndex].order, 0), attempts: 3);
    }
  }

  TefillaListModel _modelFor(VisibleTefilla visible, bool showInstructions) {
    final current = _model;
    if (current != null && current.isFor(visible, showInstructions)) return current;
    if (current != null && !identical(current.visible.tefilla, visible.tefilla)) _revealed.clear();
    return _model = TefillaListModel.build(visible, showInstructions: showInstructions);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(preferencesProvider.select((preferences) => preferences.textSize), (_, next) {
      if (!_pinching.value) _textSize.value = next;
    });
    final preferences = ref.watch(preferencesProvider);
    final async = ref.watch(visibleTefillaProvider(widget.type));
    final visible = async.value;
    final model = visible == null ? null : _modelFor(visible, preferences.showInstructions);

    if (model != null) {
      final signature = (model, preferences.showTranslation, preferences.translationLayout, preferences.hebrewFont);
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

    return Scaffold(
      drawer: const AppDrawer(),
      appBar: AppBar(
        leading: const DrawerMenuButton(),
        title: Text(widget.type.englishName),
        actions: [
          _OverflowMenu(
            hasTranslation: visible?.hasTranslation ?? false,
            showTranslation: preferences.showTranslation,
            showInstructions: preferences.showInstructions,
            onToggleTranslation: () =>
                ref.read(preferencesProvider.notifier).setShowTranslation(!preferences.showTranslation),
            onToggleInstructions: () =>
                ref.read(preferencesProvider.notifier).setShowInstructions(!preferences.showInstructions),
          ),
          IconButton(
            tooltip: 'Open sections list',
            icon: const Icon(Icons.format_list_bulleted),
            onPressed: model == null ? null : () => _sectionsScaffoldKey.currentState?.openEndDrawer(),
          ),
        ],
      ),
      body: Scaffold(
        key: _sectionsScaffoldKey,
        endDrawer: model == null ? null : SectionDrawer(
                sections: model.sections,
                hebrewFont: preferences.hebrewFont,
                onSelected: _jumpToSection,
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
            child: Text(targetRevealed ? 'Hide instructions' : 'Show instructions'),
          ),
      ],
      child: PinchZoomListener(
        onStart: _onPinchStart,
        onUpdate: _onPinchUpdate,
        onEnd: _onPinchEnd,
        child: SizedBox.expand(
          key: _viewportKey,
          child: SuperListView.builder(
            controller: _scrollController,
            listController: _listController,
            physics: _physics,
            itemCount: model.items.length,
            findChildIndexCallback: (key) => key is ValueKey<int> ? model.indexOfOrder(key.value) : null,
            itemBuilder: (context, index) => _buildItem(model.items[index], preferences),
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
      SectionHeaderItem(:final section) => _sized((size) => TefillaSectionHeader(section: section, textSize: size, hebrewFont: preferences.hebrewFont)),
      OrphanInstructionsItem(:final paragraphs) => _sized(
          (size) => TefillaInstructionParagraphs(
            paragraphs: paragraphs,
            textSize: size,
            showTranslation: preferences.showTranslation,
            layout: preferences.translationLayout,
            hebrewFont: preferences.hebrewFont,
          ),
        ),
      ParagraphItem(:final paragraph) => _buildParagraph(item.order, paragraph, preferences),
      FooterItem(:final text) => TefillaSourceFooter(text: text),
    };
    return _RegisteredItem(key: ValueKey<int>(item.order), order: item.order, registry: _registry, child: child);
  }

  Widget _buildParagraph(int order, VisibleParagraph paragraph, AppPreferences preferences) {
    final revealed = preferences.showInstructions || _revealed.contains(order);
    final view = _sized(
      (size) => TefillaParagraphView(
        paragraph: paragraph,
        textSize: size,
        showTranslation: preferences.showTranslation,
        layout: preferences.translationLayout,
        hebrewFont: preferences.hebrewFont,
        showInstructions: revealed,
      ),
    );
    if (preferences.showInstructions || !paragraph.hasInstructions) return view;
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
    required this.onToggleTranslation,
    required this.onToggleInstructions,
  });

  final bool hasTranslation;
  final bool showTranslation;
  final bool showInstructions;
  final VoidCallback onToggleTranslation;
  final VoidCallback onToggleInstructions;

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
        ],
        builder: (context, controller, _) => IconButton(
          tooltip: 'Settings menu',
          icon: const Icon(Icons.more_vert),
          onPressed: () => controller.isOpen ? controller.close() : controller.open(),
        ),
      );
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
