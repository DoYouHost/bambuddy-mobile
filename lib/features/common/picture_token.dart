import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:material_ui/material_ui.dart';

import '../../core/api/media_auth.dart';
import '../../providers.dart';

/// Whether [error] is the server refusing [token], and not the last one: an
/// [Image] still holds the error of its old address on the first build with the
/// next.
bool refusedToken(
  Object error,
  String token, {
  Set<int> statuses = const {401},
}) =>
    error is NetworkImageLoadException &&
    statuses.contains(error.statusCode) &&
    error.uri.queryParameters['token'] == token;

/// Mints another camera token in place of [refused]. False when that was not
/// needed: another one is here or on its way.
Future<bool> remintCameraToken(WidgetRef ref, String refused) => _remint(
  ref,
  minted: cameraTokenProvider,
  refused: refused,
  drop: () {
    ref.read(cameraTokenServiceProvider).invalidate();
    ref.invalidate(cameraTokenProvider);
  },
);

/// [remintCameraToken] for the media credential.
Future<bool> remintMediaAuth(WidgetRef ref, MediaAuth refused) => _remint(
  ref,
  minted: mediaAuthProvider,
  refused: refused,
  drop: () {
    ref.read(mediaAuthServiceProvider).invalidate();
    ref.invalidate(mediaAuthProvider);
  },
);

/// After the build that met the refusal. A screen full of pictures is refused
/// all at once, and only the first one mints. After a change of server the new
/// one's token is on its way, so the old one's refusal does not touch it.
Future<bool> _remint<T>(
  WidgetRef ref, {
  required ProviderListenable<AsyncValue<T>> minted,
  required T refused,
  required VoidCallback drop,
}) async {
  await null;
  if (!ref.context.mounted || ref.read(serverProfileProvider) == null) {
    return false;
  }
  final now = ref.read(minted);
  if (now.isLoading || (!now.hasError && now.value != refused)) return false;
  drop();
  return true;
}
