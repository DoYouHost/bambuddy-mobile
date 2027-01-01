import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// A provider kept for one server (`keepForServer`) is disposed of between two
/// only when nothing holds it, and a provider that is itself kept for good holds
/// what it watches, listened to or not. The screens would then show the old
/// server's answer, so the source is read for it.
void main() {
  final files = [
    for (final f in Directory('lib').listSync(recursive: true))
      if (f is File && f.path.endsWith('.dart') && !f.path.contains('/wear/'))
        f.readAsStringSync(),
  ];
  final parts = [
    for (final file in files)
      ...file.split(RegExp(r'^(?=[A-Za-z@])', multiLine: true)),
  ];

  /// Top-level declarations by name.
  final named = <String, String>{};
  for (final part in parts) {
    final name =
        RegExp(r'^final\b[^=]*?\b(\w+)\s*=').firstMatch(part)?[1] ??
        RegExp(r'^(?:abstract )?class (\w+)').firstMatch(part)?[1] ??
        RegExp(r'^[\w<>?, ]+? (\w+)(?:<[^(]*>)?\(').firstMatch(part)?[1];
    if (name != null) named[name] = part;
  }

  /// With the class of a notifier and the one it extends.
  String bodyOf(String name) {
    final body = StringBuffer(named[name]!);
    for (final c in RegExp(r'(\w+)\.new').allMatches(named[name]!)) {
      final notifier = named[c[1]] ?? '';
      final base = RegExp(r'extends (\w+)').firstMatch(notifier)?[1];
      body
        ..write(notifier)
        ..write(base == null ? '' : named[base] ?? '');
    }
    return '$body';
  }

  final providers = [
    for (final MapEntry(:key, :value) in named.entries)
      if (key.endsWith('Provider') && value.startsWith('final')) key,
  ];
  const gates = ['capabilityGate', 'serverGate', 'serverValue'];
  bool disposes(String name) => RegExp(
    '=\\s*(\\w*Provider\\.autoDispose|${gates.join('|')})',
  ).hasMatch(named[name]!);

  test('the gates are disposed of with the screens', () {
    for (final gate in gates) {
      expect(named[gate], contains('Provider.autoDispose'), reason: gate);
    }
  });

  test('nothing kept for good holds what is kept for one server', () {
    final goes = {
      for (final name in providers)
        if (bodyOf(name).contains('ref.keepForServer()')) name,
    };
    expect(goes.length, greaterThan(15), reason: 'the search found them');
    expect(goes.where((n) => !disposes(n)), isEmpty);

    // And whatever watches one, through a function or not.
    final tainted = {...goes, ...gates};
    final holders = <String>{};
    for (var before = -1; before != tainted.length;) {
      before = tainted.length;
      for (final name in named.keys) {
        if (tainted.contains(name)) continue;
        final body = bodyOf(name);
        final isProvider = providers.contains(name);
        final watches = RegExp(
          r'(?:watch|listen)(?:<[^(]*>)?\(\s*(\w+)',
        ).allMatches(body).any((m) => tainted.contains(m[1]));
        final calls =
            isProvider &&
            RegExp(r'(\w+)\(\s*ref\b')
                .allMatches(body)
                .any(
                  (m) =>
                      tainted.contains(m[1]) && !m[1]!.endsWith('Provider') ||
                      gates.contains(m[1]),
                );
        final helper =
            !isProvider &&
            watches &&
            RegExp(r'\(\s*Ref ref\b').hasMatch(named[name]!);
        if (isProvider && (watches || calls) || helper) {
          tainted.add(name);
          if (isProvider && !disposes(name)) holders.add(name);
        }
      }
    }
    expect(tainted, contains('billingEnabledProvider'));
    expect(holders, isEmpty);
  });

  test('no link is held that the switch does not know of', () {
    expect(
      [
        for (final file in files)
          ...RegExp(r'\bref\.keepAlive\(').allMatches(file),
      ],
      isEmpty,
      reason: 'keepForServer() instead',
    );
  });

  test('what asks a server is not kept for good', () {
    final kept = [
      for (final name in providers)
        if (RegExp(
          r'=\s*(FutureProvider|AsyncNotifierProvider)(?!\.autoDispose)',
        ).hasMatch(named[name]!))
          name,
    ];
    expect(kept.toSet(), {
      // Told by [ServerProfileNotifier] itself.
      'currentUserProvider',
      // Read for its future alone, which is the new server's.
      'serverIdentityProvider',
      // No server's.
      'appVersionProvider',
      'mixColorizerProvider',
      'processSchemaProvider',
      'newsVideoCacheProvider',
      'newsClientProvider',
      'newsFeedProvider',
    });
  });
}
