import 'package:bambuddy_mobile/core/keyed_timers.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const second = Duration(seconds: 1);

  test('a new timer replaces the last one of its key only', () {
    fakeAsync((async) {
      final timers = KeyedTimers<String>();
      final fired = <String>[];
      timers
        ..start('a', second, () => fired.add('a1'))
        ..start('b', second, () => fired.add('b'));
      async.elapse(second ~/ 2);
      timers.start('a', second, () => fired.add('a2'));
      async.elapse(second ~/ 2);
      expect(fired, ['b']);
      async.elapse(second ~/ 2);
      expect(fired, ['b', 'a2']);
    });
  });

  test('a timer started from its own callback runs', () {
    fakeAsync((async) {
      final timers = KeyedTimers<int>();
      var fired = 0;
      timers.start(1, second, () {
        fired++;
        timers.start(1, second, () => fired++);
      });
      async.elapse(second * 2);
      expect(fired, 2);
      timers.cancelAll();
    });
  });

  test('nothing fires once all are cancelled, and a new one still can', () {
    fakeAsync((async) {
      final timers = KeyedTimers<int>();
      final fired = <int>[];
      timers
        ..start(1, second, () => fired.add(1))
        ..start(2, second, () => fired.add(2))
        ..cancelAll()
        ..start(1, second, () => fired.add(3));
      async.elapse(second * 2);
      expect(fired, [3]);
    });
  });
}
