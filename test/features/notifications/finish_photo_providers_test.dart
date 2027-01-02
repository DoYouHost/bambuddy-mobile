import 'package:bambuddy_mobile/core/notifications/finish_alert_memory.dart';
import 'package:bambuddy_mobile/core/notifications/notification_prefs.dart';
import 'package:bambuddy_mobile/core/notifications/outcome_alert.dart';
import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/core/settings/settings_repository.dart';
import 'package:bambuddy_mobile/features/notifications/finish_photo_providers.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers.dart';

/// The UI's finish-photo notifier and the service's must never run together
/// (they share one read-modify-write memory), so building this provider must
/// not be what starts it: on a cold start the dashboard builds it a frame
/// before it can stop a service that survived a swipe-away.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('building the notifier does not start it', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    fakeAsync((async) {
      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          credentialsStoreProvider.overrideWithValue(
            InMemoryCredentialsStore(),
          ),
          serverProfileOverride(
            const ServerProfile(
              baseUrl: 'http://192.168.1.10:8000',
              authMode: AuthMode.none,
            ),
          ),
          notificationServiceProvider.overrideWithValue(
            RecordingNotifications(),
          ),
        ],
      );

      expect(container.read(finishPhotoNotifierProvider), isNotNull);
      // Started, it holds the poll's periodic timer.
      expect(async.periodicTimerCount, 0);

      container.dispose();
      async.flushMicrotasks();
    });
  });

  test('an alert of a server that is not in the first slot is found where '
      'the service posted it, and taken down there', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final settings = SettingsRepository(prefs);
    await settings.saveProfile(
      const ServerProfile(baseUrl: 'http://a', authMode: AuthMode.none),
    );
    final b = await settings.saveProfile(
      const ServerProfile(
        baseUrl: 'http://b',
        authMode: AuthMode.none,
        label: 'Work',
      ),
    );
    final memory = FinishAlertMemory(prefs, serverId: b.id);
    await memory.remember(
      PostedAlert(
        event: NotifEvent.printFinished,
        printerId: 1,
        id: 1000001,
        title: 'Print finished',
        body: 'Benchy',
        postedAt: DateTime.now(),
      ),
    );
    final notifications = RecordingNotifications();
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        credentialsStoreProvider.overrideWithValue(InMemoryCredentialsStore()),
        notificationServiceProvider.overrideWithValue(notifications),
      ],
    );
    addTearDown(container.dispose);

    final added = await container
        .read(finishPhotoNotifierProvider)!
        .addOutcome(
          archiveId: 7,
          printerId: 1,
          payload: outcomePayload(7, b.id),
          actions: const [],
        );
    expect(added, isTrue);
    expect(notifications.postedIds, [101000001]);
    expect(notifications.alerts.single['title'], 'Print finished · Work');

    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    const plugin = MethodChannel('dexterous.com/flutter/local_notifications');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final cancelled = <Object?>[];
    messenger.setMockMethodCallHandler(plugin, (call) async {
      cancelled.add((call.arguments as Map)['id']);
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(plugin, null));
    await cancelOutcomeAlert(7, memory: memory);
    expect(cancelled, [114000007, 101000001]);
  });
}
