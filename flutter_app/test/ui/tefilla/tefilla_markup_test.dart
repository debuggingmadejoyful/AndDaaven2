import 'package:davening/ui/tefilla/tefilla_markup.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('parseTefillaMarkup', () {
    test('plain text is one run', () {
      expect(parseTefillaMarkup('שלום'), [const MarkupRun('שלום')]);
    });

    test('bold, italic and small open and close runs', () {
      expect(parseTefillaMarkup('<b>ברוך</b> אתה <i>note</i> <small>quiet</small>'), [
        const MarkupRun('ברוך', bold: true),
        const MarkupRun(' אתה '),
        const MarkupRun('note', italic: true),
        const MarkupRun(' '),
        const MarkupRun('quiet', small: true),
      ]);
    });

    test('nested tags combine', () {
      expect(parseTefillaMarkup('<small>a <i>b</i></small>'), [
        const MarkupRun('a ', small: true),
        const MarkupRun('b', italic: true, small: true),
      ]);
    });

    test('br variants become newlines inside the current run', () {
      expect(parseTefillaMarkup('<b>one<br>two<br/>three<BR /></b>'), [
        const MarkupRun('one\ntwo\nthree\n', bold: true),
      ]);
    });

    test('tags are case insensitive and stray closing tags are ignored', () {
      expect(parseTefillaMarkup('</b>x<B>y</B>'), [
        const MarkupRun('x'),
        const MarkupRun('y', bold: true),
      ]);
    });

    test('unknown tags stay as literal text', () {
      expect(parseTefillaMarkup('a <u>b</u>'), [const MarkupRun('a <u>b</u>')]);
    });

    test('unclosed tag runs to the end', () {
      expect(parseTefillaMarkup('a <b>b'), [
        const MarkupRun('a '),
        const MarkupRun('b', bold: true),
      ]);
    });
  });

  group('tefillaMarkupSpan', () {
    const muted = Color(0xFF777777);
    const base = TextStyle(fontSize: 20, color: Color(0xFF000000));

    test('maps runs to styled children', () {
      final span = tefillaMarkupSpan('<b>a</b><i>b</i><small>c</small>', style: base, mutedColor: muted);
      final children = span.children!.cast<TextSpan>();
      expect(span.style, base);
      expect(span.toPlainText(), 'abc');
      expect(children[0].style!.fontWeight, FontWeight.bold);
      expect(children[1].style!.fontStyle, FontStyle.italic);
      expect(children[2].style!.fontSize, 16);
      expect(children[2].style!.color, muted);
      expect(children[0].style!.fontSize, isNull);
    });
  });
}
