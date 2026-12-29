import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/action_failure.dart';
import '../../core/api/api_exceptions.dart';
import '../../core/models/spoolbuddy_device.dart';
import '../../providers.dart';

const scanStartWeightMin = 5;
const scanStartWeightMax = 250;
const scanStartWeightStep = 5;

/// One tap of the weight control: the next multiple of the step above or below
/// [grams], within what the server accepts. A value off the grid lands on it.
int stepScanStartWeight(int grams, {required bool up}) {
  final steps = up
      ? grams ~/ scanStartWeightStep + 1
      : (grams + scanStartWeightStep - 1) ~/ scanStartWeightStep - 1;
  return (steps * scanStartWeightStep).clamp(
    scanStartWeightMin,
    scanStartWeightMax,
  );
}

final spoolbuddyDevicesProvider =
    AsyncNotifierProvider.autoDispose<
      SpoolBuddyDevicesNotifier,
      List<SpoolBuddyDevice>
    >(SpoolBuddyDevicesNotifier.new);

class SpoolBuddyDevicesNotifier extends AsyncNotifier<List<SpoolBuddyDevice>> {
  @override
  Future<List<SpoolBuddyDevice>> build() =>
      ref.watch(spoolbuddyRepositoryProvider).devices();

  /// Takes over the weight the server confirmed. A list still being read may
  /// predate the write, and one that failed to is old: both are read again.
  void adopt(String deviceId, int grams) {
    final devices = state.value;
    final stale = state.isLoading || state.hasError;
    if (devices != null) {
      state = AsyncData([
        for (final d in devices)
          d.deviceId == deviceId ? d.withScanStartWeight(grams) : d,
      ]);
    }
    if (stale || devices == null) ref.invalidateSelf();
  }
}

/// The devices whose scale setting can be offered: none on an older server.
final scanWeightDevicesProvider = Provider.autoDispose<List<SpoolBuddyDevice>>(
  (ref) => [
    for (final d
        in ref.watch(spoolbuddyDevicesProvider).value ??
            const <SpoolBuddyDevice>[])
      if (d.scanStartWeight != null) d,
  ],
);

enum ScanWeightResult { saved, failed }

/// What the control shows for one device on top of the device's own value.
class ScanWeightEdit {
  const ScanWeightEdit({this.draft, this.result, this.error});

  /// The tapped value, until the server has confirmed or refused it.
  final int? draft;
  final ScanWeightResult? result;

  /// Why the last save failed; `null` for anything but [ScanWeightResult.failed],
  /// and for a failure that is not the server's (rethrown instead).
  final AppApiException? error;
}

/// Edits of the scan start weight by device id. Not auto-disposed: a screen left
/// right after a tap still saves it.
final scanStartWeightProvider =
    NotifierProvider<ScanStartWeightNotifier, Map<String, ScanWeightEdit>>(
      ScanStartWeightNotifier.new,
    );

class ScanStartWeightNotifier extends Notifier<Map<String, ScanWeightEdit>> {
  static const debounce = Duration(milliseconds: 300);
  static const savedShownFor = Duration(milliseconds: 1500);
  static const failureShownFor = Duration(seconds: 5);

  /// One per device: the pending save, or the timer clearing its result.
  final _timers = <String, Timer>{};
  final _attempts = <String, int>{};

  /// The last save per device, so that two writes never overtake each other.
  final _sending = <String, Future<void>>{};

  @override
  Map<String, ScanWeightEdit> build() {
    ref.watch(serverProfileProvider.select((p) => (p?.baseUrl, p?.authMode)));
    ref.onDispose(() {
      for (final timer in _timers.values) {
        timer.cancel();
      }
      _timers.clear();
      _sending.clear();
      // Saves queued or in flight belong to the server being left. Run on the
      // change itself, so a notifier nobody listens to drops them too.
      _attempts.updateAll((_, n) => n + 1);
    });
    return const {};
  }

  void step(SpoolBuddyDevice device, {required bool up}) {
    final id = device.deviceId;
    final current = state[id]?.draft ?? device.scanStartWeight;
    if (current == null) return;
    final grams = stepScanStartWeight(current, up: up);
    if (grams == current) return;

    final attempt = _attempts[id] = (_attempts[id] ?? 0) + 1;
    _set(id, ScanWeightEdit(draft: grams));
    _timers[id]?.cancel();
    _timers[id] = Timer(debounce, () {
      final previous = _sending[id] ?? Future<void>.value();
      _sending[id] = previous
          // Its failure was rethrown to the zone already.
          .catchError((Object _) {})
          .then((_) => _save(id, grams, attempt));
    });
  }

  Future<void> _save(String id, int grams, int attempt) async {
    bool superseded() => _attempts[id] != attempt;
    if (superseded()) return;
    try {
      final stored = await ref
          .read(spoolbuddyRepositoryProvider)
          .setScanStartWeight(id, grams);
      if (!ref.mounted || superseded()) return;
      if (ref.exists(spoolbuddyDevicesProvider)) {
        ref.read(spoolbuddyDevicesProvider.notifier).adopt(id, stored);
      }
      _finish(id, const ScanWeightEdit(result: ScanWeightResult.saved));
    } on Object catch (e) {
      if (e is AppApiException) {
        recordActionFailure(
          e,
          action: 'spoolbuddy.weight',
          shown:
              ref.mounted &&
              !superseded() &&
              ref.exists(spoolbuddyDevicesProvider),
        );
      }
      if (ref.mounted && !superseded()) {
        // An earlier write may have landed: read what the server holds.
        ref.invalidate(spoolbuddyDevicesProvider);
        _finish(
          id,
          ScanWeightEdit(
            result: ScanWeightResult.failed,
            error: e is AppApiException ? e : null,
          ),
        );
      }
      if (e is! AppApiException) rethrow;
    }
  }

  void _finish(String id, ScanWeightEdit edit) {
    _set(id, edit);
    _timers[id] = Timer(
      edit.result == ScanWeightResult.saved ? savedShownFor : failureShownFor,
      () => _set(id, const ScanWeightEdit()),
    );
  }

  void _set(String id, ScanWeightEdit edit) => state = {...state, id: edit};
}
