import 'capability_oracle.dart';
import 'contract_harness.dart';

/// The Printbuddy image: its own document is the only authority it has. See
/// [defineCapabilityOracle].
void main() => defineCapabilityOracle(skip: flavorSkipReason('printbuddy'));
