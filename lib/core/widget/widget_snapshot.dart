import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../format/duration_format.dart';
import '../models/printer_status.dart';
import '../notifications/hms_catalog.dart';
import '../printers/pause_position.dart';
import '../theme/dash_theme.dart';
import 'widget_status.dart';

/// The fleet as the home-screen widgets draw it: one JSON object for both, all
/// texts localized. `WidgetFleet` in Kotlin reads it, so the keys are wire
/// values.
///
/// [finishTime] spells the clock time [minutes] from now. It is a parameter
/// because that text moves every minute on its own: the publisher compares
/// snapshots built without it.
Map<String, Object?> widgetSnapshot(
  Map<int, PrinterStatus> statuses,
  AppLocalizations l10n, {
  required String? server,
  required String? Function(HmsError)? describeHms,
  required String Function(int minutes) finishTime,
  Map<int, String> covers = const {},
}) {
  final keys = {
    for (final s in statuses.values)
      s.id: WidgetStatus.keyFor(s, describe: describeHms),
  };
  int rank(PrinterStatus s) => WidgetStatus.isActive(s)
      ? 0
      : keys[s.id] == WidgetStatus.offline
      ? 2
      : 1;
  final ranked = statuses.values.toList()
    ..sort((a, b) {
      final byRank = rank(a).compareTo(rank(b));
      return byRank != 0 ? byRank : a.id.compareTo(b.id);
    });
  final active = ranked.where(WidgetStatus.isActive).length;
  final offline = keys.values.where((k) => k == WidgetStatus.offline).length;
  final idle = ranked.length - active - offline;

  return {
    'server': server,
    'auto': widgetAutoPrinter(statuses)?.id,
    'title': l10n.widgetMultiTitle,
    'count': l10n.widgetMultiActive(active, ranked.length),
    'idle': idle > 0 ? l10n.widgetMultiIdleCount(idle) : '',
    'offline': offline > 0 ? l10n.widgetMultiOfflineCount(offline) : '',
    'noPrinter': l10n.widgetNoPrinter,
    // Kotlin puts the hours in: they grow while nothing publishes.
    'stale': l10n.widgetStale('%d'),
    'printers': [
      for (final s in ranked)
        _printer(
          s,
          l10n,
          state: keys[s.id]!,
          describeHms: describeHms,
          finishTime: finishTime,
          cover: covers[s.id],
        ),
    ],
  };
}

/// The printer a widget with none picked shows: the first one printing,
/// otherwise the first by id.
PrinterStatus? widgetAutoPrinter(Map<int, PrinterStatus> statuses) {
  final byId = statuses.values.toList()..sort((a, b) => a.id.compareTo(b.id));
  return byId.where(WidgetStatus.isActive).firstOrNull ?? byId.firstOrNull;
}

Map<String, Object?> _printer(
  PrinterStatus s,
  AppLocalizations l10n, {
  required String state,
  required String? Function(HmsError)? describeHms,
  required String Function(int minutes) finishTime,
  required String? cover,
}) {
  final active = WidgetStatus.isActive(s);
  final name = s.name ?? l10n.widgetNoPrinter;
  // A printer still preparing is in the idle bucket and has a job already.
  final shown = active && state == WidgetStatus.idle
      ? WidgetStatus.printing
      : state;
  final word = WidgetStatus.label(l10n, shown);
  final fault = shown == WidgetStatus.error
      ? firstDisplayableHmsError(s, describe: describeHms)
      : null;
  final error = fault == null
      ? ''
      : hmsHumanText(fault, description: describeHms?.call(fault));
  if (!active) {
    // What is on the plate.
    final file = shown == WidgetStatus.finished ? activePrintLabel(s) : '';
    return {
      'id': s.id,
      'name': name,
      'state': shown,
      'word': word,
      'error': error,
      'active': false,
      'file': file,
      'gcode': s.gcodeFile,
      'cover': shown == WidgetStatus.finished ? cover : null,
      'last': l10n.widgetLastState(word),
      'label': [
        name,
        word,
        if (error.isNotEmpty) error,
        if (file.isNotEmpty) file,
      ].join(', '),
    };
  }

  final stage = s.preparingStage;
  final file = stage ?? activePrintLabel(s);
  final percent = stage == null && s.progress != null
      ? '${s.progressPercent}%'
      : '';
  final minutes = s.minutesLeft;
  final left = minutes == null ? null : formatMinutes(l10n, minutes);
  // A paused print has minutes left, but nobody knows until when. Asked of the
  // print: one that a fault has paused is shown as the fault.
  final until = minutes == null || s.isPaused
      ? null
      : l10n.widgetUntil(finishTime(minutes));
  final pause = stage == null ? s.nextPause : null;
  final pauseMinutes = pause?.minutes;
  final pauseIn = pauseMinutes == null
      ? null
      : formatMinutes(l10n, pauseMinutes);
  return {
    'id': s.id,
    'name': name,
    'state': shown,
    'word': word,
    'error': error,
    'active': true,
    'progress': s.progressPercent,
    'percent': percent,
    'file': file,
    'time': left == null ? word : [left, ?until].join(' · '),
    // One short text for the small sizes.
    'end': until ?? word,
    'layers': s.reportsLayers ? '${s.layerNum}/${s.totalLayers}' : '',
    'pause': pause == null
        ? ''
        : pauseIn ?? l10n.printPauseAtLayer(pause.layer),
    'pauseAt': pause == null ? null : pauseTickFraction(s),
    // Not drawn: with 'file', tells which print the cover is of once it ends.
    'gcode': s.gcodeFile,
    'cover': cover,
    'last': l10n.widgetLastState(percent.isEmpty ? word : '$word, $percent'),
    'label': [
      name,
      word,
      if (percent.isNotEmpty) percent,
      if (error.isNotEmpty) error,
      if (file.isNotEmpty) file,
      ?until,
      if (pause != null)
        pauseIn == null
            ? l10n.printPauseA11yLayer(pause.layer)
            : l10n.printPauseA11yIn(pauseIn, pause.layer),
    ].join(', '),
  };
}

/// [brand]'s colours for the widgets, light and dark, as ARGB numbers.
///
/// All opaque: `RemoteViews` tints a drawable with `setColorFilter`, which lays
/// a translucent colour over the drawable's own white instead of over the card.
Map<String, Map<String, int>> widgetPalette(DashBrand brand) => {
  for (final brightness in Brightness.values)
    brightness.name: _palette(DashTokens.resolve(brightness, brand)),
};

Map<String, int> _palette(DashTokens t) {
  final [lit, end] = t.cardGradient.colors;
  final card = Color.alphaBlend(end, t.scaffold);
  int over(Color colour, [Color? ground]) =>
      Color.alphaBlend(colour, ground ?? card).toARGB32();
  int wash(Color ink) => over(ink.withValues(alpha: DashAlpha.wash));
  return {
    'card': card.toARGB32(),
    'cardLit': over(lit, t.scaffold),
    'cardBorder': over(t.cardBorder),
    'row': over(t.subCard),
    'rowBorder': over(t.subCardBorder),
    'text': over(t.textPrimary),
    'muted': over(t.textTertiary),
    'track': over(t.gaugeTrack),
    'accent': over(t.accentInk),
    'accentWash': wash(t.accentInk),
    'warning': over(t.warningInk),
    'warningWash': wash(t.warningInk),
    'danger': over(t.dangerInk),
    'dangerWash': wash(t.dangerInk),
    'offlineWash': wash(t.textTertiary),
    'pause': over(t.accentBlue),
    'pauseInk': over(t.accentBlueInk),
  };
}
