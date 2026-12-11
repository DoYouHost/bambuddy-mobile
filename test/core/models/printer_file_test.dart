import 'package:bambuddy_mobile/core/models/printer_file.dart';
import 'package:flutter_test/flutter_test.dart';

/// `mtime` as each provider hands it on: ISO text from a Moonraker and a Bambu's
/// FTP listing, seconds since the epoch from an OctoPrint (measured on the
/// stand-in: `"mtime":1797012126`).
PrinterFile _file(Object? mtime) => PrinterFile.fromJson({
  'name': 'a.gcode',
  'path': '/a.gcode',
  'is_directory': false,
  'size': 29,
  'mtime': ?mtime,
});

void main() {
  group('PrinterFile.modifiedAt', () {
    test('ISO text, as a Klipper sends it', () {
      expect(
        _file('2026-12-11T18:02:06.206812+00:00').modifiedAt!.toUtc(),
        DateTime.utc(2026, 12, 11, 18, 2, 6, 206, 812),
      );
    });

    test('epoch seconds, as an OctoPrint sends them', () {
      expect(
        _file(1797012126).modifiedAt!.toUtc(),
        DateTime.utc(2026, 12, 11, 18, 2, 6),
      );
    });

    test('fractional epoch seconds', () {
      expect(
        _file(1797012126.5).modifiedAt!.toUtc(),
        DateTime.utc(2026, 12, 11, 18, 2, 6, 500),
      );
    });

    for (final (name, value) in [
      ('absent', null),
      ('null', null),
      ('blank', '  '),
      ('nonsense', 'yesterday'),
    ]) {
      test('$name is no date, not a crash', () {
        expect(_file(value).modifiedAt, isNull);
      });
    }
  });
}
