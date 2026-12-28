import 'package:flutter/material.dart';

import '../../data/preferences/preference_enums.dart';
import '../theme/app_theme.dart';
import '../theme/hebrew_typeface.dart';

class PreferenceOption<T> {
  const PreferenceOption(this.label, this.value, {this.child});

  final String label;
  final T value;
  final Widget? child;
}

class SectionHeading extends StatelessWidget {
  const SectionHeading(this.title, {super.key, this.first = false});

  final String title;
  final bool first;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.only(top: first ? 4 : 18, bottom: 8, left: 4),
        child: Text(
          title,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: Theme.of(context).colorScheme.primary,
              ),
        ),
      );
}

class PreferenceCard extends StatelessWidget {
  const PreferenceCard({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final items = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) {
        items.add(Divider(height: 1, indent: 16, endIndent: 16, color: scheme.outlineVariant.withValues(alpha: 0.6)));
      }
      items.add(children[i]);
    }
    return Card(
      color: scheme.surfaceContainerLow,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: items,
      ),
    );
  }
}

class HelpText extends StatelessWidget {
  const HelpText(this.text, {super.key, this.top = 6});

  final String text;
  final double top;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(4, top, 4, 0),
        child: Text(
          text,
          style: context.composeBody(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
      );
}

class _MenuOptions<T> extends StatelessWidget {
  const _MenuOptions({required this.options, required this.onSelected, required this.builder});

  final List<PreferenceOption<T>> options;
  final ValueChanged<T> onSelected;
  final Widget Function(BuildContext context, VoidCallback toggle) builder;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final maxHeight = media.size.height - media.padding.top - media.padding.bottom - 48;
    return MenuAnchor(
      consumeOutsideTap: true,
      style: MenuStyle(maximumSize: WidgetStatePropertyAll(Size(double.infinity, maxHeight))),
      menuChildren: [
        for (final option in options)
          MenuItemButton(onPressed: () => onSelected(option.value), child: option.child ?? Text(option.label)),
      ],
      builder: (context, controller, _) =>
          builder(context, () => controller.isOpen ? controller.close() : controller.open()),
    );
  }
}

class PreferenceDropdownRow<T> extends StatelessWidget {
  const PreferenceDropdownRow({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.onSelected,
    this.valueChild,
  });

  final String label;
  final String value;
  final Widget? valueChild;
  final List<PreferenceOption<T>> options;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return _MenuOptions<T>(
      options: options,
      onSelected: onSelected,
      builder: (context, toggle) => InkWell(
        onTap: toggle,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Text(label, style: context.composeBody()),
              const SizedBox(width: 12),
              Expanded(
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: valueChild ??
                      Text(
                        value,
                        style: context.composeBody(fontSize: 14, color: muted),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                ),
              ),
              const SizedBox(width: 2),
              Icon(Icons.arrow_drop_down, color: muted, semanticLabel: 'Drop down arrow'),
            ],
          ),
        ),
      ),
    );
  }
}

class HebrewFontLabel extends StatelessWidget {
  const HebrewFontLabel(this.font, {super.key, this.style});

  final HebrewFont font;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final base = style ?? DefaultTextStyle.of(context).style;
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: font.displayName),
          const TextSpan(text: '   '),
          TextSpan(
            text: hebrewSample,
            style: TextStyle(fontFamily: font.fontFamily, fontSize: (base.fontSize ?? 16) * 1.15, height: 1),
          ),
        ],
      ),
      style: base,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}

class ConditionOverrideRow<T> extends StatelessWidget {
  const ConditionOverrideRow({
    super.key,
    required this.label,
    required this.value,
    required this.highlighted,
    required this.options,
    required this.onSelected,
  });

  final String label;
  final String value;
  final bool highlighted;
  final List<PreferenceOption<T>> options;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return _MenuOptions<T>(
      options: options,
      onSelected: onSelected,
      builder: (context, toggle) => InkWell(
        onTap: toggle,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              Expanded(child: Text(label, style: context.composeBody(fontSize: 14))),
              Text(
                value,
                style: context.composeBody(fontSize: 14, color: highlighted ? scheme.primary : scheme.onSurfaceVariant),
              ),
              Icon(Icons.arrow_drop_down, color: scheme.onSurfaceVariant, semanticLabel: 'Drop down arrow'),
            ],
          ),
        ),
      ),
    );
  }
}

class PreferenceSwitchRow extends StatelessWidget {
  const PreferenceSwitchRow({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.subtitle,
  });

  final String label;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return InkWell(
      onTap: () => onChanged(!value),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: context.composeBody()),
                  if (subtitle != null)
                    Text(subtitle!, style: context.composeBody(fontSize: 12, color: muted)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Switch(value: value, onChanged: onChanged),
          ],
        ),
      ),
    );
  }
}

class PreferenceLinkRow extends StatelessWidget {
  const PreferenceLinkRow({
    super.key,
    required this.label,
    required this.onTap,
    this.trailing,
    this.highlighted = false,
  });

  final String label;
  final String? trailing;
  final bool highlighted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final trailingColor = highlighted ? scheme.primary : scheme.onSurfaceVariant;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Expanded(child: Text(label, style: context.composeBody())),
            if (trailing != null) ...[
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  trailing!,
                  style: context.composeBody(fontSize: 14, color: trailingColor),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
            const SizedBox(width: 2),
            Icon(Icons.chevron_right, color: scheme.onSurfaceVariant),
          ],
        ),
      ),
    );
  }
}

class TextSizeSlider extends StatefulWidget {
  const TextSizeSlider({
    super.key,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.hebrewFont,
  });

  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;
  final HebrewFont? hebrewFont;

  @override
  State<TextSizeSlider> createState() => _TextSizeSliderState();
}

class _TextSizeSliderState extends State<TextSizeSlider> {
  double? _dragging;

  @override
  Widget build(BuildContext context) {
    final shown = (_dragging ?? widget.value).clamp(widget.min, widget.max);
    final font = widget.hebrewFont;
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text('Text size', style: context.composeBody()),
              const Spacer(),
              Text(
                '${shown.round()} sp',
                style: context.composeBody(fontSize: 14, color: scheme.onSurfaceVariant),
              ),
            ],
          ),
          Slider(
            value: shown,
            min: widget.min,
            max: widget.max,
            divisions: (widget.max - widget.min).round(),
            onChanged: (value) => setState(() => _dragging = value),
            onChangeEnd: (value) {
              setState(() => _dragging = null);
              widget.onChanged(value.roundToDouble());
            },
          ),
          if (font != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: scheme.surface,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                hebrewSample,
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.start,
                style: font.applyTo(
                  TextStyle(
                    inherit: false,
                    fontSize: shown,
                    color: scheme.onSurface,
                    textBaseline: TextBaseline.alphabetic,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
