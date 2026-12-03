import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/settings/ams_view.dart';
import '../../core/settings/printer_card_layout.dart';
import '../../core/settings/settings_repository.dart';
import '../../providers.dart';

/// The app setting: whether printer cards open collapsed.
final printerCardsCollapsedByDefaultProvider =
    NotifierProvider<PrinterCardsCollapsedByDefaultNotifier, bool>(
      PrinterCardsCollapsedByDefaultNotifier.new,
    );

class PrinterCardsCollapsedByDefaultNotifier extends Notifier<bool> {
  @override
  bool build() =>
      ref.watch(settingsRepositoryProvider).loadPrinterCardsCollapsed();

  Future<void> set(bool collapsed) async {
    await ref
        .read(settingsRepositoryProvider)
        .savePrinterCardsCollapsed(collapsed);
    if (!ref.mounted) return;
    state = collapsed;
  }
}

/// Which cards are collapsed right now: the setting, plus what the user
/// toggled by hand since the app started.
///
/// Held here rather than in the card's `State` because the dashboard list
/// builds lazily — a card scrolled out of view is disposed, and would come back
/// in the default look. Deliberately not persisted, and deliberately rebuilt
/// from scratch when the setting changes: flipping it is a request to see every
/// card that way.
final printerCardCollapseProvider =
    NotifierProvider<PrinterCardCollapseNotifier, PrinterCardCollapse>(
      PrinterCardCollapseNotifier.new,
    );

class PrinterCardCollapse {
  const PrinterCardCollapse({required this.byDefault, this.toggled = const {}});

  final bool byDefault;

  /// Printer id → collapsed, for the cards toggled by hand.
  final Map<int, bool> toggled;

  bool isCollapsed(int printerId) => toggled[printerId] ?? byDefault;
}

class PrinterCardCollapseNotifier extends Notifier<PrinterCardCollapse> {
  @override
  PrinterCardCollapse build() => PrinterCardCollapse(
    byDefault: ref.watch(printerCardsCollapsedByDefaultProvider),
  );

  void set(int printerId, bool collapsed) => state = PrinterCardCollapse(
    byDefault: state.byDefault,
    toggled: {...state.toggled, printerId: collapsed},
  );
}

/// An app setting that is one choice among a few, kept in the preferences.
///
/// State first, then disk, so a second tap before the write lands starts from
/// the choice just made. A write that fails puts the choice back to what is
/// stored — and says so — or the screen would show a choice the next start does
/// not have, and a second tap on it would be a no-op. Only the newest tap may do
/// that: an older write failing under a newer choice must not undo it. Writes
/// run one at a time, in the order of the taps, so a later one cannot settle
/// before an earlier one and leave the stored value behind the screen's.
abstract class StoredChoiceNotifier<T> extends Notifier<T> {
  /// What the preferences hold: the last write that went through.
  late T _stored;

  /// Counts the taps, so a write answering late knows whether a newer tap has
  /// taken over the state since.
  int _taps = 0;

  /// The last write asked for, which the next one waits for, and how many are
  /// unfinished.
  Future<void> _lastWrite = Future<void>.value();
  int _unfinished = 0;

  T load(SettingsRepository settings);

  Future<void> save(SettingsRepository settings, T choice);

  @override
  T build() => _stored = load(ref.watch(settingsRepositoryProvider));

  Future<void> set(T choice) async {
    if (choice == state) return;
    final tap = ++_taps;
    // The preferences, the place in the queue and the tap's number are taken
    // before the state changes: a listener that answers the change with a tap of
    // its own queues behind this one, and a provider that goes away meanwhile
    // does not take the write with it.
    final settings = ref.read(settingsRepositoryProvider);
    // The first write starts at once (the preferences take it in this very
    // call); one behind another waits for it.
    final before = _unfinished > 0 ? _lastWrite : null;
    _unfinished++;
    final done = Completer<void>();
    _lastWrite = done.future;
    try {
      state = choice;
      if (before != null) await before;
      await save(settings, choice);
      _stored = choice;
    } catch (_) {
      if (ref.mounted && tap == _taps) state = _stored;
      rethrow;
    } finally {
      _unfinished--;
      done.complete();
    }
  }
}

/// The app setting: how printer cards draw the AMS and the external spools.
/// Applies to every card; a card has no switch of its own.
final amsViewProvider = NotifierProvider<AmsViewNotifier, AmsView>(
  AmsViewNotifier.new,
);

class AmsViewNotifier extends StoredChoiceNotifier<AmsView> {
  @override
  AmsView load(SettingsRepository settings) => settings.loadAmsView();

  @override
  Future<void> save(SettingsRepository settings, AmsView choice) =>
      settings.saveAmsView(choice);
}

/// The app setting: which layout printer cards draw. Applies to every card at
/// once; the only per-card choice is collapsing.
final printerCardLayoutProvider =
    NotifierProvider<PrinterCardLayoutNotifier, PrinterCardLayout>(
      PrinterCardLayoutNotifier.new,
    );

class PrinterCardLayoutNotifier
    extends StoredChoiceNotifier<PrinterCardLayout> {
  @override
  PrinterCardLayout load(SettingsRepository settings) =>
      settings.loadPrinterCardLayout();

  @override
  Future<void> save(SettingsRepository settings, PrinterCardLayout choice) =>
      settings.savePrinterCardLayout(choice);
}
