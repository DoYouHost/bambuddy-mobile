import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_exceptions.dart';
import '../../core/models/current_user.dart';
import '../../l10n/app_localizations.dart';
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

/// Why the camera is closed, null while it is open. [hasCamera] is the
/// printer's own answer (`PrinterTraits.hasCamera`): a machine with no camera set
/// up has nothing to open, whatever the account may do, and that is what it is
/// told first.
String? cameraRefusal(
  AppLocalizations l10n,
  CameraAccess access, {
  bool hasCamera = true,
}) {
  if (!hasCamera) return l10n.cameraNotSetUp;
  return switch (access) {
    CameraAccess.allowed => null,
    CameraAccess.notOwnPrint => l10n.cameraOwnPrintOnly,
    CameraAccess.forbidden => l10n.cameraNoPermission,
  };
}

/// A camera button of a printer card: [builder] gets the refusal to put in the
/// tooltip and to disable the button with, or null while the camera is open.
class CameraGate extends ConsumerWidget {
  const CameraGate({
    super.key,
    required this.printerId,
    required this.hasCamera,
    required this.builder,
  });

  final int printerId;
  final bool hasCamera;
  final Widget Function(BuildContext context, String? refusal) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) => builder(
    context,
    cameraRefusal(
      AppLocalizations.of(context),
      ref.watch(cameraAccessProvider(printerId)),
      hasCamera: hasCamera,
    ),
  );
}

/// How often the server is asked again while a print runs, as the web does: the
/// print's run is written a moment after the print starts.
const cameraAccessRecheck = Duration(seconds: 30);

/// The server's answer for one file on one printer since the last regained
/// contact: another file, or a gap in which the print may have changed, is a
/// new question. The same file printed back to back is caught by the re-ask, as
/// on the web, and the server ends the stream itself.
final _ownPrintAnswerProvider = FutureProvider.autoDispose
    .family<bool, ({int printerId, String print, int contact})>((
      ref,
      key,
    ) async {
      final repository = ref.watch(printersRepositoryProvider);
      final again = Timer(cameraAccessRecheck, ref.invalidateSelf);
      ref.onDispose(again.cancel);
      return repository.cameraAccess(key.printerId);
    });

/// For a stream the server refused: ask again now, not at the next re-check. The
/// answer reaches every camera surface, and a later "yes" reopens the picture.
void recheckCameraAccess(WidgetRef ref) =>
    ref.invalidate(_ownPrintAnswerProvider);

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
  final answer = ref.watch(
    _ownPrintAnswerProvider((
      printerId: printerId,
      print: print,
      contact: ref.watch(serverContactEpochProvider),
    )),
  );
  // A re-ask that gets no answer keeps the last one, as the web's query does; a
  // refusal is an answer.
  final refused = switch (answer.error) {
    ApiException(statusCode: 401 || 403 || 404) => true,
    _ => false,
  };
  return !refused && (answer.value ?? false)
      ? CameraAccess.allowed
      : CameraAccess.notOwnPrint;
});
