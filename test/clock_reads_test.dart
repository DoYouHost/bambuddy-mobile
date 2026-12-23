import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// "Now" comes from `clock.now()`, which a test can fix; a direct read of the
/// system clock cannot be faked, so a test over it reads today's date.
///
/// The exceptions build a name or an id that must differ, or stay in order,
/// between calls, which a fixed clock would not give.
const _realTime = {
  'lib/core/notifications/finish_photo_image.dart',
  'lib/core/watch/wear_rpc.dart',
  'lib/core/widget/widget_cover_cache.dart',
};

void main() {
  test('only the unique names read the system clock', () {
    // No parenthesis: a tear-off (`now: DateTime.now`) reads the clock too.
    final direct = RegExp(r'\bDateTime\.(now|timestamp)\b');
    final reads = {
      for (final file in Directory('lib').listSync(recursive: true))
        if (file is File &&
            file.path.endsWith('.dart') &&
            file.readAsLinesSync().any(
              (line) =>
                  !line.trimLeft().startsWith('//') && direct.hasMatch(line),
            ))
          file.path,
    };

    expect(reads, _realTime);
  });
}
