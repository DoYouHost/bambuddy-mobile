import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// `docs/20-riverpod-traps.md` section 7: a rebuild gives a notifier a new,
/// mounted `ref`, so the check has to be on the one taken before the request.
/// `test/late_answers_of_the_last_server_test.dart` proves it on the notifiers.
/// Checks that are right on the `ref` of now, and why.
const _onPurpose = {
  // Drops caches after a write, which does no harm on another server.
  'PrintLogNotifier._invalidateFailureViews',
};

void main() {
  test('an answer is checked against the ref its request was sent with', () {
    final unheld = [
      for (final file in Directory('lib').listSync(recursive: true))
        if (file is File && file.path.endsWith('.dart'))
          for (final method in unheldChecks(file.readAsStringSync()))
            if (!_onPurpose.contains(method)) '${file.path}: $method',
    ];
    expect(
      unheld,
      isEmpty,
      reason: 'start the method with `final ref = this.ref;`',
    );
  });

  group('the check itself', () {
    String notifier(
      String body, {
      String watched = 'serverProfileProvider',
      String? bumps,
    }) =>
        '''
class A extends Notifier<int> {
  @override
  int build() {
    ${bumps ?? ''}
    return ref.watch($watched);
  }

  Future<void> refresh() async {
$body
  }
}
''';
    const late = '''
    final next = await _load();
    if (!ref.mounted) return;
    state = next;''';

    test('finds a late check on the ref of now', () {
      expect(unheldChecks(notifier(late)), ['A.refresh']);
    });

    test('passes a held ref and a compared repository', () {
      for (final body in [
        '    final ref = this.ref;\n$late',
        late.replaceFirst('ref.mounted', 'ref.stillOn(repositoryProvider, r)'),
      ]) {
        expect(unheldChecks(notifier(body)), isEmpty, reason: body);
      }
    });

    test('passes a counted request only where the rebuild counts too', () {
      for (final count in ['_epoch', '_server']) {
        final body = late.replaceFirst(
          'ref.mounted',
          'ref.mounted || n != $count',
        );
        expect(unheldChecks(notifier(body)), ['A.refresh']);
        expect(unheldChecks(notifier(body, bumps: '$count++;')), isEmpty);
      }
    });

    test('leaves out what a new server does not rebuild', () {
      expect(
        unheldChecks(notifier(late, watched: 'settingsRepositoryProvider')),
        isEmpty,
      );
    });

    test('leaves out a check before the request', () {
      expect(
        unheldChecks(notifier('    if (!ref.mounted) return;\n    await a();')),
        isEmpty,
      );
    });
  });
}

/// The methods of [source]'s notifiers that ask `ref.mounted` after an `await`
/// although a new server may have replaced that `ref` meanwhile.
List<String> unheldChecks(String source) {
  final found = <String>[];
  final classes = RegExp(
    r'^(?:final |abstract )*class (\w+)[^{]*?Notifier<[^{]*\{(.*?)^\}',
    multiLine: true,
    dotAll: true,
  );
  final rebuilt = RegExp(
    r'watch\(\s*(serverProfileProvider|wearTransportProvider|'
    r'(?!settingsRepository)\w+RepositoryProvider)',
  );
  final methods = RegExp(
    r'^  (?! )[^\n]*?(\w+)\([^;]*?\) (?:async )?(?:=> [^;]*?)?\{\n(.*?)^  \}',
    multiLine: true,
    dotAll: true,
  );
  final held = RegExp(
    r'final ref = this\.ref;|stillOn\(|sameServer\(|superseded\(',
  );
  // A count tells the servers apart only if the rebuild moves it on.
  final counted = RegExp(r'(?:!=|==) (_epoch|_generation|_server)\b');
  for (final c in classes.allMatches(source)) {
    if (!rebuilt.hasMatch(c[2]!)) continue;
    final build = RegExp(
      r'^  [^\n]* build\(\).*?^  \}',
      multiLine: true,
      dotAll: true,
    ).firstMatch(c[2]!)?[0];
    final bumped = {
      for (final m in RegExp(r'\+\+(_\w+)|(_\w+)\+\+').allMatches(build ?? ''))
        m[1] ?? m[2],
    };
    for (final m in methods.allMatches(c[2]!)) {
      final body = m[2]!;
      final asked = body.indexOf(RegExp(r'\bawait\b'));
      if (asked < 0 || m[1] == 'build' || held.hasMatch(body)) continue;
      final count = counted.firstMatch(body)?[1];
      if (count != null && bumped.contains(count)) continue;
      if (RegExp(
        r'(?<!this\.)\bref\.mounted',
      ).hasMatch(body.substring(asked))) {
        found.add('${c[1]}.${m[1]}');
      }
    }
  }
  return found;
}
