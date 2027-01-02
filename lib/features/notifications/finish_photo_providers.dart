import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/notifications/finish_alert_memory.dart';
import '../../core/notifications/finish_photo_image.dart';
import '../../core/notifications/finish_photo_notifier.dart';
import '../../core/notifications/server_alerts.dart';
import '../../providers.dart';
import '../dashboard/ws_providers.dart';

/// The UI isolate's half of the finish-photo path.
///
/// The alert is always posted by the foreground service, but the photo arrives a
/// minute or so later — often after the user has opened the app, which stops
/// that service and leaves this isolate holding the only live socket. Which
/// notification to update comes from [FinishAlertMemory], since the isolate that
/// posted it is gone by then.
///
/// Exactly one of the two may run: `BackgroundHandover` stops this one as the
/// service takes over and starts it again only once the service is off this server.
/// Overlapping them would fetch every photo twice and let their read-modify-write
/// on the shared memory drop an entry, stranding a notification without a photo.
///
/// Built stopped for that reason: on a cold start it exists before a service
/// that survived a swipe-away has been stopped.
final finishPhotoNotifierProvider = Provider<FinishPhotoNotifier?>((ref) {
  final profile = ref.watch(serverProfileProvider);
  if (profile == null || profile.isDemo) return null;

  final prefs = ref.watch(sharedPreferencesProvider);
  final settings = ref.watch(settingsRepositoryProvider);
  final archives = ref.watch(archiveRepositoryProvider);
  final media = ref.watch(mediaAuthServiceProvider);
  final dio = ref.watch(bareDioProvider);
  final selector = ref.watch(addressSelectorProvider)!;

  final notifier = FinishPhotoNotifier(
    updates: ref.watch(wsClientProvider).archiveUpdates,
    fetchArchive: archives.byId,
    recentArchives: (printerId) => archives.list(
      limit: FinishPhotoNotifier.archiveLookback,
      printerId: printerId,
    ),
    fetchPicture: (printerId, archiveId, filename) => FinishPhotoImage.store(
      serverId: profile.id,
      baseUrl: selector.current.url,
      printerId: printerId,
      archiveId: archiveId,
      filename: filename,
      dio: dio,
      auth: media.auth,
    ),
    notifications: ServerAlerts.of(
      settings,
      profile.id,
      ref.watch(notificationServiceProvider),
    ),
    memory: FinishAlertMemory(prefs, serverId: profile.id),
    // Read per frame rather than captured: this provider outlives a trip to the
    // settings screen, and the switch there is meant to take effect at once.
    isEnabled: () => settings.loadNotificationPrefs().finishPhoto,
  );
  ref.onDispose(notifier.stop);
  return notifier;
});
