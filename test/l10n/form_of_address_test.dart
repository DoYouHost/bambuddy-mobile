import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Each language speaks to the user one way throughout, and these are the words
/// that give the other way away. LanguageTool passes both, so nothing else
/// notices one new string switching. Only words with no second reading: "Sie"
/// that opens a sentence is mostly "they", "Ajoute" and "Adiciona" are also what
/// a setting does.
void main() {
  RegExp words(String any) =>
      RegExp('(?<!\\p{L})($any)(?!\\p{L})', unicode: true);

  final strays = {
    // These say du and tú.
    'de': words(
      'Ihnen|Ihr|Ihre[mnrs]?|(?<=[^.:?!] )Sie|'
      'Sie (?=dürfen|können|haben|müssen)',
    ),
    'es': words(
      '[Uu]sted|Toque|Pulse|Introduzca|Compruebe|Elija|Seleccione|Añada|'
      'Verifique|Arrastre|Haga|Quite',
    ),
    // These say vous, vy and você.
    'fr': words('[Tt]u|[Tt]oi|[Tt]es|[Tt]on|Prends|Fais|Choisis|Saisis'),
    'cs': words(
      '[Tt]vou|[Tt]vůj|[Tt]vé|[Tt]voje|jsi|ses|sis|\\p{L}+(?:eš|íš|(?<![Vv])áš)|[Ii]mportuj|'
      '[Zz]kontroluj|[Pp]oužij|[Pp]orovnej|[Vv]yfoť|[Ss]undej|[Pp]řetáhni|[Kk]lepni|[Zz]adej|'
      '[Vv]yber|[Oo]tevři|[Pp]řidej',
    ),
    'pt': words('[Tt]eus?|[Tt]uas?|podes|queres|Tira|Arrasta'),
    'pt_BR': words('[Tt]eus?|[Tt]uas?|podes|queres|Tira|Arrasta'),
  };

  for (final MapEntry(key: language, value: stray) in strays.entries) {
    test('app_$language.arb keeps one form of address', () {
      final arb =
          jsonDecode(File('lib/l10n/app_$language.arb').readAsStringSync())
              as Map<String, dynamic>;
      expect([
        for (final MapEntry(:key, :value) in arb.entries)
          if (!key.startsWith('@') && value is String && stray.hasMatch(value))
            '$key: $value',
      ], isEmpty);
    });
  }
}
