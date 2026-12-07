import 'dart:async';

import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api_exceptions.dart';
import '../../core/models/threedfp.dart';
import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../providers.dart';
import '../archive/timelapse_format.dart' show formatClock;
import '../common/api_failure_snack.dart';
import '../common/dash_async.dart';
import '../common/web_link.dart';

final _accountProvider = FutureProvider.autoDispose<ThreeDfpAccount>(
  (ref) => ref.watch(threedfpRepositoryProvider).account(),
);

/// The user's 3D Filament Profiles account (#2981), as the web's
/// `ThreeDfpSettings`.
class ThreeDfpScreen extends ConsumerWidget {
  const ThreeDfpScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return DashBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: dashAppBar(context, title: l10n.threedfpTitle),
        body: dashAsync(
          context,
          ref.watch(threedfpStatusProvider),
          onRetry: () => ref.invalidate(threedfpStatusProvider),
          data: (status) => ListView(
            padding: screenListPadding(context),
            children: [
              if (status?.connected ?? false)
                _Connected(status: status!)
              else
                const _Connect(),
            ],
          ),
        ),
      ),
    );
  }
}

/// Not connected: the offer, then the code to approve (RFC 8628). The app
/// polls the server, which polls 3DFP, until the answer arrives.
class _Connect extends ConsumerStatefulWidget {
  const _Connect();

  @override
  ConsumerState<_Connect> createState() => _ConnectState();
}

class _ConnectState extends ConsumerState<_Connect> {
  ThreeDfpDeviceCode? _code;
  DateTime? _expires;
  Duration _every = const Duration(seconds: 5);
  Timer? _poll;
  Timer? _tick;
  bool _starting = false;

  /// The code a poll is out for. Per code: one left over from a cancelled
  /// pairing must not silence the next one's.
  ThreeDfpDeviceCode? _asking;
  String? _error;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // The code is approved in the browser: coming back asks at once.
    _lifecycle = AppLifecycleListener(onResume: _ask);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _stopTimers();
    super.dispose();
  }

  void _stopTimers() {
    _poll?.cancel();
    _tick?.cancel();
    _poll = null;
    _tick = null;
  }

  Future<void> _start() async {
    final l10n = AppLocalizations.of(context);
    setState(() {
      _starting = true;
      _error = null;
    });
    try {
      final code = await ref.read(threedfpRepositoryProvider).deviceStart();
      if (!mounted) return;
      setState(() {
        _code = code;
        _expires = clock.now().add(code.expiresIn);
        _every = code.interval < const Duration(seconds: 1)
            ? const Duration(seconds: 1)
            : code.interval;
      });
      _tick = Timer.periodic(const Duration(seconds: 1), (_) => _countDown());
      _later();
    } on AppApiException catch (e) {
      recordActionFailure(e, action: 'threedfp.connect', shown: mounted);
      if (mounted) setState(() => _error = l10n.threedfpStartFailed);
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  void _later() {
    _poll?.cancel();
    _poll = Timer(_every, _ask);
  }

  void _countDown() {
    if (!clock.now().isBefore(_expires!)) {
      _end(AppLocalizations.of(context).threedfpExpired);
    } else {
      setState(() {});
    }
  }

  /// Ends the pairing, saying why when there is something to say.
  void _end([String? error]) {
    _stopTimers();
    setState(() {
      _code = null;
      _error = error;
    });
  }

  Future<void> _ask() async {
    final code = _code;
    if (code == null || identical(_asking, code)) return;
    final l10n = AppLocalizations.of(context);
    // Coming back long after: the code is dead, and asking would only report
    // whatever the server makes of it.
    if (!clock.now().isBefore(_expires!)) return _end(l10n.threedfpExpired);
    _asking = code;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final answer = await ref.read(threedfpRepositoryProvider).devicePoll();
      // Cancelled, or another code started, while this one was out.
      if (!mounted || _code != code) return;
      switch (answer) {
        case ThreeDfpPoll.complete:
          _end();
          messenger.snack(l10n.threedfpConnectedToast);
          ref.invalidate(threedfpStatusProvider);
        case ThreeDfpPoll.denied:
          _end(l10n.threedfpDenied);
        case ThreeDfpPoll.expired:
          _end(l10n.threedfpExpired);
        case ThreeDfpPoll.slowDown:
          _every += const Duration(seconds: 5);
          _later();
        case ThreeDfpPoll.pending:
          _later();
      }
    } on AppApiException catch (e) {
      recordActionFailure(e, action: 'threedfp.poll', shown: mounted);
      if (mounted && _code == code) _end(l10n.threedfpPollFailed);
    } finally {
      if (identical(_asking, code)) _asking = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    final code = _code;
    if (code == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.threedfpDescription, style: t.body),
          const SizedBox(height: DashSpace.xl),
          FilledButton(
            onPressed: _starting ? null : _start,
            child: Text(l10n.threedfpConnect),
          ).tagged('threedfp.connect'),
          if (_error case final error?) ...[
            const SizedBox(height: DashSpace.md),
            InlineNote(error, urgent: true),
          ],
        ],
      );
    }
    final left = _expires!.difference(clock.now()).inSeconds;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.threedfpDeviceInstruction, style: t.body),
        const SizedBox(height: DashSpace.lg),
        Container(
          padding: const EdgeInsets.all(DashSpace.lg),
          decoration: t.cardBox,
          // The page asks the user to check the two codes match, so it is
          // shown whole at any text size.
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: SelectableText(code.userCode, style: t.monoDisplay),
          ),
        ),
        const SizedBox(height: DashSpace.lg),
        FilledButton.icon(
          onPressed: () => openWebLink(context, code.verificationUrl),
          icon: const Icon(Icons.open_in_new),
          label: Text(l10n.threedfpDeviceOpen),
        ).tagged('threedfp.open'),
        const SizedBox(height: DashSpace.md),
        Text(
          l10n.threedfpDeviceWaiting(formatClock(left < 0 ? 0 : left)),
          textAlign: TextAlign.center,
          style: t.label,
        ),
        const SizedBox(height: DashSpace.sm),
        TextButton(
          onPressed: _end,
          child: Text(l10n.cancel),
        ).tagged('threedfp.cancel'),
      ],
    );
  }
}

class _Connected extends ConsumerStatefulWidget {
  const _Connected({required this.status});

  final ThreeDfpStatus status;

  @override
  ConsumerState<_Connected> createState() => _ConnectedState();
}

class _ConnectedState extends ConsumerState<_Connected> {
  bool _busy = false;

  Future<void> _disconnect() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await ref.read(threedfpRepositoryProvider).disconnect();
      if (!mounted) return;
      messenger.snack(l10n.threedfpDisconnected);
      ref.invalidate(threedfpStatusProvider);
    } on AppApiException catch (e) {
      showApiFailure(
        mounted ? messenger : null,
        e,
        l10n,
        action: 'threedfp.disconnect',
        message: l10n.threedfpDisconnectFailed,
      );
      if (mounted) setState(() => _busy = false);
    } catch (_) {
      if (mounted) setState(() => _busy = false);
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    final async = ref.watch(_accountProvider);
    final account = async.value;
    // 3DFP no longer accepts the token and the server has forgotten it.
    ref.listen(_accountProvider, (_, next) {
      if (next.error case final ApiException e when e.statusCode == 409) {
        ref.invalidate(threedfpStatusProvider);
      }
    });
    final email = account?.email ?? widget.status.email;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(DashSpace.lg),
          decoration: t.cardBox,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                email == null
                    ? l10n.threedfpConnected
                    : l10n.threedfpConnectedAs(email),
                style: t.titleSm,
              ),
              if (account?.plan case final plan?) ...[
                const SizedBox(height: DashSpace.sm),
                Text(
                  l10n.threedfpPlan(
                    plan == 'api'
                        ? l10n.threedfpPlanApi
                        : l10n.threedfpPlanFree,
                  ),
                  style: t.label,
                ),
              ],
              if ((account?.quotaRemaining, account?.quotaLimit) case (
                final remaining?,
                final limit?,
              )) ...[
                const SizedBox(height: DashSpace.xs),
                Text(l10n.threedfpQuota(remaining, limit), style: t.label),
              ],
              if (account != null && !account.canSync) ...[
                const SizedBox(height: DashSpace.md),
                Text(l10n.threedfpSyncNeedsApi, style: t.label),
                if (account.upgradeUrl case final url?)
                  TextButton.icon(
                    onPressed: () => openWebLink(context, url),
                    icon: const Icon(Icons.open_in_new),
                    label: Text(l10n.threedfpUpgrade),
                  ).tagged('threedfp.upgrade'),
              ],
              if (async.hasError && account == null) ...[
                const SizedBox(height: DashSpace.md),
                InlineNote(l10n.threedfpAccountFailed, urgent: true),
              ],
            ],
          ),
        ),
        const SizedBox(height: DashSpace.xl),
        OutlinedButton.icon(
          onPressed: _busy ? null : _disconnect,
          icon: const Icon(Icons.logout),
          label: Text(l10n.threedfpDisconnect),
        ).tagged('threedfp.disconnect'),
      ],
    );
  }
}
