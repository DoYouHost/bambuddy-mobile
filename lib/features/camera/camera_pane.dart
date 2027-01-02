import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';
import '../wall/wall_camera.dart';
import 'camera_access.dart';
import 'camera_view.dart';
import 'liveview_bar.dart';
import 'zoomable.dart';

/// A printer's live camera as a picture inside another screen — the movement
/// sheet and the controller's Move tab, where the head has to be in view while
/// the buttons are pressed. Pinch or double-tap zooms it; the button in the
/// corner opens the full-screen [CameraView].
///
/// Fills the room it is given, so the caller sets the shape (`AspectRatio` for a
/// 16:9 strip). The stream is [WallCamera]'s: it closes with the widget, and a
/// route opened over it (the full-screen camera) pauses it.
class CameraPane extends ConsumerWidget {
  const CameraPane({
    super.key,
    required this.printerId,
    required this.printerName,
  });

  final int printerId;
  final String printerName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final refusal = cameraRefusal(
      l10n,
      ref.watch(cameraAccessProvider(printerId)),
    );
    final t = DashTokens.of(context);
    final pixelRatio = MediaQuery.devicePixelRatioOf(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(DashRadius.lg),
        border: Border.all(color: t.subCardBorder),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(DashRadius.lg),
        child: refusal != null
            ? CameraRefused(refusal)
            : Stack(
                fit: StackFit.expand,
                children: [
                  Zoomable(
                    builder: (context, zoomed) => LayoutBuilder(
                      builder: (context, box) => WallCamera(
                        printerId: printerId,
                        cacheWidth: cameraDecodeWidth(
                          box.maxWidth,
                          pixelRatio,
                          zoomed: zoomed,
                        ),
                      ),
                    ),
                  ),
                  Align(
                    alignment: AlignmentDirectional.topStart,
                    child: Row(
                      children: [
                        Flexible(
                          flex: LiveviewChip.flex,
                          child: LiveviewChip(printerId: printerId),
                        ),
                        const Spacer(flex: LiveviewChip.restFlex),
                      ],
                    ),
                  ),
                  Positioned(
                    right: DashSpace.xs,
                    bottom: DashSpace.xs,
                    child: IconButton(
                      tooltip: l10n.cameraTooltip,
                      icon: const Icon(Icons.open_in_full),
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.black54,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => CameraView(
                            printerId: printerId,
                            printerName: printerName,
                          ),
                        ),
                      ),
                    ).tagged('camera.enlarge'),
                  ),
                ],
              ),
      ),
    );
  }
}
