/// Models the slicing contract files upload, built in memory.
library;

import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:bambuddy_mobile/data/library_repository.dart';

const _corners = [
  [0, 0, 0],
  [20, 0, 0],
  [20, 20, 0],
  [0, 20, 0],
  [0, 0, 20],
  [20, 0, 20],
  [20, 20, 20],
  [0, 20, 20],
];
const _faces = [
  [0, 2, 1],
  [0, 3, 2],
  [4, 5, 6],
  [4, 6, 7],
  [0, 1, 5],
  [0, 5, 4],
  [1, 2, 6],
  [1, 6, 5],
  [2, 3, 7],
  [2, 7, 6],
  [3, 0, 4],
  [3, 4, 7],
];

/// A 20 mm cube.
List<int> cubeStl() => _stl(const [20, 20, 20]);

/// An ASCII STL of a box of [size], a corner at the origin.
List<int> _stl(List<int> size) => utf8.encode(
  [
    'solid box',
    for (final face in _faces) ...[
      'facet normal 0 0 0\n outer loop',
      for (final i in face)
        '  vertex ${[for (var a = 0; a < 3; a++) _corners[i][a] == 0 ? 0 : size[a]].join(' ')}',
      ' endloop\nendfacet',
    ],
    'endsolid box\n',
  ].join('\n'),
);

/// A 60 × 20 × 10 mm bar, for a turn to change its height.
List<int> barStl() => _stl(const [60, 20, 10]);

/// Two cubes, one per filament, with the project colours a slicer saves: a
/// multi-filament file without any crashes the sidecar.
///
/// With [twoPlates] the second cube stands on a plate of its own: Bambu Studio
/// lays plates out 1.2 bed widths apart, 307 mm on an X1C.
List<int> twoColourModel({bool twoPlates = false}) {
  final mesh =
      '<mesh><vertices>'
      '${[for (final [x, y, z] in _corners) '<vertex x="$x" y="$y" z="$z"/>'].join()}'
      '</vertices><triangles>'
      '${[for (final [a, b, c] in _faces) '<triangle v1="$a" v2="$b" v3="$c"/>'].join()}'
      '</triangles></mesh>';
  const head = '<?xml version="1.0" encoding="UTF-8"?>';
  final files = {
    '[Content_Types].xml':
        '$head<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
        '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
        '<Default Extension="model" ContentType="application/vnd.ms-package.3dmanufacturing-3dmodel+xml"/>'
        '</Types>',
    '_rels/.rels':
        '$head<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        '<Relationship Target="/3D/3dmodel.model" Id="rel-1" '
        'Type="http://schemas.microsoft.com/3dmanufacturing/2013/01/3dmodel"/>'
        '</Relationships>',
    '3D/3dmodel.model':
        '$head<model unit="millimeter" xmlns="http://schemas.microsoft.com/3dmanufacturing/core/2015/02">'
        '<resources><object id="1" type="model">$mesh</object>'
        '<object id="2" type="model">$mesh</object></resources><build>'
        '<item objectid="1" transform="1 0 0 0 1 0 0 0 1 120 150 0"/>'
        '<item objectid="2" transform="1 0 0 0 1 0 0 0 1 ${twoPlates ? 427 : 180} 150 0"/>'
        '</build></model>',
    'Metadata/model_settings.config':
        '$head<config>'
        '<object id="1"><metadata key="extruder" value="1"/></object>'
        '<object id="2"><metadata key="extruder" value="2"/></object>'
        '${twoPlates ? [_plate(1), _plate(2)].join() : ''}'
        '</config>',
    'Metadata/project_settings.config': jsonEncode({
      'filament_colour': ['#FF0000', '#00FF00'],
      'filament_type': ['PLA', 'PLA'],
    }),
  };
  final zip = Archive();
  files.forEach((name, text) => zip.addFile(ArchiveFile.string(name, text)));
  return ZipEncoder().encodeBytes(zip);
}

String _plate(int n) =>
    '<plate><metadata key="plater_id" value="$n"/>'
    '<model_instance><metadata key="object_id" value="$n"/>'
    '<metadata key="instance_id" value="0"/></model_instance></plate>';

/// Uploads [bytes] to the library as [name] and returns the file's id.
Future<int> uploadModel(
  LibraryRepository library,
  String name,
  List<int> bytes,
) async {
  final dir = await Directory.systemTemp.createTemp('slice-models');
  try {
    final file = File('${dir.path}/$name')..writeAsBytesSync(bytes);
    await library.uploadFile(filePath: file.path, filename: name);
  } finally {
    await dir.delete(recursive: true);
  }
  return (await library.listFiles()).firstWhere((f) => f.filename == name).id;
}
