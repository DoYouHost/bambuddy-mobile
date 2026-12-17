import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:dash_kit/dash_kit.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format/duration_format.dart';
import '../../core/models/queue_item.dart';
import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';

/// The web's tooltip on a job's time (#3823) as a sheet: the time of each model
/// the job is offered in, in the job's priority order, "—" for one with none.
Future<void> showQueueTimesSheet(BuildContext context, QueueItem item) {
  final times = item.alternativeTimes?.times;
  if (times == null) return Future.value();
  return dashSheet<void>(
    context,
    builder: (ctx) {
      final l10n = AppLocalizations.of(ctx);
      final t = DashTokens.of(ctx);
      return logTag(
        'sheet.queue_times',
        SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            DashSpace.xl,
            DashSpace.sm,
            DashSpace.xl,
            DashSpace.xl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(l10n.queueTimesTitle, style: t.titleMd),
              ),
              const SizedBox(height: DashSpace.sm),
              for (final time in times)
                MergeSemantics(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: DashSize.d48),
                    child: Row(
                      children: [
                        Expanded(child: Text(time.model, style: t.body)),
                        Text(
                          time.seconds == null
                              ? '—'
                              : formatMinutes(l10n, time.seconds! ~/ 60),
                          style: t.monoLabel,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
}
