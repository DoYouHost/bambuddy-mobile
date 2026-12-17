import 'package:archive/archive.dart';

/// A 3MF of two cubes, the first on filament 1 and the second on filament 2,
/// plus whatever [extra] names: the files a test writes itself, such as the
/// plate's `slice_info.config` and the project's `project_settings.config`. A
/// file of [extra] replaces the base's of the same name.
///
/// Hand-made because the contract stack has no slicer GUI to export one from, and
/// because a test that must know what the file says cannot read it off a real
/// project. The base is what the server needs to list a plate and slice it; the
/// plate file stands in for the one a real project carries.
List<int> craftedCubeProject(Map<String, String> extra) {
  const corners = [
    [0, 0, 0],
    [20, 0, 0],
    [20, 20, 0],
    [0, 20, 0],
    [0, 0, 20],
    [20, 0, 20],
    [20, 20, 20],
    [0, 20, 20],
  ];
  const faces = [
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
  final mesh =
      '<mesh><vertices>'
      '${[for (final [x, y, z] in corners) '<vertex x="$x" y="$y" z="$z"/>'].join()}'
      '</vertices><triangles>'
      '${[for (final [a, b, c] in faces) '<triangle v1="$a" v2="$b" v3="$c"/>'].join()}'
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
        '<item objectid="2" transform="1 0 0 0 1 0 0 0 1 180 150 0"/>'
        '</build></model>',
    'Metadata/model_settings.config':
        '$head<config>'
        '<object id="1"><metadata key="extruder" value="1"/></object>'
        '<object id="2"><metadata key="extruder" value="2"/></object>'
        '</config>',
    // Without a plate file the plates route has no plate to list.
    'Metadata/plate_1.json': '{"bbox_objects":[]}',
    ...extra,
  };
  final zip = Archive();
  files.forEach((name, text) => zip.addFile(ArchiveFile.string(name, text)));
  return ZipEncoder().encodeBytes(zip);
}
