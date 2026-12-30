import 'dart:async';

import 'package:bambuddy_mobile/features/common/reload_in_place.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

final _server = NotifierProvider<_Server, String>(_Server.new);

class _Server extends Notifier<String> {
  @override
  String build() => 'a';

  void moveTo(String name) => state = name;
}

final _list = AsyncNotifierProvider<_List, String>(_List.new);

class _List extends AsyncNotifier<String> with ReloadInPlace<String> {
  @override
  Future<String> build() async => 'list of ${ref.watch(_server)}';
}

void main() {
  late ProviderContainer c;
  setUp(() async {
    c = ProviderContainer();
    addTearDown(c.dispose);
    c.listen(_list, (_, _) {});
    await c.read(_list.future);
  });

  test('the answer replaces what is shown', () async {
    await c.read(_list.notifier).reloadInPlace(() async => 'read again');
    expect(c.read(_list).value, 'read again');
  });

  for (final fails in [false, true]) {
    test('${fails ? 'a failure' : 'an answer'} of the server the app has left '
        'does not land on the new one\'s list', () async {
      final answer = Completer<String>();
      final reload = c.read(_list.notifier).reloadInPlace(() => answer.future);
      c.read(_server.notifier).moveTo('b');
      await c.read(_list.future);
      fails
          ? answer.completeError(StateError('gone'))
          : answer.complete('list of a, late');
      await reload;
      expect(c.read(_list), const AsyncData('list of b'));
    });
  }
}
