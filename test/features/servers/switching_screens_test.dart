import 'dart:async';

import 'package:bambuddy_mobile/core/app_context.dart';
import 'package:bambuddy_mobile/core/models/queue_item.dart';
import 'package:bambuddy_mobile/core/notifications/launch_relay.dart';
import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/core/settings/settings_repository.dart';
import 'package:bambuddy_mobile/data/queue_repository.dart';
import 'package:bambuddy_mobile/features/dashboard/background_handover.dart';
import 'package:bambuddy_mobile/features/queue/queue_providers.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:bambuddy_mobile/router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers.dart';

// The app's own router over two demos, one of which does not answer.

class _Queue extends Fake implements QueueRepository {
  _Queue(this.rows);

  final Future<List<QueueItem>> rows;

  @override
  Future<List<QueueItem>> fetchActive({int? printerId}) => rows;
}

void main() {
  late ServerProfile a;
  late ServerProfile b;
  late Completer<List<QueueItem>> silent;
  late ProviderContainer container;

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  /// The app on A, with a dialog of it open over its queue.
  Future<void> launch(WidgetTester tester) async {
    usePhoneWindow(tester);
    SharedPreferences.setMockInitialValues({'tour_seen': true});
    final prefs = await SharedPreferences.getInstance();
    final settings = SettingsRepository(prefs);
    b = await settings.saveProfile(
      const ServerProfile(
        baseUrl: DemoConfig.printbuddyBaseUrl,
        authMode: AuthMode.none,
      ),
    );
    a = await settings.saveProfile(
      const ServerProfile(baseUrl: DemoConfig.baseUrl, authMode: AuthMode.none),
    );
    silent = Completer<List<QueueItem>>();
    container = ProviderContainer(
      retry: neverRetry,
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        credentialsStoreProvider.overrideWithValue(InMemoryCredentialsStore()),
        notificationServiceProvider.overrideWithValue(RecordingNotifications()),
        inertBackgroundMonitorOverride,
        queueRepositoryProvider.overrideWith(
          (ref) => _Queue(
            ref.watch(serverProfileProvider)?.id == a.id
                ? Future.value([
                    QueueItem.fromJson(const {
                      'id': 5,
                      'position': 1,
                      'status': 'pending',
                      'archive_name': 'Row of A',
                    }),
                  ])
                : silent.future,
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    container.read(backgroundHandoverProvider).start();

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: Consumer(
          builder: (_, ref, _) => plRouterApp(ref.watch(routerProvider)),
        ),
      ),
    );
    await settle(tester);
  }

  Future<void> close(WidgetTester tester) async {
    if (!silent.isCompleted) silent.complete(const []);
    await tester.pumpWidget(const SizedBox());
    container.dispose();
    await tester.pump(const Duration(minutes: 2));
  }

  testWidgets('what was open of the server left is gone before the new one '
      'answers', (tester) async {
    await launch(tester);
    container.read(routerProvider).go('/queue');
    await settle(tester);
    expect(container.read(queueProvider).value?.single.id, 5);
    bool? answer;
    unawaited(
      showDialog<bool>(
        context: rootNavigatorKey.currentContext!,
        builder: (_) => const Dialog(child: Text('Delete row 5?')),
      ).then((v) => answer = v ?? false),
    );
    await settle(tester);
    expect(find.text('Delete row 5?'), findsOneWidget);

    var opened = false;
    unawaited(openServer!(b.id).then((v) => opened = v));
    await settle(tester);

    expect(opened, isTrue);
    expect(container.read(serverProfileProvider)!.id, b.id);
    expect(answer, isFalse);
    expect(find.text('Delete row 5?'), findsNothing);
    final router = container.read(routerProvider);
    expect(openPath(router), '/');
    expect(container.read(queueProvider).value, isNull);

    router.go('/queue');
    await settle(tester);
    expect(openPath(router), '/queue');
    expect(container.read(queueProvider).value, isNull);

    await close(tester);
  });

  testWidgets('a tap overtaken by another switch opens nothing', (
    tester,
  ) async {
    await launch(tester);
    bool? opened;
    unawaited(openServer!(b.id).then((v) => opened = v));
    await tester.idle();
    expect(container.read(serverProfileProvider)!.id, b.id);
    unawaited(container.read(serverProfileProvider.notifier).select(a.id));
    await settle(tester);
    expect(container.read(serverProfileProvider)!.id, a.id);
    expect(opened, isFalse);
    expect(openPath(container.read(routerProvider)), '/');
    await close(tester);
  });

  testWidgets('a tap while nothing is drawn waits for the screens', (
    tester,
  ) async {
    await launch(tester);
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    bool? opened;
    unawaited(openServer!(b.id).then((v) => opened = v));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(opened, isNull);
    for (final state in [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await settle(tester);
    expect(opened, isTrue);
    expect(openPath(container.read(routerProvider)), '/');
    await close(tester);
  });

  testWidgets('a second switch still waits for the screens of the first '
      'server', (tester) async {
    await launch(tester);
    container.read(routerProvider).go('/queue');
    await settle(tester);
    final row = tester.element(find.text('Row of A'));
    unawaited(
      showDialog<void>(
        context: rootNavigatorKey.currentContext!,
        builder: (_) => const Dialog(child: Text('Delete row 5?')),
      ),
    );
    await settle(tester);
    final profiles = container.read(serverProfileProvider.notifier);
    await profiles.select(b.id);
    await tester.pump();
    expect(row.mounted, isTrue, reason: 'on its way out');
    await profiles.select(a.id);
    await tester.pump();

    final router = container.read(routerProvider);
    for (var i = 0; i < 100 && openPath(router) != '/'; i++) {
      await tester.pump(const Duration(milliseconds: 10));
    }
    expect(openPath(router), '/');
    expect(row.mounted, isFalse);
    await close(tester);
  });
}
