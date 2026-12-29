/// The two live-view cameras of a printer that has both (server #3870).
enum LiveviewCamera {
  chamber('chamber'),
  birdseye('birdseye');

  const LiveviewCamera(this.wire);

  final String wire;

  /// Null for a name this build does not know.
  static LiveviewCamera? fromWire(Object? value) {
    for (final camera in values) {
      if (camera.wire == value) return camera;
    }
    return null;
  }

  /// The cameras of a `cameras` list, unknown names dropped. Null for no list,
  /// which is a server that does not send one.
  static List<LiveviewCamera>? listFromWire(Object? value) =>
      value is List ? [for (final name in value) ?fromWire(name)] : null;
}
