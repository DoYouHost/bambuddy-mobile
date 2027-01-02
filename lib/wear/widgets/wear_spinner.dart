import 'package:material_ui/material_ui.dart';

import '../../core/theme/dash_theme.dart';
import '../wear_theme.dart';

/// Watch-sized busy indicator, shown wherever a wear screen waits for something.
/// Sized down by hand: the Material default is drawn for a phone and eats most
/// of a 384 px face.
const wearSpinner = Center(
  child: Padding(
    padding: EdgeInsets.all(DashSpace.sm),
    child: SizedBox(
      width: DashSize.d24,
      height: DashSize.d24,
      child: CircularProgressIndicator(),
    ),
  ),
);

/// The other way a watch screen says it is working: a veil over the whole face,
/// for a command already on its way to a printer.
///
/// Deliberately not the same as [wearSpinner], which replaces one button while
/// the rest of the screen stays usable. A printer command has to take the whole
/// screen with it — every other button on that screen acts on the same printer,
/// and a second tap mid-command is how a print gets stopped twice.
///
/// It arrives in the frame the command starts, because from that frame on taps
/// must not reach the screen, and it fades out over [DashMotion.tint] once the
/// command is over. Taps pass through from the first frame of that fade: the
/// veil is picture by then, not a guard.
class WearBusyVeil extends StatelessWidget {
  const WearBusyVeil({super.key, required this.busy});

  final bool busy;

  @override
  Widget build(BuildContext context) => Positioned.fill(
    child: IgnorePointer(
      ignoring: !busy,
      // One veil that is retargeted, never two: a command sent while the last
      // veil is still leaving picks it up where it is rather than stacking a
      // second scrim and a second spinner on it.
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: busy ? 1 : 0),
        duration: busy
            ? Duration.zero
            : DashMotion.of(context, DashMotion.tint),
        builder: (_, shown, _) => shown == 0
            ? const SizedBox.shrink()
            : Opacity(
                opacity: shown,
                child: const ColoredBox(
                  color: wearScrim,
                  child: Center(
                    child: SizedBox(
                      width: DashSize.d32,
                      height: DashSize.d32,
                      child: CircularProgressIndicator(),
                    ),
                  ),
                ),
              ),
      ),
    ),
  );
}

/// The third thing a wear screen says about itself: this is last run's data,
/// drawn while the first poll is still out ([WearFleetCache]).
///
/// Dims rather than blocks. An unreachable server leaves [WearFleet.stale] set
/// for as long as the refresh keeps failing, and a screen that had also stopped
/// taking taps would have taken pull-to-refresh down with it — leaving the one
/// state nobody can get out of. Dimming says "not confirmed" and leaves every
/// way forward open.
Widget wearDimIfStale({required bool stale, required Widget child}) =>
    stale ? Opacity(opacity: _staleOpacity, child: child) : child;

/// Deliberately gentle. The dim is no longer the only signal — a cached frame
/// also disables every command button and says why — and a disabled label is
/// already drawn at 38% alpha, which this multiplies. At 0.45 that product was
/// 0.17 and the buttons were gone rather than greyed.
const _staleOpacity = 0.6;
