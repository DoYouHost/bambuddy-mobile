import '../../core/models/printer_status.dart';
import '../../core/printers/nozzle_rack.dart';
import '../../l10n/app_localizations.dart';

String nozzleFlowName(AppLocalizations l10n, NozzleFlow flow) => switch (flow) {
  NozzleFlow.standard => l10n.nozzleFlowStandard,
  NozzleFlow.highFlow => l10n.nozzleFlowHigh,
  NozzleFlow.tpuHighFlow => l10n.nozzleFlowTpuHigh,
  NozzleFlow.tpu285 => l10n.nozzleFlowTpu285,
  NozzleFlow.e3dHighFlow => l10n.nozzleFlowE3dHigh,
};

/// The nozzle a file was sliced for: "0.4 High flow". A flow name the app does
/// not know is shown as the slicer wrote it, as the web does.
String slicedNozzleLabel(
  AppLocalizations l10n, {
  required String diameter,
  required String volumeType,
}) {
  final flow = nozzleFlowOfVolumeType(volumeType);
  return _join(
    diameter,
    flow == null ? volumeType.trim() : nozzleFlowName(l10n, flow),
  );
}

/// The nozzle a rack position holds, worded as [slicedNozzleLabel]. A code
/// that names no flow is shown as the printer sent it and a missing size as
/// "?", as the web does, so a refused position still says what it holds.
String fittedNozzleLabel(AppLocalizations l10n, NozzleRackSlot slot) {
  final flow = nozzleFlowOf(slot.nozzleType);
  final diameter = slot.nozzleDiameter?.trim() ?? '';
  return _join(
    diameter.isEmpty ? '?' : diameter,
    flow == null ? slot.nozzleType?.trim() ?? '' : nozzleFlowName(l10n, flow),
  );
}

String _join(String? diameter, String flow) => [
  nozzleDiameterLabel(diameter),
  flow,
].where((part) => part.isNotEmpty).join(' ');
