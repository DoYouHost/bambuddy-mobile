/// Which nozzle a slice is cut for: its flow (#3136) and, on a dual-nozzle
/// printer, the side each filament prints from (#3814). A port of the web's
/// `utils/sliceNozzleFlow.ts`, so both dialogs offer and preselect the same.
library;

import '../models/loaded_spools.dart';
import '../printers/model_registry.dart';

/// The values `nozzle_volume_type` takes.
const standardFlow = 'Standard';
const highFlow = 'High Flow';
const nozzleFlows = [standardFlow, highFlow];

/// A `filament_map` entry: [autoSideChoice] leaves the side to the server.
const autoSideChoice = 0;
const leftSide = 1;
const rightSide = 2;

bool hasNozzleFlowChoice(String? model) =>
    model != null &&
    model.trim().isNotEmpty &&
    !(printerModelOf(model)?.singleFlow ?? false);

/// How many extruders the slicer gives the model.
int extruderCount(String? model) =>
    (printerModelOf(model)?.dualNozzle ?? false) ? 2 : 1;

bool _isRack(String? model) => printerModelOf(model)?.nozzleRack ?? false;

/// A dual-nozzle printer whose two nozzles stay on their extruders.
bool hasNozzleSideChoice(String? model) =>
    extruderCount(model) == 2 && !_isRack(model);

/// The size in a profile name ("Bambu Lab P2S 0.8 nozzle"), or null.
String? profileNozzleDiameter(String? name) => RegExp(
  r'(\d+(?:\.\d+)?)\s*nozzle',
  caseSensitive: false,
).firstMatch(name ?? '')?.group(1);

bool _sameSize(String? a, String b) {
  final x = double.tryParse(a ?? '');
  final y = double.tryParse(b);
  return x != null && y != null && (x - y).abs() < 1e-6;
}

/// The sizes fitted on a dual-nozzle printer.
typedef FittedSides = ({String printerName, String left, String right});

String _sizeOn(FittedSides fitted, int side) =>
    side == leftSide ? fitted.left : fitted.right;

/// Every printer, by name, that reports both sizes. Empty on a model without
/// the choice. Slicer extruder 1 is the left nozzle, MQTT extruder 1.
List<FittedSides> fittedSides(
  List<LoadedSpoolPrinter> printers,
  String? model,
) {
  if (!hasNozzleSideChoice(model)) return const [];
  String? size(LoadedSpoolPrinter p, int extruderId) {
    for (final n in p.nozzles) {
      if (n.extruderId != extruderId) continue;
      return (n.diameter ?? '').isEmpty ? null : n.diameter;
    }
    return null;
  }

  return [
    for (final p in printers)
      if ((size(p, 1), size(p, 0)) case (final left?, final right?))
        (printerName: p.name, left: left, right: right),
  ];
}

/// Whether the nozzle on [side] is the profile's size: null when that size is
/// not known.
bool? sideFits(FittedSides fitted, int side, String? diameter) =>
    diameter == null ? null : _sameSize(_sizeOn(fitted, side), diameter);

/// The side the sizes put an Auto filament on, or null when they do not decide
/// it (sizes unknown, printers that disagree).
int? autoSide(List<FittedSides> fitted, String? diameter) {
  if (fitted.isEmpty || diameter == null) return null;
  if (fitted.every(
    (f) =>
        sideFits(f, leftSide, diameter) == false &&
        sideFits(f, rightSide, diameter) == true,
  )) {
    return rightSide;
  }
  if (fitted.every((f) => sideFits(f, leftSide, diameter) == true)) {
    return leftSide;
  }
  return null;
}

/// The side a filament prints from: the picked one, else the one the sizes
/// decide, else the left.
int resolvedSide(int choice, List<FittedSides> fitted, String? diameter) =>
    choice != autoSideChoice ? choice : autoSide(fitted, diameter) ?? leftSide;

/// The first printer whose nozzle on [side] is not the profile's size.
FittedSides? sideMisfit(List<FittedSides> fitted, int side, String? diameter) {
  for (final f in fitted) {
    if (sideFits(f, side, diameter) == false) return f;
  }
  return null;
}

/// The size on [side] where a printer [sideMisfit] named has it.
String misfitSize(FittedSides fitted, int side) => _sizeOn(fitted, side);

/// A rack's carriage as one nozzle: the profile's size with the flow every rack
/// nozzle of that size shares, or null.
LoadedSpoolNozzle? _rackAsNozzle(
  List<LoadedSpoolNozzle> rack,
  String? diameter,
) {
  if (diameter == null) return null;
  final flows = {
    for (final n in rack)
      if (_sameSize(n.diameter, diameter)) n.flow,
  };
  final flow = flows.length == 1 ? flows.single : null;
  return flow == null || flow.isEmpty
      ? null
      : LoadedSpoolNozzle(extruderId: 0, diameter: diameter, flow: flow);
}

/// The flows the first printer that can tell reports, one per slicer extruder,
/// with its name; null when none can. [printers] are the online printers of the
/// profile's model, in the server's order (by name). [usedSides] are the slicer
/// extruders the slice prints from, null for all: only those need a nozzle of
/// the profile's size that states its flow.
({List<String> flows, String printerName})? defaultNozzleFlows(
  List<LoadedSpoolPrinter> printers,
  String? model,
  String? diameter, {
  Set<int>? usedSides,
}) {
  if (!hasNozzleFlowChoice(model)) return null;
  final isRack = _isRack(model);
  // Slicer extruder order: left (MQTT 1) first on a dual-nozzle printer.
  final mqttIds = extruderCount(model) == 2 ? const [1, 0] : const [0];
  for (final printer in printers) {
    final flows = <String>[];
    for (final (index, id) in mqttIds.indexed) {
      LoadedSpoolNozzle? nozzle;
      if (isRack && id == 0) {
        nozzle = _rackAsNozzle(printer.rack, diameter);
      } else {
        for (final n in printer.nozzles) {
          if (n.extruderId == id) {
            nozzle = n;
            break;
          }
        }
      }
      final flow = nozzleFlows.contains(nozzle?.flow) ? nozzle!.flow : null;
      if (usedSides != null && !usedSides.contains(index + 1)) {
        flows.add(flow ?? standardFlow);
        continue;
      }
      if (flow == null) break;
      if (diameter != null && !_sameSize(nozzle!.diameter, diameter)) break;
      flows.add(flow);
    }
    if (flows.length == mqttIds.length) {
      return (flows: flows, printerName: printer.name);
    }
  }
  return null;
}
