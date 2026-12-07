import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/current_user.dart';
import '../../providers.dart';
import '../dashboard/ws_providers.dart';

/// What this session may do with one printer's camera right now (#3854).
enum CameraAccess {
  allowed,

  /// On `camera:view_own` while the printer runs no print of the account's.
  notOwnPrint,

  /// Neither camera permission.
  forbidden,
}

/// How often the server is asked again while a print runs, as the web does: the
/// print's run is written a moment after the print starts.
const cameraAccessRecheck = Duration(seconds: 30);

/// The server's answer for one print on one printer; a new print is a new
/// question, so an earlier "yes" cannot carry over.
final _ownPrintAnswerProvider = FutureProvider.autoDispose
    .family<bool, ({int printerId, String print})>((ref, key) async {
      final repository = ref.watch(printersRepositoryProvider);
      final again = Timer(cameraAccessRecheck, ref.invalidateSelf);
      ref.onDispose(again.cancel);
      return repository.cameraAccess(key.printerId);
    });

/// The web's rule (`PrintersPage.tsx`, `canOpenCamera`): `camera:view` always;
/// `camera:view_own` while a print runs and the server says it is the account's.
/// An unknown identity (API key, login off) holds every permission here, and the
/// server enforces its own.
final cameraAccessProvider = Provider.autoDispose.family<CameraAccess, int>((
  ref,
  printerId,
) {
  if (ref.watch(permissionProvider(Permissions.cameraView))) {
    return CameraAccess.allowed;
  }
  if (!ref.watch(permissionProvider(Permissions.cameraViewOwn))) {
    return CameraAccess.forbidden;
  }
  final print = ref.watch(
    printerStatusesProvider.select((statuses) {
      final status = statuses[printerId];
      if (status == null || !(status.isPrinting || status.isPaused)) {
        return null;
      }
      return status.gcodeFile ?? status.currentPrint ?? '';
    }),
  );
  if (print == null) return CameraAccess.notOwnPrint;
  // A re-ask that fails keeps the last answer, as the web's query does.
  final allowed = ref
      .watch(_ownPrintAnswerProvider((printerId: printerId, print: print)))
      .value;
  return allowed ?? false ? CameraAccess.allowed : CameraAccess.notOwnPrint;
});
