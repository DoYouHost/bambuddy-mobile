import 'package:integration_test/integration_test_driver.dart';

/// The host half of `flutter drive`, which is the only way to run an on-device
/// test in profile mode. See `integration_test/semantics_cost_test.dart`.
Future<void> main() => integrationDriver();
