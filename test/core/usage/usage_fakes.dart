import 'package:app_usage/app_usage.dart';

/// Keeps the consent and the ledger in memory.
class FakeUsageStorage implements UsageStorage {
  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String v) async => value = v;
}

/// Records what is handed over, and what is thrown away.
class FakeUsageTransport implements UsageTransport {
  final sent = <String>[];
  int discards = 0;

  @override
  Future<void> send(String id, {required String day}) async => sent.add(id);

  @override
  Future<void> discardQueued() async => discards++;
}
