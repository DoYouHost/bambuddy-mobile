import 'dart:io';
import 'dart:math';

/// Puts [bytes] at [path] in one step, returning the path.
///
/// The app and the foreground service write the same files with no lock between
/// them, and a plain write could leave a torn one for a reader to decode. A
/// rename inside one directory is atomic, whichever isolate comes last.
Future<String> replaceFile(String path, List<int> bytes) async {
  final tmp = File('$path.${Random().nextInt(1 << 32)}.tmp');
  try {
    await tmp.writeAsBytes(bytes, flush: true);
    return (await tmp.rename(path)).path;
  } on Object {
    // Each has a name of its own, so nothing would ever overwrite it.
    if (tmp.existsSync()) await tmp.delete();
    rethrow;
  }
}
