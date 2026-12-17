import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/external_slot.dart';
import '../../core/models/inventory.dart';
import '../../providers.dart';

/// The names and links of one printer's external spool inputs (#3874): empty on
/// a server that has none (never asked, the row decides), so every surface
/// reads it the same way and falls back to the default label.
///
/// Auto-disposed like the slot presets: a card that opens after a failure asks
/// again, and a save invalidates it.
final externalSlotsProvider = FutureProvider.autoDispose
    .family<ExternalSlotSettings, int>((ref, printerId) async {
      // Watched before the first await, so a new client (another server) makes
      // this a new read.
      final repository = ref.watch(printerCommandsRepositoryProvider);
      final supported = await settledGate(
        ref.container,
        externalSlotsSupportedProvider,
      ).catchError((Object _) => false);
      if (!supported) return const ExternalSlotSettings();
      return repository.externalSlots(printerId);
    });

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
