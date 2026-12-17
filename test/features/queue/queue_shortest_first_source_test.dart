import 'package:bambuddy_mobile/features/queue/queue_order.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import '../../helpers.dart';

/// `queue_shortest_first` comes from `GET /settings`, and for a session that may
/// not read that (a 403 leaves it empty) from `GET /settings/ui-flags`, which is
/// where the web's `useUiSettings` takes it.
void main() {
  Future<bool> shortestFirst({
    required Map<String, dynamic> settings,
    Future<Map<String, dynamic>> Function()? flags,
  }) async {
    final container = ProviderContainer(
      retry: neverRetry,
      overrides: <Override>[
        serverSettingsOverride(settings),
        serverUiFlagsProvider.overrideWith(
          (ref) => (flags ?? () async => const <String, dynamic>{})(),
        ),
      ],
    );
    addTearDown(container.dispose);
    final sub = container.listen(queueShortestFirstProvider, (_, _) {});
    addTearDown(sub.close);
    await container.read(serverSettingsProvider.future);
    await container
        .read(serverUiFlagsProvider.future)
        .catchError((Object _) => const <String, dynamic>{});
    return container.read(queueShortestFirstProvider);
  }

  test('the full settings decide when they carry the key', () async {
    expect(
      await shortestFirst(
        settings: {'queue_shortest_first': false},
        flags: () async => {'queue_shortest_first': true},
      ),
      isFalse,
      reason: 'the flags are for an answer without the key',
    );
    expect(
      await shortestFirst(settings: {'queue_shortest_first': true}),
      isTrue,
    );
  });

  test('a session that cannot read the settings takes it from the flags', () {
    return expectLater(
      shortestFirst(
        settings: const {},
        flags: () async => {'queue_shortest_first': true},
      ),
      completion(isTrue),
    );
  });

  test('without the key anywhere it reads as off', () async {
    expect(await shortestFirst(settings: const {}), isFalse);
  });

  test('flags that cannot be read read as off, not as an error', () async {
    expect(
      await shortestFirst(
        settings: const {},
        flags: () async => throw StateError('no route'),
      ),
      isFalse,
    );
  });

  testWidgets(
    'the flags it fell back to are read again when the app resumes or '
    'is pulled to refresh',
    (tester) async {
      var asked = 0;
      final container = ProviderContainer(
        retry: neverRetry,
        overrides: <Override>[
          serverSettingsOverride(const {}),
          serverUiFlagsProvider.overrideWith((ref) async {
            asked++;
            return {'queue_shortest_first': asked > 1};
          }),
        ],
      );
      addTearDown(container.dispose);
      late WidgetRef widgetRef;
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: Consumer(
            builder: (_, ref, _) {
              widgetRef = ref;
              ref.watch(queueShortestFirstProvider);
              return const SizedBox();
            },
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(container.read(queueShortestFirstProvider), isFalse);

      refreshServerSettings(widgetRef);
      await tester.pump();
      await tester.pump();

      expect(asked, 2);
      expect(container.read(queueShortestFirstProvider), isTrue);
    },
  );
}
