import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/external_slot.dart';
import '../../core/models/inventory.dart';
import '../../providers.dart';

/// The names and links of one printer's external spool inputs (#3874): empty on
/// a server that has none (never asked, the row decides), so every surface
/// reads it the same way and falls back to the default label. Loading, not
/// empty, while the gate has not answered.
///
/// Auto-disposed like the slot presets: a card that opens after a failure asks
/// again, and a save invalidates it.
final externalSlotsProvider = FutureProvider.autoDispose
    .family<ExternalSlotSettings, int>((ref, printerId) async {
      // Watched before the first await, so a new client (another server) makes
      // this a new read, and so is the gate: loading while it is unanswered,
      // never an empty answer from "unknown". A form opened over that would save
      // its untouched half as "empty" and clear a link the user never saw
      // (docs/20-server-gates.md, "Reading a gate").
      final repository = ref.watch(printerCommandsRepositoryProvider);
      final supported = ref.watch(externalSlotsSupportedProvider);
      if (supported.hasError) {
        return Future.error(supported.error!, supported.stackTrace);
      }
      if (!supported.hasValue) {
        return Completer<ExternalSlotSettings>().future;
      }
      if (!supported.requireValue) return const ExternalSlotSettings();
      return repository.externalSlots(printerId);
    });

/// The names for an action that has nobody watching them: the answer once the
/// gate has settled, or none when it fails or takes longer than a request does.
/// Held by a listener while it waits, since a provider read once with nothing
/// listening is disposed at its first await and would never see the gate answer.
Future<ExternalSlotSettings> readExternalSlots(
  WidgetRef ref,
  int printerId,
) async {
  final held = ref.listenManual(externalSlotsProvider(printerId), (_, _) {});
  try {
    return await ref
        .read(externalSlotsProvider(printerId).future)
        .timeout(const Duration(seconds: 15));
  } on Object {
    return const ExternalSlotSettings();
  } finally {
    held.close();
  }
}

/// What a surface reads: the settings once they are in, else none. A failed
/// read is the same as no names, never a spinner on a label.
extension ExternalSlotsRead on AsyncValue<ExternalSlotSettings> {
  ExternalSlotSettings get orNone => value ?? const ExternalSlotSettings();
}

/// The names of the printer an external [assignment] sits on, to be read by
/// `assignmentSlotLabel`; none for an AMS slot, which asks nothing.
ExternalSlotSettings externalNamesFor(WidgetRef ref, SpoolAssignment? a) =>
    a == null || !a.isExternalSpool
    ? const ExternalSlotSettings()
    : ref.watch(externalSlotsProvider(a.printerId)).orNone;
