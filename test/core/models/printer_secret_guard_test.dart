import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// A Printbuddy's printer row carries the provider's own secrets: `auth_token` (an
/// OctoPrint or Moonraker API key) for a caller with `printers:update`, and
/// `provider_options`, a free string of provider configuration. The app does not
/// model, cache, send or log either (docs/printbuddy-support.md §3.3). The editor
/// that has to send them (stage 4) will write them from what the user typed, never
/// from a row read back.
///
/// Source-scanning, like `capability_gate_shape_test`: the defect is a fact about
/// the code, and the next field is the one to catch.
void main() {
  // Only the log's redaction dictionary may name them: that is where they are
  // blanked.
  const allowed = {'lib/core/diagnostics/report_config.dart'};
  final names = RegExp(
    r'(?<![A-Za-z_])(auth_token|authToken|provider_options|providerOptions)\b',
  );

  test('no model, repository or screen reads a provider\'s secret', () {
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
