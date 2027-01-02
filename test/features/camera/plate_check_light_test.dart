import 'dart:async';

import 'package:bambuddy_mobile/features/camera/plate_check_light.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late List<String> sent;
  late Object printer;
  setUp(() {
    sent = [];
    printer = Object();
  });

  PlateCheckLight visit() => PlateCheckLight.of(printer)..enter();
  Future<bool> on() async {
    sent.add('on');
    return true;
  }

  Future<void> off() async => sent.add('off');

  test('lit by a visit, it goes out with it', () async {
    final light = visit();
    expect(await light.light(on), isTrue);
    await light.leave(off);
    expect(sent, ['on', 'off']);
    expect(light.isOurs, isFalse);
  });

  test('lit by nobody, it is not touched', () async {
    await visit().leave(off);
    expect(sent, isEmpty);
  });

  test('two visits light it once, and the last to leave puts it out', () async {
    final first = visit();
    await first.light(on);
    final second = visit();
    await second.light(on);
    await second.leave(off);
    expect(sent, ['on']);
    await first.leave(off);
    expect(sent, ['on', 'off']);
  });

  for (final lost in [false, true]) {
    test('a visit waits to light it until the last has put it out'
        '${lost ? ', or failed to' : ''}', () async {
      final request = Completer<void>();
      final first = visit();
      await first.light(on);
      final leaving = first.leave(() {
        sent.add('off');
        return request.future;
      });
      await pumpEventQueue();
      final second = visit();
      final lit = second.light(on);
      await pumpEventQueue();
      expect(sent, ['on', 'off']);

      if (lost) {
        request.completeError(StateError('a bug'));
        await expectLater(leaving, throwsStateError);
      } else {
        request.complete();
        await leaving;
      }
      expect(await lit, isTrue);
      expect(sent, ['on', 'off', 'on']);
      await second.leave(off);
      expect(sent, ['on', 'off', 'on', 'off']);
    });
  }

  for (final lights in [false, true]) {
    test('a third visit waits too, after a second that '
        '${lights ? 'lit it' : 'only passed by'}', () async {
      final request = Completer<void>();
      final first = visit();
      await first.light(on);
      final leaving = first.leave(() {
        sent.add('off');
        return request.future;
      });
      await pumpEventQueue();

      final second = visit();
      final waiting = [
        leaving,
        if (lights) second.light(on),
        second.leave(off),
      ];
      await pumpEventQueue();
      final third = visit();
      waiting.add(third.light(on));
      await pumpEventQueue();
      expect(sent, ['on', 'off']);

      request.complete();
      await Future.wait(waiting);
      expect(sent, ['on', 'off', 'on']);
      expect(third.isOurs, isTrue);
      await third.leave(off);
      expect(sent, ['on', 'off', 'on', 'off']);
    });
  }

  test('a visit over before its turn leaves it dark', () async {
    final request = Completer<void>();
    final first = visit();
    await first.light(on);
    final leaving = first.leave(() {
      sent.add('off');
      return request.future;
    });
    await pumpEventQueue();
    final second = visit();
    var here = true;
    final lit = second.light(() async => here && await on());
    here = false;
    final left = second.leave(off);
    request.complete();
    expect(await lit, isFalse);
    await Future.wait([leaving, left]);
    expect(sent, ['on', 'off']);
    expect(second.isOurs, isFalse);
  });

  test('waiting behind another, a visit that follows lights it itself when '
      'the first was refused', () async {
    final request = Completer<bool>();
    final first = visit();
    final refused = first.light(() => request.future);
    final second = visit();
    final lit = second.light(on);
    await pumpEventQueue();
    expect(sent, isEmpty, reason: 'one request at a time');
    request.complete(false);
    expect(await refused, isFalse);
    expect(await lit, isTrue);
    await first.leave(off);
    await second.leave(off);
    expect(sent, ['on', 'off']);
  });

  test(
    'a request that throws before it is sent does not hold up the next',
    () async {
      final light = visit();
      await expectLater(
        light.light(() => throw StateError('a bug')),
        throwsStateError,
      );
      expect(await light.light(on), isTrue);
      await expectLater(
        light.leave(() => throw StateError('a bug')),
        throwsStateError,
      );
      expect(light.isOurs, isFalse);
    },
  );

  test('one that only passed by still leaves it dark', () async {
    final request = Completer<bool>();
    final first = visit();
    final lit = first.light(() => request.future);
    await pumpEventQueue();
    final leaving = first.leave(off);
    final passing = visit().leave(off);
    request.complete(true);
    await Future.wait([lit, leaving, passing]);
    expect(sent, ['off']);
  });

  test('refused or broken, it can be lit by the next visit', () async {
    final first = visit();
    expect(await first.light(() async => false), isFalse);
    await expectLater(
      first.light(() async => throw StateError('a bug')),
      throwsStateError,
    );
    await first.leave(off);
    expect(sent, isEmpty);

    final next = visit();
    expect(await next.light(on), isTrue);
    await next.leave(off);
    expect(sent, ['on', 'off']);
  });
}
