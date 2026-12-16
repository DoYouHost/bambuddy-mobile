import '../api/capabilities/server_flavor.dart';
import '../api/capabilities/server_identity.dart';
import '../api/server_version.dart';

/// The server's version as it is sent: the numbers of the release and nothing
/// else (`1.3.3`, or `1.2.5.1` for the older scheme).
///
/// Built from the parsed fields, never from the string the server reported. That
/// string is input: a server somebody built or renamed may put anything in it,
/// and a prerelease or daily suffix says nothing the numbers do not. What does
/// not parse is not sent.
String? usageServerVersion(ServerVersion? version) {
  if (version == null) return null;
  return [
    version.major,
    version.minor,
    version.patch,
    if (version.micro > 0) version.micro,
  ].join('.');
}

/// What is counted for a server: its numbers and, for a server that is not a
/// Bambuddy, the flavor's id as the family — so a Printbuddy `0.2.5.7` is never
/// counted as a Bambuddy that did not exist. The family is this app's registry id
/// (`printbuddy`, `other`), never a string the server reported. A Bambuddy has no
/// family, so its id stays what it always was.
({String version, String? family})? usageServer(ServerIdentity? identity) {
  final version = usageServerVersion(identity?.numbers);
  if (identity == null || version == null) return null;
  return (
    version: version,
    family: identity.flavor == ServerFlavor.bambuddy
        ? null
        : identity.flavor.id,
  );
}
