import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// A Printbuddy's printer row carries the provider's API key as `auth_token` (an
/// OctoPrint or Moonraker key), for a caller with `printers:update`. The app does
/// not model, cache or log it (docs/20-printbuddy-support.md §3.3). The add and edit
/// form sends it from what the user typed, never from a row read back: the
/// request shapes and the form that fills them are the only files that name it,
/// and the shapes have no parser.
///
/// `provider_options` is not here on purpose: it is configuration the server
/// returns to every viewer (PrusaLink keeps its username and modes there), which
/// stage 4's editor round-trips on `PATCH`. The log still blanks it by name.
///
/// Source-scanning, like `capability_gate_shape_test`: the defect is a fact about
/// the code, and the next field is the one to catch.
void main() {
  // The log's redaction dictionary (where it is blanked) and the write side:
  // the request bodies, the form that fills them and the table that says which
  // providers take one.
  const allowed = {
    'lib/core/diagnostics/report_config.dart',
    'lib/core/models/printer_create.dart',
    'lib/core/printers/provider_form.dart',
    // The demo server strips it from what it stores, as nothing may show one.
    'lib/core/demo/demo_backend.dart',
    'lib/features/dashboard/add_printer_screen.dart',
  };
  final names = RegExp(r'(?<![A-Za-z_])(auth_token|authToken)\b');

  test('no model, repository or screen reads a provider\'s API key', () {
    final offenders = <String>[];
    for (final file
        in Directory('lib')
            .listSync(recursive: true)
            .whereType<File>()
            .where((f) => f.path.endsWith('.dart'))) {
      if (allowed.contains(file.path)) continue;
      final source = file.readAsStringSync();
      for (final m in names.allMatches(source)) {
        final line = '\n'.allMatches(source.substring(0, m.start)).length + 1;
        offenders.add('${file.path}:$line ${m.group(0)}');
      }
    }

    expect(offenders, isEmpty);
  });

  test('the request shapes that name it cannot read a row', () {
    final source = File(
      'lib/core/models/printer_create.dart',
    ).readAsStringSync();
    expect(source, isNot(contains('fromJson')));
    expect(source, isNot(contains('JsonSerializable')));
  });

  test('the guard recognises what it guards', () {
    expect(names.hasMatch("json['auth_token']"), isTrue);
    expect(names.hasMatch('final String? authToken;'), isTrue);
    expect(
      names.hasMatch("body['pre_auth_token']"),
      isFalse,
      reason: 'two-factor, not a provider',
    );
    expect(names.hasMatch('preAuthToken'), isFalse);
  });
}
