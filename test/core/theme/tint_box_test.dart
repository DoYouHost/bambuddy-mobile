import 'dart:io';

import 'package:bambuddy_mobile/core/theme/dash_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// `tintBox` is the washed, outlined box behind banners, accent rows and accent
/// chips: one outline strength for all of them, the scale's "outline of a washed
/// surface". Its default radius is the banners'; a row that is its own tap target
/// passes its own.
void main() {
  for (final t in [
    const DashTokens.dark(bambuddyBrand),
    const DashTokens.light(bambuddyBrand),
  ]) {
    group('${t.brightness.name} tokens', () => _cases(t));
  }

  group('no screen draws that box by hand', () {
    test('in lib/', () {
      final offenders = [
        for (final file in Directory('lib').listSync(recursive: true))
          if (file is File &&
              file.path.endsWith('.dart') &&
              !file.path.endsWith('core/theme/dash_theme.dart') &&
              _drawnByHand(file.readAsStringSync()))
            file.path,
      ];
      expect(offenders, isEmpty, reason: 'use DashTokens.tintBox');
    });

    test('the scan sees a copy however it is laid out', () {
      expect(
        _drawnByHand('''
          BoxDecoration(
            border: Border.all(
              color: t.accentBlue.withValues(
                alpha: DashAlpha.outline,
              ),
            ),
            borderRadius: BorderRadius.circular(DashRadius.lg),
            color: t.accentBlue.withValues(
              alpha: DashAlpha.faint,
            ),
          )'''),
        isTrue,
      );
    });

    test('and one with the softer outline, a width or a comment inside', () {
      expect(
        _drawnByHand('''
          BoxDecoration(
            // 1) the wash
            boxShadow: [BoxShadow(color: s.withValues(alpha: DashAlpha.faint))],
            shape: BoxShape.rectangle,
            color: DashTokens.of(context).accentBlue.withValues(
              alpha: DashAlpha.faint,
            ),
            border: Border.all(
              width: 1,
              color: DashTokens.of(context).accentBlue.withValues(
                alpha: DashAlpha.soft,
              ),
            ),
          )'''),
        isTrue,
      );
    });

    test('but not a circle, or an outline of another colour', () {
      expect(
        _drawnByHand('''
          BoxDecoration(
            shape: BoxShape.circle,
            color: a.withValues(alpha: DashAlpha.faint),
            border: Border.all(color: a.withValues(alpha: DashAlpha.outline)),
          ),
          BoxDecoration(
            color: a.withValues(alpha: DashAlpha.faint),
            border: Border.all(color: b.withValues(alpha: DashAlpha.outline)),
          )'''),
        isFalse,
      );
    });

    test('and does not join two neighbouring boxes into one', () {
      expect(
        _drawnByHand('''
          BoxDecoration(color: a.withValues(alpha: DashAlpha.faint)),
          BoxDecoration(
            border: Border.all(color: a.withValues(alpha: DashAlpha.outline)),
          )'''),
        isFalse,
      );
    });
  });
}

/// A `BoxDecoration` filled and outlined with one colour. A selected or active
/// state is another role (its fill is conditional), and so is a circle.
bool _drawnByHand(String source) {
  // A bracket in a comment would end or extend a box.
  final code = source.replaceAll(RegExp(r'//[^\n]*'), '');
  // `a.b`, `Color(0x..)`, `DashTokens.of(context).b`.
  const colour = r'([\w.!]+(?:\([^()]*\)[\w.!]*)?)';
  for (final start in 'BoxDecoration('.allMatches(code)) {
    var depth = 1;
    var end = start.end;
    for (; depth > 0 && end < code.length; end++) {
      if (code[end] == '(') depth++;
      if (code[end] == ')') depth--;
    }
    final box = code.substring(start.end, end);
    final border = box.indexOf('Border.all(');
    if (border < 0 || box.contains('BoxShape.circle')) continue;
    final fills = RegExp(
      r'color:\s*' + colour + r'\.withValues\(\s*alpha:\s*DashAlpha\.faint\b',
    ).allMatches(box);
    for (final fill in fills) {
      final outline = RegExp(
        r'color:\s*' +
            RegExp.escape(fill[1]!) +
            r'\.withValues\(\s*alpha:\s*DashAlpha\.(?:soft|outline)\b',
      );
      if (outline.hasMatch(box.substring(border))) return true;
    }
  }
  return false;
}

void _cases(DashTokens t) {
  BoxDecoration expected(Color accent, double radius) => BoxDecoration(
    color: accent.withValues(alpha: DashAlpha.faint),
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: accent.withValues(alpha: DashAlpha.outline)),
  );

  test('a banner takes the large radius', () {
    expect(t.tintBox(t.accentBlue), expected(t.accentBlue, DashRadius.lg));
  });

  test('a row or a chip passes its own', () {
    for (final radius in [DashRadius.xl, DashRadius.sm]) {
      expect(
        t.tintBox(t.accentGreen, radius: radius),
        expected(t.accentGreen, radius),
      );
    }
  });
}
