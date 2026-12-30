import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:app_util/app_util.dart';

import 'json_utils.dart';
import 'liveview_camera.dart';

/// The part of the camera's picture the plate check compares, each number a
/// share of the picture (0–1).
class PlateArea {
  const PlateArea({
    required this.x,
    required this.y,
    required this.w,
    required this.h,
  });

  /// What the server uses where none was saved (`PlateDetector.DEFAULT_ROI`).
  static const fallback = PlateArea(x: .15, y: .35, w: .70, h: .55);

  /// The web editor's narrowest area; one with no size compares nothing.
  static const minSize = .1;

  /// Null for anything but four numbers.
  static PlateArea? fromWire(Object? value) {
    if (value is! Map) return null;
    final x = _finite(value['x']);
    final y = _finite(value['y']);
    final w = _finite(value['w']);
    final h = _finite(value['h']);
    return x == null || y == null || w == null || h == null
        ? null
        : PlateArea(x: x, y: y, w: w, h: h);
  }

  final double x;
  final double y;
  final double w;
  final double h;

  double get right => x + w;
  double get bottom => y + h;

  /// The area between two corners, inside the picture, no side under [minSize]
  /// and every number a whole percent, which is what the sliders show.
  static PlateArea between(double l, double t, double r, double b) {
    final x = _pct(l.clamp(0.0, 1 - minSize));
    final y = _pct(t.clamp(0.0, 1 - minSize));
    return PlateArea(
      x: x,
      y: y,
      w: _pct((r - x).clamp(minSize, math.max(minSize, 1 - x))),
      h: _pct((b - y).clamp(minSize, math.max(minSize, 1 - y))),
    );
  }

  /// This area made valid: one saved elsewhere may reach past the picture.
  PlateArea get fitted => between(x, y, right, bottom);

  /// Moved whole, stopped by the picture's edges rather than squeezed. Rounded
  /// before the size is added back, or the size would change by a percent on
  /// the way.
  PlateArea movedBy(double dx, double dy) {
    final l = _pct((x + dx).clamp(0.0, math.max<double>(0, 1 - w)));
    final t = _pct((y + dy).clamp(0.0, math.max<double>(0, 1 - h)));
    return between(l, t, l + w, t + h);
  }

  static double _pct(double v) => (v * 100).round() / 100;

  Map<String, double> toJson() => {'x': x, 'y': y, 'w': w, 'h': h};

  @override
  bool operator ==(Object other) =>
      other is PlateArea &&
      other.x == x &&
      other.y == y &&
      other.w == w &&
      other.h == h;

  @override
  int get hashCode => Object.hash(x, y, w, h);
}

/// Why a check could not run (`failure_reason`, and `reason` of the
/// `plate_check_failed` frame).
enum PlateCheckFailure {
  noCameraFrame('no_camera_frame'),
  decodeFailed('decode_failed'),
  analysisError('analysis_error'),
  opencvMissing('opencv_missing'),
  notCalibrated('not_calibrated'),
  noReferenceForCamera('no_reference_for_camera'),
  error('error');

  const PlateCheckFailure(this.wire);

  final String wire;

  /// Null for no reason; a reason this build does not know is an [error].
  static PlateCheckFailure? fromWire(Object? value) =>
      value == null ? null : enumByWire(values, value, (r) => r.wire) ?? error;
}

/// The answer of `GET …/camera/check-plate`.
class PlateCheck {
  const PlateCheck({
    required this.isEmpty,
    required this.confidence,
    required this.differencePercent,
    required this.needsCalibration,
    this.failure,
    this.camera,
    this.area = PlateArea.fallback,
    this.picture,
  });

  factory PlateCheck.fromJson(Map<String, dynamic> json) {
    final picture = _pictureOf(json['debug_image_url']);
    final needsCalibration = json['needs_calibration'] == true;
    return PlateCheck(
      isEmpty: json['is_empty'] == true,
      confidence: (_finite(json['confidence']) ?? 0).clamp(0.0, 1.0),
      differencePercent: (_finite(json['difference_percent']) ?? 0).clamp(
        0.0,
        100.0,
      ),
      needsCalibration: needsCalibration,
      // A server without the key (1.2.5) answers "empty" for a check that never
      // ran, and only the picture it did not send gives that away.
      failure: json.containsKey('failure_reason')
          ? PlateCheckFailure.fromWire(json['failure_reason'])
          : picture == null && !needsCalibration
          ? PlateCheckFailure.error
          : null,
      camera: LiveviewCamera.fromWire(json['camera']),
      area: PlateArea.fromWire(json['roi']) ?? PlateArea.fallback,
      picture: picture,
    );
  }

  /// Also true when the check could not run, so read [needsCalibration] and
  /// [failure] first.
  final bool isEmpty;

  /// 0–1.
  final double confidence;

  /// 0–100.
  final double differencePercent;

  /// No picture of the empty plate to compare with, for the camera that is
  /// live ([failure] is then [PlateCheckFailure.noReferenceForCamera] when
  /// another camera has some).
  final bool needsCalibration;

  final PlateCheckFailure? failure;

  /// The camera the check read; null on a printer with one, or an external one.
  final LiveviewCamera? camera;

  /// The area it compared: the one [camera] has saved, or the server's default.
  final PlateArea area;

  /// The frame with the area and the differences drawn on it.
  final Uint8List? picture;
}

/// A number that can be rounded and shown: `"NaN"` parses as one that cannot.
double? _finite(Object? value) {
  final number = toDoubleOrNull(value);
  return number != null && number.isFinite ? number : null;
}

Uint8List? _pictureOf(Object? dataUrl) {
  if (dataUrl is! String) return null;
  final comma = dataUrl.indexOf(',');
  if (!dataUrl.startsWith('data:') || comma < 0) return null;
  try {
    final bytes = base64.decode(dataUrl.substring(comma + 1));
    return bytes.isEmpty ? null : bytes;
  } on FormatException {
    return null;
  }
}

/// A saved picture of the empty plate.
class PlateReference {
  const PlateReference({
    required this.index,
    this.label = '',
    this.takenOn,
    this.version = '',
    this.camera,
  });

  /// Null without an index, which is how every route addresses it.
  static PlateReference? fromJson(Map<String, dynamic> json) {
    final index = toIntOrNull(json['index']);
    return index == null
        ? null
        : PlateReference(
            index: index,
            label: toStringOrNull(json['label'])?.trim() ?? '',
            takenOn: calendarDateFromJson(json['timestamp']),
            version: toStringOrNull(json['timestamp']) ?? '',
            camera: LiveviewCamera.fromWire(json['camera']),
          );
  }

  final int index;

  /// Empty when the user gave none.
  final String label;

  /// The day only: the server writes its own local time with no zone.
  final DateTime? takenOn;

  /// Tells this picture from an earlier one in the same slot, whose address was
  /// the same: an image cache keyed by the address would show the old one.
  final String version;

  /// The camera it was taken with; null = before the server told them apart,
  /// which it reads as the chamber's.
  final LiveviewCamera? camera;
}

/// `GET …/camera/plate-detection/references`.
class PlateReferences {
  const PlateReferences({required this.items, required this.max});

  factory PlateReferences.fromJson(Map<String, dynamic> json) =>
      PlateReferences(
        items: [
          for (final row
              in json['references'] is List
                  ? json['references'] as List
                  : const [])
            if (row is Map<String, dynamic>) ?PlateReference.fromJson(row),
        ],
        max: toIntOrNull(json['max_references']) ?? 5,
      );

  /// The same list with the picture at [index] called [label].
  PlateReferences renamed(int index, String label) => PlateReferences(
    items: [
      for (final item in items)
        item.index == index
            ? PlateReference(
                index: index,
                label: label,
                takenOn: item.takenOn,
                version: item.version,
                camera: item.camera,
              )
            : item,
    ],
    max: max,
  );

  final List<PlateReference> items;

  /// Slots for every camera together; one more replaces the oldest.
  final int max;
}
