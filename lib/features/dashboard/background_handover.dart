import 'dart:async';

import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:clock/clock.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/notifications/background_sync.dart';
import '../../core/notifications/launch_relay.dart';
import '../../core/settings/server_profile.dart';
import '../../core/watch/watch_push.dart';
import '../../core/widget/widget_publisher.dart';
import '../../providers.dart';
import '../../router.dart';
import '../notifications/finish_photo_providers.dart';
import 'providers.dart';
import 'ws_providers.dart';

/// Who watches the printers of a server, never two and never nobody: of the selected
/// one this isolate while the app is in front, and of all of them the foreground
/// service else. With one server saved no service runs in front.
///
/// Owned by the app, not by a screen. It used to live in the dashboard's
/// state, which made a mounted dashboard a condition of background monitoring
/// and split the cold-start order over two files: the watch relay started in
/// `app.dart` before the dashboard's first frame had stopped a service left
/// over from the last launch.
final backgroundHandoverProvider = Provider<BackgroundHandover>((ref) {
  final handover = BackgroundHandover(ref);
  ref.onDispose(handover.dispose);
  return handover;
});

class BackgroundHandover {
  BackgroundHandover(this._ref);

  final Ref _ref;
  AppLifecycleListener? _lifecycle;
  bool _disposed = false;

  /// Whether the service is known to be off the selected server, so the UI's
  /// finish-photo notifier may run: the two share one read-modify-write memory.
  /// False until [start] has dealt with a surviving service, and while paused.
  bool _serviceDown = false;

  bool _away = false;

  /// Changes of the selected server the service has yet to hear of. Until then it
  /// hunts the photos of the one now on screen.
  int _leaving = 0;

  bool get _huntsPhotos => _serviceDown && _leaving == 0;

  final _servers = <ProviderSubscription<Object?>>[];

  /// The tail of [_serviceTurn]'s queue.
  Future<void> _serviceChanges = Future.value();

  /// What the last transition asked for. A start or stop that waited its turn in
  /// [_serviceTurn] while the user came and went may be the opposite of it by
  /// then: a stop that ran anyway would leave the start after it to be made from
  /// the background, where Android 12 may refuse it.
  bool _serviceWanted = false;

  /// Counts pauses and resumes, so a callback that outlived the transition it
  /// was started for can tell and stand down.
  int _epoch = 0;

  /// Idempotent. Called once by the app as it comes up, which is already
  /// resumed: no transition will announce it.
  void start() {
    if (_lifecycle != null || _disposed) return;
    _lifecycle = AppLifecycleListener(onPause: _onPause, onResume: _onResume);
    // A rebuilt notifier (a new socket, a new profile) comes back stopped.
    _ref.listen(finishPhotoNotifierProvider, (_, next) {
      if (_huntsPhotos) next?.start();
    });
    // On the container: a provider nobody watches has its own listeners paused.
    final container = _ref.container;
    _servers
      ..add(
        container.listen<String?>(
          serverProfileProvider.select((p) => p?.id),
          (_, server) => _onSelected(server),
        ),
      )
      // A server removed while another is selected changes no profile, and the watch
      // may be on it. Any change of the list is the service's to know.
      ..add(
        container.listen<List<ServerProfile>>(serversProvider, (before, now) {
          _onServers();
          if ((before?.length ?? 0) > now.length) {
            pushConfigToWatch(container.read);
          }
        }),
      )
      ..add(
        container.listen<bool>(
          bgMonitoringEnabledProvider,
          (_, enabled) => enabled ? _onServers() : null,
        ),
      );
    openServer = _openServer;
    final epoch = _epoch;
    // `whenComplete`: a platform that cannot answer still leaves this isolate
    // the only one there is, and the error goes on to the uncaught handler.
    unawaited(
      _takeOverFromSurvivingService().whenComplete(() => _takeBack(epoch)),
    );
  }

  void dispose() {
    _disposed = true;
    for (final subscription in _servers) {
      subscription.close();
    }
    if (_lifecycle != null) openServer = null;
    _lifecycle?.dispose();
    _lifecycle = null;
  }

  /// Selects [server] and waits for its screens, or what is opened next would go
  /// with the old ones. False when they do not come, or another server was selected
  /// meanwhile.
  Future<bool> _openServer(String server) async {
    if (!await _ref.read(serverProfileProvider.notifier).select(server)) {
      return false;
    }
    // Nothing is drawn while the app is away, so the time is bounded, not the frames.
    final waited = clock.stopwatch()..start();
    do {
      var drawn = true;
      await WidgetsBinding.instance.endOfFrame.timeout(
        const Duration(seconds: 1),
        onTimeout: () => drawn = false,
      );
      if (_disposed || _ref.read(serverProfileProvider)?.id != server) {
        return false;
      }
      // A router not drawn yet does not say where it is.
      if (drawn && !isSwitchingServer(_ref.read(routerProvider))) return true;
    } while (waited.elapsed < const Duration(seconds: 30));
    return false;
  }

  void _onSelected(String? server) {
    _leaving++;
    server == null ? _endService() : _onServers();
    unawaited(
      _serviceSettled().whenComplete(() {
        _leaving--;
        if (!_disposed && _huntsPhotos) {
          _ref.read(finishPhotoNotifierProvider)?.start();
        }
      }),
    );
  }

  /// A running service reads the saved servers again and goes on with the ones that
  /// did not change.
  void _onServers() {
    if (!_away) return _watchOthers();
    if (!_serviceWanted) return;
    final monitor = _ref.read(backgroundMonitorProvider);
    // In its turn: a service still coming up has nobody to hear it.
    unawaited(
      _serviceTurn(() async {
        if (_serviceWanted) await monitor.sync(BackgroundSync.servers);
      }),
    );
  }

  /// In front: the service for the servers that are not on screen, and none where
  /// there are no others. Not before [_takeBack], which has dealt with the one that
  /// watched them all.
  void _watchOthers() {
    if (_away || _disposed || !_serviceDown) return;
    final selected = _ref.read(serverProfileProvider)?.id;
    final settings = _ref.read(settingsRepositoryProvider);
    final others =
        selected != null &&
        _ref.read(bgMonitoringEnabledProvider) &&
        settings.loadWatchedServers().any((server) => server.id != selected);
    if (!others) return _endService();
    _serviceWanted = true;
    final monitor = _ref.read(backgroundMonitorProvider);
    unawaited(
      _serviceTurn(() async {
        // Away, a service told of the app in front would leave out the selected one.
        if (_away || !_serviceWanted) return;
        await settings.saveAppInFront(true);
        final started = await monitor.start();
        if (started) {
          _logBgService('ui_start', {'started': true, 'front': true});
        } else {
          await monitor.sync(BackgroundSync.servers);
        }
      }).catchError(_startRefused),
    );
  }

  /// Android may refuse at any time, so it is a record, not a bug.
  void _startRefused(Object error) => _logBgService('ui_start_refused', {
    'why': error is PlatformException
        ? error.code
        : error.runtimeType.toString(),
  });

  /// There is nothing left to watch.
  void _endService() {
    if (!_serviceWanted) return;
    _serviceWanted = false;
    final monitor = _ref.read(backgroundMonitorProvider);
    unawaited(
      _serviceTurn(() async {
        // Wanted again by now: stopped, it would have to be started from behind,
        // which Android may refuse.
        if (_serviceWanted) return;
        try {
          await monitor.stop();
        } on Object catch (error) {
          // As in [_onResume]: it may still be watching the server now selected.
          if (_leaving > 0) _serviceDown = false;
          _logBgService('ui_stop_refused', {
            'why': error.runtimeType.toString(),
          });
        }
      }),
    );
  }

  /// Background monitoring was switched off: a running service ends now
  /// rather than at the next resume.
  Future<void> stopDisabledService() async {
    _serviceWanted = false;
    final stopped = await _serviceTurn(
      _ref.read(backgroundMonitorProvider).stop,
    );
    // Its own verb: the one explanation the service's `destroy` cannot carry.
    if (stopped) _logBgService('ui_stop_disabled');
  }

  void _onPause() {
    final epoch = ++_epoch;
    _away = true;
    _serviceWanted = false;
    // Nothing to watch without a server, and the service would only stop
    // itself (`PrintMonitorTaskHandler.onStart`).
    final selected = _ref.read(serverProfileProvider)?.id;
    if (selected == null) return;
    final settings = _ref.read(settingsRepositoryProvider);
    final muted = settings.loadAlertsMuted(selected);
    // With every server muted there is no service either.
    if (_ref.read(bgMonitoringEnabledProvider) &&
        (!muted || settings.loadWatchedServers().isNotEmpty)) {
      final monitor = _ref.read(backgroundMonitorProvider);
      _serviceWanted = true;
      unawaited(
        _serviceTurn(() async {
          if (!_serviceWanted) return null;
          await settings.saveAppInFront(false);
          final started = await monitor.start();
          if (!started) await monitor.sync(BackgroundSync.servers);
          return started;
        }).then((started) {
          if (started == null) return;
          // Recorded from here, the one isolate that is certainly able to
          // write: the service's own stream gives up silently in several cases
          // and each looks like an app that was never backgrounded.
          _logBgService('ui_start', {'started': started});
          // Already running, so its start-up never ran for this recording and
          // it has no idea one exists: the normal state after one swipe-away.
          if (!started) monitor.sync(BackgroundSync.diagnostics);
          // The service draws the widgets from here: a write of this side's
          // still waiting for a cover would land over its newer one. Not
          // before it runs, as with no service that write is the last there is.
          if (epoch == _epoch) WidgetPublisher.forget();
        }, onError: _startRefused),
      );
      // Exactly one responder may listen at a time — a request answered twice
      // is a command executed twice (e.g. double startNext). The service answers
      // for the selected server, so not while that is muted.
      if (!muted) unawaited(_ref.read(wearRelayHandlerProvider).stop());
    }
    // The UI goes silent: the service keeps the process alive, so a timer
    // left running would keep polling and feed a second set of alerts.
    if (_ref.exists(printerStatusesProvider)) {
      _ref.read(printerStatusesProvider.notifier).suspend();
    }
    if (_ref.exists(dashboardProvider)) {
      _ref.read(dashboardProvider.notifier).pausePolling();
    }
    _ref.read(dashboardWatchedProvider.notifier).setForeground(false);
    _ref.read(tokenRefresherProvider)?.stop();
    _ref.read(cameraTokenRefresherProvider)?.stop();
    _ref.read(mediaAuthRefresherProvider)?.stop();
    _serviceDown = false;
    final finishPhoto = _ref.read(finishPhotoNotifierProvider);
    if (finishPhoto != null) unawaited(finishPhoto.stop());
  }

  void _onResume() {
    final epoch = ++_epoch;
    _away = false;
    _serviceWanted = false;
    final monitor = _ref.read(backgroundMonitorProvider);
    // Started anew for the others ([_watchOthers]), so that it reads the language and
    // everything else it reads once.
    unawaited(
      _serviceTurn(() async => !_serviceWanted && await monitor.stop()).then((
        stopped,
      ) {
        // Only when there was something to stop: with monitoring off the app
        // still asks on every resume.
        if (stopped) _logBgService('ui_stop');
        // `then`, unlike [start]: a stop that threw may have left the service
        // running, and two relays cost more than none for one session.
        _takeBack(epoch);
      }),
    );
    if (_ref.read(serverProfileProvider) == null) return;
    // First: the network may have changed unheard, and what follows asks.
    _ref.read(addressSelectorProvider)?.refresh().ignore();
    if (_ref.exists(dashboardProvider)) {
      _ref.read(dashboardProvider.notifier).resumePolling();
    }
    if (_ref.exists(printerStatusesProvider)) {
      _ref.read(printerStatusesProvider.notifier).resume();
    }
    _ref.read(dashboardWatchedProvider.notifier).setForeground(true);
    _ref.read(tokenRefresherProvider)?.start();
    _ref.read(cameraTokenRefresherProvider)?.start();
    _ref.read(mediaAuthRefresherProvider)?.start();
  }

  /// Takes the watch relay and the photo hunt for this isolate, with the
  /// service down. Stands down when the app was paused again before the stop
  /// landed: both went back to the service by then.
  void _takeBack(int epoch) {
    if (_disposed || epoch != _epoch) return;
    // The service may have drawn the widgets until it ended.
    if (_ref.exists(printerStatusesProvider)) {
      _ref.read(printerStatusesProvider.notifier).retakeWidgets();
    } else {
      WidgetPublisher.forget();
    }
    unawaited(_ref.read(wearRelayHandlerProvider).start());
    _serviceDown = true;
    if (_huntsPhotos) _ref.read(finishPhotoNotifierProvider)?.start();
    _watchOthers();
  }

  /// A service Android restarted after a swipe-away runs on whatever it froze
  /// at its own start-up, and its watch relay answers alongside this one's.
  Future<void> _takeOverFromSurvivingService() {
    final monitor = _ref.read(backgroundMonitorProvider);
    return _serviceTurn(() async {
      if (!await monitor.isRunning()) return;
      _logBgService('ui_stop_survivor');
      await monitor.stop();
    });
  }

  /// Over once no change is queued: one may be skipped for a later one's sake.
  Future<void> _serviceSettled() async {
    Future<void> last;
    do {
      last = _serviceChanges;
      await last;
    } while (!identical(last, _serviceChanges));
  }

  /// Runs a service start or stop after the one before it has landed. Each is
  /// a platform call that takes time, and a stop that overtakes the start it
  /// follows finds nothing to stop and leaves the service running under an
  /// app that is back in the foreground.
  Future<T> _serviceTurn<T>(Future<T> Function() change) {
    final done = _serviceChanges.then((_) => change());
    _serviceChanges = done.then((_) {}, onError: (Object _) {});
    return done;
  }

  /// Hands the background service's lifecycle to the log from the UI side, where
  /// there is always a buffer to write into.
  ///
  /// `LogSource.fgs` even though the UI isolate writes it: the source names the
  /// **subsystem**, not the writer, and a reader who filters the service's lane
  /// has to see the half of its lifecycle only this side can report. These used
  /// to file as `app`/`bg_service` with the verb in a field, which split one
  /// story across two lanes and two grammars.
  ///
  /// The `ui_` verbs stay distinct from the service's own `start` / `destroy`:
  /// "the UI asked" and "the service's start-up ran" are different moments, and
  /// a report carrying the first without the second is exactly the interesting
  /// one.
  void _logBgService(String event, [Map<String, Object?> fields = const {}]) =>
      DiagnosticRecorder.active?.add(LogSource.fgs, event, fields: fields);
}
