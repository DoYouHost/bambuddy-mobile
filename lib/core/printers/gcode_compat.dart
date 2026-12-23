/// Whether a file sliced for one printer model may be printed on another.
///
/// A port of the server's `is_gcode_compatible`
/// (`backend/app/utils/printer_models.py`). Since #3843 the server refuses a
/// mismatch for a named printer too; older servers refuse it only for "any
/// printer of a model" and run whatever a named one is sent, so the app guards
/// its printer pickers on every version.
library;

import 'model_registry.dart';

/// The server's `GCODE_COMPAT_FAMILIES`: the one group proven interchangeable
/// (same kinematics, build volume and G-code dialect). Everything else is an
/// exact match. Extend only as the server does — a wrong entry sends G-code to
/// hardware it was not sliced for.
const _families = [
  {'X1', 'X1C', 'X1E', 'P1P', 'P1S'},
];

/// What the server does to a display name before it looks it up
/// (`normalize_printer_model`): drops the brand.
final _brandPrefix = RegExp(r'^bambu lab\s+', caseSensitive: false);

/// [model] as the families name it. A code, which `slice_info.config` and
/// `Printer.model` can hold, and the names a 3MF writes both resolve to the
/// short name; the server turns them into it when it ingests a file, and a
/// value written before that must not block a valid print as "incompatible".
/// Case is ignored, which the server does not do; it can only turn a refusal
/// into an acceptance for a spelling like `c11`.
String _normalise(String model) {
  final bare = model.trim().replaceFirst(_brandPrefix, '');
  return printerModelKey(printerModelOf(bare)?.name ?? bare);
}

/// Whether G-code sliced for [slicedFor] may be printed on [printerModel].
///
/// A missing or blank model on either side is compatible: only what a 3MF
/// declares can be checked, and files from before it was recorded must keep
/// printing. (The server also treats a whitespace-only name as a model of its
/// own; here it is blank, which can only make the guard more permissive.)
bool isGcodeCompatible(String? slicedFor, String? printerModel) {
  if (slicedFor == null || slicedFor.trim().isEmpty) return true;
  if (printerModel == null || printerModel.trim().isEmpty) return true;
  final a = _normalise(slicedFor);
  final b = _normalise(printerModel);
  return a == b || _families.any((f) => f.contains(a) && f.contains(b));
}

/// The models a job for [target] may also run on (#2590), of [models] the
/// printers there are: the web's `familyModels` (`PrinterSelector.tsx`).
List<String> extraTargetCandidates({
  required String? target,
  required String? slicedFor,
  required List<String> models,
}) {
  if (target == null || target.isEmpty) return const [];
  // Printers spelling one model in two cases are one model to the server.
  final seen = {target.toLowerCase()};
  return [
    for (final m in models)
      if (seen.add(m.toLowerCase()) &&
          isGcodeCompatible(target, m) &&
          isGcodeCompatible(slicedFor, m))
        m,
  ];
}
