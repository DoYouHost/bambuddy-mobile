import 'package:app_usage/app_usage.dart';
import 'package:bambuddy_mobile/core/api/capabilities/server_flavor.dart';
import 'package:bambuddy_mobile/core/api/capabilities/server_identity.dart';
import 'package:bambuddy_mobile/core/api/server_version.dart';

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

/// What a Bambuddy of [version] says about itself, for a test that moves the
/// server's version under a running app.
ServerIdentity? bambuddyIdentity(ServerVersion? version) => version == null
    ? null
    : ServerIdentity(
        flavor: ServerFlavor.bambuddy,
        rawVersion: version.raw,
        version: version,
      );
