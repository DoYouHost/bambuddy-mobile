import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;

import '../providers.dart';

extension SameServer on Ref {
  /// Whether [provider] still gives [taken], the repository a write went out
  /// through: false once the app is on another server, whose data the write says
  /// nothing about. Asked after the write, on the `ref` of then, so a rebuild on
  /// the same server does not cost the user the reload.
  bool stillOn<T>(ProviderListenable<T> provider, T taken) =>
      mounted && identical(read(provider), taken);
}

extension SameServerInContainer on ProviderContainer {
  /// Taken before the first await of a flow that asks and then writes: whether the
  /// server it began on is still the selected one. The ids it holds are that
  /// server's, and would name something else on the next.
  bool Function() sameServer() {
    final id = read(serverProfileProvider)?.id;
    return () => read(serverProfileProvider)?.id == id;
  }
}
