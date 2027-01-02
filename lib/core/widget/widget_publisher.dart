import 'dart:async';
import 'dart:convert';

import 'package:clock/clock.dart';

import '../../l10n/app_localizations.dart';
import '../format/datetime_format.dart';
import '../format/duration_format.dart';
import '../models/printer_status.dart';
import '../theme/dash_theme.dart';
import 'widget_cover_cache.dart';
import 'widget_snapshot.dart';
import 'widget_status.dart';
import 'widget_store.dart';

/// Hands the fleet to the home-screen widgets.
///
/// Two isolates call it, the app's and the foreground service's, each with a
/// copy of this state: with the app closed the service is the only live source.
/// Static because it mirrors one thing per process side, the launcher's screen.
abstract final class WidgetPublisher {
  /// What the widgets were last told, without the clock times in it.
  static String? _published;

  /// The settings the covers of [_published] were picked by.
  static String? _configured;

  /// When to ask again for a cover the server did not give, null with none
  /// missing. A new print's is rendered a while after it starts, and a paused or
  /// preparing one changes in nothing that would publish again.
  static DateTime? _coverRetryAt;

  /// Changed by tests only.
  static Duration coverRetryEvery = const Duration(minutes: 1);

  /// Whether a [publish] in [coverRetryEvery] would ask for a cover again. For
  /// the isolate that has no poll to call it.
  static bool get coverMissing => _coverRetryAt != null;

  /// Counts [forget], for a write it overtook.
  static int _forgotten = 0;
  static String? _palette;
  static DateTime? _seenAt;

  static bool _writing = false;
  static Future<void> Function()? _waiting;

  /// How often contact with the server is written down when nothing changed.
  /// Far below the hour after which a widget calls its data old.
  static const _seenEvery = Duration(minutes: 10);

  /// Saves the fleet and redraws the widgets. Cheap to call on every frame: a
  /// fleet that looks the same is not written again.
  ///
  /// [describeHms] is this isolate's own fault catalogue, null while none is
  /// loaded. [fetchCover] stores a print's cover and answers its path.
  static Future<void> publish(
    Map<int, PrinterStatus> statuses,
    AppLocalizations l10n, {
    required String server,
    required String? Function(HmsError)? describeHms,
    required Future<String?> Function(PrinterStatus printer) fetchCover,
  }) {
    Map<String, Object?> snapshot(
      String Function(int minutes) finishTime, [
      Map<int, String> covers = const {},
    ]) => widgetSnapshot(
      statuses,
      l10n,
      server: server,
      describeHms: describeHms,
      finishTime: finishTime,
      covers: covers,
    );

    final next = jsonEncode([
      snapshot((minutes) => '$minutes'),
      // Not in the snapshot until fetched, and a new print may differ in
      // nothing else yet.
      for (final s in statuses.values)
        if (WidgetStatus.isActive(s)) s.coverPath(),
    ]);
    // Taken now, not when its turn comes: one that waited while the app left the
    // server is of that server too.
    final forgotten = _forgotten;
    bool overtaken() => forgotten != _forgotten;
    return _write(() async {
      if (overtaken()) return;
      final configured = await WidgetStore.configRevision();
      final retry = _coverRetryAt;
      if (next == _published &&
          configured == _configured &&
          (retry == null || clock.now().isBefore(retry))) {
        return _seen();
      }
      final installed = await WidgetStore.installed();
      final (covers, retryAt) = await _covers(
        statuses,
        WidgetStore.singleIds(installed),
        server,
        fetchCover,
        overtaken,
      );
      final formats = DateTimeFormats.system();
      // While the covers loaded: what is stored by now is newer.
      if (overtaken()) return;
      // Until this one is drawn whole, nothing is known to be on the widgets.
      _published = null;
      await WidgetStore.saveFleet(
        snapshot((minutes) => etaClock(formats, minutes), covers),
      );
      if (overtaken()) return;
      await _saveSeenAt();
      if (installed.isNotEmpty) await WidgetStore.redraw();
      if (overtaken()) return;
      _published = next;
      _coverRetryAt = retryAt;
      _configured = configured;
    });
  }

  /// The covers of the printers the placed widgets show, by printer id, and when
  /// to ask again for one that is missing.
  static Future<(Map<int, String>, DateTime?)> _covers(
    Map<int, PrinterStatus> statuses,
    List<int> widgetIds,
    String server,
    Future<String?> Function(PrinterStatus printer) fetchCover,
    bool Function() overtaken,
  ) async {
    final shown = <int>{};
    for (final id in widgetIds) {
      final pinned = (await WidgetStore.loadConfig(id)).pinnedOn(server);
      // One gone from the server is drawn as if none were picked.
      final printer = statuses[pinned]?.id ?? widgetAutoPrinter(statuses)?.id;
      if (printer != null) shown.add(printer);
    }
    final covers = <int, String>{};
    DateTime? retryAt;
    final drawn = await _drawnCovers(server);
    for (final s in statuses.values) {
      if (overtaken()) break;
      // The server keeps one address for "the current print", so a print that
      // ended must not lend its picture to the next. A calibration has none.
      if (!WidgetStatus.isActive(s) || s.isCalibration) {
        WidgetCoverCache.reset(s.id);
        final kept = drawn[(s.id, activePrintLabel(s), s.gcodeFile)];
        if (kept != null) covers[s.id] = kept;
      } else if (shown.contains(s.id) && s.coverPath() != null) {
        final path = await fetchCover(s);
        if (path != null) {
          covers[s.id] = path;
        } else {
          retryAt = clock.now().add(coverRetryEvery);
        }
      }
    }
    return (covers, retryAt);
  }

  /// The covers now on the widgets, by printer and print. The server names no
  /// cover once a print ends, so a finished one keeps the picture it was printed
  /// with. Read from the storage: the other isolate may have drawn it.
  static Future<Map<(int, String, String?), String>> _drawnCovers(
    String server,
  ) async {
    final fleet = await WidgetStore.loadFleet();
    final printers = fleet?['printers'];
    return {
      // Another server numbers its printers from one too.
      if (fleet?['server'] == server && printers is List)
        for (final p in printers)
          if (p case {
            'id': final int id,
            'file': final String file,
            // Two plates of one project share the name.
            'gcode': final String? gcode,
            'cover': final String cover,
          } when file.isNotEmpty)
            (id, file, gcode): cover,
    };
  }

  /// Writes down that the server answered, so an idle fleet that has nothing to
  /// say is not called old.
  static Future<void> _seen() async {
    final last = _seenAt;
    if (last != null && clock.now().difference(last) < _seenEvery) return;
    await _saveSeenAt();
    await WidgetStore.redraw();
  }

  static Future<void> _saveSeenAt() async {
    final now = clock.now();
    await WidgetStore.saveSeenAt(now);
    _seenAt = now;
  }

  /// Takes the fleet off the widgets: the app has left its server.
  ///
  /// Not queued: a publish still under way is of that server and gives up, and
  /// the first one of the next server must not take this one's place.
  static Future<void> clear() async {
    forget();
    await WidgetStore.saveFleet(null);
    await WidgetStore.redraw();
  }

  /// Makes the next [publish] write whatever it is given. The other isolate may
  /// have written since, so "the same as last time" says nothing any more.
  static void forget() {
    _published = null;
    _coverRetryAt = null;
    _forgotten++;
    WidgetCoverCache.resetAll();
  }

  static Future<void> publishPalette(DashBrand brand) async {
    final palette = widgetPalette(brand);
    final next = jsonEncode(palette);
    if (next == _palette) return;
    await WidgetStore.savePalette(palette);
    await WidgetStore.redraw();
    _palette = next;
  }

  /// One write at a time, and of those that arrive meanwhile only the newest: a
  /// slow cover must not overwrite a later state, nor the last state be lost.
  static Future<void> _write(Future<void> Function() write) async {
    if (_writing) {
      _waiting = write;
      return;
    }
    _writing = true;
    try {
      Future<void> Function()? next = write;
      while (next != null) {
        _waiting = null;
        try {
          await next();
        } on Object {
          if (_waiting == null) rethrow;
        }
        next = _waiting;
      }
    } finally {
      _writing = false;
    }
  }
}
