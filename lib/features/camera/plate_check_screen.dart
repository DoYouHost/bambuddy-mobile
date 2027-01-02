import 'dart:async';

import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:clock/clock.dart';
import 'package:collection/collection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api_exceptions.dart';
import '../../core/api/endpoints.dart';
import '../../core/format/datetime_format.dart';
import '../../core/models/liveview_camera.dart';
import '../../core/models/plate_check.dart';
import '../../core/models/printer.dart';
import '../../core/printers/printer_traits.dart';
import '../../core/theme/dash_theme.dart';
import '../../data/printers_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/error_messages.dart';
import '../../providers.dart';
import '../dashboard/controls_providers.dart';
import '../dashboard/providers.dart';
import '../dashboard/ws_providers.dart';
import '../wall/wall_camera.dart';
import 'camera_picture.dart';
import 'liveview_bar.dart';
import 'plate_area_screen.dart';
import 'plate_check_light.dart';
import 'plate_check_text.dart';
import 'plate_check_write.dart';

/// The check that the plate is empty when a print starts: its switch, what the
/// server sees on the plate now, and the pictures of it empty that the server
/// compares with.
///
/// As on the web, opening it lights the chamber and asks for a check, and
/// leaving it puts the light back.
class PlateCheckScreen extends ConsumerStatefulWidget {
  const PlateCheckScreen({super.key, required this.printerId});

  final int printerId;

  /// How long the camera needs to adjust once the light is on, as on the web.
  static const lightSettles = Duration(milliseconds: 2500);

  @override
  ConsumerState<PlateCheckScreen> createState() => _PlateCheckScreenState();
}

class _PlateCheckScreenState extends ConsumerState<PlateCheckScreen> {
  PlateCheck? _check;
  PlateReferences? _references;

  /// When [_references] was read: the version of a photo that has none, since
  /// deleting one gives its address to the next.
  String _listRead = '';

  /// Deleting a picture, or taking a sixth, renumbers the others: until the
  /// list is read again a row may point at another picture.
  bool _renumbered = false;

  /// Why the last check has no answer at all.
  AppApiException? _error;
  bool _checking = true;

  /// A write is under way.
  bool _busy = false;

  /// What the switch was last set to, shown until a roster asked for later than
  /// poll `after` is here. Null `after` while it is being saved: no roster yet
  /// counts.
  ({bool on, int? after})? _switched;

  /// Counts the checks asked for: an answer to an older one is dropped, as it is
  /// about another camera or another area.
  int _asked = 0;

  /// The live camera when the last check was asked for, null when none was known.
  LiveviewCamera? _askedFor;

  /// Counts the lists asked for: only the last one's answer has the numbers and
  /// names of now.
  int _listAsked = 0;

  late final _id = widget.printerId;

  LiveviewCamera? get _live =>
      ref.read(printerStatusesProvider)[_id]?.activeCamera;

  /// The server this printer is on: the same number is another printer on
  /// another one.
  late final _server = ref.read(serverProfileProvider);

  bool get _here => mounted && ref.read(serverProfileProvider) == _server;

  late final _light = PlateCheckLight.of((_server, _id));

  /// Outlives the screen, which puts the light out as it goes.
  late final _container = ProviderScope.containerOf(context, listen: false);

  @override
  void initState() {
    super.initState();
    // Also reads the printer, the server and the container while there is a
    // context: the light goes out after it is gone.
    _container;
    _light.enter();
    Future.microtask(_open);
  }

  @override
  void dispose() {
    unawaited(_light.leave(() => _setLight(on: false)));
    super.dispose();
  }

  Future<void> _open() async {
    if (!_here) return;
    final status = ref.read(printerStatusesProvider)[_id];
    final printer = _printer();
    // What was just sent wins: coming straight back, the status still says the
    // light is on while the last visit is putting it out.
    final light =
        ref.read(controlsProvider).pendingFor(_id).light ??
        status?.chamberLight;
    if (printer != null &&
        (light == false || _light.isOurs) &&
        traitsOf(printer, status).hasChamberLight &&
        !ref.read(controlRefusedProvider(ControlPermission.control))) {
      try {
        await _lightUp();
      } finally {
        await _refresh();
      }
      return;
    }
    await _refresh();
  }

  Future<void> _lightUp() async {
    if (await _light.light(() => _setLight(on: true)) && _here) {
      await Future.delayed(PlateCheckScreen.lightSettles);
    }
  }

  /// Whether it was done. Asked when the request goes out, which may be after
  /// the screen is gone, when only putting it out is left to do, and the app is
  /// on another server.
  Future<bool> _setLight({required bool on}) async {
    if (on && !mounted) return false;
    if (_container.read(serverProfileProvider) != _server) return false;
    final controls = _container.read(controlsProvider.notifier);
    return (await controls.setLight(_id, on: on)).isOk;
  }

  Printer? _printer() => ref
      .read(dashboardProvider)
      .printers
      ?.where((p) => p.printer.id == _id)
      .firstOrNull
      ?.printer;

  Future<void> _refresh() async {
    if (!_here) return;
    final asked = ++_asked;
    _askedFor = _live;
    setState(() => _checking = true);
    final printers = ref.read(printersRepositoryProvider);
    // The two answers do not wait for each other's failure: a list that did not
    // come leaves the one on screen, as on the web.
    // `ignore`: awaited below, and else an error before that is reported twice.
    final references = _referencesOf(printers)..ignore();
    final listAsked = _listAsked;
    PlateCheck? check;
    AppApiException? error;
    try {
      check = await printers.checkPlate(_id);
    } on AppApiException catch (e) {
      error = e;
    } finally {
      var list = (read: null as PlateReferences?, asked: listAsked);
      try {
        list = await references;
      } finally {
        if (_here && asked == _asked) {
          setState(() {
            _checking = false;
            _check = check;
            _error = error;
            if (list.asked == _listAsked) {
              _show(list.read ?? (_renumbered ? null : _references));
              _renumbered = false;
            }
          });
          _follow();
        }
      }
    }
  }

  /// Checks again when what is on screen, or on its way, is not of the live
  /// camera: each has its own pictures and area. Once for each camera, or a
  /// status that disagrees with the check would ask for ever.
  void _follow() {
    final live = _live;
    // None asked for yet: [_open] waits for the light and then asks.
    if (live == null || _asked == 0 || live == _askedFor) return;
    // Only the answer says whose it is, and with one camera to check, or an
    // external one that takes its place, it names none and stays.
    final done = _checking ? null : _check;
    final checked = done == null ? _askedFor : done.camera;
    if (checked != null && checked != live) unawaited(_refresh());
  }

  /// The list, null when it did not come, and its number: compared when it is
  /// put on screen, since another may be asked for until then.
  Future<({PlateReferences? read, int asked})> _referencesOf(
    PrintersRepository printers,
  ) async {
    final asked = ++_listAsked;
    PlateReferences? read;
    try {
      read = await printers.fetchPlateReferences(_id);
    } on AppApiException {
      // The caller keeps the list it has.
    }
    return (read: read, asked: asked);
  }

  void _show(PlateReferences? list) {
    if (identical(list, _references)) return;
    _references = list;
    _listRead = '${clock.now().microsecondsSinceEpoch}';
  }

  /// [writePlateCheck] with the screen's buttons held, then a new check when
  /// [recheck] says so.
  Future<bool> _write(
    String logId,
    Future<void> Function(PrintersRepository printers) write, {
    String? Function(AppLocalizations l10n)? done,
    bool Function() recheck = _always,
    bool changesRoster = false,
  }) async {
    setState(() => _busy = true);
    var landed = false;
    try {
      landed = await writePlateCheck(
        context,
        ref,
        logId: logId,
        write: write,
        done: done,
        changesRoster: changesRoster,
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    if (landed && recheck()) {
      _renumbered = true;
      await _refresh();
    }
    return landed;
  }

  static bool _always() => true;
  static bool _never() => false;

  Future<void> _toggle(bool enabled) async {
    final previous = _switched;
    setState(() => _switched = (on: enabled, after: null));
    var saved = false;
    try {
      await _write(
        'plate_check.enabled',
        (printers) async {
          await printers.setPlateCheck(_id, enabled: enabled);
          saved = true;
          if (!mounted) return;
          final asked = ref.read(dashboardProvider.notifier).asked;
          setState(() => _switched = (on: enabled, after: asked));
        },
        recheck: _never,
        changesRoster: true,
      );
    } finally {
      if (mounted && !saved) setState(() => _switched = previous);
    }
  }

  Future<void> _addPhoto() {
    var taken = false;
    return _write(
      'plate_check.add_photo',
      (printers) async => taken = await printers.addPlateReference(_id),
      done: (l10n) =>
          taken ? l10n.plateCheckPhotoSaved : l10n.plateCheckPhotoFailed,
      recheck: () => taken,
    );
  }

  /// [reference] of the list [before] a dialog as it is now: the list may have
  /// been read again meanwhile, and renumbered by somebody else. Null when it is
  /// gone, cannot be told from another, or its number is being read.
  PlateReference? _current(PlateReference reference, PlateReferences? before) {
    if (!_here || _checking) return null;
    return _match(reference, before);
  }

  PlateReference? _match(PlateReference reference, PlateReferences? before) {
    if (identical(_references, before)) return reference;
    // A picture the server lost the notes of has no time to go by.
    if (reference.version.isEmpty) return null;
    final same = _references?.items.where(
      (r) => r.version == reference.version,
    );
    return same?.length == 1 ? same!.single : null;
  }

  /// A confirmed action whose picture cannot be told any more.
  void _sayListChanged() {
    if (!_here) return;
    ScaffoldMessenger.of(context).snack(
      AppLocalizations.of(context).plateCheckListChanged,
      // Not behind the one saying the camera was switched, the usual cause.
      replaceCurrent: true,
    );
  }

  Future<void> _rename(PlateReference reference) async {
    final before = _references;
    final l10n = AppLocalizations.of(context);
    final name = await promptName(
      context,
      id: 'plate_check.name',
      title: l10n.fmRename,
      label: l10n.addPrinterName,
      initial: reference.label,
      allowEmpty: true,
    );
    if (name == null || name == reference.label) return;
    final now = _current(reference, before);
    if (now == null) return _sayListChanged();
    final shown = _references;
    final landed = await _write(
      'plate_check.rename_photo',
      (printers) => printers.renamePlateReference(_id, now.index, name),
      recheck: _never,
    );
    if (!landed || !_here) return;
    // At once and whether or not the list comes. Under another number by now,
    // it may not be the one the server renamed.
    final same = _match(now, shown);
    if (same?.index == now.index) {
      setState(() => _references = _references?.renamed(now.index, name));
    }
    // One asked for before has the old name.
    final list = await _referencesOf(ref.read(printersRepositoryProvider));
    if (_here && list.asked == _listAsked && list.read != null) {
      setState(() => _show(list.read));
    }
  }

  Future<void> _delete(PlateReference reference) async {
    final before = _references;
    final l10n = AppLocalizations.of(context);
    final yes = await confirmDialog(
      context,
      id: 'plate_check.delete_photo_confirm',
      title: l10n.plateCheckDeleteTitle,
      message: l10n.plateCheckDeleteBody,
      confirmLabel: l10n.fmDelete,
      destructive: true,
    );
    if (!yes) return;
    final now = _current(reference, before);
    if (now == null) return _sayListChanged();
    await _write(
      'plate_check.delete_photo',
      (printers) => printers.deletePlateReference(_id, now.index),
    );
  }

  void _editArea() {
    final check = _check;
    // The editor shows the live camera's picture, so not with another's area.
    final live = _live;
    if (check?.camera != null && live != null && live != check?.camera) {
      unawaited(_refresh());
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PlateAreaScreen(
          printerId: _id,
          area: check?.area ?? PlateArea.fallback,
          camera: check?.camera,
          onSaved: _refresh,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    ref.listen(
      printerStatusesProvider.select((m) => m[_id]?.activeCamera),
      (_, _) => _follow(),
    );
    final enabled = ref.watch(
      dashboardProvider.select(
        (d) => d.printers
            ?.where((p) => p.printer.id == _id)
            .firstOrNull
            ?.printer
            .plateDetectionEnabled,
      ),
    );
    final poll = ref.watch(dashboardProvider.select((d) => d.poll));
    final shown = switch (_switched) {
      (:final on, :final after) when after == null || poll <= after => on,
      _ => enabled,
    };
    final items = _references?.items ?? const <PlateReference>[];
    return DashBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: dashAppBar(context, title: l10n.plateCheckTitle),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(DashSpace.lg),
            children: [
              SettingsCard(
                rows: [
                  SettingsSwitchRow(
                    tag: 'plate_check.enabled',
                    title: l10n.plateCheckSwitch,
                    subtitle: l10n.plateCheckSwitchHint,
                    value: shown ?? false,
                    onChanged: _busy || enabled == null ? null : _toggle,
                  ),
                ],
              ),
              const SizedBox(height: DashSpace.lg),
              _card(context),
              ..._photos(context, items),
            ],
          ),
        ),
      ),
    );
  }

  Widget _card(BuildContext context) {
    final t = DashTokens.of(context);
    final check = _check;
    final first = check != null && check.needsCalibration;
    return Container(
      decoration: t.cardBox,
      padding: const EdgeInsets.all(DashSpace.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PlatePictureBox(child: _picture(t)),
          const SizedBox(height: DashSpace.md),
          if (first) ..._firstPhoto(context, check) else ..._result(context),
        ],
      ),
    );
  }

  Widget _picture(DashTokens t) {
    final picture = _check?.picture;
    // No live view before the first answer: starting, it would compete with the
    // check for the printer's camera. Once it runs, the server checks its frame.
    if (_checking && _check == null) {
      return ColoredBox(
        color: t.subCard,
        child: const Center(child: DashSpinner(size: DashIcon.lg)),
      );
    }
    final live = LayoutBuilder(
      builder: (context, box) => WallCamera(
        printerId: _id,
        cacheWidth: (box.maxWidth * MediaQuery.devicePixelRatioOf(context))
            .round(),
      ),
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        if (picture != null)
          Image.memory(
            picture,
            // Whole: the server writes its verdict along the edge.
            fit: BoxFit.contain,
            gaplessPlayback: true,
            excludeFromSemantics: true,
            errorBuilder: (_, _, _) => live,
          )
        else
          live,
        PositionedDirectional(
          top: 0,
          end: DashSpace.md,
          child: LiveviewChip(printerId: _id),
        ),
      ],
    );
  }

  List<Widget> _firstPhoto(BuildContext context, PlateCheck check) {
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final camera = check.camera;
    return [
      // Takes the place of "checking", which a screen reader was told.
      Semantics(
        liveRegion: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.plateCheckFirstTitle, style: t.titleMd),
            const SizedBox(height: DashSpace.xs),
            Text(l10n.plateCheckFirstBody, style: t.label),
            // Only when there are some from the other one: the rows below would
            // read as if the photo were there.
            if (camera != null && (_references?.items.isNotEmpty ?? false)) ...[
              const SizedBox(height: DashSpace.xs),
              Text(
                l10n.plateCheckNoPhotoFrom(liveviewCameraName(l10n, camera)),
                style: t.label,
              ),
            ],
          ],
        ),
      ),
      const SizedBox(height: DashSpace.md),
      FilledButton.icon(
        style: dashPrimaryButtonStyle(t),
        onPressed: _busy || _checking ? null : _addPhoto,
        icon: _busy || _checking
            ? const DashSpinner(size: DashIcon.md)
            : const Icon(Icons.photo_camera_outlined),
        label: Text(l10n.plateCheckTakePhoto),
      ).tagged('plate_check.first_photo'),
    ];
  }

  List<Widget> _result(BuildContext context) {
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final idle = !_busy && !_checking;
    return [
      Semantics(liveRegion: true, child: _verdict(context)),
      const SizedBox(height: DashSpace.md),
      ButtonPair(
        primaryLabel: l10n.plateCheckNow,
        secondaryLabel: l10n.plateCheckEditArea,
        primaryStyle: dashPrimaryButtonStyle(t),
        primary: FilledButton.icon(
          style: dashPrimaryButtonStyle(t),
          onPressed: idle ? _refresh : null,
          icon: const Icon(Icons.refresh),
          label: Text(l10n.plateCheckNow),
        ).tagged('plate_check.check_now'),
        // Without an answer nobody knows which camera's area it would be.
        secondary: OutlinedButton.icon(
          onPressed: idle && _check != null ? _editArea : null,
          icon: const Icon(Icons.crop_free),
          label: Text(l10n.plateCheckEditArea),
        ).tagged('plate_check.edit_area'),
      ),
    ];
  }

  Widget _verdict(BuildContext context) {
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    if (_checking) {
      return _line(
        t,
        const DashSpinner(size: DashIcon.lg),
        l10n.plateCheckRunning,
        t.textPrimary,
      );
    }
    final check = _check;
    final failure = check == null ? _unanswered(l10n) : null;
    final reason =
        failure ??
        switch (check?.failure) {
          final reason? => toBeginningOfSentenceCase(
            plateCheckFailureText(l10n, reason),
          ),
          null => null,
        };
    if (check == null || reason != null) {
      return _line(
        t,
        _icon(Icons.error_outline, t.warningInk),
        l10n.plateCheckNotRun,
        t.warningInk,
        [?reason],
      );
    }
    String percent(double share, int digits) => (NumberFormat.percentPattern(
      l10n.localeName,
    )..maximumFractionDigits = digits).format(share);
    final ink = check.isEmpty ? t.accentGreenInk : t.warningInk;
    return _line(
      t,
      _icon(
        check.isEmpty ? Icons.check_circle_outline : Icons.error_outline,
        ink,
      ),
      check.isEmpty ? l10n.plateCheckEmpty : l10n.plateCheckNotEmpty,
      ink,
      [
        l10n.plateCheckDifference(percent(check.differencePercent / 100, 1)),
        l10n.plateCheckConfidence(percent(check.confidence, 0)),
      ],
    );
  }

  /// A 503 is the server saying it has no image analysis; the bare code would
  /// read as a server that is down.
  String? _unanswered(AppLocalizations l10n) => switch (_error) {
    ApiException(statusCode: 503) => toBeginningOfSentenceCase(
      l10n.plateCheckNoAnalysis,
    ),
    final error? => error.localized(l10n),
    null => null,
  };

  Widget _icon(IconData icon, Color ink) =>
      Icon(icon, color: ink, size: DashIcon.lg, applyTextScaling: true);

  Widget _line(
    DashTokens t,
    Widget leading,
    String title,
    Color ink, [
    List<String> details = const [],
  ]) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      leading,
      const SizedBox(width: DashSpace.md),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: t.titleMd.copyWith(color: ink)),
            if (details.isNotEmpty) ...[
              const SizedBox(height: DashSpace.xs),
              Wrap(
                spacing: DashSpace.lg,
                runSpacing: DashSpace.xs,
                children: [
                  for (final detail in details) Text(detail, style: t.label),
                ],
              ),
            ],
          ],
        ),
      ),
    ],
  );

  List<Widget> _photos(BuildContext context, List<PlateReference> items) {
    final l10n = AppLocalizations.of(context);
    final camera = _check?.camera;
    bool ofLive(PlateReference r) =>
        camera == null || (r.camera ?? LiveviewCamera.chamber) == camera;
    return [
      if (items.isNotEmpty) ...[
        const SizedBox(height: DashSpace.xl),
        SettingsSectionHeader(
          l10n.plateCheckPhotos(items.length, _references!.max),
        ),
        SettingsCard(
          rows: [
            // The live camera's first: the check compares with those only.
            for (final photo in [
              ...items.where(ofLive),
              ...items.whereNot(ofLive),
            ])
              _PhotoRow(
                printerId: _id,
                photo: photo,
                version: photo.version.isEmpty ? _listRead : photo.version,
                camera: camera == null
                    ? null
                    : photo.camera ?? LiveviewCamera.chamber,
                onRename: _busy || _checking ? null : () => _rename(photo),
                onDelete: _busy || _checking ? null : () => _delete(photo),
              ),
          ],
        ),
      ],
      // The first photo of this camera has its own button above. Not tied to the
      // rows: a list that did not come still leaves a photo to add.
      if (!(_check?.needsCalibration ?? true)) ...[
        const SizedBox(height: DashSpace.md),
        OutlinedButton.icon(
          onPressed: _busy || _checking ? null : _addPhoto,
          icon: _busy
              ? const DashSpinner(size: DashIcon.md)
              : const Icon(Icons.add_a_photo_outlined),
          label: Text(l10n.plateCheckAddPhoto),
        ).tagged('plate_check.add_photo'),
      ],
    ];
  }
}

enum _PhotoAction { rename, delete }

class _PhotoRow extends StatelessWidget {
  const _PhotoRow({
    required this.printerId,
    required this.photo,
    required this.version,
    required this.camera,
    required this.onRename,
    required this.onDelete,
  });

  final int printerId;
  final PlateReference photo;
  final String version;

  /// Named on a printer with two cameras only.
  final LiveviewCamera? camera;
  final VoidCallback? onRename;
  final VoidCallback? onDelete;

  static const _thumb = Size(96, 54);

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final named = photo.label.isNotEmpty;
    final name = named ? photo.label : l10n.plateCheckUnnamed;
    final facts = [
      if (camera case final camera?) liveviewCameraName(l10n, camera),
      if (photo.takenOn case final day?) DateTimeFormats.of(context).date(day),
    ].join(' · ');
    return Padding(
      padding: const EdgeInsets.all(DashSpace.sm),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(DashRadius.sm),
            child: SizedBox.fromSize(
              size: _thumb,
              child: CameraPicture(
                route: Endpoints.plateReferenceThumbnail(
                  printerId,
                  photo.index,
                ),
                version: version,
                cacheWidth:
                    (_thumb.width * MediaQuery.devicePixelRatioOf(context))
                        .round(),
                fallback: ColoredBox(
                  color: t.subCard,
                  child: Icon(Icons.image_outlined, color: t.textTertiary),
                ),
              ),
            ),
          ),
          const SizedBox(width: DashSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: named
                      ? t.titleSm
                      : t.titleSm.copyWith(color: t.textSecondary),
                ),
                if (facts.isNotEmpty) Text(facts, style: t.label),
              ],
            ),
          ),
          PopupMenuButton<_PhotoAction>(
            enabled: onRename != null,
            // Which photo's, for a reader that lands on the button alone.
            tooltip: [
              l10n.controllerPrintMore,
              name,
              if (facts.isNotEmpty) facts,
            ].join(', '),
            icon: Icon(Icons.more_vert, color: t.textSecondary),
            onSelected: (action) => switch (action) {
              _PhotoAction.rename => onRename?.call(),
              _PhotoAction.delete => onDelete?.call(),
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: _PhotoAction.rename,
                child: logTag('plate_check.rename_photo', Text(l10n.fmRename)),
              ),
              PopupMenuItem(
                value: _PhotoAction.delete,
                child: logTag('plate_check.delete_photo', Text(l10n.fmDelete)),
              ),
            ],
          ).tagged('plate_check.photo_menu'),
        ],
      ),
    );
  }
}
