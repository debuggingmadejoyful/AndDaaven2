import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class AttributionScreen extends StatelessWidget {
  const AttributionScreen({super.key});

  static const String assetPath = 'assets/texts/ATTRIBUTION.md';

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Text sources and licences')),
        body: FutureBuilder<String>(
          future: DefaultAssetBundle.of(context).loadString(assetPath),
          builder: (context, snapshot) {
            final markdown = snapshot.data;
            if (markdown == null) {
              return snapshot.hasError
                  ? Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text('Could not load the attribution notes.', style: context.composeBody()),
                    )
                  : const SizedBox.shrink();
            }
            return SelectionArea(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [for (final block in MarkdownBlock.parse(markdown)) block.build(context)],
              ),
            );
          },
        ),
      );
}

sealed class MarkdownBlock {
  const MarkdownBlock();

  static List<MarkdownBlock> parse(String source) {
    final blocks = <MarkdownBlock>[];
    final paragraph = <String>[];
    final table = <List<String>>[];

    void flushParagraph() {
      if (paragraph.isEmpty) return;
      blocks.add(MarkdownParagraph(paragraph.join(' ')));
      paragraph.clear();
    }

    void flushTable() {
      if (table.isEmpty) return;
      blocks.add(MarkdownTable(table.first, table.skip(1).toList()));
      table.clear();
    }

    for (final raw in source.split('\n')) {
      final line = raw.trim();
      if (line.startsWith('|')) {
        flushParagraph();
        final cells = line.substring(1, line.endsWith('|') ? line.length - 1 : line.length).split('|');
        final trimmed = [for (final cell in cells) cell.trim()];
        if (trimmed.every((cell) => RegExp(r'^:?-+:?$').hasMatch(cell))) continue;
        table.add(trimmed);
        continue;
      }
      flushTable();
      if (line.isEmpty) {
        flushParagraph();
      } else if (line.startsWith('#')) {
        flushParagraph();
        final level = line.indexOf(RegExp('[^#]'));
        blocks.add(MarkdownHeading(line.substring(level).trim(), level));
      } else {
        paragraph.add(line);
      }
    }
    flushParagraph();
    flushTable();
    return blocks;
  }

  Widget build(BuildContext context);
}

List<TextSpan> inlineSpans(String text, TextStyle base) {
  final spans = <TextSpan>[];
  final pattern = RegExp(r'\*\*(.+?)\*\*|`(.+?)`');
  var index = 0;
  for (final match in pattern.allMatches(text)) {
    if (match.start > index) spans.add(TextSpan(text: text.substring(index, match.start)));
    final bold = match.group(1);
    if (bold != null) {
      spans.add(TextSpan(text: bold, style: const TextStyle(fontWeight: FontWeight.bold)));
    } else {
      spans.add(TextSpan(text: match.group(2), style: const TextStyle(fontFamily: 'monospace')));
    }
    index = match.end;
  }
  if (index < text.length) spans.add(TextSpan(text: text.substring(index)));
  return [TextSpan(style: base, children: spans)];
}

class MarkdownHeading extends MarkdownBlock {
  const MarkdownHeading(this.text, this.level);

  final String text;
  final int level;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final style = level <= 1 ? textTheme.headlineSmall : textTheme.titleLarge;
    return Padding(
      padding: EdgeInsets.only(top: level <= 1 ? 0 : 24, bottom: 8),
      child: Text(text, style: style),
    );
  }
}

class MarkdownParagraph extends MarkdownBlock {
  const MarkdownParagraph(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Text.rich(TextSpan(children: inlineSpans(text, Theme.of(context).textTheme.bodyMedium!))),
      );
}

class MarkdownTable extends MarkdownBlock {
  const MarkdownTable(this.headers, this.rows);

  final List<String> headers;
  final List<List<String>> rows;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final base = theme.textTheme.bodyMedium!;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final row in rows)
            Card(
              color: theme.colorScheme.surfaceContainerLow,
              margin: const EdgeInsets.only(bottom: 8),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var column = 0; column < row.length && column < headers.length; column++)
                      if (row[column].isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 2),
                          child: Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: '${headers[column]}: ',
                                  style: base.copyWith(
                                    fontWeight: FontWeight.w500,
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                ...inlineSpans(row[column], base),
                              ],
                            ),
                          ),
                        ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
