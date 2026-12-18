import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  String manifest(String sourceSet) =>
      File('android/app/src/$sourceSet/AndroidManifest.xml').readAsStringSync();

  const send = 'android.intent.action.SEND"';

  // Moved to `main`, the filter would offer the watch as a share target, and on
  // MainActivity it would start a second app inside the sharing app's task.
  test('only the phone is a share target, through its own activity', () {
    final activity = RegExp(
      r'<activity\b[^>]*>.*?</activity>',
      dotAll: true,
    ).allMatches(manifest('mobile')).single.group(0)!;

    expect(activity, contains('android:name=".MakerWorldShareActivity"'));
    expect(activity, contains(send));
    expect(activity, contains('android:mimeType="text/plain"'));
    expect(manifest('main'), isNot(contains(send)));
    expect(manifest('wear'), isNot(contains(send)));
  });
}
