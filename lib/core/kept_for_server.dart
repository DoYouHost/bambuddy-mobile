import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show KeepAliveLink;

/// What the app keeps of a server for as long as it stays on it.
///
/// Riverpod goes on showing the last value of a provider while it asks again, for
/// a new server too, and only a provider that was disposed of starts with none. So
/// these are `autoDispose`, held by a link here, and the router lets go of them
/// between two servers, when no screen listens ([KeptForServer.drop]). One that is
/// not `autoDispose` must not watch one: it would hold it
/// (`kept_for_server_test.dart`).
final keptForServerProvider = Provider((_) => KeptForServer());

class KeptForServer {
  final _links = <KeepAliveLink>{};

  void drop() {
    for (final link in _links.toList()) {
      link.close();
    }
    _links.clear();
  }
}

extension KeepForServer on Ref {
  /// Called in a build, before its first await. The link, for one that keeps good
  /// answers alone.
  KeepAliveLink keepForServer() {
    final link = keepAlive();
    final links = read(keptForServerProvider)._links..add(link);
    onDispose(() => links.remove(link));
    return link;
  }
}
