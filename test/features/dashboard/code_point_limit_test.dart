import 'package:bambuddy_mobile/features/dashboard/widgets/external_slot_sheet.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TextEditingValue typed(CodePointLimit limit, String text, {int? at}) =>
      limit.formatEditUpdate(
        TextEditingValue.empty,
        TextEditingValue(
          text: text,
          selection: TextSelection.collapsed(offset: at ?? text.length),
        ),
      );

  test('text within the limit is left alone', () {
    const limit = CodePointLimit(5);
    expect(typed(limit, 'abcde').text, 'abcde');
    expect(typed(limit, '').text, '');
  });

  test('what goes past the limit is cut, and the cursor stays inside', () {
    const limit = CodePointLimit(5);
    final v = typed(limit, 'abcdefgh');
    expect(v.text, 'abcde');
    expect(v.selection.baseOffset, 5);
    expect(typed(limit, 'abcdefgh', at: 2).selection.baseOffset, 2);
  });

  test('it counts code points as the server does, not what a reader sees as '
      'one character', () {
    const limit = CodePointLimit(50);
    // 30 letters, each with a combining mark: 30 characters on screen, 60 code
    // points for the server, which would answer 422.
    final decomposed = 'o\u0308' * 30;
    expect(decomposed.runes.length, 60);
    expect(typed(limit, decomposed).text.runes.length, 50);
    // Ten family emoji: 10 on screen, 70 code points.
    final family =
        '\u{1F468}\u200D\u{1F469}\u200D\u{1F467}\u200D\u{1F466}' * 10;
    expect(typed(limit, family).text.runes.length, lessThanOrEqualTo(50));
  });

  test('it never cuts inside a code point outside the basic plane', () {
    const limit = CodePointLimit(3);
    final v = typed(limit, '\u{1F600}\u{1F600}\u{1F600}\u{1F600}');
    expect(v.text, '\u{1F600}\u{1F600}\u{1F600}');
    expect(v.text.runes.length, 3);
  });

  test('the longest name the server takes is taken', () {
    const limit = CodePointLimit(50);
    final longest = '\u00E9' * 50;
    expect(typed(limit, longest).text, longest);
  });
}
