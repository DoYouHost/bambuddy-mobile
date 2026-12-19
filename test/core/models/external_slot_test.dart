import 'package:bambuddy_mobile/core/models/external_slot.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ExternalSlotSettings.fromJson', () {
    test('reads a name and a link by global tray id', () {
      final s = ExternalSlotSettings.fromJson({
        '254': {'name': 'Feeder', 'link': 'http://feeder.local/'},
        '255': {'name': 'Dryer', 'link': null},
      });
      expect(s.nameOf(254), 'Feeder');
      expect(s.linkOf(254), 'http://feeder.local/');
      expect(s.nameOf(255), 'Dryer');
      expect(s.linkOf(255), isNull);
      expect(s.nameOf(250), isNull);
    });

    test('an empty answer is no names', () {
      final s = ExternalSlotSettings.fromJson(const {});
      expect(s.byTray, isEmpty);
      expect(s.nameOf(254), isNull);
    });

    test('blank text is no name, and surrounding space is dropped', () {
      final s = ExternalSlotSettings.fromJson({
        '254': {'name': '   ', 'link': ''},
        '255': {'name': '  Dryer ', 'link': ' http://a.lan/ '},
      });
      expect(s.nameOf(254), isNull);
      expect(s.byTray[254]!.link, isNull);
      expect(s.nameOf(255), 'Dryer');
      expect(s.linkOf(255), 'http://a.lan/');
    });

    test('odd rows are skipped, not fatal', () {
      final s = ExternalSlotSettings.fromJson({
        'x': {'name': 'No id'},
        '254': 'not a map',
        '255': {'name': 'Kept'},
      });
      expect(s.byTray.keys, [255]);
    });

    test('a stored link that is not safe to open is not offered', () {
      final s = ExternalSlotSettings.fromJson({
        '254': {'name': 'Feeder', 'link': 'javascript:alert(1)'},
      });
      expect(s.nameOf(254), 'Feeder');
      expect(s.linkOf(254), isNull);
    });

    test('equal contents are equal', () {
      final a = ExternalSlotSettings.fromJson({
        '254': {'name': 'A', 'link': 'http://a.lan/'},
      });
      final b = ExternalSlotSettings.fromJson({
        '254': {'name': 'A', 'link': 'http://a.lan/'},
      });
      final c = ExternalSlotSettings.fromJson({
        '254': {'name': 'B', 'link': 'http://a.lan/'},
      });
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a, isNot(c));
    });
  });
}
