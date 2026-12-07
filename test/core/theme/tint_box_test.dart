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
  for (final start in 'BoxDecoration('.allMatches(source)) {
    var depth = 1;
    var end = start.end;
    for (; depth > 0 && end < source.length; end++) {
      if (source[end] == '(') depth++;
      if (source[end] == ')') depth--;
    }
    final box = source.substring(start.end, end);
    if (box.contains('shape:')) continue;
    final fill = RegExp(
      r'color:\s*([\w.]+)\.withValues\(\s*alpha:\s*DashAlpha\.faint\b',
    ).firstMatch(box);
    if (fill == null) continue;
    final outline = RegExp(
      r'Border\.all\(\s*color:\s*' +
          RegExp.escape(fill[1]!) +
          r'\.withValues\(\s*alpha:\s*DashAlpha\.(?:soft|outline)\b',
    );
    if (outline.hasMatch(box)) return true;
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
