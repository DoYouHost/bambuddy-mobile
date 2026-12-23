import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:bambuddy_mobile/core/slicer/model_objects.dart';
import 'package:flutter_test/flutter_test.dart';

Uint8List _zip(Map<String, String> files) {
  final zip = Archive();
  files.forEach((name, text) => zip.addFile(ArchiveFile.string(name, text)));
  return ZipEncoder().encodeBytes(zip);
}

String _model(String items, {String resources = ''}) =>
    '<?xml version="1.0" encoding="UTF-8"?>'
    '<model xmlns="http://schemas.microsoft.com/3dmanufacturing/core/2015/02">'
    '<resources>$resources</resources><build>$items</build></model>';

String _instance(int object, int copy) =>
    '<model_instance><metadata key="object_id" value="$object"/>'
    '<metadata key="instance_id" value="$copy"/></model_instance>';

void main() {
  group('readModelObjects', () {
    test('lists the build items with names and plates, copies apart', () {
      final objects = readModelObjects(
        _zip({
          '3D/3dmodel.model': _model(
            '<item objectid="1"/><item objectid="2"/><item objectid="1"/>',
            resources:
                '<object id="1"/><object id="2" name="Own name &amp; more"/>',
          ),
          'Metadata/model_settings.config':
              '<config><object id="1"><metadata key="name" value="Clip"/>'
              '<part id="9"><metadata key="name" value="a part"/></part>'
              '</object>'
              '<plate><metadata key="plater_id" value="1"/>'
              '${_instance(1, 0)}${_instance(2, 0)}</plate>'
              '<plate><metadata key="plater_id" value="2"/>'
              '${_instance(1, 1)}</plate></config>',
        }),
      );

      expect(objects, [
        (index: 0, name: 'Clip', plate: 1),
        (index: 1, name: 'Own name & more', plate: 1),
        (index: 2, name: 'Clip', plate: 2),
      ]);
    });

    test('a file with no settings has neither', () {
      final objects = readModelObjects(
        _zip({'3D/3dmodel.model': _model('<item objectid="1"/>')}),
      );
      expect(objects, [(index: 0, name: null, plate: null)]);
    });

    test('an item without an object keeps the places after it', () {
      final objects = readModelObjects(
        _zip({'3D/3dmodel.model': _model('<item/><item objectid="1"/>')}),
      );
      expect(objects.single.index, 1);
    });

    test('an empty build list is no objects', () {
      expect(readModelObjects(_zip({'3D/3dmodel.model': _model('')})), isEmpty);
    });

    test('what is not a 3MF is refused', () {
      for (final bytes in [
        Uint8List(0),
        Uint8List.fromList([1, 2, 3]),
        _zip({'other.txt': 'x'}),
      ]) {
        expect(() => readModelObjects(bytes), throwsFormatException);
      }
    });
  });

  test('normalizeAngle keeps one turn', () {
    expect(normalizeAngle(0), 0);
    expect(normalizeAngle(90), 90);
    expect(normalizeAngle(180), -180);
    expect(normalizeAngle(270), -90);
    expect(normalizeAngle(-270), 90);
    expect(normalizeAngle(720), 0);
    expect(normalizeAngle(double.nan), 0);
  });

  test('a transform of zeros is none, and goes out as the server names it', () {
    expect(const ObjectTransform().isIdentity, isTrue);
    expect(const ObjectTransform(moveY: 1).isIdentity, isFalse);
    expect(const ObjectTransform(z: 90).toJson(2), {
      'instance_index': 2,
      'x': 0.0,
      'y': 0.0,
      'z': 90.0,
      'translate_x_mm': 0.0,
      'translate_y_mm': 0.0,
    });
  });
}
