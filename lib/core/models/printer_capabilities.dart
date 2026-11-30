/// Model → hardware capability gating. The server exposes no capabilities
/// endpoint, so control affordances are gated client-side from
/// [PrinterStatus.model], which may be a display name or an internal MQTT/SSDP
/// code. What each model has is its row in `model_registry.dart`.
library;

import '../printers/model_registry.dart';

/// Whether the model can actively heat its chamber (M141 has an effect).
bool supportsChamberHeater(String? model) =>
    printerModelOf(model)?.chamberHeater ?? false;

/// Whether the model has a cooling/heating airduct flap that can be toggled.
bool supportsAirduct(String? model) => printerModelOf(model)?.airduct ?? false;

/// Whether the model has two nozzles.
bool hasDualNozzle(String? model) => printerModelOf(model)?.dualNozzle ?? false;

/// Whether the Z axis moves the toolhead (A1 family, A2L) rather than the plate.
bool isBedSlinger(String? model) => printerModelOf(model)?.bedSlinger ?? false;
