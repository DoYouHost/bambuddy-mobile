import 'dart:math' as math;

import 'package:app_util/app_util.dart';
import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/action_outcome.dart';
import '../../core/api/api_exceptions.dart';
import '../../core/models/liveview_camera.dart';
import '../../core/models/printer_status.dart';
import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../providers.dart';
import '../common/outcome_snack.dart';
import '../dashboard/controls_providers.dart';
import '../dashboard/providers.dart';
import '../dashboard/ws_providers.dart';
import 'detection_pause.dart';
import 'liveview_switch.dart';

/// Names a live-view camera. BirdsEye is Bambu's product name, never translated.
String liveviewCameraName(AppLocalizations l10n, LiveviewCamera camera) =>
    switch (camera) {
      LiveviewCamera.chamber => l10n.liveviewChamber,
      LiveviewCamera.birdseye => 'BirdsEye',
    };

/// How long "Try again" stays within reach, as on the web.
const _retryShownFor = Duration(seconds: 10);

/// Says how a switch ended, once. Touches neither `context` nor `ref`: "Try
/// again" outlives the screen that offered it.
void sayLiveviewResult(
  ScaffoldMessengerState messenger,
  AppLocalizations l10n,
  LiveviewSwitchNotifier switches,
  int printerId,
  LiveviewResult result,
) {
  if (result.said) return;
  result.said = true;
  final camera = result.camera;
  switch (result.outcome) {
    case ActionOk():
      messenger.snack(
        l10n.liveviewSwitched(liveviewCameraName(l10n, camera)),
        clearQueue: true,
      );
    case ActionFailed(error: ApiException(statusCode: 504)):
      messenger.snack(
        l10n.liveviewNotConfirmed,
        clearQueue: true,
        duration: _retryShownFor,
        persist: false,
        action: SnackBarAction(
          label: l10n.retry,
          onPressed: () async {
            final again = await switches.retry(printerId, result);
            if (again != null && messenger.mounted) {
              sayLiveviewResult(messenger, l10n, switches, printerId, again);
            }
          },
        ),
      );
    case final failed:
      snackOutcome(messenger, failed, l10n);
  }
}

/// What a viewer offers for a printer with two live-view cameras.
typedef LiveviewChoice = ({
  List<LiveviewCamera> cameras,

  /// Null for a camera this build does not know.
  LiveviewCamera? active,

  /// Null for a session that may not control the printer.
  ValueChanged<LiveviewCamera>? onSwitch,
});

/// The live-view switch of a printer with two cameras (#3870), drawn by
/// [builder]; empty for any other printer. Also what tells the user how a
/// switch ended and that somebody else made one, so every viewer goes through
/// it. Keyed by the printer: what was seen of one is not news of another.
class LiveviewControl extends ConsumerStatefulWidget {
  const LiveviewControl({
    super.key,
    required this.printerId,
    required this.builder,
  });

  final int printerId;
  final Widget Function(BuildContext context, LiveviewChoice choice) builder;

  @override
  ConsumerState<LiveviewControl> createState() => _LiveviewControlState();
}

class _LiveviewControlState extends ConsumerState<LiveviewControl> {
  var _changes = LiveviewChangeDetector();

  int get _id => widget.printerId;

  /// The camera somebody else switched to, if that is news to the user.
  LiveviewCamera? _observe(PrinterStatus? status) {
    // Before the roster is asked for: see [liveviewShownProvider].
    if ((status?.cameras?.length ?? 0) < 2) return null;
    final external = liveviewExternalOf(ref.read(dashboardProvider), _id);
    final change = _changes.observe(
      status,
      externalCamera: external,
      own: ref.read(liveviewSwitchProvider)[_id] ?? const LiveviewSwitchState(),
    );
    final live = status?.activeCamera;
    // What the detector passed over was not seen by the user either.
    if (live == null || external || status?.connected == false) return null;
    // A first sighting counts too, or the change after it would pass for old.
    final first = ref
        .read(liveviewSwitchProvider.notifier)
        .firstToSee(_id, live);
    return change == null || change.ours || !first ? null : change.camera;
  }

  @override
  void initState() {
    super.initState();
    _observe(ref.read(printerStatusesProvider)[_id]);
  }

  /// Says how it ended itself: the viewer may be left before the printer
  /// answers, and then nothing here is listening.
  Future<void> _switch(LiveviewCamera camera) async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context);
    final switches = ref.read(liveviewSwitchProvider.notifier);
    final result = await switches.switchTo(_id, camera);
    if (result != null && messenger.mounted) {
      sayLiveviewResult(messenger, l10n, switches, _id, result);
    }
  }

  void _say(LiveviewResult result) => sayLiveviewResult(
    ScaffoldMessenger.of(context),
    AppLocalizations.of(context),
    ref.read(liveviewSwitchProvider.notifier),
    _id,
    result,
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // The same id on another server is another printer.
    ref.listen(
      serverProfileProvider.select((p) => p?.baseUrl),
      (_, _) => _changes = LiveviewChangeDetector(),
    );
    ref.listen(liveviewSwitchProvider.select((m) => m[_id]?.last), (_, last) {
      if (last != null) _say(last);
    });
    ref.listen(printerStatusesProvider.select((m) => m[_id]), (_, status) {
      final camera = _observe(status);
      if (camera == null) return;
      ScaffoldMessenger.of(context).snack(
        l10n.liveviewChangedElsewhere(liveviewCameraName(l10n, camera)),
        clearQueue: true,
      );
    });

    final status = ref.watch(printerStatusesProvider.select((m) => m[_id]));
    if (!liveviewSwitchApplies(status, externalCamera: false)) {
      return const SizedBox.shrink();
    }
    // The camera live when the external one goes is a first sighting.
    ref.listen(
      dashboardProvider.select((d) => liveviewExternalOf(d, _id)),
      (_, _) => _observe(ref.read(printerStatusesProvider)[_id]),
    );
    if (!ref.watch(liveviewShownProvider(_id))) return const SizedBox.shrink();
    final locked = ref.watch(controlRefusedProvider(ControlPermission.control));
    return widget.builder(context, (
      cameras: status!.cameras!,
      active: status.activeCamera,
      onSwitch: locked ? null : _switch,
    ));
  }
}

/// [LiveviewControl] under the full-screen picture: both cameras side by side,
/// or only which one is live.
class LiveviewBar extends StatelessWidget {
  const LiveviewBar({super.key, required this.printerId});

  final int printerId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return LiveviewControl(
      key: ValueKey(printerId),
      printerId: printerId,
      builder: (context, choice) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(DashSpace.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DetectionPausedLink(printerId: printerId),
              if (choice.onSwitch case final onSwitch?)
                DashSegToggle<LiveviewCamera?>(
                  id: 'camera.switch',
                  selected: choice.active,
                  segments: [
                    for (final camera in choice.cameras)
                      (
                        value: camera,
                        label: liveviewCameraName(l10n, camera),
                        icon: null,
                      ),
                  ],
                  onChanged: (camera) => onSwitch(camera!),
                )
              else
                Text(
                  l10n.liveviewNow(liveviewCameraName(l10n, choice.active!)),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// [LiveviewControl] in the corner of a small picture (a wall tile, the
/// movement sheet): the live camera's name, which is itself the switch to the
/// other one, as the web's `LabelSwitch` on a phone. While a switch runs it
/// names the camera being switched to: there is no room for
/// [LiveviewSwitching].
class LiveviewChip extends ConsumerWidget {
  const LiveviewChip({
    super.key,
    required this.printerId,
    this.nameOptional = false,
  });

  /// Its share of the picture's top edge and what it leaves, where "live paused"
  /// and a fault go: room for BirdsEye on a phone's wall of ten, and none for
  /// a longer name (Spanish) to cover them.
  static const flex = 11;
  static const restFlex = 9;
  static const restShare = restFlex / (flex + restFlex);

  /// The width of the switch once its name is dropped ([nameOptional]).
  static double bareWidth(BuildContext context) => math.max(
    kMinInteractiveDimension,
    DashSpace.md + DashSpace.sm * 2 + _markWidth(context),
  );

  static double _markWidth(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(DashIcon.sm);

  final int printerId;

  /// A name that does not fit whole goes and leaves the switch alone, instead
  /// of being cut short. Without a switch it stays: it is all there is.
  final bool nameOptional;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final pending = ref.watch(
      liveviewSwitchProvider.select((m) => m[printerId]?.pending),
    );
    return LiveviewControl(
      key: ValueKey(printerId),
      printerId: printerId,
      builder: (context, choice) {
        final shown = pending ?? choice.active;
        final name = shown == null
            ? l10n.cameraTooltip
            : liveviewCameraName(l10n, shown);
        final onSwitch = choice.onSwitch;
        if (onSwitch == null) {
          return Semantics(
            label: l10n.liveviewNow(name),
            excludeSemantics: true,
            child: _label(context, name),
          );
        }
        final next = choice.cameras.firstWhere((c) => c != choice.active);
        return MergeSemantics(
          child: Semantics(
            button: true,
            enabled: pending == null,
            onTap: pending == null ? () => onSwitch(next) : null,
            liveRegion: pending != null,
            label: pending == null
                ? l10n.aiDetectionSwitchBack(liveviewCameraName(l10n, next))
                : l10n.liveviewSwitching(name),
            value: pending == null && shown != null
                ? l10n.liveviewNow(name)
                : null,
            child: Material(
              type: MaterialType.transparency,
              // Never disabled: a tap meanwhile would reach the tile under it and
              // open the full screen. The notifier ignores it.
              child: InkWell(
                borderRadius: BorderRadius.circular(DashRadius.lg),
                onTap: () => onSwitch(next),
                excludeFromSemantics: true,
                child: ExcludeSemantics(
                  child: _label(
                    context,
                    name,
                    mark: pending == null
                        ? const Icon(
                            Icons.swap_horiz_rounded,
                            size: DashIcon.sm,
                            applyTextScaling: true,
                            color: Colors.white,
                          )
                        : DashSpinner(
                            size: MediaQuery.textScalerOf(
                              context,
                            ).scale(DashIcon.xs),
                            color: Colors.white,
                          ),
                  ),
                ),
              ).tagged('camera.switch_chip'),
            ),
          ),
        );
      },
    );
  }

  /// White on the web's 70 % black: read over a bright plate too. The room
  /// around it is part of the touch target.
  Widget _label(BuildContext context, String name, {Widget? mark}) =>
      ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: kMinInteractiveDimension,
          minHeight: kMinInteractiveDimension,
        ),
        child: Align(
          alignment: AlignmentDirectional.topStart,
          widthFactor: 1,
          heightFactor: 1,
          child: Padding(
            // Nothing after it: a narrow tile needs the width for the name.
            padding: const EdgeInsetsDirectional.only(
              start: DashSpace.md,
              top: DashSpace.md,
              bottom: DashSpace.sm,
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: const Color(0xB3000000),
                borderRadius: BorderRadius.circular(DashRadius.md),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: DashSpace.sm,
                  vertical: DashSpace.xs,
                ),
                child: nameOptional && mark != null
                    ? LayoutBuilder(
                        builder: (context, box) => _nameAndMark(
                          context,
                          name,
                          mark,
                          room: box.maxWidth,
                        ),
                      )
                    : _nameAndMark(context, name, mark),
              ),
            ),
          ),
        ),
      );

  Widget _nameAndMark(
    BuildContext context,
    String name,
    Widget? mark, {
    double room = double.infinity,
  }) {
    final style = DefaultTextStyle.of(context).style.merge(
      DashTokens.of(
        context,
      ).label.copyWith(color: Colors.white, fontWeight: DashWeight.semibold),
    );
    final fits =
        room == double.infinity ||
        textWidth(context, name, style).ceilToDouble() +
                DashSpace.xs +
                _markWidth(context) <=
            room;
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: DashSpace.xs,
      children: [
        if (fits)
          Flexible(
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: style,
            ),
          ),
        ?mark,
      ],
    );
  }
}

/// Over the picture while a switch runs: the printer takes seconds to answer.
class LiveviewSwitching extends ConsumerWidget {
  const LiveviewSwitching({super.key, required this.printerId});

  final int printerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = ref.watch(
      liveviewSwitchProvider.select((m) => m[printerId]?.pending),
    );
    if (pending == null) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    return IgnorePointer(
      child: Semantics(
        liveRegion: true,
        child: Container(
          margin: const EdgeInsets.all(DashSpace.lg),
          padding: const EdgeInsets.all(DashSpace.md),
          decoration: BoxDecoration(
            color: Colors.black87,
            borderRadius: BorderRadius.circular(DashRadius.lg),
          ),
          child: Text(
            l10n.liveviewSwitching(liveviewCameraName(l10n, pending)),
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white),
          ),
        ),
      ),
    );
  }
}
