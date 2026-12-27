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
    padding: EdgeInsets.only(top: first ? 0 : 24),
    child: Text(title, style: context.composeBody(fontSize: 20)),
  );
}

class PreferenceLabel extends StatelessWidget {
  const PreferenceLabel(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Text(label, style: context.composeBody()),
  );
}

class HelpText extends StatelessWidget {
  const HelpText(this.text, {super.key, this.top = 8});

  final String text;
  final double top;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(top: top),
    child: Text(text, style: context.composeBody(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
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
    required this.value,
    required this.options,
    required this.onSelected,
    this.valueChild,
  });

  final String value;
  final Widget? valueChild;
  final List<PreferenceOption<T>> options;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) => _MenuOptions<T>(
    options: options,
    onSelected: onSelected,
    builder: (context, toggle) => InkWell(
      onTap: toggle,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Expanded(child: valueChild ?? Text(value, style: context.composeBody())),
            const Icon(Icons.arrow_drop_down, semanticLabel: 'Drop down arrow'),
          ],
        ),
      ),
    ),
  );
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
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              Expanded(child: Text(label, style: context.composeBody(fontSize: 14))),
              Text(
                value,
                style: context.composeBody(fontSize: 14, color: highlighted ? scheme.primary : scheme.onSurfaceVariant),
              ),
              const Icon(Icons.arrow_drop_down, semanticLabel: 'Drop down arrow'),
            ],
          ),
        ),
      ),
    );
  }
}

class PreferenceSwitchRow extends StatelessWidget {
  const PreferenceSwitchRow({super.key, required this.label, required this.value, required this.onChanged});

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: () => onChanged(!value),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              Expanded(child: Text(label, style: context.composeBody())),
              Switch(value: value, onChanged: onChanged, padding: const EdgeInsets.symmetric(vertical: 8)),
            ],
          ),
        ),
      );
}

class PreferenceLinkRow extends StatelessWidget {
  const PreferenceLinkRow({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Expanded(child: Text(label, style: context.composeBody())),
          const Icon(Icons.chevron_right),
        ],
      ),
    ),
  );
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Slider(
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
            ),
            SizedBox(
              width: 48,
              child: Text('${shown.round()} sp', textAlign: TextAlign.end, style: context.composeBody(fontSize: 14)),
            ),
          ],
        ),
        if (font != null)
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(12),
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
          ),
      ],
    );
  }
}
