import 'package:app_guards/app_guards.dart';
import 'package:flutter_test/flutter_test.dart';

/// `dismissed_windows_test.dart` proves the same on the screens.
void main() {
  test('an action that ended after its screen was left is still told', () {
    expect(
      silencedRefusals(
        tellers: [
          'snackOutcome',
          'snackQueueOutcome',
          'showApiFailure',
          'showManyfoldFailure',
        ],
      ),
      isEmpty,
      reason:
          'take the messenger before the request and pass it whether or not '
          'the widget is still mounted: a refused save nobody is told about '
          'reads as a saved one',
    );
  });
}
