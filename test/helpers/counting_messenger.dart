import 'package:material_ui/material_ui.dart';

/// How many snacks a [CountingMessenger] was asked for; a test sets it to zero
/// before the part it measures.
var snacksShown = 0;

/// Counts what is said: a snack repeated at once looks like one.
class CountingMessenger extends ScaffoldMessenger {
  const CountingMessenger({super.key, required super.child});

  @override
  ScaffoldMessengerState createState() => _CountingMessengerState();
}

class _CountingMessengerState extends ScaffoldMessengerState {
  @override
  ScaffoldFeatureController<SnackBar, SnackBarClosedReason> showSnackBar(
    SnackBar snackBar, {
    AnimationStyle? snackBarAnimationStyle,
  }) {
    snacksShown++;
    return super.showSnackBar(
      snackBar,
      snackBarAnimationStyle: snackBarAnimationStyle,
    );
  }
}
