import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// `ServerFlavor`, `ServerIdentity` and the bed-jog resolver stay behind the
/// capability layer (docs/20-printbuddy-support.md §4.5). Screens and repositories
/// ask a capability or a trait, never a flavor: the first
/// `if (flavor == printbuddy)` in a widget turns the open registry back into an
/// enum every `switch` has to learn.
///
/// Source-scanning, like `capability_gate_shape_test`: the defect is a fact
/// about the code, and the next import is the one to catch.
void main() {
  /// Where the layer is allowed to be named: the API package itself, sign-in,
  /// the one file that persists a flavor, what leaves the phone and the log, the
  /// demo, and the single wiring file.
  const allowed = [
    'lib/core/api/',
    'lib/core/auth/',
    'lib/core/settings/server_profile.dart',
    'lib/core/diagnostics/',
    'lib/core/usage/',
    'lib/core/demo/',
    'lib/providers.dart',
  ];

  final layer = RegExp(
    r'''import\s+['"][^'"]*(server_flavor|server_identity|bed_jog_resolver)\.dart['"]''',
  );

  Iterable<(String, String)> sources() sync* {
    for (final file
        in Directory('lib')
            .listSync(recursive: true)
            .whereType<File>()
            .where((f) => f.path.endsWith('.dart'))) {
      yield (file.path, file.readAsStringSync());
    }
  }

  test('nothing outside the capability layer imports a flavor', () {
    final offenders = [
      for (final (path, source) in sources())
        if (!allowed.any(path.startsWith) && layer.hasMatch(source)) path,
    ];

    expect(
      offenders,
      isEmpty,
      reason:
          'Ask a capability (docs/20-server-gates.md) or add the question to '
          'lib/core/api/capabilities/; a screen does not branch on the server.',
    );
  });

  test('a version number is parsed in one place', () {
    // `ServerIdentity.tryParse` is what keeps a Printbuddy `0.2.5.7` from ever
    // becoming a Bambuddy version: the flavor decides whether the number is
    // read at all.
    final offenders = [
      for (final (path, source) in sources())
        if (path != 'lib/core/api/capabilities/server_identity.dart' &&
            path != 'lib/core/api/server_version.dart' &&
            source.contains('ServerVersion.tryParse'))
          path,
    ];

    expect(offenders, isEmpty);
  });

  test('the guard sees an import it should refuse', () {
    // Without this the scan could pass by matching nothing.
    expect(
      layer.hasMatch(
        "import '../../core/api/capabilities/server_flavor.dart';",
      ),
      isTrue,
    );
    expect(layer.hasMatch("import 'server_version.dart';"), isFalse);
    expect(
      Directory('lib/core/api/capabilities').existsSync(),
      isTrue,
      reason: 'the layer the guard protects',
    );
  });
}
