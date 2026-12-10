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
