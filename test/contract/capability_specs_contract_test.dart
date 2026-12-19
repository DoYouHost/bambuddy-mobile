import 'capability_oracle.dart';
import 'contract_harness.dart';

/// The Bambuddy images: the table and the server's own document, side by side.
/// See [defineCapabilityOracle].
void main() => defineCapabilityOracle(skip: flavorSkipReason('bambuddy'));
