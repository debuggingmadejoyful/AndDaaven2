import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme/app_theme.dart';

class AttributionScreen extends StatefulWidget {
  const AttributionScreen({super.key});

  static const String assetPath = 'assets/texts/ATTRIBUTION.md';

  @override
  State<AttributionScreen> createState() => _AttributionScreenState();
}

class _AttributionScreenState extends State<AttributionScreen> {
  static const List<({String title, String path})> _licenseAssets = [
    (title: 'Shofar — LICENSE', path: 'assets/fonts/shofar/LICENSE'),
    (title: 'Keter YG — LICENSE', path: 'assets/fonts/keter_yg/LICENSE'),
    (title: 'Taamey D — LICENSE', path: 'assets/fonts/taamey_d/LICENSE'),
    (title: 'Taamey David CLM — LICENSE', path: 'assets/fonts/taamey_david_clm/LICENSE'),
    (title: 'GNU General Public License, Version 2', path: 'assets/fonts/shofar/GNU-GPL'),
  ];

  static const String _mitLicenseText = '''Copyright (c) 2003 & 2007, Ralph Hancock & John Hudson

Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the "Software"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.''';

  AssetBundle? _bundle;
  Future<_AttributionContent>? _future;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bundle = DefaultAssetBundle.of(context);
    if (!identical(bundle, _bundle)) {
      _bundle = bundle;
      _future = _loadContent(bundle);
    }
  }

  Future<_AttributionContent> _loadContent(AssetBundle bundle) async {
    final markdownFuture = bundle.loadString(AttributionScreen.assetPath);
    final licenseFutures = [for (final item in _licenseAssets) bundle.loadString(item.path)];
    final results = await Future.wait([markdownFuture, ...licenseFutures]);
    final licenses = <({String title, String body})>[];
    for (var i = 0; i < 4; i++) {
      licenses.add((title: _licenseAssets[i].title, body: results[i + 1].trim()));
    }
    licenses.add((title: 'Hebrew OpenType layout logic — MIT License', body: _mitLicenseText));
    licenses.add((title: _licenseAssets[4].title, body: results[5].trim()));
    return _AttributionContent(markdown: results[0], licenses: licenses);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Text sources and licences')),
        body: FutureBuilder<_AttributionContent>(
          future: _future,
          builder: (context, snapshot) {
            final content = snapshot.data;
            if (content == null) {
              return snapshot.hasError
                  ? Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text('Could not load the attribution notes.', style: context.composeBody()),
                    )
                  : const SizedBox.shrink();
            }
            final bottomInset = MediaQuery.paddingOf(context).bottom;
            return SelectionArea(
              child: ListView(
                padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottomInset),
                children: [
                  for (final block in MarkdownBlock.parse(content.markdown)) block.build(context),
                  Padding(
                    padding: const EdgeInsets.only(top: 24, bottom: 8),
                    child: Text('Bundled licence texts', style: Theme.of(context).textTheme.titleLarge),
                  ),
                  for (final license in content.licenses) _LicenseTile(title: license.title, body: license.body),
                ],
              ),
            );
          },
        ),
      );
}

class _AttributionContent {
  const _AttributionContent({required this.markdown, required this.licenses});

  final String markdown;
  final List<({String title, String body})> licenses;
}

class _LicenseTile extends StatelessWidget {
  const _LicenseTile({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      color: theme.colorScheme.surfaceContainerLow,
      margin: const EdgeInsets.only(bottom: 8),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        title: Text(title, style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500)),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            body,
            style: theme.textTheme.bodySmall?.copyWith(fontFamily: 'monospace'),
          ),
        ],
      ),
    );
  }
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
        if (line.length > 1) {
          final end = line.endsWith('|') ? line.length - 1 : line.length;
          final cells = line.substring(1, end).split('|');
          final trimmed = [for (final cell in cells) cell.trim()];
          if (trimmed.every((cell) => cell.isEmpty || RegExp(r'^:?-+:?$').hasMatch(cell))) continue;
          table.add(trimmed);
        }
        continue;
      }
      flushTable();
      if (line.isEmpty) {
        flushParagraph();
      } else if (line.startsWith('#')) {
        flushParagraph();
        final level = line.indexOf(RegExp('[^#]'));
        if (level > 0) {
          final heading = line.substring(level).trim();
          if (heading.isNotEmpty) {
            blocks.add(MarkdownHeading(heading, level));
          }
        }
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

Future<void> _launchExternalUrl(String url) async {
  try {
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  } catch (_) {}
}

String _trimTrailingUrlPunctuation(String raw) {
  var end = raw.length;
  while (end > 0) {
    final ch = raw[end - 1];
    if (ch == '.' || ch == ',' || ch == ';' || ch == ':') {
      end--;
    } else {
      break;
    }
  }
  return raw.substring(0, end);
}

List<TextSpan> inlineSpans(String text, TextStyle base, {Color? linkColor}) {
  final spans = <TextSpan>[];
  final pattern = RegExp(r'\*\*(.+?)\*\*|`(.+?)`|(https?://[^\s)\]>]+)');
  var index = 0;
  for (final match in pattern.allMatches(text)) {
    if (match.start > index) spans.add(TextSpan(text: text.substring(index, match.start)));
    final bold = match.group(1);
    final code = match.group(2);
    final rawUrl = match.group(3);
    if (bold != null) {
      spans.add(TextSpan(text: bold, style: const TextStyle(fontWeight: FontWeight.bold)));
      index = match.end;
    } else if (code != null) {
      spans.add(TextSpan(text: code, style: const TextStyle(fontFamily: 'monospace')));
      index = match.end;
    } else if (rawUrl != null) {
      final url = _trimTrailingUrlPunctuation(rawUrl);
      spans.add(
        TextSpan(
          text: url,
          style: TextStyle(
            color: linkColor,
            decoration: TextDecoration.underline,
            decorationColor: linkColor,
          ),
          recognizer: TapGestureRecognizer()..onTap = () => _launchExternalUrl(url),
        ),
      );
      index = match.start + url.length;
    }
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
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text.rich(
        TextSpan(
          children: inlineSpans(
            text,
            theme.textTheme.bodyMedium!,
            linkColor: theme.colorScheme.primary,
          ),
        ),
      ),
    );
  }
}

class MarkdownTable extends MarkdownBlock {
  const MarkdownTable(this.headers, this.rows);

  final List<String> headers;
  final List<List<String>> rows;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final base = theme.textTheme.bodyMedium!;
    final linkColor = theme.colorScheme.primary;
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
                                ...inlineSpans(row[column], base, linkColor: linkColor),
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
