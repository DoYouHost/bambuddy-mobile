import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Text scales of tests are named constants in `test/helpers.dart`
/// (`testTextScales`, `smallestTextScale`, `extremeTextScale`, ...), each with
/// the reason it is that number. A number spelled out where a text scale is set
/// is a magic number and, for the shared pair, a second copy that a change of
/// `testTextScales` leaves behind. Only 1, the unscaled text, may be a literal.
const _scale = r'(?!1(?:\.0)?(?![\d.]))\d+(?:\.\d+)?(?![\d.])';

final _forms = [
  // The shared pair as a list.
  RegExp(r'\[\s*1\.33\s*,\s*2(?:\.0)?\s*\]'),
  RegExp(r'textScaleFactorTestValue\s*=\s*' + _scale),
  RegExp(r'TextScaler\.linear\(\s*' + _scale + r'\s*\)'),
  RegExp(r'textScaled\(\s*' + _scale + r'\s*\)'),
  // `scale: 2`, `textScale: 1.33`, `scaler: ...` as a named argument.
  RegExp(r'\b(?:scale|textScale|scaler):\s*(?:const\s+)?' + _scale),
];

/// The lines of [source] that spell a shared text scale out. Comments are not
/// code and are skipped.
List<int> textScaleLiterals(String source) {
  final lines = source.split('\n');
  return [
    for (var i = 0; i < lines.length; i++)
      if (!lines[i].trimLeft().startsWith('//') &&
          _forms.any((form) => form.hasMatch(lines[i])))
        i + 1,
  ];
}

void main() {
  test('a literal text scale is found in each form a test spells it', () {
    for (final line in [
      'for (final scale in [1.33, 2.0]) {',
      'for (final s in const [1.33, 2]) {',
      'tester.platformDispatcher.textScaleFactorTestValue = 2.0;',
      'plApp(c, builder: textScaled(1.33)),',
      'builder: (c, w) => MediaQuery(data: d.copyWith(textScaler: const TextScaler.linear(2)), child: w)',
      'await pump(tester, scale: 2);',
      'await pump(tester, textScale: 1.33);',
      'tester.platformDispatcher.textScaleFactorTestValue = 1.29;',
      'plApp(c, builder: textScaled(3)),',
      'const TextScaler.linear(0.85)',
      'await pump(tester, scale: 2.5);',
    ]) {
      expect(textScaleLiterals(line), [1], reason: line);
    }
  });

  test('what is not a shared text scale is left alone', () {
    for (final line in [
      'for (final scale in testTextScales) {',
      'tester.platformDispatcher.textScaleFactorTestValue = extremeTextScale;',
      'tester.platformDispatcher.textScaleFactorTestValue = 1;',
      'textScaled(testTextScales.last)',
      'TextScaler.linear(smallestTextScale)',
      'await pump(tester, scale: 1.0);',
      'maxScale: 2,',
      '// for (final scale in [1.33, 2.0]) {',
    ]) {
      expect(textScaleLiterals(line), isEmpty, reason: line);
    }
  });

  test('no test sets a text scale as a bare number', () {
    final offenders = [
      for (final entity in Directory('test').listSync(recursive: true))
        if (entity is File &&
            entity.path.endsWith('.dart') &&
            entity.path != 'test/helpers.dart' &&
            entity.path != 'test/text_scale_literals_test.dart')
          for (final line in textScaleLiterals(entity.readAsStringSync()))
            '${entity.path}:$line',
    ];
    expect(
      offenders,
      isEmpty,
      reason:
          'Name it in test/helpers.dart, or use testTextScales, .first, .last:\n'
          '${offenders.join('\n')}',
    );
  });
}
