import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;

extension SameServer on Ref {
  /// Whether [provider] still gives [taken], the repository a write went out
  /// through: false once the app is on another server, whose data the write says
  /// nothing about. Asked after the write, on the `ref` of then, so a rebuild on
  /// the same server does not cost the user the reload.
  bool stillOn<T>(ProviderListenable<T> provider, T taken) =>
      mounted && identical(read(provider), taken);
}
