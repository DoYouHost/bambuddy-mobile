/// What may be done to one object of a model before a slice (server #3971).
library;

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

  ObjectTransform copyWith({
    double? x,
    double? y,
    double? z,
    double? moveX,
    double? moveY,
  }) => ObjectTransform(
    x: x ?? this.x,
    y: y ?? this.y,
    z: z ?? this.z,
    moveX: moveX ?? this.moveX,
    moveY: moveY ?? this.moveY,
  );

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
