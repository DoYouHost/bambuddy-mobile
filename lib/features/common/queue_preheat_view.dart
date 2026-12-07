import 'dart:async';

import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api_exceptions.dart';
import '../../core/models/current_user.dart';
import '../../core/models/queue_access.dart';
import '../../core/models/queue_preheat.dart';
import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../providers.dart';
import '../archive/timelapse_format.dart' show formatClock;
import 'api_failure_snack.dart';

/// A queue job heating its printer (#3839), as the printer card, the queue and
/// the wall say it.

String preheatStageLabel(AppLocalizations l10n, QueuePreheat preheat) =>
    preheat.soaking ? l10n.preheatSoaking : l10n.preheatHeating;

/// The soak's countdown, "3:12 left"; null while heating.
String? preheatTimeLeft(
  AppLocalizations l10n,
  QueuePreheat preheat,
  DateTime now,
) {
  final left = preheat.soakSecondsLeft(now);
  return left == null ? null : l10n.preheatSoakLeft(formatClock(left));
}

/// "Heat soak · 3:12 left", for a surface with one line for both.
String preheatStageLine(
  AppLocalizations l10n,
  QueuePreheat preheat,
  DateTime now,
) => [
  preheatStageLabel(l10n, preheat),
  ?preheatTimeLeft(l10n, preheat, now),
].join(' · ');

String preheatTemperatures(
  AppLocalizations l10n,
  QueuePreheat preheat,
  Map<String, double>? temperatures,
) {
  String reading(double? value) => value == null ? '--' : '${value.round()}';
  return [
    l10n.preheatBed(reading(temperatures?['bed']), preheat.bedTarget),
    if (preheat.chamberTarget > 0)
      l10n.preheatChamber(
        reading(preheat.chamberMeasured ? (temperatures?['chamber']) : null),
        preheat.chamberTarget,
      ),
  ].join(' · ');
}

String preheatShortfallText(AppLocalizations l10n, PreheatShortfall short) =>
    short.chamber
    ? l10n.preheatShortChamber(short.reached, short.target)
    : l10n.preheatShortBed(short.reached, short.target);

String preheatNoteText(AppLocalizations l10n, PreheatNote note) {
  final short = note.shortfall;
  return short.chamber
      ? l10n.preheatNoteChamber(note.waitedMinutes, short.reached, short.target)
      : l10n.preheatNoteBed(note.waitedMinutes, short.reached, short.target);
}

/// Rebuilds every second of a heat soak, for its countdown and its bar. The
/// status feed says when the soak ends, not how far it has come.
class PreheatClock extends StatefulWidget {
  const PreheatClock({super.key, required this.preheat, required this.builder});

  final QueuePreheat preheat;
  final Widget Function(BuildContext context, DateTime now) builder;

  @override
  State<PreheatClock> createState() => _PreheatClockState();
}

class _PreheatClockState extends State<PreheatClock> {
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(PreheatClock oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    // Not past the end: the stage stays in the status until the job is sent.
    final ticking = (widget.preheat.soakSecondsLeft(clock.now()) ?? 0) > 0;
    if (!ticking) {
      _tick?.cancel();
      _tick = null;
      return;
    }
    _tick ??= Timer.periodic(const Duration(seconds: 1), (_) {
      setState(_sync);
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, clock.now());
}

class PreheatBar extends StatelessWidget {
  const PreheatBar({
    super.key,
    required this.preheat,
    required this.temperatures,
    required this.height,
    required this.now,
  });

  final QueuePreheat preheat;
  final Map<String, double>? temperatures;
  final double height;

  /// From the [PreheatClock] around the surface, so the bar and the countdown
  /// step together.
  final DateTime now;

  @override
  Widget build(BuildContext context) => DashProgressBar(
    value: preheat.progress(temperatures, now),
    height: height,
    color: DashTokens.of(context).accentOrange,
  );
}

/// Whether [PreheatStartNowButton] is offered, as on the web to whoever may
/// update that job. Asked by the caller, which leaves out the button's gap too.
bool mayStartPreheated(WidgetRef ref, QueuePreheat preheat) => canModifyOwned(
  ref.watch(currentUserProvider).value,
  all: Permissions.queueUpdateAll,
  own: Permissions.queueUpdateOwn,
  createdById: preheat.createdById,
);

/// Start now: ends the wait and sends the job.
class PreheatStartNowButton extends StatelessWidget {
  const PreheatStartNowButton({
    super.key,
    required this.preheat,
    required this.id,
  });

  final QueuePreheat preheat;
  final String id;

  // Keyed by the job: the next one to heat here gets a button of its own.
  @override
  Widget build(BuildContext context) => _StartNow(
    key: ValueKey(preheat.queueItemId),
    itemId: preheat.queueItemId,
    id: id,
  );
}

class _StartNow extends ConsumerStatefulWidget {
  const _StartNow({super.key, required this.itemId, required this.id});

  final int itemId;
  final String id;

  @override
  ConsumerState<_StartNow> createState() => _StartNowState();
}

class _StartNowState extends ConsumerState<_StartNow> {
  /// Stays up once the server took it: the stage leaves the status a moment
  /// later, and a second press would only be refused.
  bool _sent = false;

  Future<void> _send() async {
    // A second tap can land before the disabled button is drawn.
    if (_sent) return;
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context);
    setState(() => _sent = true);
    try {
      await ref.read(queueRepositoryProvider).startNow(widget.itemId);
    } on AppApiException catch (e) {
      if (mounted) setState(() => _sent = false);
      showApiFailure(
        messenger,
        e,
        l10n,
        action: widget.id,
        message: e.statusCode == 409 ? l10n.preheatGone : null,
      );
    } catch (_) {
      if (mounted) setState(() => _sent = false);
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    onPressed: _sent ? null : _send,
    icon: const Icon(Icons.play_arrow),
    label: Text(AppLocalizations.of(context).preheatStartNow),
  ).tagged(widget.id);
}

/// The preheat where a print's panel sits on the printer card.
class PreheatPanel extends ConsumerWidget {
  const PreheatPanel({
    super.key,
    required this.preheat,
    required this.temperatures,
  });

  final QueuePreheat preheat;
  final Map<String, double>? temperatures;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final short = preheat.shortfall;
    final kicker = t.pillText(t.accentOrangeInk);
    return Container(
      padding: const EdgeInsets.all(DashSpace.lg),
      decoration: t.subCardBox(DashRadius.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PreheatClock(
            preheat: preheat,
            builder: (context, now) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: DashSpace.md,
                  runSpacing: DashSpace.xs,
                  children: [
                    Text(
                      preheatStageLabel(l10n, preheat).toUpperCase(),
                      style: kicker,
                    ),
                    if (preheatTimeLeft(l10n, preheat, now) case final left?)
                      Text(left, style: kicker),
                  ],
                ),
                if (preheat.jobName case final name?) ...[
                  const SizedBox(height: DashSpace.sm),
                  Text(
                    name,
                    style: t.body,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                const SizedBox(height: DashSpace.md),
                PreheatBar(
                  preheat: preheat,
                  temperatures: temperatures,
                  height: DashSpace.sm,
                  now: now,
                ),
              ],
            ),
          ),
          const SizedBox(height: DashSpace.md),
          Text(
            preheatTemperatures(l10n, preheat, temperatures),
            style: t.monoLabel,
          ),
          if (short != null) ...[
            const SizedBox(height: DashSpace.sm),
            Text(
              preheatShortfallText(l10n, short),
              style: t.label.copyWith(color: t.warningInk),
            ),
          ],
          if (mayStartPreheated(ref, preheat)) ...[
            const SizedBox(height: DashSpace.md),
            PreheatStartNowButton(preheat: preheat, id: 'printer.start_now'),
          ],
        ],
      ),
    );
  }
}
