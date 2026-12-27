import 'package:flutter/painting.dart';

class MarkupRun {
  const MarkupRun(this.text, {this.bold = false, this.italic = false, this.small = false});

  final String text;
  final bool bold;
  final bool italic;
  final bool small;

  @override
  bool operator ==(Object other) =>
      other is MarkupRun &&
      other.text == text &&
      other.bold == bold &&
      other.italic == italic &&
      other.small == small;

  @override
  int get hashCode => Object.hash(text, bold, italic, small);

  @override
  String toString() => 'MarkupRun(${[
        '"$text"',
        if (bold) 'bold',
        if (italic) 'italic',
        if (small) 'small',
      ].join(', ')})';
}

final RegExp _tag = RegExp(r'<\s*(/?)\s*(b|i|small|br)\s*(/?)\s*>', caseSensitive: false);

const int _maxParsedCacheEntries = 2000;

final Map<String, List<MarkupRun>> _parsed = {};

List<MarkupRun> parseTefillaMarkup(String markup) {
  final cached = _parsed[markup];
  if (cached != null) return cached;
  if (_parsed.length >= _maxParsedCacheEntries) _parsed.clear();
  return _parsed[markup] = List.unmodifiable(_parse(markup));
}

List<MarkupRun> _parse(String markup) {
  final runs = <MarkupRun>[];
  var bold = 0;
  var italic = 0;
  var small = 0;
  final buffer = StringBuffer();

  void flush() {
    if (buffer.isEmpty) return;
    final text = buffer.toString();
    buffer.clear();
    final run = MarkupRun(text, bold: bold > 0, italic: italic > 0, small: small > 0);
    final last = runs.isEmpty ? null : runs.last;
    if (last != null && last.bold == run.bold && last.italic == run.italic && last.small == run.small) {
      runs[runs.length - 1] = MarkupRun(last.text + text, bold: run.bold, italic: run.italic, small: run.small);
    } else {
      runs.add(run);
    }
  }

  var position = 0;
  for (final match in _tag.allMatches(markup)) {
    buffer.write(markup.substring(position, match.start));
    position = match.end;
    final closing = match.group(1)!.isNotEmpty;
    final name = match.group(2)!.toLowerCase();
    if (name == 'br') {
      buffer.write('\n');
      continue;
    }
    flush();
    int nest(int depth) => closing ? (depth > 0 ? depth - 1 : 0) : depth + 1;
    switch (name) {
      case 'b':
        bold = nest(bold);
      case 'i':
        italic = nest(italic);
      case 'small':
        small = nest(small);
    }
  }
  buffer.write(markup.substring(position));
  flush();
  return runs;
}

const double smallMarkupScale = 0.8;

TextSpan tefillaMarkupSpan(String markup, {required TextStyle style, required Color mutedColor}) {
  final baseSize = style.fontSize ?? 14;
  return TextSpan(
    style: style,
    children: [
      for (final run in parseTefillaMarkup(markup))
        TextSpan(
          text: run.text,
          style: TextStyle(
            fontWeight: run.bold ? FontWeight.bold : null,
            fontStyle: run.italic ? FontStyle.italic : null,
            fontSize: run.small ? baseSize * smallMarkupScale : null,
            color: run.small ? mutedColor : null,
          ),
        ),
    ],
  );
}
