import 'dart:convert';

import 'package:bambuddy_mobile/core/models/liveview_camera.dart';
import 'package:bambuddy_mobile/core/models/plate_check.dart';
import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:flutter_test/flutter_test.dart';

PlateArea _area(double x, double y, double w, double h) =>
    PlateArea(x: x, y: y, w: w, h: h);

void main() {
  group('the area', () {
    test('reads four numbers, and nothing out of anything else', () {
      expect(
        PlateArea.fromWire({'x': 0.1, 'y': '0.2', 'w': 1, 'h': 0.4}),
        _area(.1, .2, 1, .4),
      );
      for (final odd in [
        null,
        'x',
        const <Object>[],
        const <String, Object>{},
        {'x': 0.1, 'y': 0.2, 'w': 0.3},
        {'x': 0.1, 'y': 0.2, 'w': 0.3, 'h': 'tall'},
        {'x': 'NaN', 'y': 0.2, 'w': 0.3, 'h': 0.4},
        {'x': 0.1, 'y': 0.2, 'w': 'Infinity', 'h': 0.4},
      ]) {
        expect(PlateArea.fromWire(odd), isNull, reason: '$odd');
      }
    });

    test('moved whole keeps its size and stops at the edges', () {
      final from = _area(.15, .35, .70, .55);
      expect(from.movedBy(0, 0), from);
      expect(from.movedBy(.1, .05), _area(.25, .40, .70, .55));
      expect(from.movedBy(5, 5), _area(.30, .45, .70, .55));
      expect(from.movedBy(-5, -5), _area(0, 0, .70, .55));
      // Half a percent rounds the place, never the size.
      for (var step = 0; step <= 100; step++) {
        final moved = from.movedBy(step / 1000, -step / 1000);
        expect((moved.w, moved.h), (.70, .55), reason: 'step $step');
      }
    });

    test('between two corners never leaves the picture or vanishes', () {
      for (final (l, t, r, b) in [
        (0.0, 0.0, 1.0, 1.0),
        (-3.0, -3.0, 9.0, 9.0),
        (.95, .95, .96, .96),
        (.9, .9, 1.0, 1.0),
        (.5, .5, .2, .2),
      ]) {
        final area = PlateArea.between(l, t, r, b);
        expect(area.x, inInclusiveRange(0, .9));
        expect(area.y, inInclusiveRange(0, .9));
        expect(area.w, greaterThanOrEqualTo(PlateArea.minSize));
        expect(area.h, greaterThanOrEqualTo(PlateArea.minSize));
        expect(area.right, lessThanOrEqualTo(1.0000001));
        expect(area.bottom, lessThanOrEqualTo(1.0000001));
      }
    });

    test('one saved past the picture is fitted', () {
      expect(_area(.6, .7, .9, .9).fitted, _area(.6, .7, .4, .3));
      expect(PlateArea.fallback.fitted, PlateArea.fallback);
    });
  });

  group('the check', () {
    final png = 'data:image/jpeg;base64,${base64.encode([1, 2, 3])}';

    test('reads an answer of a server with two cameras', () {
      final check = PlateCheck.fromJson({
        'is_empty': false,
        'confidence': 1.0,
        'difference_percent': 17.8,
        'needs_calibration': false,
        'failure_reason': null,
        'camera': 'birdseye',
        'roi': {'x': 0.1, 'y': 0.2, 'w': 0.3, 'h': 0.4},
        'debug_image_url': png,
      });
      expect(check.isEmpty, isFalse);
      expect(check.differencePercent, 17.8);
      expect(check.confidence, 1);
      expect(check.failure, isNull);
      expect(check.camera, LiveviewCamera.birdseye);
      expect(check.area, _area(.1, .2, .3, .4));
      expect(check.picture, [1, 2, 3]);
    });

    test('numbers past what a percentage can be stop at its ends', () {
      ({double confidence, double difference}) of(num a, num b) {
        final check = PlateCheck.fromJson({
          'confidence': a,
          'difference_percent': b,
        });
        return (
          confidence: check.confidence,
          difference: check.differencePercent,
        );
      }

      expect(of(1e308, 101), (confidence: 1, difference: 100));
      expect(of(-1, -5), (confidence: 0, difference: 0));
    });

    test('numbers that are none are not shown', () {
      final check = PlateCheck.fromJson({
        'confidence': 'NaN',
        'difference_percent': 'Infinity',
      });
      expect((check.confidence, check.differencePercent), (0, 0));
    });

    test('of a server without the reason: no picture means it never ran', () {
      // 1.2.5 answers "empty" when the camera gave it nothing.
      const never = {'is_empty': true, 'confidence': 0, 'message': 'Failed'};
      expect(PlateCheck.fromJson(never).failure, PlateCheckFailure.error);
      expect(
        PlateCheck.fromJson({...never, 'debug_image_url': png}).failure,
        isNull,
      );
      // Needing a photo first is no failure.
      expect(
        PlateCheck.fromJson({...never, 'needs_calibration': true}).failure,
        isNull,
      );
      // A newer server that ran and has no picture to show did run.
      expect(
        PlateCheck.fromJson({...never, 'failure_reason': null}).failure,
        isNull,
      );
    });

    test('names the reasons it knows and no other', () {
      for (final reason in PlateCheckFailure.values) {
        expect(PlateCheckFailure.fromWire(reason.wire), reason);
      }
      expect(PlateCheckFailure.fromWire(null), isNull);
      expect(PlateCheckFailure.fromWire('melted'), PlateCheckFailure.error);
    });

    test('survives a body with nothing usable in it', () {
      for (final picture in [null, 7, 'x', 'data:image/jpeg', 'data:x,@@@']) {
        final check = PlateCheck.fromJson({
          'roi': 'all',
          'debug_image_url': picture,
        });
        expect(check.picture, isNull);
        expect(check.area, PlateArea.fallback);
        expect(check.camera, isNull);
      }
    });
  });

  test('the photos: a row without an index is dropped, the day is the '
      'server\'s own', () {
    final list = PlateReferences.fromJson({
      'references': [
        {
          'index': 0,
          'label': ' PEI ',
          'timestamp': '2026-12-12T23:59:59.123',
          'camera': 'chamber',
        },
        {'label': 'lost'},
        'row',
        {'index': 3, 'label': null, 'timestamp': 'soon'},
      ],
      'max_references': 5,
    });
    expect(list.items.map((r) => r.index), [0, 3]);
    expect(list.items.first.label, 'PEI');
    expect(list.items.first.takenOn, DateTime(2026, 12, 12));
    expect(list.items.last.takenOn, isNull);
    expect(list.items.last.camera, isNull);
    expect(PlateReferences.fromJson(const {}).items, isEmpty);
  });

  test('a printer row says whether its server checks plates', () {
    Printer row(Map<String, Object?> more) =>
        Printer.fromJson({'id': 1, 'name': 'A', ...more});
    expect(row(const {}).servesPlateCheck, isFalse);
    expect(row(const {}).plateDetectionEnabled, isFalse);
    final on = row(const {
      'plate_detection_enabled': true,
      'plate_detection_roi': {'x': 0.1, 'y': 0.2, 'w': 0.3, 'h': 0.4},
      'plate_detection_roi_birdseye': null,
    });
    expect(on.servesPlateCheck, isTrue);
    expect(on.plateDetectionEnabled, isTrue);
  });
}
