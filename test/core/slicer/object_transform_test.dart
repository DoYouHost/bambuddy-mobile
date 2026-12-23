import 'package:bambuddy_mobile/core/slicer/object_transform.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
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
