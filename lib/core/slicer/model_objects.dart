/// The objects of a model file and what may be done to them before a slice
/// (server #3971).
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:xml/xml_events.dart';

/// One `<item>` of a 3MF's `<build>` list, which copies of an object each have
/// their own of. An STL is a single one.
typedef ModelObject = ({
  /// Its place in the list, which is how the server names it.
  int index,
  String? name,

  /// Null when the file does not say which plate it is on.
  int? plate,
});

/// The turn and the move asked for one object.
class ObjectTransform {
  const ObjectTransform({
    this.x = 0,
    this.y = 0,
    this.z = 0,
    this.moveX = 0,
    this.moveY = 0,
  });

  /// Degrees, turned X then Y then Z.
  final double x, y, z;

  /// Millimetres from where the object stands.
  final double moveX, moveY;

  bool get isIdentity => x == 0 && y == 0 && z == 0 && moveX == 0 && moveY == 0;

  /// An `ObjectRotation` of the slice request.
  Map<String, Object> toJson(int index) => {
    'instance_index': index,
    'x': x,
    'y': y,
    'z': z,
    'translate_x_mm': moveX,
    'translate_y_mm': moveY,
  };
}

/// [degrees] as one turn from -180 up to 180, as the web keeps it
/// (`objectRotation.ts`).
double normalizeAngle(double degrees) {
  if (!degrees.isFinite) return 0;
  final wrapped = (degrees + 180) % 360 - 180;
  final rounded = (wrapped * 1000).round() / 1000;
  return rounded == 0 ? 0 : rounded;
}

const _model = '3D/3dmodel.model';
const _settings = 'Metadata/model_settings.config';

/// The build list of the 3MF in [bytes], with names and plates as the web reads
/// them (`ModelViewer.tsx`). Throws [FormatException] for a file that is not a
/// readable 3MF.
///
/// Read as a stream of events: the model file holds every mesh, and a tree of
/// it would not fit a phone's memory.
List<ModelObject> readModelObjects(Uint8List bytes) {
  final Archive zip;
  try {
    zip = ZipDecoder().decodeBytes(bytes);
  } on Object {
    throw const FormatException('not a 3MF');
  }
  final model = zip.findFile(_model);
  if (model == null) throw const FormatException('no model in the 3MF');

  final names = <String, String>{};
  final ownNames = <String, String>{};
  // "objectid:copy" to plate, the copy counted per object in the build list.
  final platesByCopy = <String, int>{};
  final platesByObject = <String, Set<int>>{};
  if (zip.findFile(_settings) case final settings?) {
    _readSettings(settings, names, platesByCopy, platesByObject);
  }

  final items = <String>[];
  var inBuild = false;
  for (final event in parseEvents(utf8.decode(model.content))) {
    if (event is XmlStartElementEvent) {
      switch (event.localName) {
        case 'object':
          if ((_attribute(event, 'id'), _attribute(event, 'name')) case (
            final id?,
            final name?,
          )) {
            ownNames[id] = name;
          }
        case 'build':
          inBuild = !event.isSelfClosing;
        case 'item' when inBuild:
          // A blank id keeps the count of the items after it right.
          items.add(_attribute(event, 'objectid') ?? '');
      }
    } else if (event is XmlEndElementEvent && event.localName == 'build') {
      inBuild = false;
    }
  }

  final total = <String, int>{};
  for (final id in items) {
    total[id] = (total[id] ?? 0) + 1;
  }
  final seen = <String, int>{};
  return [
    for (final (index, id) in items.indexed)
      if (id.isNotEmpty)
        () {
          final copy = seen[id] ?? 0;
          seen[id] = copy + 1;
          final plates = platesByObject[id];
          return (
            index: index,
            name: names[id] ?? ownNames[id],
            plate:
                platesByCopy['$id:$copy'] ??
                (total[id] == 1 && plates?.length == 1 ? plates!.single : null),
          );
        }(),
  ];
}

/// The names Bambu Studio gives objects, and which plate holds which.
void _readSettings(
  ArchiveFile file,
  Map<String, String> names,
  Map<String, int> platesByCopy,
  Map<String, Set<int>> platesByObject,
) {
  String? object;
  var inPlate = false;
  int? plate;
  var inInstance = false;
  var instance = <String, String>{};
  // A part inside an object has a name of its own.
  var inPart = false;
  for (final event in parseEvents(utf8.decode(file.content))) {
    if (event is XmlStartElementEvent) {
      switch (event.localName) {
        case 'object':
          object = _attribute(event, 'id');
        case 'part':
          inPart = !event.isSelfClosing;
        case 'plate':
          inPlate = true;
          plate = null;
        case 'model_instance':
          inInstance = true;
          instance = {};
        case 'metadata':
          final key = _attribute(event, 'key');
          final value = _attribute(event, 'value');
          if (key == null || value == null) continue;
          if (inInstance) {
            instance[key] = value;
          } else if (inPlate && (key == 'plater_id' || key == 'plate_id')) {
            plate = int.tryParse(value);
          } else if (object != null && !inPart && key == 'name') {
            if (value.isNotEmpty) names[object] = value;
          }
      }
    } else if (event is XmlEndElementEvent) {
      switch (event.localName) {
        case 'object':
          object = null;
        case 'part':
          inPart = false;
        case 'plate':
          inPlate = false;
        case 'model_instance':
          inInstance = false;
          final id = instance['object_id'];
          if (id == null || plate == null) continue;
          (platesByObject[id] ??= {}).add(plate);
          if (int.tryParse(instance['instance_id'] ?? '') case final copy?) {
            platesByCopy['$id:$copy'] = plate;
          }
      }
    }
  }
}

String? _attribute(XmlStartElementEvent event, String name) {
  for (final a in event.attributes) {
    if (a.localName == name) return a.value;
  }
  return null;
}
