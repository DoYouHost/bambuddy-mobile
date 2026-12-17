import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/drying_plan.dart';
import '../../providers.dart';

/// Which plan to read: the unit, and what its trays hold. The plan depends on
/// the spools in the dryer, so a changed tray makes it a new question, as the web
/// keys its query (`dryingPlanKey` in `PrintersPage.tsx`).
typedef DryingPlanKey = ({int printerId, int amsId, String signature});

/// What this dryer should dry at (#3892), or null where there is no plan to
/// read: a server before the route (never asked, the row decides), or a unit
/// the server does not know. A failure is an error, which the sheet words as
/// "showing the material preset instead".
///
/// Read again every time the sheet opens, as the web does: the presets table and
/// the spools can change in between, and Start waits for this, so a cycle never
/// starts from an earlier answer.
final dryingPlanProvider = FutureProvider.autoDispose
    .family<DryingPlan?, DryingPlanKey>((ref, key) async {
      final supported = await settledGate(
        ref.container,
        dryingPlanSupportedProvider,
      ).catchError((Object _) => false);
      if (!supported) return null;
      return ref
          .read(printerCommandsRepositoryProvider)
          .dryingPlan(key.printerId, key.amsId);
    });
