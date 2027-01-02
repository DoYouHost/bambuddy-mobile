import 'package:collection/collection.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:clock/clock.dart';

import 'package:flutter/foundation.dart' show visibleForTesting;

import 'package:app_util/app_util.dart';
import 'package:dio/dio.dart' show FormData;

import '../ams/external_slot_link.dart';
import '../ams/filament_naming.dart';
import '../ams/slot_addressing.dart';
import '../models/external_slot.dart' show externalSlotNameMax;
import '../models/json_utils.dart';
import '../models/printer_file.dart' show isPrintablePrinterFile;
import '../models/printer.dart';
import '../models/printer_provider_options.dart';
import '../models/queue_item.dart' show queueLabelMatches, queueLabelMaxLength;
import '../printers/gcode_compat.dart';
import '../printers/model_registry.dart';
import '../models/pipeline_run.dart';
import '../models/print_run.dart';
import '../models/queue_item.dart'
    show kModelGateWaitReason, kPreviousFailureGate;
import '../api/capabilities/server_flavor.dart';
import '../models/server_label_printer.dart';
import '../models/label_template.dart';
import '../models/air_purifier.dart';
import '../models/panda_breath.dart';
import '../models/spool_label.dart';
import '../app_context.dart';
import 'demo_drying.dart';
import 'demo_openapi.dart';
import 'demo_result.dart';
import 'demo_label_templates.dart';
import 'demo_labels.dart';
import 'demo_finance.dart';
import 'demo_groups.dart';
import 'demo_manyfold.dart';
import 'demo_nfc.dart';

/// In-process fake bambuddy server for demo mode (see [DemoConfig]).
///
/// Serves a fabricated dataset shaped like the real `/api/v1` contract
/// (reference: bambuddy backend schemas + `test/fixtures/`). State is mutable —
/// control actions (pause, plug toggle, spool CRUD, maintenance perform, …)
/// modify it so the app feels alive. The printing simulation is time-based
/// (progress derives from the wall clock), so it advances without timers and
/// stays consistent across REST, WS frames and the background isolate.
///
/// One instance per process (UI isolate and FGS isolate each get their own —
/// both compute the same time-based print state, so they stay in sync).
class DemoBackend {
  /// Sample data is seeded on first use: a test that fixes the date has to
  /// make its requests under that clock, not only the construction.
  DemoBackend._() {
    // Start mid-print so the dashboard is immediately interesting.
    _printAnchor = _nowSec() - (_printCycleSec * 0.42).round();
  }

  static DemoBackend instance = DemoBackend._();

  /// The server the demo plays, set by the client that is talking to it before
  /// each request (`DemoUploadAdapter`, from the address of the profile). A
  /// Printbuddy answers with its own
  /// identity and its own document, and its printer rows carry none of what a
  /// Bambuddy added, so the app hides what the fork lacks as it does for the real
  /// one.
  ServerFlavor flavor = ServerFlavor.bambuddy;

  /// Runs [read] as [flavor] and puts the backend's own back after it, so a
  /// caller with no flavor of its own never inherits the last client's.
  T asFlavor<T>(ServerFlavor? flavor, T Function() read) {
    final previous = this.flavor;
    if (flavor != null) this.flavor = flavor;
    try {
      return read();
    } finally {
      this.flavor = previous;
    }
  }

  /// What a Printbuddy's printer row does not carry: the keys whose presence
  /// tells the app a Bambuddy feature is there.
  static const _bambuddyOnlyRowKeys = {
    'wear_cost_per_hour',
    'abrasive_wear_cost_per_hour',
    'dispatch_priority',
    'require_plate_clear',
    'plate_capacity',
    'plates_remaining',
    'plate_changer_show_count',
    'wled_config',
    'detection_camera',
    'detection_camera_at_print_start',
    'plate_detection_roi_birdseye',
  };

  /// Keys a Printbuddy's answers do not carry, by the first segment of the route:
  /// each is a key a repository reads to learn a Bambuddy feature is there, and an
  /// observed key outranks what the document declares, so one left in would turn
  /// the feature back on in a demo that plays the fork.
  static const _bambuddyOnlyKeys = <String, Set<String>>{
    'queue': {'clears_plate', 'label', 'extra_target_models'},
    'library': {'clears_plate'},
    'archives': {'clears_plate'},
    'projects': {'queued_count'},
    'groups': {'restrict_filaments'},
    'maintenance': {'count_since_maintenance', 'count_until_due'},
    'slicer': {'rack'},
    'printers': {..._bambuddyOnlyRowKeys, 'cameras', 'active_camera'},
    // Billing and the server's own label printer are Bambuddy's: a fork's settings
    // carry neither flag, so the app reads both as off.
    'settings': {
      'billing_enabled',
      'label_printer_configured',
      'label_printer_type',
      'label_printer_host',
      'label_printer_model',
      'label_printer_tape',
    },
  };

  /// Route families a Printbuddy does not have at all (docs/20-printbuddy-support.md
  /// §3.1): announcements and the 3D Filament Profiles stand-in. A client that
  /// asks is told 404, which is what hides them.
  static const _bambuddyOnlyRoutes = {'announcements', 'threedfp'};

  DemoResult _asPrintbuddy(List<String> segments, DemoResult result) {
    if (segments.isNotEmpty && _bambuddyOnlyRoutes.contains(segments.first)) {
      return demoNotFound();
    }
    final keys = segments.isEmpty ? null : _bambuddyOnlyKeys[segments.first];
    final body = result.body;
    if (keys == null || (body is! Map && body is! List)) return result;
    return (status: result.status, body: _withoutKeys(body, keys));
  }

  static Object? _withoutKeys(Object? body, Set<String> keys) => switch (body) {
    final Map<dynamic, dynamic> map => {
      for (final e in map.entries)
        if (!keys.contains(e.key)) e.key: _withoutKeys(e.value, keys),
    },
    final List<dynamic> list => [for (final v in list) _withoutKeys(v, keys)],
    _ => body,
  };

  Map<String, dynamic> _asServed(Map<String, dynamic> row) =>
      flavor == ServerFlavor.printbuddy
      ? ({...row}..removeWhere((key, _) => _bambuddyOnlyRowKeys.contains(key)))
      : row;

  /// A demo in its opening state, for the guided tour: everything a tour step
  /// does to it is dropped with it instead of showing up in the demo mode the
  /// user may be signed into.
  DemoBackend.fresh() : this._();

  // --- Print simulation (printer 1) ---

  /// Simulated job duration; the job loops forever.
  static const _printCycleSec = 5400; // 90 min
  static const _totalLayers = 264;

  /// Layers the demo print has a slicer pause on (an insert to drop in), so the
  /// card's next-pause marker has something to show.
  static const _demoPauseLayers = [96, 192];
  static const _demoWearCostPerHour = 0.25;

  /// What every printer row carries since the plate changer and the per-printer
  /// plate-clear policy (#3575, #2860): the keys are always there, null when
  /// unset, and their presence is what the editor reads as "this server knows
  /// them".
  static const _demoPlateFields = <String, Object?>{
    'require_plate_clear': null,
    'plate_capacity': null,
    'plates_remaining': null,
    'plate_changer_show_count': true,
    'plate_detection_enabled': false,
    'plate_detection_roi': null,
    'plate_detection_roi_birdseye': null,
  };

  /// The wear rates every Bambu row carries once the server knows them: null
  /// when unset, and the key's presence is what the editor reads as "this
  /// server knows it". Printer 1 sets its own.
  static const _demoWearFields = <String, Object?>{
    'wear_cost_per_hour': null,
    'abrasive_wear_cost_per_hour': null,
  };

  /// How many machines the demo runs a print on at once, from app settings.
  ///
  /// Two by default, the X1C and the dual-nozzle H2D, so the screens of a
  /// two-nozzle machine have a job to show. Printer 1 carries the demo's own
  /// print, which is what the queue, the archive and the finished-print alert
  /// assume; the others are for looking at what several printing machines do to
  /// a screen — the dashboard summary, the ongoing notification — not for making
  /// the rest of the demo consistent with them.
  static int printingPrinters = defaultPrintingPrinters;

  /// What the setting starts at, and what a test restores.
  static const defaultPrintingPrinters = 2;

  /// The order machines are taken in. Printer 3 is the offline fixture and is
  /// never one of them: something has to stay unreachable, or the offline card
  /// and its grace window have nothing to show.
  ///
  /// The Voron and the Ender come last: a Klipper and an OctoPrint print as the
  /// stand-ins report them (no layers, no time left), which is a card the Bambu
  /// ones never show.
  static const _printOrder = [1, 6, 2, 5, 4, 9, 10];

  /// The most the setting can ask for.
  static final int maxPrintingPrinters = _printOrder.length;

  /// [maxPrintingPrinters] of the demo at [baseUrl]: a Bambuddy has none of the
  /// machines at the end of the order.
  int maxPrintingFor(String baseUrl) => asFlavor(
    DemoConfig.isPrintbuddyDemoUrl(baseUrl)
        ? ServerFlavor.printbuddy
        : ServerFlavor.bambuddy,
    () {
      final known = printerIds.toSet();
      return _printOrder.where(known.contains).length;
    },
  );

  bool _printsNow(int id) {
    final at = _printOrder.indexOf(id);
    return at >= 0 && at < printingPrinters;
  }

  late int _printAnchor;
  bool _paused = false;
  int _pausedElapsed = 0;

  /// After "stop", printer 1 idles until this epoch second, then a new
  /// simulated job starts automatically.
  int _stoppedUntil = 0;

  static int _nowSec() => clock.now().millisecondsSinceEpoch ~/ 1000;

  int get _elapsedSec {
    if (_paused) return _pausedElapsed;
    return (_nowSec() - _printAnchor) % _printCycleSec;
  }

  bool get _stopped => _nowSec() < _stoppedUntil;

  void _pausePrint() {
    if (_paused || _stopped) return;
    _pausedElapsed = _elapsedSec;
    _paused = true;
  }

  void _resumePrint() {
    if (!_paused) return;
    _printAnchor = _nowSec() - _pausedElapsed;
    _paused = false;
  }

  void _stopPrint() {
    _paused = false;
    _stoppedUntil = _nowSec() + 90;
    _printAnchor = _stoppedUntil;
    _skippedObjects.clear();
  }

  /// Printable objects for the skip-objects screen. Only the X1 (id 1) is
  /// mid-print in demo; an idle/stopped printer has nothing to skip.
  Map<String, dynamic> _printObjectsResponse(int pid) {
    if (pid != 1 || _stopped) {
      return const {
        'objects': <Object>[],
        'total': 0,
        'skipped_count': 0,
        'is_printing': false,
        'bbox_all': null,
      };
    }
    final objects = [
      for (final o in _x1Objects)
        {...o, 'skipped': _skippedObjects.contains(o['id'])},
    ];
    return {
      'objects': objects,
      'total': objects.length,
      'skipped_count': _skippedObjects.length,
      'is_printing': true,
      'bbox_all': _x1BboxAll,
    };
  }

  /// Marks the requested ids skipped (X1 only, while printing). Body is a bare
  /// JSON array of identify_ids — [rawBody], not the coerced map.
  DemoResult _skipObjects(int pid, Object? rawBody) {
    if (pid != 1 || _stopped) {
      return demoRefuse(400, 'Printer not printing');
    }
    final ids = rawBody is List
        ? rawBody.map((e) => e is int ? e : int.tryParse('$e')).nonNulls
        : const <int>[];
    final valid = ids
        .where((e) => _x1Objects.any((o) => o['id'] == e))
        .toList();
    _skippedObjects.addAll(valid);
    return demoOk({'success': true, 'skipped_objects': valid});
  }

  // --- Mutable device state ---

  final Map<int, bool> _chamberLight = {1: true, 2: false};
  final Map<int, int> _speedLevel = {1: 2, 2: 2};
  // Optimistic temperature/airduct overrides set via control endpoints; when
  // present they win over the status generator's defaults so demo reflects them.
  final Map<int, double> _nozzleTarget = {};
  final Map<int, double> _bedTarget = {};
  final Map<int, int> _airductMode = {};
  // The E1 Air Purifier of the P3C (#4064).
  AirPurifierMode _purifierMode = AirPurifierMode.auto;
  // Fan overrides for the primary demo printer, keyed by fan id.
  final Map<String, int> _fanSpeeds = {};
  // AMS drying: the length of the cycle in minutes, keyed by ams id; what is left
  // of it is [_dryLeft].
  final Map<int, int> _dryTime = {};

  /// When each running cycle started, by AMS id: the minutes left count down
  /// from it, so the time and the bar move as they do on a printer.
  final Map<int, DateTime> _dryStarted = {};

  /// The names and links of each printer's external inputs (#3874), by global
  /// tray id. The dual-nozzle H2D starts with a feeder on the left and a dryer on
  /// the right, so a card with names has something to show.
  final Map<int, Map<int, ({String? name, String? link})>> _externalSlots = {
    6: {
      254: (name: 'Feeder', link: 'http://feeder.local/'),
      255: (name: 'Dryer', link: 'http://192.168.1.40:8080/'),
    },
  };

  /// Minutes of drying left in the cycle on AMS [amsId], 0 once it has run its
  /// length. Only reads: a status asks it more than once, and an answer that ended
  /// the cycle halfway through would give one payload two states. An elapsed time
  /// below zero (the clock stepped back) is none.
  int _dryLeft(int amsId) {
    final total = _dryTime[amsId] ?? 0;
    final started = _dryStarted[amsId];
    if (total <= 0 || started == null) return total;
    final elapsed = math.max(0, clock.now().difference(started).inMinutes);
    return math.max(0, total - elapsed);
  }

  /// What the running cycle was started with, by AMS id: the printer does not
  /// echo it, so the server keeps it (`dry_target_temp`, `dry_filament`,
  /// `dry_duration_hours`).
  final Map<int, ({int temp, int hours, String filament})> _dryCycle = {};
  // Runs the demo "scheduler" is holding. Nothing dispatches them — the demo
  // has no clock the printer answers to — so a row stays pending until it is
  // cancelled, which is exactly the state the card's banner is there to show.
  final List<Map<String, dynamic>> _scheduledDryings = [];
  int _nextScheduledDryingId = 1;
  final Map<int, bool> _plugOn = {1: true, 2: false, 3: true};
  // The P1S's Panda Breath (#1466), the one heater in the fleet.
  bool _pandaOn = true;
  String _pandaMode = 'auto mode';
  int _pandaTarget = 45;
  // What the slot-configuration sheet wrote, keyed `printer:ams:tray`. Applied
  // over the generated status so a demo write shows on the card, the way the
  // printer's own push would.
  final Map<String, Map<String, dynamic>> _slotConfig = {};
  // Which preset each slot was given, keyed the same way — the mapping the real
  // server keeps so a configured slot can be named, not just shown. The X1C's
  // white PETG slot was configured as Generic PETG while a Bambu PETG HF spool
  // sits in it, so the card shows a preset name with the spool under it.
  final Map<String, Map<String, dynamic>> _slotPreset = {
    '1:0:2': {
      'ams_id': 0,
      'tray_id': 2,
      'preset_id': 'GFSG99',
      'preset_name': 'Generic PETG',
      'preset_source': 'cloud',
      'tray_info_idx': 'GFG02',
    },
  };

  // Saved pipelines and the runs they dispatched. Mutable because the whole
  // point of the screens is authoring: targeting one, running it, cancelling
  // and retrying. Seeded lazily so the fixtures below can be built once the
  // instance exists.
  List<Map<String, dynamic>>? _pipelinesStore;
  List<Map<String, dynamic>>? _pipelineRunsStore;
  int _nextPipelineId = 3;
  int _nextPipelineRunId = 100;
  int _nextPipelineJobId = 500;

  /// identify_ids skipped during the current X1 demo print. Reset on stop so a
  /// fresh cycle shows every object again.
  final Set<int> _skippedObjects = {};

  /// Printable objects on the X1's current plate ("Bag dispenser"), laid
  /// out 2×2 with plate coordinates (mm) inside [_x1BboxAll] so their markers
  /// land on the right spots in the skip-objects overlay. `width`/`height` are
  /// demo-only illustrative footprints (the real server sends none, see
  /// [PrintableObject]) — the cups tall and narrow, the lids wide and low —
  /// so the preview reads as actual parts instead of identical badges.
  static const _x1Objects = [
    {
      'id': 421,
      'name': 'Cup_left.stl',
      'x': 104.0,
      'y': 104.0,
      'width': 26.0,
      'height': 34.0,
    },
    {
      'id': 512,
      'name': 'Cup_right.stl',
      'x': 152.0,
      'y': 104.0,
      'width': 26.0,
      'height': 34.0,
    },
    {
      'id': 683,
      'name': 'Lid_front.stl',
      'x': 104.0,
      'y': 152.0,
      'width': 34.0,
      'height': 20.0,
    },
    {
      'id': 705,
      'name': 'Lid_back.stl',
      'x': 152.0,
      'y': 152.0,
      'width': 34.0,
      'height': 20.0,
    },
  ];
  static const _x1BboxAll = [88.0, 88.0, 168.0, 168.0];

  // --- Routing ---

  /// Handles one request. [body] is the raw Dio request payload
  /// (already JSON-decoded map/list, or null).
  /// The picture of a print each machine is running, for its cover.
  static const _jobPictures = {
    1: 'bag-dispenser',
    2: 'mop-station',
    4: 'rack-plate-17',
    5: 'rack-plate-22',
  };

  /// What each idle machine's camera shows: the plate as the last print left
  /// it. Printer 3 is the offline one.
  static const _cameraPictures = {
    1: 'photos/bag-dispenser',
    2: 'photos/mop-station',
    4: 'photos/rack-plate-17',
    5: 'photos/rack-plate-21',
    6: 'photos/controller-lid',
    // The Voron has a webcam set up; the OctoPrint and the U1 have none, which
    // is what the camera button then says.
    9: 'photos/mop-station',
  };

  /// Six seconds of the maintainer's chamber camera recording this very job,
  /// shown in a loop while printer 1 prints it.
  static final _printingFrames = [
    for (var i = 0; i < 12; i++)
      'camera/bag-dispenser-${i.toString().padLeft(2, '0')}',
  ];

  /// The camera's frames for [printerId], in order: a loop while printer 1
  /// prints, one still otherwise, none for a printer that has no camera
  /// picture. Keys as [pictureFor] gives them.
  List<String> cameraFrames(int printerId) {
    if (printerId == 1 && statusData(1)['cover_url'] != null) {
      return _printingFrames;
    }
    final still =
        printerId == _twoCameraPrinterId && _activeCamera == 'birdseye'
        // Another plate than the chamber camera's: the demo has no top view, and
        // a switch has to be seen.
        ? 'photos/samla-clips'
        : _cameraPictures[printerId];
    return still == null ? const [] : [still];
  }

  /// The picture a media route of the demo serves, as `thumbs/<key>` or
  /// `photos/<key>` under `assets/demo/`; null wherever the real server would
  /// have nothing to send. The demo's HTTP adapter cannot answer these: the
  /// app loads images outside Dio, so the screens ask here instead.
  String? pictureFor(String route) {
    final seg = Uri.parse(route).pathSegments;
    if (seg.length < 3 || seg[0] != 'api' || seg[1] != 'v1') return null;
    final s = seg.sublist(2);
    final id = s.length > 1 ? int.tryParse(s[1]) : null;
    String? thumb(Object? path) => path is String
        ? 'thumbs/${path.split('/').last.split('.').first}'
        : null;
    Map<String, dynamic>? byId(List<Map<String, dynamic>> rows, int? rowId) =>
        rowById(rows, rowId);
    return switch (s) {
      ['archives', _, 'thumbnail'] => thumb(
        byId(_archives, id)?['thumbnail_path'],
      ),
      ['archives', _, 'photos', final file]
          when (byId(_archives, id)?['photos'] as List?)?.contains(file) ??
              false =>
        'photos/${file.split('.').first}',
      ['print-log', _, 'thumbnail'] => thumb(
        byId(_printLog, id)?['thumbnail_path'],
      ),
      ['library', 'files', final fileId, 'thumbnail'] => thumb(
        byId(_libraryFiles, int.tryParse(fileId))?['thumbnail_path'],
      ),
      ['projects', _, 'cover-image'] => thumb(
        byId(_projects, id) == null
            ? null
            : _projectListJson(byId(_projects, id)!)['cover_image_filename'],
      ),
      ['printers', _, 'cover'] when statusData(id ?? 0)['cover_url'] != null =>
        _jobPictures[id] == null ? null : 'thumbs/${_jobPictures[id]}',
      ['printers', _, 'camera', 'snapshot' || 'stream'] ||
      [
        'printers',
        _,
        'camera',
        'plate-detection',
        'references',
        _,
        'thumbnail',
      ] => cameraFrames(id ?? 0).firstOrNull,
      _ => null,
    };
  }

  DemoResult handle(String method, Uri uri, Object? requestBody) {
    var path = uri.path;
    // Asked because the demo has an A1 mini; answering like a post-#1334 server
    // (and a Printbuddy in its own words) keeps its Z jog on the direct sign.
    if (path == '/openapi.json') {
      const bedJog = {
        '/api/v1/printers/{printer_id}/bed-jog': {
          'post': {'summary': 'Bed Jog'},
        },
      };
      if (flavor == ServerFlavor.printbuddy) {
        final document = demoPrintbuddyDocument();
        return demoOk({
          ...document,
          'paths': {
            ...document['paths']! as Map<String, Object?>,
            // A fork's route says in its own words that no sign is translated;
            // that sentence is all the app takes for a Z jog it may offer there.
            '/api/v1/printers/{printer_id}/bed-jog': {
              'post': {
                'summary': 'Bed Jog',
                'description':
                    'Z moves as sent: no per-model sign translation exists.',
              },
            },
          },
        });
      }
      return demoOk(const {'paths': bedJog});
    }
    const prefix = '/api/v1';
    if (!path.startsWith(prefix)) return demoNotFound();
    path = path.substring(prefix.length);
    final seg = path.split('/').where((s) => s.isNotEmpty).toList();
    final q = uri.queryParameters;
    final body = requestBody is Map<String, dynamic>
        ? requestBody
        : const <String, dynamic>{};

    try {
      final result =
          _route(method, seg, q, body, requestBody) ?? _fallback(method);
      return flavor == ServerFlavor.printbuddy
          ? _asPrintbuddy(seg, result)
          : result;
    } on Object {
      return demoRefuse(500, 'demo backend error');
    }
  }

  DemoResult _file(Uint8List bytes, String contentType) =>
      (status: 200, body: DemoFile(bytes, contentType));
  DemoResult _fallback(String method) =>
      method == 'GET' ? demoNotFound() : demoOk(const <String, dynamic>{});

  DemoResult? _route(
    String m,
    List<String> s,
    Map<String, String> q,
    Map<String, dynamic> body,
    Object? rawBody,
  ) {
    int? id(int i) => i < s.length ? int.tryParse(s[i]) : null;
    bool at(int i, String name) => i < s.length && s[i] == name;

    if (s.isEmpty) return demoNotFound();
    switch (s[0]) {
      case 'auth':
        if (at(1, 'status')) {
          return demoOk({'auth_enabled': true, 'requires_setup': false});
        }
        if (at(1, 'login') && m == 'POST') return _login(body);
        if (at(1, 'ws-token') || at(1, 'me')) {
          return at(1, 'me')
              ? demoOk(_demoUser)
              : demoOk({'token': 'demo-ws-token'});
        }
        // Served because this backend reports 1.2.6b1: a demo that 404'd here
        // would exercise the pre-#3025 camera-token fallback instead of the
        // path a current server takes.
        if (at(1, 'media-token')) return demoOk({'token': 'demo-media-token'});
        return demoNotFound();

      case 'updates':
        // The version has to match what this backend actually serves, or a
        // gated control appears over data that is not there — and the queue
        // form would offer two states over three-state calibrations.
        //
        // 1.4.2 is the newest row of the gate table (extra target models);
        // the beta suffix because that is where the contract really lives
        // today. Every older row is below it, so no gate hides a demo feature —
        // the users listing is the one thing decided by probing instead.
        if (at(1, 'version')) {
          if (flavor == ServerFlavor.printbuddy) {
            return demoOk(const {
              'version': '0.2.5.7b1',
              'display_version': '0.2.5.7b1 (demo)',
              'repo': 'vmhomelab/Printbuddy',
            });
          }
          return demoOk(const {
            'version': '1.4.2b1',
            'repo': 'maziggy/bambuddy',
          });
        }
        return demoNotFound();

      case 'printers':
        if (s.length == 1) {
          return m == 'POST'
              ? _createPrinter(body)
              : demoOk([for (final row in _printers) _asServed(row)]);
        }
        if (at(1, 'camera')) return demoOk({'token': 'demo-camera-token'});
        if (at(1, 'available-filaments')) return demoOk(_availableFilaments());
        if (at(1, 'inventory-filaments')) return demoOk(_inventoryFilaments());
        final pid = id(1);
        if (pid == null) return demoNotFound();
        final row = rowById(_printers, pid);
        if (row == null) return demoNotFound();
        if (s.length == 2) {
          final p = row;
          // The access code is write-only on the real server too.
          if (m == 'PATCH') return _patchPrinter(p, body);
          return demoOk(_asServed(p));
        }
        if (at(2, 'status')) return demoOk(statusJson(pid));
        if (at(2, 'ams') && at(4, 'drying-plan')) {
          return _dryingPlan(pid, int.tryParse(s[3]), q);
        }
        if (at(2, 'external-slots')) {
          return _externalSlotsRoute(pid, m, s, body);
        }
        // The demo's user holds camera:view, so the app never asks; kept for the
        // route table to be whole.
        if (at(2, 'camera') && at(3, 'access')) {
          return demoOk(const {'allowed': true});
        }
        if (at(2, 'camera') &&
            (at(3, 'check-plate') || at(3, 'plate-detection'))) {
          return _plateDetection(row, m, s.skip(3).toList(), q);
        }
        if (at(2, 'camera') && at(3, 'liveview') && m == 'POST') {
          return _switchLiveview(row, q['camera']);
        }
        if (at(2, 'print')) {
          if (at(3, 'objects')) return demoOk(_printObjectsResponse(pid));
          if (at(3, 'skip-objects')) return _skipObjects(pid, rawBody);
          if (pid == 1) {
            if (at(3, 'pause')) _pausePrint();
            if (at(3, 'resume')) _resumePrint();
            if (at(3, 'stop')) _stopPrint();
          }
          return demoOk(const {'ok': true});
        }
        if (at(2, 'cover')) {
          // No rendered images in demo; the skip screen falls back gracefully.
          return demoNotFound();
        }
        if (at(2, 'chamber-light')) {
          _chamberLight[pid] = q['on'] == 'true';
          return demoOk(const {'ok': true});
        }
        if (at(2, 'print-speed')) {
          _speedLevel[pid] = intQuery(q, 'mode', 2);
          return demoOk(const {'ok': true});
        }
        if (at(2, 'temperature') && s.length >= 4) {
          final target = double.tryParse(q['target'] ?? '') ?? 0;
          switch (s[3]) {
            case 'nozzle':
              _nozzleTarget[pid] = target;
              return demoOk(const {'ok': true});
            case 'bed':
              _bedTarget[pid] = target;
              return demoOk(const {'ok': true});
            case 'chamber':
              return demoOk(const {'ok': true});
          }
        }
        if (at(2, 'panda-breath')) return _pandaBreathCommand(pid, body);
        if (at(2, 'air-purifier')) return _airPurifierCommand(pid, q['mode']);
        if (at(2, 'airduct-mode')) {
          _airductMode[pid] = q['mode'] == 'heating' ? 1 : 0;
          return demoOk(const {'ok': true});
        }
        if (at(2, 'fan-speed')) {
          final fan = q['fan'] ?? '';
          final sp = int.tryParse(q['speed'] ?? '');
          if (sp != null && const ['part', 'aux', 'chamber'].contains(fan)) {
            _fanSpeeds[fan] = sp;
            return demoOk(const {'ok': true});
          }
        }
        if (at(2, 'drying') && s.length >= 4) {
          final amsId = intQuery(q, 'ams_id', 0);
          if (s[3] == 'start') {
            _dryTime[amsId] = intQuery(q, 'duration', 4) * 60;
            _dryStarted[amsId] = clock.now();
            _dryCycle[amsId] = (
              temp: intQuery(q, 'temp', 55),
              hours: intQuery(q, 'duration', 4),
              filament: q['filament'] ?? '',
            );
            return demoOk(const {'status': 'drying_started'});
          }
          if (s[3] == 'stop') {
            _dryTime[amsId] = 0;
            _dryStarted.remove(amsId);
            _dryCycle.remove(amsId);
            return demoOk(const {'status': 'drying_stopped'});
          }
        }
        // Movement jogs + homing are momentary — no persistent demo state.
        if (at(2, 'bed-jog') ||
            at(2, 'xy-jog') ||
            at(2, 'extruder-jog') ||
            at(2, 'home-axes')) {
          return demoOk(const {'success': true});
        }
        if (at(2, 'clear-plate')) {
          _plateAwaiting.remove(pid);
          return demoOk(const {'ok': true});
        }
        if (at(2, 'refill-plates') && m == 'POST') {
          final p = rowById(_printers, pid);
          if (p == null) return demoNotFound();
          if (p['plate_capacity'] == null) {
            return demoRefuse(
              400,
              'This printer has no plate changer capacity set',
            );
          }
          p['plates_remaining'] = p['plate_capacity'];
          return demoOk(p);
        }
        if (at(2, 'wled') && s.length == 4 && m == 'POST') {
          return switch (s[3]) {
            'presets' => demoOk(_wledPresets),
            'test-connection' => demoOk(const {
              'name': 'Workshop strip',
              'version': '0.15.1',
            }),
            'test-preset' => demoOk(const {'success': true}),
            _ => demoNotFound(),
          };
        }
        if (at(2, 'files')) {
          if (s.length == 3 && m == 'GET') {
            return demoOk(_printerFiles(q['path'] ?? '/', pid));
          }
          // Downloading is the one printer-file action with something to hand
          // back, so demo mode serves it rather than falling through: without
          // this a tap answered 404 for a single file and, because the fallback
          // says yes to a POST, handed the ZIP button two bytes of JSON.
          if (s.length == 4 && at(3, 'download') && m == 'GET') {
            final path = q['path'] ?? '';
            if (path.isEmpty) return demoNotFound();
            return _file(_printerFileBytes(path, pid), _demoContentType(path));
          }
          if (s.length == 4 && at(3, 'download-zip') && m == 'POST') {
            final paths = (body['paths'] as List?)
                ?.whereType<String>()
                .toList();
            if (paths == null || paths.isEmpty) {
              return demoRefuse(400, 'No files specified');
            }
            return _file(_emptyZip(), 'application/zip');
          }
          if (s.length == 4 && at(3, 'upload') && m == 'POST') {
            return _uploadPrinterFile(pid, q, uploadInFlight);
          }
          // A start is answered as the server does and changes nothing: what
          // prints is the "printing machines" setting's (`_printOrder`), not a
          // file the user picked.
          if (s.length == 4 && at(3, 'start') && m == 'POST') {
            final path = q['path'] ?? '';
            if (path.isEmpty) return demoRefuse(422, 'path: field required');
            return demoOk({'status': 'started', 'path': path});
          }
          if (s.length == 4 && at(3, 'download-job') && m == 'POST') {
            return _startDownloadJob(pid, body);
          }
          if (s.length == 5 && at(3, 'download-jobs')) {
            return _downloadJobRoute(m, pid, s[4]);
          }
          if (s.length == 6 && at(3, 'dl')) {
            return _preparedDownload(pid, s[4]);
          }
          return _fallback(m);
        }
        if (at(2, 'storage')) {
          return demoOk({
            'used_bytes': 3 * 1024 * 1024 * 1024,
            'free_bytes': 24 * 1024 * 1024 * 1024,
          });
        }
        if (at(2, 'kprofiles')) {
          return demoOk(_kProfilesResponse(pid, q['nozzle_diameter'] ?? '0.4'));
        }
        if (at(2, 'slot-presets')) return _slotPresetRoute(m, pid, s, q);
        // `slots/{ams}/{tray}/configure` — ids are local to the unit.
        if (at(2, 'slots') && at(5, 'configure')) {
          return _configureSlot(pid, id(3) ?? 0, id(4) ?? 0, q);
        }
        if (at(2, 'ams')) {
          // `ams/{ams}/tray/{tray}/reset` — the tray id sits past the literal.
          if (at(6, 'reset')) return _resetSlot(pid, id(3) ?? 0, id(5) ?? 0);
          // Unload All names its refusals: only the H3C and the P3C have a
          // rack AMS, each with one slot's filament in its hotend.
          if (at(3, 'unload-all')) {
            final unit = switch (pid) {
              7 => 'AMS 3H',
              8 => 'AMS 3P',
              _ => null,
            };
            if (unit == null) {
              return demoRefuse(400, 'Unload all needs an AMS 3H or AMS 3P');
            }
            return demoOk({
              'success': true,
              'message': 'Unloading 1 $unit slots',
              'count': 1,
            });
          }
          // Load, unload and the RFID re-read change nothing a demo can show:
          // there is no filament path to move anything along.
          return demoOk(const {'ok': true});
        }
        return _fallback(m);

      case 'discovery':
        return _discovery(m, s);
      case 'ams-history':
        return demoOk(
          _amsHistory(id(1) ?? 1, id(2) ?? 0, intQuery(q, 'hours', 24)),
        );

      case 'printer-sensor-history':
        return demoOk(
          _heaterHistory(
            id(1) ?? 1,
            intQuery(q, 'hours', 24),
            (q['kinds'] ?? 'nozzle,bed,chamber').split(','),
          ),
        );

      case 'scheduled-dryings':
        return _scheduledDryingRoute(m, s, q, body);

      case 'slicer-pipelines':
        return _pipelineRoute(m, s, body);

      case 'pipeline-runs':
        return _pipelineRunsRoute(m, s, q);

      case 'printer-locations':
        return _printerLocationsRoute(m, s, body);

      case 'location-ha-sensors':
        if (s.length == 1) return demoOk(_locationSensors);
        if (at(1, 'by-location') && at(3, 'readings')) {
          return demoOk(_locationSensorReadings(id(2) ?? 0));
        }
        return demoNotFound();

      case 'queue':
        if (s.length >= 2 && s[1] == 'batches') {
          return _batchRoute(m, s, q, body);
        }
        return _queueRoute(m, s, q, body);

      case 'archives':
        return _archivesRoute(m, s, q, body);

      case 'print-log':
        return _printLogRoute(m, s, q, body);

      case 'smart-plugs':
        return _plugsRoute(m, s, body);

      case 'maintenance':
        return _maintenanceRoute(m, s, q, body);

      case 'inventory':
        return _inventoryRoute(m, s, q, body, rawBody);

      case 'spoolbuddy':
        return _spoolbuddyRoute(m, s, body);

      case 'threedfp':
        return _threeDfpRoute(m, s, q, body);

      case 'spoolman':
        // Demo runs the native backend, and says so where the app asks.
        if (at(1, 'status')) {
          return demoOk(const {
            'enabled': false,
            'connected': false,
            'url': null,
          });
        }
        return _fallback(m);

      case 'filament-catalog':
        return demoOk(_filamentPresets);

      case 'firmware':
        if (at(1, 'updates') && s.length == 2) {
          return demoOk({'updates': _firmware, 'updates_available': 1});
        }
        if (at(1, 'updates')) {
          final f = _firmware
              .where((e) => e['printer_id'] == id(2))
              .firstOrNull;
          return f == null ? demoNotFound() : demoOk(f);
        }
        return demoNotFound();

      case 'library':
        return _libraryRoute(m, s, q, body);

      case 'projects':
        return _projectsRoute(m, s, q, body);

      case 'announcements':
        if (s.length == 1 && m == 'GET') {
          return demoOk({'visible': true, 'announcements': _announcements});
        }
        if (s.length == 3 && at(2, 'read') && m == 'POST') {
          final hit = rowById(_announcements, s[1]);
          if (hit == null) return demoNotFound();
          hit['read'] = true;
          return (status: 204, body: null);
        }
        return demoNotFound();

      case 'external-links':
        // Read only, as the app is. The count is what an app behind a link
        // reports; the demo's apps report once and never change.
        if (s.length == 1 && m == 'GET') return demoOk(_externalLinks);
        return demoNotFound();

      case 'obico':
        // One provider at a time, as on the server: the demo runs
        // OctoEverywhere, so Obico answers that it is off.
        if (at(1, 'printer-status') && m == 'GET') {
          return demoOk({
            'enabled': false,
            'monitored_printers': null,
            'per_printer': <String, dynamic>{},
            'last_error': null,
          });
        }
        return demoNotFound();

      case 'octoeverywhere':
        if (at(1, 'printer-status') && m == 'GET') {
          return demoOk(_aiDetectionStatus());
        }
        return demoNotFound();

      case 'manyfold':
        if (at(1, 'import') && m == 'POST') return _manyfoldImport(body);
        return _manyfold.route(m, s, q, body);

      case 'makerworld':
        if (at(1, 'status')) {
          return demoOk(const {
            'has_cloud_token': false,
            'can_download': false,
          });
        }
        if (at(1, 'recent-imports')) return demoOk(const <Object>[]);
        return _fallback(m);

      case 'cloud':
        if (at(1, 'status')) return demoOk(const {'is_authenticated': false});
        // Nobody is logged in to Bambu Cloud in the demo, and the slot picker
        // is built to say so and fall back — serving a cloud tier anyway would
        // contradict the line above.
        if (at(1, 'settings')) {
          return demoRefuse(401, 'Not authenticated');
        }
        if (at(1, 'builtin-filaments')) return demoOk(_builtinFilaments);
        if (at(1, 'filament-info') && m == 'POST') {
          return demoOk(_filamentInfo(rawBody));
        }
        return _fallback(m);

      case 'local-presets':
        return demoOk({'filament': _localPresets});

      case 'settings':
        // The one settings writer in the app is the queue screen, and it sends
        // a partial body — so the demo has to merge rather than replace, or a
        // switch would take every other value on the screen down with it.
        if (m == 'PUT' || m == 'PATCH') _settingsWrites.addAll(body);
        // The test print answers for the tape the form holds.
        if (at(1, 'label-printer') && m == 'POST') {
          final tape = LabelTape.of('${body['tape']}');
          return demoOk({
            'status': {
              'media_width_mm': tape?.widthMm ?? int.tryParse(tape?.id ?? ''),
              'media_type': tape?.isDieCut ?? false ? 'die-cut' : 'continuous',
              'errors': const <String>[],
            },
          });
        }
        return demoOk(_servedSettings);

      case 'slice-jobs':
        return _sliceJobRoute(id(1));

      case 'slicer':
        if (at(1, 'printer-models')) return demoOk(_printerModels);
        // The catalogue both features read: the slice form's three pickers,
        // and the pipeline cards resolving their stored `PresetRef`s (without
        // it every row read "No longer in the catalog").
        if (at(1, 'presets')) return demoOk(_slicerPresets);
        if (at(1, 'preset-values')) return _presetValues(q);
        if (at(1, 'loaded-spools')) return demoOk(_loadedSpools());
        return demoOk(const <String, dynamic>{});

      case 'users':
        return demoOk(DemoFinance.users);

      case 'groups':
        return _groups.route(m, s, body);

      case 'finance':
        return _finance.route(m, s.skip(1).toList(), q, body);

      case 'label-templates':
        return _labelTemplates.route(m, s, body);

      // A demo print is over by the time it is asked about.
      case 'labels':
        final total = at(1, 'print-jobs') && s.length > 2
            ? _printJobs[s[2]]
            : null;
        return total == null
            ? demoNotFound()
            : demoOk({
                'id': s[2],
                'state': 'done',
                'total': total,
                'printed': total,
                'error': null,
              });
    }
    return null;
  }

  /// Saved custom label sheets: two to start with, and state.
  final _labelTemplates = DemoLabelTemplates();

  final _groups = DemoGroups();

  /// Billing: the cost centers, their members and the ledger.
  final _finance = DemoFinance();

  /// `validate_print_budget` for a job of [cost] booked to [costCenterId], when
  /// the server has billing on (it does, in the demo).
  DemoResult? _budgetRefusal(
    Object? costCenterId,
    double cost, {
    bool checkAccess = true,
  }) =>
      // A fork has no billing: its settings carry no flag and its print form
      // sends no cost center, so nothing is refused for the want of one.
      flavor != ServerFlavor.printbuddy &&
          {..._settings, ..._settingsWrites}['billing_enabled'] == true
      ? _finance.budgetRefusal(costCenterId, cost, checkAccess: checkAccess)
      : null;

  /// A queue row as served: the center's name beside its id (#4026).
  Map<String, dynamic> _queueRow(Map<String, dynamic> item) => {
    ...item,
    'cost_center_name': _finance.centerName(item['cost_center_id']),
  };

  /// A job's cost as the demo works it out: the filament at the rate the
  /// archives are priced with, times the copies.
  double _jobCost(Map<String, dynamic> item, [int copies = 1]) =>
      ((item['filament_used_grams'] as num?)?.toDouble() ?? 0) * 0.025 * copies;

  DemoResult _login(Map<String, dynamic> body) {
    if (body['username'] == DemoConfig.username &&
        body['password'] == DemoConfig.password) {
      return demoOk({
        'access_token': 'demo.access.token',
        'token_type': 'bearer',
        'user': _demoUser,
        'requires_2fa': false,
      });
    }
    return demoRefuse(401, 'Incorrect username or password');
  }

  /// `GET /settings`: what was written over the fixture, and the one key the
  /// server derives.
  Map<String, dynamic> get _servedSettings {
    final all = <String, dynamic>{..._settings, ..._settingsWrites};
    all['label_printer_configured'] =
        '${all['label_printer_type'] ?? ''}'.isNotEmpty &&
        '${all['label_printer_host'] ?? ''}'.isNotEmpty;
    return all;
  }

  final _printJobs = <String, int>{};

  /// The server's own label printer (#3612): the refusals of `printer_for`,
  /// then a job.
  DemoResult _queueLabelPrint(int labels, Map<String, dynamic> body) {
    final settings = _servedSettings;
    if (settings['label_printer_configured'] != true) {
      return demoRefuse(400, 'No label printer is set up');
    }
    final roll = body['roll'];
    if (body['template'] != 'roll' || roll is! Map) {
      return demoRefuse(
        400,
        'Choose the roll format to print on a label printer',
      );
    }
    final held = '${settings['label_printer_tape']}';
    if (roll['tape'] != held) {
      return demoRefuse(400, 'The label printer is set up for $held mm tape');
    }
    if (labels < 1 || labels > maxServerPrintLabels) {
      return demoRefuse(422, 'Print 1 to $maxServerPrintLabels labels');
    }
    final id = 'demo-${_printJobs.length + 1}';
    _printJobs[id] = labels;
    return demoOk({'job_id': id, 'total': labels});
  }

  /// What `PUT /settings/` has been asked to change this session. Kept apart
  /// from [_settings] so the fixture stays the const description of a server,
  /// and a demo restart is a fresh one.
  final Map<String, dynamic> _settingsWrites = {};

  /// `GET /settings` — the server-wide configuration. Values are deliberately
  /// not the server's own defaults where a screen reads them: a demo that
  /// agreed with the fallback would not show whether the setting is read at all.
  static const _settings = <String, dynamic>{
    'require_plate_clear': false,
    // On, so the slice form is reachable at all: it gates every Slice
    // button in the app, and with it off the pipelines feature showed
    // only its read-only half.
    'use_slicer_api': true,
    // The outcome prompt (#1898): on by default here, off on a real server,
    // so the print form's switch visibly starts from what the server says.
    'default_confirm_outcome': true,
    'confirm_outcome_external_prints': false,
    'confirm_default_good_on_plate_clear': false,
    'currency': 'USD',
    // Billing on, so the print form shows its cost-center select and the queue
    // refuses a job without one, as a billing server does (#3256).
    'billing_enabled': true,
    // Auto-print snippets, as the real server stores them: a JSON string
    // keyed by printer model. Only the A1 mini has one, so demo shows both
    // halves of the gate — the injection checkbox appears, and picking the
    // X1C or the P1S says out loud that nothing would be injected.
    'gcode_snippets':
        '{"A1 mini":{"start_gcode":"G4 S1\\nM106 P1 S255",'
        '"end_gcode":"G4 S1\\nG0 Y5 F500\\nG0 Y100 F5000\\n;plate-swap start"}}',
    // Drying presets as the real server stores them: a JSON string, not
    // an object. Two rows differ from the built-in defaults (PETG 70 °C /
    // 8 h) so demo shows the customisation actually reaching the sheet
    // rather than the bundled table that would look identical.
    'drying_presets':
        '{"PLA":{"n3f":45,"n3s":45,"n3f_hours":12,"n3s_hours":12},'
        '"PETG":{"n3f":70,"n3s":70,"n3f_hours":8,"n3s_hours":8},'
        '"ABS":{"n3f":65,"n3s":80,"n3f_hours":12,"n3s_hours":8}}',
    // The server's own drying automation, which the sheet reports and
    // never offers to change — writing these is settings:update, denied
    // to every API key.
    'ambient_drying_enabled': true,
    'queue_drying_enabled': true,
    'print_drying_enabled': false,
    // The ceiling the run form's copies stepper stops at. Deliberately
    // not the server's own default of 50: a demo that agreed with the
    // fallback would not show whether the setting is read at all.
    'pipeline_max_copies': 12,
    // The queue settings screen, which is the app's only settings writer. Every
    // one of these is off its server default so the screen visibly reads them
    // rather than falling back — and the two masters are on, so the sliders
    // they gate are live without a tap.
    // Off, unlike the rest: while it is on the queue lists itself in the
    // scheduler's order and ignores its sort, so the sort and drag and drop
    // would be unreachable in the demo. The switch is on the screen above.
    'queue_shortest_first': false,
    'queue_reread_unidentified_spools': true,
    // On, off the server's default, so the switch is on the screen and set.
    'queue_wake_awaiting_plate_clear': true,
    // On, off the server's default, so the archive screen visibly reads it.
    'delete_timelapse_from_printer': true,
    // On, so the print form's override shows the shelf (#3590).
    'filament_override_inventory': true,
    'queue_max_concurrent_uploads': 2,
    'preheat_enabled': true,
    'preheat_max_wait_seconds': 1200,
    'preheat_soak_seconds': 600,
    'queue_keep_bed_warm': true,
    'queue_keep_warm_bed_temp': 95,
    'queue_keep_warm_max_minutes': 45,
    // Off the server's default of 5, like the rows above it.
    'pause_warning_minutes': 10,
    // Off the server's default of `fewest_hours`, so the row visibly reads it:
    // the two X1 Carbons carry priorities 2 and 1 in `_printers`, and the rest
    // none, which is last.
    'model_dispatch_order': 'priority',
    // Off the server's default of 20, so the spool list and the notification
    // settings row visibly read it. The Silk Gold spool (9.5% left) is below it.
    'low_stock_threshold': 15.0,
    // A label printer on the server's network, so printing on it is offered
    // (#3612). 62 mm, off the server's default of 50.
    'label_printer_type': 'brother_ql',
    'label_printer_host': '192.168.1.60',
    'label_printer_model': 'QL-820NWB',
    'label_printer_tape': '62',
  };

  Map<String, dynamic> get _demoUser => {
    'id': 1,
    'username': DemoConfig.username,
    'email': null,
    'role': 'admin',
    'is_active': true,
    'is_admin': true,
    'auth_source': 'local',
    'groups': const <Object>[],
    'permissions': const <Object>[],
    'created_at': isoUtc(_daysAgo(60)),
  };

  /// `/slicer/presets` — the tiers the unified picker merges, holding exactly
  /// the presets the demo pipelines point at plus a couple more so a picker has
  /// something to choose between.
  static const _slicerPresets = {
    'local': {
      'printer': [
        {
          'source': 'local',
          'id': 'p-x1c-04',
          'name': 'X1C 0.4 nozzle',
          'inherits': 'Bambu Lab X1C 0.4 nozzle',
        },
        {
          'source': 'local',
          'id': 'p-p1s-04',
          'name': 'P1S 0.4 nozzle',
          'inherits': 'Bambu Lab P1S 0.4 nozzle',
        },
        {
          'source': 'local',
          'id': 'p-h2d-04',
          'name': 'H2D 0.4 nozzle',
          'inherits': 'Bambu Lab H2D 0.4 nozzle',
        },
      ],
      'process': [
        {'source': 'local', 'id': 'q-020-std', 'name': '0.20mm Standard @X1C'},
        {'source': 'local', 'id': 'q-028-draft', 'name': '0.28mm Draft @X1C'},
      ],
      'filament': [
        {
          'source': 'local',
          'id': 'f-petg-white',
          'name': 'Generic PETG @X1C',
          'filament_type': 'PETG',
          'filament_colour': '#FFFFFF',
        },
        {
          'source': 'local',
          'id': 'f-asa-black',
          'name': 'Fiberlogy ASA @X1C',
          'filament_type': 'ASA',
          'filament_colour': '#1A1A1A',
        },
      ],
    },
    'standard': {
      'printer': <Object>[],
      'process': [
        {
          'source': 'standard',
          'id': '0.20mm Standard @BBL X1C',
          'name': '0.20mm Standard @BBL X1C',
        },
      ],
      'filament': [
        {
          'source': 'standard',
          'id': 'Bambu PLA Basic @BBL X1C',
          'name': 'Bambu PLA Basic @BBL X1C',
          'filament_type': 'PLA',
        },
      ],
    },
  };

  // --- Server-side slicing ---

  /// The two-tone source, which is the only demo file that needs more than one
  /// filament slot. Named rather than inlined because three routes have to
  /// agree about which file that is.
  static const _multiSlotFileId = 7;

  /// The one archive that kept the project file it was sliced from, so its card
  /// can offer a re-slice. Found by print name rather than id: the ids are
  /// handed out in fixture order and would move if a print were inserted above.
  int get _sliceableArchiveId =>
      _archives.firstWhere((a) => a['print_name'] == 'Mikrus slot')['id']
          as int;

  /// `/slicer/loaded-spools` (#3172), built from the same statuses the
  /// dashboard shows, so the slice form's filters and its spool picker work on
  /// what the demo printers really carry. Offline printers are left out, as on
  /// the server.
  Map<String, dynamic> _loadedSpools() {
    Map<String, dynamic> tray(
      int printerId,
      int amsId,
      int trayId,
      Map<String, dynamic> raw,
    ) {
      final saved = _slotPreset[_slotKey(printerId, amsId, trayId)];
      String? text(Object? v) => v is String && v.isNotEmpty ? v : null;
      return {
        'ams_id': amsId,
        'tray_id': trayId,
        'tray_type': text(raw['tray_type']),
        'tray_sub_brands': text(raw['tray_sub_brands']),
        'tray_color': text(raw['tray_color']),
        'tray_info_idx': text(raw['tray_info_idx']),
        'exists': raw['tray_type'] != null,
        'state': raw['state'],
        'saved_preset': saved == null
            ? null
            : {
                'preset_id': saved['preset_id'],
                'preset_name': saved['preset_name'],
                'preset_source': saved['preset_source'] ?? 'local',
                'tray_info_idx': saved['tray_info_idx'],
              },
      };
    }

    return {
      'printers': [
        for (final printer in _printers)
          if (statusData(printer['id'] as int) case final status
              when status['connected'] == true)
            {
              'id': printer['id'],
              'name': printer['name'],
              'model': printer['model'],
              'ams': [
                for (final unit in (status['ams'] as List? ?? const []))
                  if (unit case final Map<String, dynamic> u)
                    {
                      'id': u['id'],
                      'is_ams_ht': (u['tray'] as List? ?? const []).length == 1,
                      'trays': [
                        for (final t in (u['tray'] as List? ?? const []))
                          if (t case final Map<String, dynamic> raw)
                            tray(
                              printer['id'] as int,
                              u['id'] as int,
                              raw['id'] as int,
                              raw,
                            ),
                      ],
                    },
              ],
              'external': [
                for (final vt in (status['vt_tray'] as List? ?? const []))
                  if (vt case final Map<String, dynamic> raw
                      when raw['tray_type'] != null)
                    tray(
                      printer['id'] as int,
                      255,
                      // `slicer_presets.py`: `external_slot_index`, so an
                      // H3C's inputs 247-253 are trays 2-8.
                      externalSlotIndex(raw['id'] as int? ?? 254),
                      raw,
                    ),
              ],
              'external_holders':
                  (status['vt_tray'] as List? ?? const []).length,
              ..._fittedNozzles('${printer['model']}'),
            },
      ],
    };
  }

  /// The nozzle keys of a loaded-spools row (#3136). The H2D carries a 0.6 on
  /// the right, so the slice form's side warning has something to say; the
  /// H2C's rack is all High Flow.
  Map<String, dynamic> _fittedNozzles(String model) {
    Map<String, dynamic> nozzle(int extruder, String size, String flow) => {
      'extruder_id': extruder,
      'diameter': size,
      'flow': flow,
    };
    final dual = printerModelOf(model)?.dualNozzle ?? false;
    final rack = printerModelOf(model)?.nozzleRack ?? false;
    return {
      'nozzles': [
        if (dual) ...[
          nozzle(1, '0.4', 'Standard'),
          nozzle(0, model == 'H2D' ? '0.6' : '0.4', 'High Flow'),
        ] else
          nozzle(0, '0.4', 'Standard'),
      ],
      'rack': [
        if (rack) ...[
          nozzle(0, '0.4', 'High Flow'),
          nozzle(0, '0.4', 'High Flow'),
        ],
      ],
    };
  }

  /// `/slicer/preset-values` — the picked process preset's effective values,
  /// flattened, as the sidecar answers them.
  ///
  /// The standard tier deliberately has no entry: on a real install a sidecar
  /// older than the endpoint is the common cause of an unresolved answer, and
  /// it is the only way to reach the panel's "opened on the schema's own
  /// defaults, and here is why" state.
  // 3D Filament Profiles (#2981): connected from the start, so the spool form
  // shows the feature, with the first spool already linked.
  bool _threeDfpConnected = true;
  final Map<String, int> _threeDfpLinks = {'inventory/1': 101};

  Map<String, dynamic> _threeDfpSummary(int id) => switch (id) {
    101 => {
      'id': 101,
      'brand_name': 'Prusament',
      'material': 'PLA',
      'color': 'Galaxy Black',
      'rgb': '#2B2B2E',
    },
    _ => {
      'id': 102,
      'brand_name': 'Polymaker',
      'material': 'PETG',
      'color': 'Teal',
      'rgb': '#00968F',
    },
  };

  Map<String, dynamic> _threeDfpFilament(int id) => {
    ..._threeDfpSummary(id),
    'material_type': 'Basic',
    'discontinued': false,
    'url': 'https://3dfilamentprofiles.com/filament/details/$id',
    'nominal_weight': 1000,
    'spool_weight': 201,
    'stores': const [
      {
        'region': 'eu',
        'price': 29.99,
        'currency': 'EUR',
        'availability': 'in_stock',
        'url': 'https://3dfilamentprofiles.com',
      },
      {
        'region': 'us',
        'price': 32.5,
        'currency': 'USD',
        'availability': 'out_of_stock',
        'url': 'https://3dfilamentprofiles.com',
      },
    ],
  };

  DemoResult _threeDfpRoute(
    String m,
    List<String> s,
    Map<String, String> q,
    Map<String, dynamic> body,
  ) {
    final path = s.skip(1).join('/');
    if (s.length == 4 && s[1] == 'spool-links') {
      final key = '${s[2]}/${s[3]}';
      if (m == 'PUT') {
        final filament = body['filament_id'];
        filament is int
            ? _threeDfpLinks[key] = filament
            : _threeDfpLinks.remove(key);
      }
      return demoOk({'filament_id': _threeDfpLinks[key]});
    }
    switch (path) {
      case 'status':
        return demoOk({
          'connected': _threeDfpConnected,
          'email': _threeDfpConnected ? 'demo@example.com' : null,
        });
      case 'device/start':
        return demoOk(const {
          'user_code': 'DEMO-2981',
          'verification_uri_complete': 'https://3dfilamentprofiles.com/device',
          'interval': 2,
          'expires_in': 600,
        });
      case 'device/poll':
        _threeDfpConnected = true;
        return demoOk(const {'status': 'complete', 'connected': true});
      case 'disconnect':
        _threeDfpConnected = false;
        return demoOk(const {'success': true});
    }
    if (!_threeDfpConnected) {
      return demoRefuse(409, '3D Filament Profiles is not connected.');
    }
    if (path == 'account') {
      return demoOk(const {
        'email': 'demo@example.com',
        'plan': 'free',
        'active_scopes': ['filaments:read'],
        'quota': {'limit': 100, 'remaining': 93},
        'upgrade_url': 'https://3dfilamentprofiles.com',
      });
    }
    if (path.startsWith('filaments/')) {
      final id = int.tryParse(s[2]);
      return id == 101 || id == 102
          ? demoOk(_threeDfpFilament(id!))
          : demoNotFound();
    }
    if (path == 'lookup') {
      final query = (q['q'] ?? '').trim();
      final linked = RegExp(r'/filament/details/(\d+)').firstMatch(query);
      final digits = linked?.group(1) ?? query;
      if (!RegExp(r'^\d{1,14}$').hasMatch(digits)) {
        return demoRefuse(400, 'Enter a barcode, an id or a link.');
      }
      if (digits.length >= 8) {
        // Every barcode is two filaments here, so picking one shows.
        return demoOk({
          'results': [_threeDfpSummary(101), _threeDfpSummary(102)],
        });
      }
      final id = int.parse(digits);
      return demoOk({
        'results': [if (id == 101 || id == 102) _threeDfpFilament(id)],
      });
    }
    return demoNotFound();
  }

  DemoResult _presetValues(Map<String, String> q) {
    if ((q['slot'] ?? 'process') != 'process') {
      return demoRefuse(400, "Only the 'process' slot is supported");
    }
    final values = _processPresetValues[q['id']];
    if (values == null) {
      return demoOk(const {
        'resolved': false,
        'values': <String, Object>{},
        'reason': 'sidecar_outdated',
      });
    }
    return demoOk({'resolved': true, 'values': values, 'reason': 'ok'});
  }

  /// Effective process values per local preset id, spelled as a process JSON
  /// spells them — every scalar a string, booleans `1`/`0`, percents with the
  /// sign, vectors as arrays. A number here would make the settings panel read
  /// the field as user-modified the moment it opened.
  ///
  /// The two presets differ in more than the layer height so that switching
  /// between them visibly re-baselines the panel rather than moving one row.
  static const _processPresetValues = {
    'q-020-std': {
      'layer_height': '0.2',
      'initial_layer_print_height': '0.2',
      'wall_loops': '2',
      'top_shell_layers': '5',
      'bottom_shell_layers': '3',
      'sparse_infill_density': '15%',
      'sparse_infill_pattern': 'grid',
      'enable_support': '0',
      'brim_type': 'auto_brim',
      'outer_wall_speed': ['200'],
    },
    'q-028-draft': {
      'layer_height': '0.28',
      'initial_layer_print_height': '0.28',
      'wall_loops': '2',
      'top_shell_layers': '4',
      'bottom_shell_layers': '3',
      'sparse_infill_density': '10%',
      'sparse_infill_pattern': 'gyroid',
      'enable_support': '0',
      'brim_type': 'auto_brim',
      'outer_wall_speed': ['250'],
    },
  };

  /// Layer height a picked process preset slices at, as a number. Falls back to
  /// the demo's own 0.20 for the standard tier, whose values this backend does
  /// not claim to know.
  double _layerHeightOf(String presetId) =>
      double.tryParse('${_processPresetValues[presetId]?['layer_height']}') ??
      0.2;

  /// `/library/files/{id}/plates` — the plates to choose between, plus the
  /// presets the 3MF names in its own project settings.
  ///
  /// A non-3MF gets the short shape the server gives it, with no
  /// `design_overrides` key at all: its absence is what tells the app that
  /// "slice as designed" is not on offer here, as against being empty.
  Map<String, dynamic> _libraryPlates(Map<String, dynamic> file) {
    final filename = '${file['filename']}';
    if (!filename.toLowerCase().endsWith('.3mf')) {
      return {
        'file_id': file['id'],
        'filename': filename,
        'plates': const <Object>[],
        'is_multi_plate': false,
      };
    }
    final count = file['id'] == _multiSlotFileId ? 2 : 1;
    return {
      'file_id': file['id'],
      'filename': filename,
      'plates': [
        for (var i = 1; i <= count; i++)
          {
            'index': i,
            'name': null,
            'objects': <String>[],
            'object_count': 1,
            'has_thumbnail': false,
            'thumbnail_url': null,
            // Both estimates come out of the metadata a slice writes, so they
            // are null on an un-sliced source and read off the row on output
            // this backend produced itself.
            'print_time_seconds': toIntOrNull(file['print_time_seconds']),
            'filament_used_grams': toDoubleOrNull(file['filament_used_grams']),
            // The plate's own slots, as the requirements route answers them: a
            // queue row draws its colours from these.
            'filaments': _libraryFilaments(file, {
              'plate_id': '$i',
            })['filaments'],
            'mixed_filaments': file['id'] == _multiSlotFileId
                ? (_twoToneMixes[i] ?? const [])
                : const <Object>[],
          },
      ],
      'is_multi_plate': count > 1,
      'has_mixed_filaments': file['id'] == _multiSlotFileId,
      // Per project slot, what the file's own filament changed from its preset
      // (#3878): the two-tone source tuned its orange PETG, the third slot, for
      // its own printer. Sent as a list on every 3MF, empty where nothing changed,
      // which is how a server that has the feature says so.
      'design_filament_setting_overrides': file['id'] == _multiSlotFileId
          ? _twoToneFilamentSettings
          : const <Object>[],
      // Verbatim preset names, matched against the catalogue by name — so these
      // have to be spelled as `/slicer/presets` spells them or the switch never
      // appears.
      'embedded_printer': 'X1C 0.4 nozzle',
      'embedded_process': '0.20mm Standard @X1C',
      'design_overrides': const [
        {
          'key': 'wall_loops',
          'value': '3',
          'printer_coupled': false,
          'preset_defining': false,
        },
        {
          'key': 'sparse_infill_density',
          'value': '25%',
          'printer_coupled': false,
          'preset_defining': false,
        },
      ],
    };
  }

  /// The two-tone source's project slots. Four of them, two materials, so the
  /// per-slot pickers have something to auto-pick from by type and colour.
  static const _twoToneSlots = [
    {'slot_id': 1, 'type': 'PLA', 'color': '#FFFFFF'},
    {'slot_id': 2, 'type': 'PLA', 'color': '#1A1A1A'},
    {'slot_id': 3, 'type': 'PETG', 'color': '#FF6A13'},
    {'slot_id': 4, 'type': 'PETG', 'color': '#0ACCB8'},
  ];

  /// Which of [_twoToneSlots] each plate actually prints from. The point of the
  /// table: the file declares four slots and no plate uses all four, so the
  /// answer genuinely depends on `plate_id` — which is the trap the slice form
  /// avoids by asking about the same plate it is going to slice.
  static const _twoTonePlateSlots = {
    1: [1, 2],
    2: [3, 4],
  };

  /// What the two-tone source changed in its filaments, by project slot (#3878).
  static const _twoToneFilamentSettings = [
    <String, String>{},
    <String, String>{},
    {
      'nozzle_temperature': '245',
      'nozzle_temperature_initial_layer': '250',
      'filament_flow_ratio': '0.95',
    },
    <String, String>{},
  ];

  /// The mixed filaments the two-tone source's plates print (#3919), by plate: a
  /// plain mix of the white and the black on the first, a gradient from the
  /// orange to the teal on the second, so slicing every plate lists both. The
  /// project gives the gradient no shares, as a Studio gradient has none.
  static const _twoToneMixes = {
    1: [
      {
        'slot_id': 5,
        'type': 'PLA',
        'color': '#8C8C8C',
        'components': [1, 2],
        'ratios': [0.7, 0.3],
        'gradient': null,
      },
    ],
    2: [
      {
        'slot_id': 6,
        'type': 'PETG',
        'color': '#7F9F8C',
        'components': [3, 4],
        'ratios': <double>[],
        'gradient': {'start': 0.9, 'end': 0.1},
      },
    ],
  };

  /// What `POST …/slice` refuses a `mixed_edits` entry for, in the words of
  /// `services/slicer_3mf_mixed.py`, or null when every entry fits the project.
  /// Only the two-tone source has mixes; anything else is "not a mixed filament".
  String? _mixedEditError(Map<String, dynamic> source, List<dynamic> edits) {
    final mixes = {
      if (source['id'] == _multiSlotFileId)
        for (final plate in _twoToneMixes.values)
          for (final m in plate) m['slot_id']! as int: m,
    };
    for (final raw in edits) {
      if (raw is! Map) return 'mixed_edits: each entry is an object';
      final slot = toIntOrNull(raw['slot_id']) ?? 0;
      final mix = mixes[slot];
      if (mix == null) {
        return 'Filament $slot is not a mixed filament in this project';
      }
      final color = raw['color'];
      if (color is! String ||
          !RegExp(r'^#[0-9a-fA-F]{6}([0-9a-fA-F]{2})?$').hasMatch(color)) {
        return 'color must be #RRGGBB or #RRGGBBAA';
      }
      final ratios = raw['ratios'];
      final range = raw['gradient_range'];
      if ((ratios == null) == (range == null)) {
        return 'a mixed edit sets either ratios or gradient_range';
      }
      final isGradient = mix['gradient'] != null;
      if (ratios is List) {
        if (isGradient) {
          return 'Mixed filament $slot is a gradient: change its range, not its ratios';
        }
        final shares = [for (final r in ratios) toDoubleOrNull(r) ?? 0];
        if (shares.length != (mix['components']! as List).length) {
          return 'Mixed filament $slot has ${(mix['components']! as List).length} '
              'components, got ${shares.length} ratios';
        }
        if (shares.any((r) => !(r > 0))) {
          return 'Mixed filament $slot: every share must be above 0';
        }
        if ((shares.fold<double>(0, (a, b) => a + b) - 1).abs() > 0.001) {
          return 'Mixed filament $slot: the shares must add up to 1';
        }
      } else if (range is List) {
        if (!isGradient) return 'Mixed filament $slot is not a gradient';
        final ends = [for (final r in range) toDoubleOrNull(r) ?? 0];
        if (ends.length != 2 || ends.any((e) => !(e > 0 && e < 1))) {
          return 'Mixed filament $slot: both ends of a gradient must be between 0 and 1';
        }
      }
    }
    return null;
  }

  /// `/library/files/{id}/filament-requirements`.
  ///
  /// `full_slots` is the difference between the two callers: the slice form
  /// wants one row per **project** slot, because `filament_presets` is
  /// positional, while print-time AMS matching wants only the slots the plate
  /// consumes. A source with no filament table answers none, and the slice form
  /// falls back to a single generic picker.
  Map<String, dynamic> _libraryFilaments(
    Map<String, dynamic> file,
    Map<String, String> q,
  ) {
    final plateId = intQuery(q, 'plate_id', 1);
    final rows = <Map<String, dynamic>>[];
    if ('${file['filename']}'.toLowerCase().endsWith('.3mf')) {
      final used = file['id'] == _multiSlotFileId
          ? (_twoTonePlateSlots[plateId] ?? const <int>[])
          : const [1];
      final slots = file['id'] == _multiSlotFileId
          ? _twoToneSlots
          : const [
              {'slot_id': 1, 'type': 'PLA', 'color': '#0ACCB8'},
            ];
      // Sliced output knows what it uses; a source that has never been sliced
      // has no measured figure, which the server answers with 0.
      final grams = toDoubleOrNull(file['filament_used_grams']) ?? 0;
      for (final slot in slots) {
        final inPlate = used.contains(slot['slot_id']);
        if (!inPlate && q['full_slots'] != 'true') continue;
        rows.add({
          ...slot,
          'used_grams': inPlate ? grams : 0,
          'used_meters': inPlate ? _r1(grams * 0.33) : 0,
          'used_in_plate': inPlate,
        });
      }
    }
    return {
      'file_id': file['id'],
      'filename': file['filename'],
      'plate_id': plateId,
      'filaments': rows,
      // The plate's mixes, apart from its slots (#3919).
      'mixed_filaments': file['id'] == _multiSlotFileId
          ? (_twoToneMixes[plateId] ?? const [])
          : const <Object>[],
      'variable_layer_height': false,
    };
  }

  /// `/archives/{id}/filament-requirements` — one slot, holding what the print
  /// actually ran with. A sliced file's table is the used-only one, so every
  /// row it can offer is used by definition.
  Map<String, dynamic> _archiveFilaments(Map<String, dynamic> archive) {
    final grams = toDouble(archive['filament_used_grams']);
    return {
      'archive_id': archive['id'],
      'filename': archive['filename'],
      'filaments': [
        {
          'slot_id': 1,
          'type': archive['filament_type'],
          'color': archive['filament_color'],
          'used_grams': grams,
          'used_meters': _r1(grams * 0.33),
          'used_in_plate': true,
        },
      ],
    };
  }

  /// Slice jobs this backend has handed out, by id. Never swept: the demo has
  /// no retention window to model, and a job the dialog is still polling is the
  /// only one anybody asks about.
  final Map<int, Map<String, dynamic>> _sliceJobs = {};
  int _nextSliceJobId = 700;

  /// How long a demo slice takes. Comfortably longer than the dialog's 1.5 s
  /// poll: a job already finished by the first poll would never show a stage or
  /// a percentage, which is most of what that dialog is. Settable so a contract
  /// test can watch a whole run without spending nine seconds on it.
  static double sliceSeconds = 9;

  /// `POST …/slice` — enqueue, exactly as the server does: 202 carrying the id
  /// to poll and nothing else. What the slicer would produce is decided here,
  /// from the source and the picked process preset, and handed out by
  /// [_sliceJobRoute] once enough time has passed for it to be believable.
  DemoResult _startSlice({
    required bool isArchive,
    required Map<String, dynamic> source,
    required Map<String, dynamic> body,
  }) {
    final filename = '${source['filename']}'.toLowerCase();
    if (!isArchive) {
      // Both refusals land before a byte is read, and the STEP one is its own
      // message because neither slicer CLI can load the format at all — read as
      // a corrupt model, it would send the user looking in the wrong place.
      if (filename.endsWith('.step') || filename.endsWith('.stp')) {
        return (
          status: 400,
          body: {
            'detail':
                'STEP files cannot be sliced. The OrcaSlicer and Bambu '
                'Studio command-line slicers load only STL and 3MF -- open the '
                'STEP in your slicer and export it as one of those first.',
          },
        );
      }
      if (!filename.endsWith('.stl') && !filename.endsWith('.3mf')) {
        return demoRefuse(400, 'Source file must be STL or 3MF');
      }
    }
    // The server applies the edits inside the job, not in the request: a bad one
    // is a job that fails with the reason, after a 202.
    final edits = body['mixed_edits'];
    final editError = edits is List && edits.isNotEmpty
        ? _mixedEditError(source, edits)
        : null;
    final jobId = _nextSliceJobId++;
    final process = body['process_preset'];
    final plates = body['plate'] == 0 && body['one_file_per_plate'] == true
        ? ((isArchive ? _demoPlates(source) : _libraryPlates(source))['plates']
                  as List)
              .length
        : 1;
    _sliceJobs[jobId] = {
      'kind': isArchive ? 'archive' : 'library_file',
      'source': source,
      'started_ms': clock.now().millisecondsSinceEpoch,
      'created_at': isoUtc(clock.now()),
      'embedded': body['use_embedded_settings'] == true,
      'layer_height': _layerHeightOf(process is Map ? '${process['id']}' : ''),
      'printer_preset': body['printer_preset'],
      // One file for a source without plates, as the server falls back.
      'files': plates > 1 ? plates : 1,
      'copies': toIntOrNull(body['copies']) ?? 1,
      'error_detail': editError,
      'result': null,
    };
    return (
      status: 202,
      body: {
        'job_id': jobId,
        'status': 'pending',
        'status_url': '/api/v1/slice-jobs/$jobId',
      },
    );
  }

  /// `GET /slice-jobs/{id}` — the status the progress dialog polls.
  ///
  /// Time-based like the print simulation: the phase and the percentage come
  /// out of how long ago the job was enqueued, so it advances between polls
  /// with nothing running in between.
  DemoResult _sliceJobRoute(int? jobId) {
    final job = _sliceJobs[jobId];
    if (job == null) {
      return demoRefuse(404, 'Slice job not found or expired');
    }
    final elapsed =
        (clock.now().millisecondsSinceEpoch - (job['started_ms'] as int)) /
        1000;
    final failure = job['error_detail'] as String?;
    final done = elapsed >= (failure == null ? sliceSeconds : 1);
    // The sidecar publishes nothing for the first moment of a slice, which is
    // what puts the dialog on an indeterminate bar instead of a 0%.
    final started = elapsed >= 1;
    final body = <String, dynamic>{
      'job_id': jobId,
      'status': done
          ? (failure == null ? 'completed' : 'failed')
          : started
          ? 'running'
          : 'pending',
      'kind': job['kind'],
      'source_id': (job['source'] as Map)['id'],
      'source_name': (job['source'] as Map)['filename'],
      'created_at': job['created_at'],
      'started_at': job['created_at'],
      'progress': done || !started ? null : _sliceProgress(elapsed),
    };
    if (done) {
      // Stamped alongside the result, so both are decided on the first poll
      // that finds the job over rather than moving with each later one.
      job['completed_at'] ??= isoUtc(clock.now());
      if (failure == null) {
        body['result'] = _sliceResult(job);
      } else {
        body['error_status'] = 400;
        body['error_detail'] = failure;
      }
    }
    body['completed_at'] = job['completed_at'];
    return demoOk(body);
  }

  /// The sidecar's own snapshot, which the server forwards verbatim: a stage
  /// name and a whole-slice percentage.
  static Map<String, dynamic> _sliceProgress(double elapsed) {
    final percent = (elapsed / sliceSeconds * 100).clamp(1, 99).round();
    final stage = switch (percent) {
      < 25 => 'Processing triangulated mesh',
      < 45 => 'Generating perimeters',
      < 65 => 'Preparing infill',
      < 85 => 'Generating G-code',
      _ => 'Exporting G-code',
    };
    return {'stage': stage, 'total_percent': percent};
  }

  /// What the slice produced, filed where the server would have filed it.
  ///
  /// Built on the first poll that finds the job finished and kept on the job
  /// afterwards: the row it adds to the library or the archives must be added
  /// once, and this is polled repeatedly.
  Map<String, dynamic> _sliceResult(Map<String, dynamic> job) {
    final cached = job['result'];
    if (cached is Map<String, dynamic>) return cached;

    final source = job['source'] as Map<String, dynamic>;
    final bytes = toInt(source['file_size']);
    // A source that has been through a slicer already knows what it costs — an
    // archive always does — and only an un-sliced upload has to be guessed at
    // from its size. Either way the picked process preset moves the time, so
    // the two presets do not produce the same estimate.
    final known = toIntOrNull(source['print_time_seconds']);
    final files = job['files'] as int;
    final copies = job['copies'] as int;
    final seconds =
        ((known ?? bytes / 520) *
                (0.2 / (job['layer_height'] as double)) *
                copies /
                files)
            .round();
    final grams = _r1(
      (toDoubleOrNull(source['filament_used_grams']) ?? bytes / 26000) *
          copies /
          files,
    );
    final base = '${source['print_name'] ?? source['filename']}';
    final result = <String, dynamic>{
      'print_time_seconds': seconds,
      'filament_used_g': grams,
      // 1.75 mm filament runs about 330 mm to the gram.
      'filament_used_mm': _r1(grams * 330),
      'used_embedded_settings': job['embedded'] == true,
      'external_write_fallback': null,
    };
    final printerPreset = job['printer_preset'];
    final model = _modelOfPrinterPreset(
      printerPreset is Map ? '${printerPreset['id']}' : '',
    );
    final archived = job['kind'] == 'archive';
    final made = [
      for (var i = 1; i <= files; i++)
        (archived ? _resliceArchive : _slicedLibraryFile)(
          source,
          files > 1 ? '$base - plate $i' : base,
          seconds,
          grams,
          model,
        ),
    ];
    result[archived ? 'archive_id' : 'library_file_id'] = made.first['id'];
    result['name'] = made.first[archived ? 'print_name' : 'filename'];
    if (files > 1) {
      result[archived ? 'archive_ids' : 'library_file_ids'] = [
        for (final file in made) file['id'],
      ];
    }
    job['result'] = result;
    return result;
  }

  /// The sliced output, filed in the library beside its source — which is where
  /// the user goes looking for it, and the reason this is a row rather than a
  /// number in a dialog.
  Map<String, dynamic> _slicedLibraryFile(
    Map<String, dynamic> source,
    String base,
    int seconds,
    double grams,
    String? model,
  ) {
    final file = _libFile(
      _nextLibraryFileId++,
      '$base.gcode.3mf',
      source['folder_id'] as int?,
      (grams * 21000).round(),
      timeSec: seconds,
      grams: grams,
      model: model,
    );
    _libraryFiles.add(file);
    return file;
  }

  /// The re-sliced output as an archive row: sliced but never printed, so it
  /// carries the estimates and no run of its own.
  Map<String, dynamic> _resliceArchive(
    Map<String, dynamic> source,
    String base,
    int seconds,
    double grams,
    String? model,
  ) {
    // The output is for whatever printer was just picked, not for the one the
    // source happened to print on — copying the source's model is what left a
    // cross-printer re-slice wearing the old badge (server #2636 follow-up).
    final printer = _printers
        .where((p) => p['model'] == model)
        .firstOrNull?['id'];
    final archive = {
      ...source,
      'id': _archives.map((a) => toInt(a['id'])).reduce(math.max) + 1,
      'filename': '$base.gcode.3mf',
      'print_name': '$base (re-sliced)',
      'printer_id': printer ?? source['printer_id'],
      'sliced_for_model': model ?? source['sliced_for_model'],
      'print_time_seconds': seconds,
      'filament_used_grams': grams,
      // Nothing ran, so there is nothing measured: no run, no accuracy, no
      // energy. The demo's own statistics coerce these rather than assume a
      // print behind every archive row.
      'actual_time_seconds': 0,
      'time_accuracy': null,
      'total_filament_actual_grams': null,
      'started_at': null,
      'completed_at': null,
      'run_count': 0,
      'last_run_at': null,
      'successful_run_count': 0,
      'failed_run_count': 0,
      'cost': _r1(grams * 0.025),
      'energy_kwh': 0.0,
      'energy_cost': 0.0,
      'wear_cost': null,
      'created_at': isoUtc(clock.now()),
    };
    _setRunTotals(archive, _printLog);
    _archives.insert(0, archive);
    return archive;
  }

  /// Short model code for a printer preset the slice was sent with, so the
  /// output row says which printer it is for. Matched the way the app matches
  /// it — the code as a whole token in the preset's name — rather than by a
  /// table of preset ids that would have to be kept in step with the catalogue.
  String? _modelOfPrinterPreset(String presetId) {
    final printers = (_slicerPresets['local']?['printer'] ?? const []) as List;
    final name = printers
        .whereType<Map<String, Object>>()
        .where((p) => p['id'] == presetId)
        .map((p) => '${p['name']}'.toUpperCase())
        .firstOrNull;
    if (name == null) return null;
    for (final code in _printerModels.values) {
      if (RegExp('(?<![A-Z0-9])$code(?![A-Z0-9])').hasMatch(name)) return code;
    }
    return null;
  }

  // --- Printers + status ---

  /// Asks every open demo socket to broadcast the fleet now, instead of at its
  /// next tick.
  ///
  /// For the settings that change what the demo *is* rather than what it is
  /// doing: waiting three seconds to see a knob take effect reads as the knob
  /// not working.
  static void pokeSockets() => _pokes.add(null);

  static final _pokes = StreamController<void>.broadcast();

  /// Subscribed to by each open [DemoWsConnection].
  static Stream<void> get pokes => _pokes.stream;

  /// Every printer the demo's fleet lists.
  ///
  /// The fake socket broadcasts one frame per id, the way a real server does.
  /// It used to name two of them by hand, which is why a change on any other
  /// machine reached the dashboard only with the next REST poll — and the
  /// service isolate, which has no status poll of its own, not at all.
  List<int> get printerIds => [for (final p in _printers) p['id'] as int];

  /// A printer deleted on the server, which the app cannot do itself (the web
  /// UI does): for the test that watches the background service find out.
  @visibleForTesting
  void removePrinter(int id) => _fleet.removeWhere((p) => p['id'] == id);

  /// What the demo's WLED controller answers to `/presets.json`, as the server
  /// lists it. Preset 4, mapped to Failed on the X1 Carbon, is missing on
  /// purpose: the screen's "saved preset" row is on show.
  static const _wledPresets = [
    {'id': 1, 'name': 'Calm white'},
    {'id': 2, 'name': 'Progress green'},
    {'id': 3, 'name': 'Done rainbow'},
    {'id': 5, 'name': 'Night off'},
  ];

  /// The printers this demo's server has: only a Printbuddy runs anything but a
  /// Bambu. The rows are the ones in [_fleet], so editing one edits it there.
  List<Map<String, dynamic>> get _printers => flavor == ServerFlavor.printbuddy
      ? _fleet
      : [
          for (final row in _fleet)
            if ((row['provider'] ?? 'bambu') == 'bambu') row,
        ];

  /// Every machine of either demo. Add to it, remove from it and number new
  /// rows off it; read [_printers].
  final List<Map<String, dynamic>> _fleet = [
    {
      'id': 1,
      'name': 'X1 Carbon',
      'serial_number': '01P00A390800000',
      'ip_address': '192.168.4.21',
      'access_code': '18354270',
      'model': 'X1C',
      'location': 'Workshop',
      'is_active': true,
      'dispatch_priority': 2,
      ..._demoPlateFields,
      'nozzle_count': 1,
      'wear_cost_per_hour': _demoWearCostPerHour,
      'abrasive_wear_cost_per_hour': null,
      'wled_config': {
        'enabled': true,
        'base_url': 'http://192.168.4.40',
        'presets': {'idle': 1, 'printing': 2, 'finished': 3, 'error': 4},
        'finished_timeout_seconds': 300,
      },
    },
    {
      'id': 2,
      'name': 'P1S',
      'serial_number': '01S00C471200000',
      'ip_address': '192.168.4.22',
      'access_code': '92641835',
      'model': 'P1S',
      'location': 'Office',
      'is_active': true,
      'dispatch_priority': null,
      ..._demoPlateFields,
      ..._demoWearFields,
      'plate_capacity': 8,
      'plates_remaining': 1,
      'nozzle_count': 1,
    },
    {
      'id': 3,
      'name': 'A1 mini',
      'serial_number': '039M0B584300000',
      'ip_address': '192.168.4.23',
      'access_code': '30157294',
      'model': 'A1 mini',
      'location': 'Workshop',
      'is_active': true,
      'dispatch_priority': null,
      ..._demoPlateFields,
      ..._demoWearFields,
      // Decides for itself (#2860): the plate is cleared by hand here.
      'require_plate_clear': true,
      'plate_capacity': 10,
      'plates_remaining': 7,
      'nozzle_count': 1,
    },
    // Carries both P2S accessory fan kits — the only configuration that shows
    // four fan tiles and the "Exhaust" label, so the layout is reachable
    // without the hardware.
    {
      'id': 4,
      'name': 'P2S',
      'serial_number': '01N70D216500000',
      'ip_address': '192.168.4.24',
      'access_code': '47281630',
      'model': 'P2S',
      'location': 'Workshop',
      'is_active': true,
      'dispatch_priority': null,
      ..._demoPlateFields,
      ..._demoWearFields,
      'plate_capacity': 6,
      'plates_remaining': 0,
      'require_plate_clear': false,
      'nozzle_count': 1,
    },
    // The second X1C, and the only reason the fleet is five rather than four:
    // a pipeline targeting a *class* matches on `Printer.model`, so with four
    // distinct models every class has exactly one member and the whole of
    // fanout — the per-printer eligibility breakdown, "1 of 2 ready", copies
    // spread over two machines — is unreachable. It carries PLA where printer 1
    // carries PETG, which is what makes the mismatch in that breakdown real
    // rather than fabricated.
    {
      'id': 5,
      'name': 'X1 Carbon #2',
      'serial_number': '01P00A390800001',
      'ip_address': '192.168.4.25',
      'access_code': '55019473',
      'model': 'X1C',
      'location': 'Workshop',
      'is_active': true,
      'dispatch_priority': 1,
      ..._demoPlateFields,
      ..._demoWearFields,
      'nozzle_count': 1,
    },
    // The only machine with two nozzles and a chamber heater, so the four
    // readings of a dual-nozzle Overview, the Nozzle 1 / 2 switch on Move and
    // the chamber stepper on Heat are reachable without the hardware.
    {
      'id': 6,
      'name': 'H2D',
      'serial_number': '094000A59200000',
      'ip_address': '192.168.4.26',
      'access_code': '61937204',
      'model': 'H2D',
      'location': 'Workshop',
      'is_active': true,
      'dispatch_priority': null,
      ..._demoPlateFields,
      ..._demoWearFields,
      'nozzle_count': 2,
      'detection_camera': null,
      'detection_camera_at_print_start': false,
    },
    // A rack printer: an AMS 3H numbered 28-36 with its dryer, nine external
    // inputs and the nine-nozzle rack, none of which a regular machine
    // reports.
    {
      'id': 7,
      'name': 'H3C',
      'serial_number': '0A0000C10300000',
      'ip_address': '192.168.4.27',
      'access_code': '73059182',
      'model': 'H3C',
      'location': 'Office',
      'is_active': true,
      'dispatch_priority': null,
      ..._demoPlateFields,
      ..._demoWearFields,
      'nozzle_count': 1,
    },
    // The other rack printer, for the AMS 3P: seven slots numbered 37-43, told
    // apart as loaded only by `in_hotend`, seven inputs and seven nozzles.
    {
      'id': 8,
      'name': 'P3C',
      'serial_number': '33189A0C0400000',
      'ip_address': '192.168.4.28',
      'access_code': '64820517',
      'model': 'P3C',
      'location': 'Office',
      'is_active': true,
      'dispatch_priority': null,
      ..._demoPlateFields,
      ..._demoWearFields,
      'nozzle_count': 1,
    },
    // The three machines a Printbuddy adds, so the card shows what it must not
    // claim for a printer that is not a Bambu: no chamber light, no door, no fault
    // panel and — except the Snapmaker U1, whose feeders arrive as one named unit —
    // no AMS.
    // Their rows carry none of the Bambu-only keys (plate changer, dispatch
    // priority), as a Printbuddy's do not. They print only when the "printing
    // machines" setting asks for more than the default, and the demo's print
    // cycle, queue and statistics stay as they were.
    {
      'id': 9,
      'name': 'Voron 2.4',
      'serial_number': 'KLIPPER-192-168-4-31',
      'ip_address': '192.168.4.31',
      'access_code': 'moonraker',
      'provider': 'klipper',
      'api_url': 'http://192.168.4.31:7125',
      'external_camera_enabled': true,
      'external_camera_url': 'http://192.168.4.31/webcam/?action=stream',
      'model': null,
      'location': 'Workshop',
      'is_active': true,
      'nozzle_count': 1,
      'power_watts': 180.0,
      'custom_image_filename': null,
    },
    {
      'id': 10,
      'name': 'Ender 3 (OctoPrint)',
      'serial_number': 'OCTOPRINT-192-168-4-32',
      'ip_address': '192.168.4.32',
      'access_code': 'octoprint',
      'provider': 'octoprint',
      'api_url': 'http://192.168.4.32:5000',
      'model': null,
      'location': 'Workshop',
      'is_active': true,
      'nozzle_count': 1,
      'power_watts': null,
      'custom_image_filename': null,
    },
    {
      'id': 11,
      'name': 'Snapmaker U1',
      'serial_number': 'KLIPPER-192-168-4-33',
      'ip_address': '192.168.4.33',
      'access_code': 'moonraker',
      'provider': 'klipper',
      'api_url': 'http://192.168.4.33:7125',
      'model': 'Snapmaker U1',
      'location': 'Workshop',
      'is_active': true,
      'nozzle_count': 4,
      'power_watts': null,
      'custom_image_filename': null,
    },
  ];

  /// Printers whose last print is done and whose plate nobody has confirmed.
  final Set<int> _plateAwaiting = {3};

  /// `GET /queue/todo` (`build_todo`): what the pending jobs wait on, built from
  /// the live queue and printers so that a start, a refill or a plate
  /// confirmation takes its entry away. A printer entry needs a pending job that
  /// could go to that printer; the count is entries, not jobs.
  Map<String, dynamic> _queueTodo() {
    final pending = [
      for (final item in _queue)
        if (item['status'] == 'pending') item,
    ];
    Map<String, dynamic> job(Map<String, dynamic> item) => {
      'id': item['id'],
      'name': item['archive_name'] ?? item['library_file_name'] ?? '',
      'can_start': item['manual_start'] == true,
    };
    Map<String, dynamic> entry(
      String kind,
      List<Map<String, dynamic>> jobs, {
      List<Map<String, dynamic>> filaments = const [],
      List<Map<String, dynamic>> printers = const [],
      String? detail,
      int? plateCapacity,
    }) => {
      'kind': kind,
      'jobs': jobs,
      'filaments': filaments,
      'printers': printers,
      'detail': detail,
      'plate_capacity': plateCapacity,
    };
    Map<String, dynamic> group(
      Map<String, dynamic>? printer,
      String? model,
      List<Map<String, dynamic>> entries,
    ) => {
      'printer_id': printer?['id'],
      'printer_name': printer?['name'] ?? model ?? '',
      'target_model': printer == null ? model : null,
      'printer_model': printer?['model'] ?? model,
      'entries': entries,
    };
    final groups = <Map<String, dynamic>>[];
    for (final printer in _printers) {
      final id = printer['id'];
      final waiting = [
        for (final item in pending)
          if (item['printer_id'] == id) job(item),
      ];
      if (waiting.isEmpty) continue;
      final entries = [
        if (_plateAwaiting.contains(id)) entry('plate_clear', waiting),
        if (printer['plate_capacity'] != null &&
            (printer['plates_remaining'] ?? 0) == 0)
          entry(
            'plate_changer_empty',
            waiting,
            plateCapacity: printer['plate_capacity'] as int?,
          ),
        if (id == 1)
          entry('sensor_interlock', waiting, detail: 'Enclosure door is open'),
        if (id == 1)
          entry(
            'load_filament',
            waiting,
            filaments: const [
              {
                'type': 'PETG',
                'color': '#FFFFFF',
                'color_name': 'White',
                'no_stock': false,
                'nozzle': null,
                'short': false,
                'short_trays': <Object>[],
                'required_grams': null,
              },
            ],
          ),
        if (id == 7)
          entry(
            'load_filament',
            waiting,
            filaments: const [
              {
                'type': 'PETG',
                'color': '#000000',
                'color_name': 'Black',
                'no_stock': false,
                'nozzle': null,
                'hotend_diameter': '0.6',
                'hotend_volume_type': 'High Flow',
                'short': false,
                'short_trays': <Object>[],
                'required_grams': null,
              },
            ],
          ),
      ];
      if (entries.isNotEmpty) groups.add(group(printer, null, entries));
    }
    // The X1C jobs: a spool that holds too little, on the one printer where
    // loading it lets them start.
    final x1c = [
      for (final item in pending)
        if (item['printer_id'] == null && item['target_model'] == 'X1C')
          job(item),
    ];
    if (x1c.isNotEmpty) {
      groups.add(
        group(null, 'X1C', [
          entry(
            'load_filament',
            x1c,
            filaments: const [
              {
                'type': 'PLA',
                'color': '#FF6A13',
                'color_name': 'Orange',
                'no_stock': false,
                'nozzle': null,
                'short': true,
                'short_trays': [
                  {'ams_id': 0, 'tray_id': 1, 'remaining_grams': 12.0},
                ],
                'required_grams': 30.0,
              },
              {
                'type': 'PETG',
                'color': '#1E88E5',
                'color_name': 'Blue',
                'no_stock': true,
                'nozzle': null,
                'short': false,
                'short_trays': <Object>[],
                'required_grams': null,
              },
            ],
            printers: [
              {'id': 5, 'name': rowById(_printers, 5)?['name'] ?? ''},
            ],
          ),
        ]),
      );
    }
    // A staged job with no printer and no model: the server files it under a
    // group with no name.
    final staged = [
      for (final item in pending)
        if (item['printer_id'] == null &&
            item['target_model'] == null &&
            item['manual_start'] == true)
          job(item),
    ];
    if (staged.isNotEmpty) {
      groups.add(group(null, null, [entry('start_staged', staged)]));
    }
    return {
      'count': groups.fold<int>(0, (n, g) => n + (g['entries'] as List).length),
      'groups': groups,
    };
  }

  /// The one demo printer with both live-view cameras (#3870).
  static const _twoCameraPrinterId = 6;
  String _activeCamera = 'chamber';

  bool get _detectionWaits {
    final row = rowById(_printers, _twoCameraPrinterId);
    if (row == null) return false;
    final printer = Printer.fromJson(row);
    return !printer.hasExternalCamera &&
        _activeCamera != (printer.detectionCamera?.name ?? 'chamber');
  }

  /// `POST /printers/{id}/camera/liveview`, refusals in the server's order.
  DemoResult _switchLiveview(Map<String, dynamic> row, String? camera) {
    if (camera != 'chamber' && camera != 'birdseye') {
      return demoRefuse(422, "Input should be 'chamber' or 'birdseye'");
    }
    if (Printer.fromJson(row).hasExternalCamera) {
      return demoRefuse(
        409,
        "This printer's live view uses an external camera",
      );
    }
    final status = statusData(row['id'] as int);
    if (status['connected'] != true) {
      return demoRefuse(400, 'Printer not connected');
    }
    final cameras = status['cameras'] as List? ?? const ['chamber'];
    if (!cameras.contains(camera)) {
      return demoRefuse(400, 'This printer has no $camera camera to switch to');
    }
    _activeCamera = camera!;
    return demoOk({'active_camera': camera});
  }

  static const _maxPlateReferences = 5;

  /// Printer 1 has two pictures of its empty plate; the others start with none,
  /// which is the screen's first use.
  late final Map<int, List<Map<String, dynamic>>> _plateReferences = {
    1: [
      _plateReference(0, 'Smooth PEI', 17, null),
      _plateReference(1, '', 9, null),
    ],
  };

  Map<String, dynamic> _plateReference(
    int index,
    String label,
    int daysAgo,
    String? camera,
  ) => {
    'index': index,
    'label': label,
    // Server-local, with no zone, as the real one writes it.
    'timestamp': clock
        .now()
        .subtract(Duration(days: daysAgo))
        .toIso8601String(),
    'has_image': true,
    'camera': camera,
  };

  /// `/camera/check-plate` and `/camera/plate-detection/*`. No picture comes
  /// with the check: the demo has no drawn-over frame, and the screen shows the
  /// live camera instead.
  DemoResult _plateDetection(
    Map<String, dynamic> row,
    String m,
    List<String> s,
    Map<String, String> q,
  ) {
    final id = row['id'] as int;
    final status = statusData(id);
    final camera = (status['cameras'] as List?)?.length == 2
        ? status['active_camera'] as String?
        : null;
    final all = _plateReferences.putIfAbsent(id, () => []);
    final mine = all.where(
      (r) => camera == null || (r['camera'] ?? 'chamber') == camera,
    );
    if (s.first == 'check-plate') {
      final area = camera == 'birdseye'
          ? row['plate_detection_roi_birdseye']
          : row['plate_detection_roi'];
      final failure = status['connected'] != true
          ? 'no_camera_frame'
          : all.isNotEmpty && mine.isEmpty
          ? 'no_reference_for_camera'
          : null;
      final ran = failure == null && mine.isNotEmpty;
      final busy = ran && status['state'] == 'RUNNING';
      return demoOk({
        'is_empty': !busy,
        'confidence': ran ? (busy ? 1.0 : 0.63) : 0.0,
        'difference_percent': ran ? (busy ? 17.8 : 0.4) : 0.0,
        'message': '',
        'has_debug_image': false,
        'needs_calibration': status['connected'] == true && mine.isEmpty,
        'failure_reason': failure,
        'light_warning': status['chamber_light'] != true,
        'reference_count': mine.length,
        'max_references': _maxPlateReferences,
        'camera': camera,
        'roi': area ?? {'x': 0.15, 'y': 0.35, 'w': 0.70, 'h': 0.55},
      });
    }
    if (s.length == 2 && s[1] == 'calibrate' && m == 'POST') {
      if (status['connected'] != true) {
        return demoOk(const {
          'success': false,
          'message': 'Failed to capture camera frame',
          'index': -1,
          'camera': null,
        });
      }
      if (all.length >= _maxPlateReferences) {
        all.remove(mine.firstOrNull ?? all.first);
        for (final (i, r) in all.indexed) {
          r['index'] = i;
        }
      }
      final index = all.length;
      all.add(_plateReference(index, q['label'] ?? '', 0, camera));
      return demoOk({
        'success': true,
        'message': '',
        'index': index,
        'camera': camera,
      });
    }
    if (s.length < 2 || s[1] != 'references') return demoNotFound();
    if (s.length == 2) {
      return demoOk({'references': all, 'max_references': _maxPlateReferences});
    }
    final reference = all
        .where((r) => r['index'] == int.tryParse(s[2]))
        .firstOrNull;
    if (reference == null) return demoNotFound();
    if (m == 'PUT') reference['label'] = q['label'] ?? '';
    if (m == 'DELETE') {
      all.remove(reference);
      // As the server does: the later ones move down a place.
      for (final (i, r) in all.indexed) {
        r['index'] = i;
      }
    }
    return demoOk(const {'success': true});
  }

  /// `PATCH /printers/{id}` as the server applies it: the access code is
  /// write-only, an explicit null display flag means "unchanged", and the plate
  /// count follows the capacity (a fresh capacity starts full, a lowered one
  /// clamps the count, no capacity clears it).
  DemoResult _patchPrinter(
    Map<String, dynamic> row,
    Map<String, dynamic> body,
  ) {
    // `auth_token` is write-only here as well: the real server would hand it
    // back to an updater, and nothing in the demo should ever show one.
    final update = {...body}
      ..remove('access_code')
      ..remove('auth_token');
    if (update.containsKey('plate_changer_show_count') &&
        update['plate_changer_show_count'] == null) {
      update.remove('plate_changer_show_count');
    }
    if (update.containsKey('plate_capacity') ||
        update.containsKey('plates_remaining')) {
      final capacity = update.containsKey('plate_capacity')
          ? update['plate_capacity'] as int?
          : row['plate_capacity'] as int?;
      final sent = update['plates_remaining'] as int?;
      if (capacity == null) {
        update['plates_remaining'] = null;
      } else if (sent != null) {
        if (sent > capacity) {
          return demoRefuse(
            400,
            'plates_remaining cannot exceed plate_capacity',
          );
        }
      } else if (row['plate_capacity'] == null ||
          row['plates_remaining'] == null) {
        update['plates_remaining'] = capacity;
      } else {
        update.remove('plates_remaining');
        final left = row['plates_remaining'] as int;
        if (left > capacity) update['plates_remaining'] = capacity;
      }
    }
    row.addAll(update);
    return demoOk(row);
  }

  /// `/discovery/*`: a subnet scan that is over by the time it is asked about,
  /// and one machine of each kind on it. The demo runs "in Docker", which is the
  /// mode that scans by subnet for every kind. The machines found are not in the
  /// fleet: tapping one fills the add form, whose submit then adds it.
  DemoResult? _discovery(String m, List<String> s) {
    // `discovery/<kind>/<what>` or `discovery/<what>`: the kind is the Bambu
    // scan when there is none.
    final kind = s.length > 1 && (s[1] == 'moonraker' || s[1] == 'octoprint')
        ? s[1]
        : 'bambu';
    final what = s.skip(kind == 'bambu' ? 1 : 2).join('/');
    switch (what) {
      case 'info':
        return demoOk(const {
          'is_docker': true,
          'ssdp_running': false,
          'scan_running': false,
          'subnets': ['192.168.4.0/24'],
        });
      case 'scan' when m == 'POST':
      case 'scan/stop' when m == 'POST':
        return demoOk(const {'running': false, 'scanned': 0, 'total': 0});
      case 'scan/status':
        return demoOk(const {'running': false, 'scanned': 254, 'total': 254});
      case 'printers':
        return demoOk(switch (kind) {
          'moonraker' => [
            {
              'serial': 'KLIPPER-192-168-4-92',
              'name': 'Moonraker (192.168.4.92)',
              'ip_address': '192.168.4.92',
              'model': null,
              'api_url': 'http://192.168.4.92:7125',
              'needs_auth': false,
            },
          ],
          'octoprint' => [
            {
              'serial': 'OCTOPRINT-192-168-4-93',
              'name': 'OctoPrint instance on octopi',
              'ip_address': '192.168.4.93',
              'model': null,
              'api_url': 'http://192.168.4.93:5000',
              'needs_auth': true,
            },
          ],
          _ => [
            {
              'serial': '01P00A390800099',
              'name': 'Spare X1 Carbon',
              'ip_address': '192.168.4.90',
              'model': 'BL-P001',
            },
          ],
        });
    }
    return demoNotFound();
  }

  /// `POST /printers/` as `schemas/printer.py` fills it in: a provider that is
  /// not a Bambu gets a serial made of its address and a placeholder code, an
  /// OctoPrint takes its address from its URL, and a serial already in use is a
  /// 400. The secret (`access_code`, `auth_token`) is never kept. The demo does
  /// not run the connection test, so every address answers.
  DemoResult _createPrinter(Map<String, dynamic> body) {
    // A Bambuddy knows no `provider` and adds a Bambu whatever it is sent.
    final provider = flavor == ServerFlavor.printbuddy
        ? (body['provider'] as String?) ?? 'bambu'
        : 'bambu';
    final bambu = provider == 'bambu';
    final typedHost = (body['ip_address'] as String?)?.trim() ?? '';
    final url = (body['api_url'] as String?)?.trim() ?? '';
    final host = typedHost.isNotEmpty
        ? typedHost
        : (addressOfUrl(url)?.split(':').first ?? '');
    final name = (body['name'] as String?)?.trim() ?? '';
    if (name.isEmpty || host.isEmpty && provider != 'octoprint') {
      return demoRefuse(422, 'name and address are required');
    }
    final String serial;
    if (bambu) {
      serial = ((body['serial_number'] as String?) ?? '').trim().toUpperCase();
    } else {
      final prefix = switch (provider) {
        'prusalink' => 'PRUSALINK',
        'prusaconnect' => 'PRUSACONNECT',
        'elegoo_sdcp' => 'ELEGOO-SDCP',
        'octoprint' => 'OCTOPRINT',
        _ => 'KLIPPER',
      };
      final tail = host
          .toUpperCase()
          .replaceAll(RegExp(r'[^A-Z0-9]'), '-')
          .replaceAll(RegExp(r'^-+|-+$'), '');
      serial = '$prefix-$tail';
    }
    if (serial.isEmpty) return demoRefuse(422, 'serial_number is required');
    if (_fleet.any((p) => p['serial_number'] == serial)) {
      return demoRefuse(400, 'Printer with this serial number already exists');
    }
    final id =
        _fleet.fold<int>(0, (top, p) => math.max(top, p['id'] as int)) + 1;
    final row = <String, dynamic>{
      'id': id,
      'name': name,
      'serial_number': serial,
      'ip_address': host,
      'access_code': bambu ? '' : provider,
      if (!bambu) ...{
        'provider': provider,
        'api_url': url.isEmpty ? null : url,
        'provider_options': body['provider_options'],
        'power_watts': body['power_watts'],
      },
      'model': body['model'],
      'location': body['location'],
      'auto_archive': body['auto_archive'] ?? true,
      'is_active': true,
      'nozzle_count': 1,
      'custom_image_filename': null,
    };
    _fleet.add(row);
    return demoOk(row);
  }

  /// A printer added in the demo: what a machine of its provider reports idle,
  /// under the name it was given. A Bambu has no stand-in status to borrow, so it
  /// reads as not connected, as an unreachable one does. An id nothing lists is
  /// the A1 mini every unknown id has always been.
  Map<String, dynamic> _statusAdded(Map<String, dynamic>? row) {
    if (row == null) {
      return const {
        'name': 'A1 mini',
        'model': 'A1 mini',
        'connected': false,
        'state': null,
      };
    }
    final name = row['name'] as String? ?? '';
    return switch (row['provider']) {
      'klipper' ||
      'mainsail' ||
      'fluidd' => {..._statusKlipper(), 'name': name},
      'octoprint' => {..._statusOctoprint(), 'name': name},
      _ => {
        'name': name,
        'model': row['model'],
        'connected': false,
        'state': null,
      },
    };
  }

  /// Full status for the REST endpoint (`id`+`name` included).
  /// For WS frames use [statusData] (id travels as `printer_id`).
  Map<String, dynamic> statusJson(int printerId) => {
    'id': printerId,
    ...statusData(printerId),
  };

  /// Status payload without `id` — the WS `data` shape.
  Map<String, dynamic> statusData(int printerId) => _withSlotConfig(printerId, {
    ...switch (printerId) {
      1 => _statusPrinting(),
      2 => _maybePrinting(2, _statusIdle(), 'Mop station'),
      4 => _maybePrinting(4, _statusAccessoryFans(), 'Server rack – plate 17'),
      5 => _maybePrinting(5, _statusSecondX1c(), 'Server rack – plate 22'),
      6 => _maybePrinting(6, _statusDualNozzle(), 'Gear set'),
      7 => _statusH3c(),
      8 => _statusP3c(),
      9 => _maybePrinting(9, _statusKlipper(), 'Voron cube', http: true),
      10 => _maybePrinting(10, _statusOctoprint(), 'Benchy', http: true),
      11 => _statusSnapmakerU1(),
      // Printer 3, and anything the fleet does not list. Written as the
      // fallback rather than as `3 =>` because an id that reached here at all
      // is one nothing should have asked about.
      _ => _statusAdded(rowById(_printers, printerId)),
    },
    // Written for every printer, null where none is bound, as the server does.
    'panda_breath': printerId == 2 ? _pandaBreathJson() : null,
    // Likewise (#4064).
    'air_purifier': printerId == _purifierPrinterId ? _purifierJson() : null,
    // Likewise (#3839).
    'queue_preheat': null,
    if (printerId == _preheatPrinterId && _preheating) ..._preheatStatus(),
    // A finished print that still waits for its plate to be cleared (#2860's
    // per-printer policy is on for printer 3, so the gate is up there).
    if (_plateAwaiting.contains(printerId)) 'awaiting_plate_clear': true,
  });

  /// The second X1C soaks for the queue's job [_preheatJobId] until that job
  /// is started, cancelled or removed, or the printer is set printing.
  static const _preheatPrinterId = 5;
  static const _preheatJobId = 110;
  static const _preheatSoakSeconds = 600;

  bool get _preheating =>
      !_printsNow(_preheatPrinterId) &&
      rowById(_queue, _preheatJobId)?['status'] == 'pending';

  Map<String, dynamic> _preheatStatus() => {
    'queue_preheat': {
      'queue_item_id': _preheatJobId,
      'created_by_id': null,
      'job_name': 'Server rack – plate 12',
      'stage': 'soak',
      'bed_target': 90,
      'chamber_target': 45,
      'chamber_measured': true,
      'soak_seconds': _preheatSoakSeconds,
      // Starts over once it runs out, so the demo never stands at zero.
      'soak_ends_at': isoUtc(
        clock.now().add(
          Duration(
            seconds: _preheatSoakSeconds - _elapsedSec % _preheatSoakSeconds,
          ),
        ),
      ),
      'timed_out': false,
      'bed_reached': null,
      'chamber_reached': null,
    },
    'temperatures': {
      'nozzle': _r1(31 + _wiggle(0.3, phase: 25)),
      'nozzle_target': 0.0,
      'bed': _r1(90 + _wiggle(0.4, phase: 60)),
      'bed_target': 90.0,
      'chamber': _r1(45 + _wiggle(0.4, phase: 80)),
    },
  };

  Map<String, dynamic> _pandaBreathJson() {
    final drying = _pandaOn && _pandaMode == 'filament drying';
    return {
      'device_id': 'pb-demo',
      'online': true,
      'chamber_temp': _r1(
        _pandaOn ? _pandaTarget - 2 + _wiggle(0.8, phase: 45) : 27,
      ),
      'target_temp': _pandaTarget.toDouble(),
      'work_on': _pandaOn,
      'mode': _pandaMode,
      'filament_drying_mode': drying ? 'PLA' : null,
      'drying_running': drying,
      'drying_remaining_min': drying ? 95.0 : null,
    };
  }

  static const _purifierPrinterId = 8;

  Map<String, dynamic> _purifierJson() => {
    'mode': _purifierMode.wire,
    'pm25': 12 + _wiggle(3, phase: 35).round(),
    'fan_rpm': switch (_purifierMode) {
      AirPurifierMode.off => 0,
      AirPurifierMode.silent => 900,
      AirPurifierMode.standard => 1500,
      AirPurifierMode.auto => 1800,
      AirPurifierMode.max => 2600,
    },
    'filter_used': 180,
    'filter_life': 720,
    'filter_used_percent': 25,
  };

  /// The route's checks in its order: the mode (422 when missing, else 400),
  /// then a purifier on the printer.
  DemoResult _airPurifierCommand(int pid, String? wire) {
    if (wire == null) return demoRefuse(422, 'Field required: mode');
    final mode = enumByWire(AirPurifierMode.values, wire, (m) => m.wire);
    if (mode == null) {
      return demoRefuse(
        400,
        "Mode must be 'auto', 'max', 'standard', 'silent' or 'off'",
      );
    }
    if (pid != _purifierPrinterId) {
      return demoRefuse(400, 'This printer does not report an air purifier');
    }
    _purifierMode = mode;
    return demoOk(const {'success': true});
  }

  /// Mirrors the route's checks in its order: the body's validation (422),
  /// exactly one field (400), then a heater on the printer (404).
  DemoResult _pandaBreathCommand(int pid, Map<String, dynamic> body) {
    bool valid(String key, Object value) => switch (key) {
      'work_on' => value is bool,
      'mode' => PandaBreathMode.values.any((m) => m.wire == value),
      _ => value is int && value >= 0 && value <= pandaBreathMaxTargetC,
    };
    // Unknown keys are dropped and nulls mean "not sent", as in Pydantic.
    final changes = {
      for (final MapEntry(:key, :value) in body.entries)
        if (value != null &&
            const {'work_on', 'mode', 'target_temp'}.contains(key))
          key: value as Object,
    };
    for (final MapEntry(:key, :value) in changes.entries) {
      if (!valid(key, value)) return demoRefuse(422, 'Invalid $key');
    }
    if (changes.length != 1) {
      return demoRefuse(400, 'Send exactly one of work_on, mode, target_temp');
    }
    if (pid != 2) {
      return demoRefuse(404, 'No Panda Breath is bound to this printer');
    }
    switch (changes.entries.single) {
      case MapEntry(key: 'work_on', :final bool value):
        _pandaOn = value;
      case MapEntry(key: 'mode', :final String value):
        _pandaMode = value;
      case MapEntry(key: 'target_temp', :final int value):
        _pandaTarget = value;
    }
    return demoOk(const {'success': true});
  }

  /// Lays whatever the slot sheet wrote over the generated trays.
  ///
  /// Applied here rather than in the tray builders so both the REST poll and
  /// the WS frame carry it — a demo write that only one of them saw would flip
  /// back and forth as the two arrive.
  Map<String, dynamic> _withSlotConfig(
    int printerId,
    Map<String, dynamic> status,
  ) {
    if (_slotConfig.isEmpty) return status;
    final units = status['ams'];
    if (units is! List) return status;
    return {
      ...status,
      'ams': [
        for (final unit in units)
          if (unit is! Map<String, dynamic>)
            unit
          else
            {
              ...unit,
              'tray': [
                for (final tray in (unit['tray'] as List? ?? const []))
                  if (tray is! Map<String, dynamic>)
                    tray
                  else
                    {
                      ...tray,
                      ...?_slotConfig['$printerId:${unit['id']}:${tray['id']}'],
                    },
              ],
            },
      ],
    };
  }

  /// Small deterministic wiggle so temperatures/power look alive.
  double _wiggle(double amplitude, {int periodSec = 90, int phase = 0}) {
    final t = (_nowSec() + phase) * 2 * math.pi / periodSec;
    return math.sin(t) * amplitude;
  }

  double _r1(double v) => (v * 10).roundToDouble() / 10;

  /// What the server's `next_pause` says at [frac] of the print: the first pause
  /// on a layer above the one printing, and the minutes to it, which the demo's
  /// even pace makes the share of the cycle between here and there. Null once
  /// the last pause is behind.
  Map<String, dynamic>? _nextPause(double frac) {
    final layer = (frac * _totalLayers).floor();
    for (final at in _demoPauseLayers) {
      if (at > layer) {
        return {
          'layer': at,
          'minutes': ((at / _totalLayers - frac) * _printCycleSec / 60).ceil(),
        };
      }
    }
    return null;
  }

  /// An idle fixture with a print laid over it, for the machines that only run
  /// one because the setting asked for several.
  Map<String, dynamic> _maybePrinting(
    int id,
    Map<String, dynamic> idle,
    String job, {
    bool http = false,
  }) {
    if (!_printsNow(id)) return idle;
    // Each machine sits at its own point in the cycle. Identical percentages
    // would hide the one thing several printers are here to show: a different
    // ETA on each, and an average that is none of them.
    final frac = ((_elapsedSec + id * 900) % _printCycleSec) / _printCycleSec;
    if (http) {
      // Its own point in the cycle: `id * 900` puts the Ender where the P2S is.
      final httpFrac =
          ((_elapsedSec + id * 900 + 450) % _printCycleSec) / _printCycleSec;
      // As a Klipper and an OctoPrint report a print (captured on the stand-ins,
      // test/fixtures/printbuddy/status_*_printing.json): the file and the
      // percent, no layers and no time left, no slicer pauses.
      return {
        ...idle,
        'state': 'RUNNING',
        'current_print': '$job.gcode',
        'subtask_name': '$job.gcode',
        'gcode_file': '$job.gcode',
        'progress': _r1(httpFrac * 100),
        'temperatures': {
          ...idle['temperatures'] as Map<String, dynamic>,
          'nozzle': _r1(215 + _wiggle(1.2, phase: id * 20)),
          'nozzle_target': _nozzleTarget[id] ?? 215.0,
          'bed': _r1(60 + _wiggle(0.5, phase: 30 + id * 20)),
          'bed_target': _bedTarget[id] ?? 60.0,
        },
      };
    }
    return {
      ...idle,
      'state': 'RUNNING',
      'current_print': '$job.3mf',
      'subtask_name': job,
      'cover_url': '/api/v1/printers/$id/cover',
      'gcode_file': '/data/Metadata/plate_1.gcode',
      'progress': _r1(frac * 100),
      'remaining_time': (_printCycleSec * (1 - frac) / 60).ceil(),
      'layer_num': (frac * _totalLayers).floor(),
      'total_layers': _totalLayers,
      'next_pause': _nextPause(frac),
      'temperatures': {
        ...idle['temperatures'] as Map<String, dynamic>,
        'nozzle': _r1(220 + _wiggle(1.4, phase: id * 20)),
        'nozzle_target': _nozzleTarget[id] ?? 220.0,
        'bed': _r1(65 + _wiggle(0.6, phase: 30 + id * 20)),
        'bed_target': _bedTarget[id] ?? 65.0,
      },
      'cooling_fan_speed': 85,
    };
  }

  Map<String, dynamic> _statusPrinting() {
    // "Nobody is printing" reaches this fixture as the stop it already knows.
    final stopped = _stopped || !_printsNow(1);
    final elapsed = _elapsedSec;
    final frac = elapsed / _printCycleSec;
    final printing = !stopped;
    // Paused print keeps temperatures at target; only fans/motion stop.
    final heating = printing;
    final moving = printing && !_paused;

    return {
      'name': 'X1 Carbon',
      'model': 'X1C',
      'connected': true,
      'state': stopped ? 'IDLE' : (_paused ? 'PAUSE' : 'RUNNING'),
      'current_print': printing ? 'Bag dispenser.3mf' : null,
      'subtask_name': printing ? 'Bag dispenser' : null,
      'gcode_file': printing ? '/data/Metadata/plate_1.gcode' : null,
      'progress': printing ? _r1(frac * 100) : 0,
      'remaining_time': printing ? ((_printCycleSec - elapsed) / 60).ceil() : 0,
      'layer_num': printing ? (frac * _totalLayers).floor() : 0,
      'total_layers': printing ? _totalLayers : 0,
      'next_pause': printing && !_paused ? _nextPause(frac) : null,
      'temperatures': {
        'nozzle': _r1(heating ? 220 + _wiggle(1.4) : 152),
        'nozzle_target': _nozzleTarget[1] ?? (heating ? 220.0 : 0.0),
        'bed': _r1(heating ? 65 + _wiggle(0.6, phase: 30) : 48),
        'bed_target': _bedTarget[1] ?? (heating ? 65.0 : 0.0),
        'chamber': _r1(33 + _wiggle(0.8, phase: 60)),
        'nozzle_heating': false,
        'bed_heating': false,
        'chamber_heating': false,
      },
      'cooling_fan_speed': _fanSpeeds['part'] ?? (moving ? 70 : 0),
      'big_fan1_speed': _fanSpeeds['aux'] ?? (moving ? 40 : 0),
      'big_fan2_speed': _fanSpeeds['chamber'] ?? (moving ? 60 : 0),
      'heatbreak_fan_speed': heating ? 90 : 0,
      'speed_level': _speedLevel[1] ?? 2,
      'chamber_light': _chamberLight[1] ?? true,
      'airduct_mode': _airductMode[1] ?? 0,
      'wifi_signal': -52,
      'door_open': false,
      'ams_exists': true,
      'ams': [_amsUnit1()],
      'vt_tray': const <Object>[],
      'tray_now': printing ? 1 : 255,
      // The job started on AMS-A slot 4, which ran out; Filament Backup moved
      // it to slot 2, which the queue row's chip follows.
      'tray_change_log': printing
          ? const [
              [3, 0],
              [1, 40],
            ]
          : const <Object>[],
      'active_extruder': 0,
      'ams_status_main': 0,
      'ams_status_sub': 0,
      'hms_errors': const <Object>[],
      'firmware_version': '01.08.02.00',
      'cover_url': printing ? '/api/v1/printers/1/cover' : null,
      'supports_chamber_heater': false,
      'supports_drying': true,
      'current_plate_id': 1,
      'awaiting_plate_clear': false,
      'printable_objects_count': 4,
      'sdcard': true,
      'ipcam': true,
    };
  }

  /// What a connected, idle printer of the demo reports. Each machine spreads it
  /// first and then writes what is its own, which wins.
  Map<String, dynamic> _idleReport(int id) => {
    'connected': true,
    // Sent on every printer, true on the ones that heat their chamber.
    'supports_chamber_heater': false,
    'state': 'IDLE',
    'current_print': null,
    'gcode_file': null,
    'progress': 0,
    'remaining_time': 0,
    'layer_num': 0,
    'total_layers': 0,
    'cooling_fan_speed': 0,
    'big_fan1_speed': 0,
    'big_fan2_speed': 0,
    'heatbreak_fan_speed': 0,
    'speed_level': _speedLevel[id] ?? 2,
    'chamber_light': _chamberLight[id] ?? false,
    'door_open': false,
    'ams_exists': true,
    'tray_now': 255,
    'active_extruder': 0,
    'hms_errors': const <Object>[],
    'cover_url': null,
    'awaiting_plate_clear': false,
    'sdcard': true,
    'ipcam': true,
  };

  Map<String, dynamic> _statusIdle() => {
    ..._idleReport(2),
    'name': 'P1S',
    'model': 'P1S',
    'temperatures': {
      'nozzle': _r1(23.8 + _wiggle(0.3, phase: 10)),
      'nozzle_target': 0.0,
      'bed': _r1(23.5 + _wiggle(0.2, phase: 45)),
      'bed_target': 0.0,
    },
    'wifi_signal': -61,
    'ams': [_amsUnit2()],
    'vt_tray': const <Object>[],
    'firmware_version': '01.07.01.00',
    'supports_drying': false,
  };

  /// The second X1C: idle, and loaded with PLA only.
  ///
  /// The filament is the point. Printer 1 is the other X1C and carries PETG,
  /// so a pipeline whose filament preset is PETG makes the class report read
  /// "1 of 2 ready" with this machine's own `filament_type_mismatch` under it —
  /// the state the per-printer breakdown exists for, and one that needs two
  /// machines of one model to reach.
  Map<String, dynamic> _statusSecondX1c() => {
    ..._idleReport(5),
    'name': 'X1 Carbon #2',
    'model': 'X1C',
    'temperatures': {
      'nozzle': _r1(24.1 + _wiggle(0.3, phase: 25)),
      'nozzle_target': 0.0,
      'bed': _r1(23.9 + _wiggle(0.2, phase: 60)),
      'bed_target': 0.0,
      'chamber': _r1(25.0 + _wiggle(0.3, phase: 80)),
    },
    'wifi_signal': -54,
    'ams': [_amsUnitPlaOnly()],
    'vt_tray': const <Object>[],
    'firmware_version': '01.08.02.00',
    'supports_drying': true,
  };

  /// An idle H2D: `nozzle_2` in the temperatures is what says it has two heads
  /// (the plain `nozzle` key is the left one), and it has a chamber heater.
  Map<String, dynamic> _statusDualNozzle() => {
    ..._idleReport(_twoCameraPrinterId),
    'cameras': const ['chamber', 'birdseye'],
    'active_camera': _activeCamera,
    'name': 'H2D',
    'model': 'H2D',
    'temperatures': {
      'nozzle': _r1(24.6 + _wiggle(0.3, phase: 35)),
      'nozzle_target': 0.0,
      'nozzle_2': _r1(24.2 + _wiggle(0.3, phase: 55)),
      'nozzle_2_target': 0.0,
      'bed': _r1(24.0 + _wiggle(0.2, phase: 70)),
      'bed_target': 0.0,
      'chamber': _r1(25.4 + _wiggle(0.3, phase: 90)),
      'chamber_target': 0.0,
    },
    'airduct_mode': _airductMode[6] ?? 0,
    'wifi_signal': -49,
    'ams': [_amsUnitPlaOnly()],
    // Both holders of a dual machine, the left one loaded: with the four AMS
    // slots they are the six tiles the compact view lays out.
    'vt_tray': [
      {
        'id': 254,
        'tray_type': 'TPU',
        'tray_sub_brands': 'TPU 95A HF',
        'tray_color': '4FAE7AFF',
        'tray_info_idx': 'GFU01',
        'remain': 71,
      },
      {'id': 255, 'tray_type': '', 'tray_color': '', 'remain': 0},
    ],
    // The left head, which is the plain `nozzle` key and the one a print here
    // heats ([_maybePrinting] sets only that one): index 0 is the right head,
    // `nozzle_2`, which would be marked active while it sat cold.
    'active_extruder': 1,
    // The two heads' own figures, as a H2D sends them: id 0 is the right one
    // (`nozzle_2`), id 1 the left, and neither is a rack dock. The left one
    // reports no wear, which the sheet has to leave out.
    'nozzle_rack': [
      {
        'id': 0,
        'nozzle_type': 'HS01',
        'nozzle_diameter': '0.6',
        'wear': 18,
        'print_time_s': 7320,
        'stat': 1,
        'max_temp': 300,
        'serial_number': '09K00A9H2D0R001',
      },
      {
        'id': 1,
        'nozzle_type': 'HH01',
        'nozzle_diameter': '0.4',
        'wear': null,
        'print_time_s': 3661,
        'stat': 1,
        'max_temp': 300,
        'serial_number': '09K00A9H2D0L001',
      },
    ],
    'firmware_version': '01.01.00.00',
    'supports_chamber_heater': true,
    'supports_drying': true,
  };

  /// The H3C as the server reports the live capture in `test_h3c_ams3h.py`:
  /// slot 6's filament loaded and its hotend on the toolhead, slot 7 empty.
  Map<String, dynamic> _statusH3c() {
    const colours = [
      'DE4343FF',
      'FFFFFFFF',
      '757575FF',
      '000000FF',
      '0178BFFF',
      'AE96D4FF',
      'F7D959FF',
      null,
      '61C680FF',
    ];
    final dryLeft = _dryLeft(ams3hUnit);
    final drying = dryLeft > 0;
    return {
      ..._idleReport(7),
      'name': 'H3C',
      'model': 'H3C',
      'temperatures': {
        'nozzle': _r1(25.1 + _wiggle(0.3, phase: 15)),
        'nozzle_target': 0.0,
        'bed': _r1(24.4 + _wiggle(0.2, phase: 40)),
        'bed_target': 0.0,
        'chamber': _r1(26.0 + _wiggle(0.3, phase: 65)),
        'chamber_target': 0.0,
      },
      'airduct_mode': _airductMode[7] ?? 0,
      'wifi_signal': -55,
      'ams': [
        {
          'id': ams3hUnit,
          'ams_type': AmsType.zmultiA,
          'module_type': 'n10a',
          'humidity': 33,
          'temp': 27.6,
          'dry_time': dryLeft,
          'dry_status': drying ? 2 : 0,
          ..._dryCycleOf(ams3hUnit, dryLeft),
          'dryer_slots': const [5, 7],
          'dryer_humidity': drying ? 25 : 31,
          'dryer_temp': drying ? 55.5 : 27.9,
          'tray': [
            for (final (i, colour) in colours.indexed)
              colour == null
                  ? {'id': i, 'state': 9}
                  : {
                      'id': i,
                      'tray_type': 'PLA',
                      'tray_sub_brands': 'PLA Basic',
                      'tray_color': colour,
                      'tray_info_idx': 'GFA00',
                      'remain': 40 + i * 6,
                      // Slot 6 is the one on the toolhead.
                      if (i == 6) 'state': ams3hTrayInHotend,
                    },
          ],
        },
      ],
      // One input per hotend, Ext-6 loaded.
      'vt_tray': [
        for (var id = rackExternalFirst; id <= 255; id++)
          id == 250
              ? {
                  'id': id,
                  'tray_type': 'PETG',
                  'tray_sub_brands': 'PETG HF',
                  'tray_color': '2FBF5AFF',
                  'remain': -1,
                }
              : {'id': id, 'tray_type': '', 'tray_color': '', 'remain': 0},
      ],
      'tray_now': globalTrayId(amsId: ams3hUnit, trayId: 6),
      'nozzle_rack': [
        for (var i = 0; i < maxRackSlotCount; i++)
          {
            // The toolhead's nozzle reports id 0 and its home in addr_id.
            'id': i == 6 ? 0 : 16 + i,
            'addr_id': i,
            'nozzle_type': switch (i) {
              3 => 'HH01',
              7 => 'HT01',
              _ => 'HS01',
            },
            'nozzle_diameter': i == 3 ? '0.6' : '0.4',
            'filament_color': colours[i] ?? '00000000',
            'filament_type': colours[i] == null ? '' : 'PLA',
            // What each nozzle reports about itself: the mounted one has
            // printed longest, 7 is a newer nozzle, and 8 reports no print time
            // (older firmware), so the card has to leave that row out.
            'wear': [12, 8, 21, 3, 15, 30, 44, 0, 6][i],
            'print_time_s': i == 8
                ? null
                : [14400, 90061, 7320, 600, 28800, 3600, 172800, 0][i],
            'stat': i == 6 ? 1 : 0,
            'max_temp': i == 7 ? 300 : 280,
            'serial_number': '0K00A9${i}C3X00${i + 1}',
          },
      ],
      'firmware_version': '01.01.03.00',
      'supports_chamber_heater': true,
      'supports_drying': true,
    };
  }

  /// The P3C as the server reports the live capture in `test_p3c_ams3p.py`:
  /// slots 1-5 loaded, 6 and 7 empty, the hotend of slot 5 on the toolhead.
  /// The AMS 3P says state 27 for every slot; `in_hotend` tells them apart.
  Map<String, dynamic> _statusP3c() {
    const colours = [
      '00AE42FF',
      '5E43B7FF',
      'F4EE2AFF',
      'FFFFFFFF',
      'BB3D43FF',
    ];
    return {
      ..._idleReport(8),
      'name': 'P3C',
      'model': 'P3C',
      'temperatures': {
        'nozzle': _r1(24.8 + _wiggle(0.3, phase: 25)),
        'nozzle_target': 0.0,
        'bed': _r1(24.1 + _wiggle(0.2, phase: 50)),
        'bed_target': 0.0,
        // A sensor and no heater.
        'chamber': _r1(25.7 + _wiggle(0.3, phase: 70)),
      },
      'airduct_mode': _airductMode[8] ?? 0,
      'wifi_signal': -52,
      'ams': [
        {
          'id': ams3pUnit,
          'ams_type': AmsType.zmultiB,
          'module_type': 'n11a',
          'humidity': 27,
          'temp': 33.0,
          'tray': [
            for (var i = 0; i < rackSlotCount(AmsType.zmultiB); i++)
              i < colours.length
                  ? {
                      'id': i,
                      'state': ams3hTrayInHotend,
                      'in_hotend': i == 4,
                      'tray_type': 'PLA',
                      'tray_sub_brands': 'PLA Basic',
                      'tray_color': colours[i],
                      'tray_info_idx': 'GFA00',
                      'remain': 93 - i * 11,
                    }
                  : {'id': i, 'state': ams3hTrayInHotend, 'in_hotend': false},
          ],
        },
      ],
      // One input per hotend, Ext-1 to Ext-7, all empty.
      'vt_tray': [
        for (var id = 249; id <= 255; id++)
          {'id': id, 'tray_type': '', 'tray_color': '', 'remain': 0},
      ],
      'tray_now': globalTrayId(amsId: ams3pUnit, trayId: 4),
      'nozzle_rack': [
        for (var i = 0; i < colours.length; i++)
          {
            'id': i == 4 ? 0 : 16 + i,
            'addr_id': i,
            'nozzle_type': 'HS01',
            'nozzle_diameter': '0.4',
            'filament_color': colours[i],
            'filament_type': 'PLA',
            'wear': 4 + i * 6,
            'print_time_s': 3600 * (i + 1),
            'stat': i == 4 ? 1 : 0,
            'max_temp': 300,
            'serial_number': '33189${i}P3C00${i + 1}',
          },
      ],
      'firmware_version': '01.01.00.00',
      'supports_drying': false,
    };
  }

  /// P2S wearing both accessory fan kits: `left_aux_fan_speed` is reported
  /// (airduct part 10 present) and `exhaust_fan_present` is true (part 3), so
  /// the card shows four fan tiles with the enclosure one labelled "Exhaust".
  /// A base P2S sends the same payload with `left_aux_fan_speed: null` and
  /// `exhaust_fan_present: false`, which hides both.
  /// What a Printbuddy reports for a machine that is not a Bambu, idle: temperatures
  /// and a state, and **none** of what a Bambu has (no AMS, no HMS, no door — the
  /// server sends a constant `door_open: false` — and a light it either says it
  /// lacks or says nothing about).
  Map<String, dynamic> _httpPrinterIdle({
    required String name,
    required double nozzle,
    required double bed,
    bool? chamberLightSupported,
  }) => {
    'name': name,
    'connected': true,
    'state': 'IDLE',
    'current_print': null,
    'gcode_file': null,
    'progress': 0.0,
    'remaining_time': 0,
    'layer_num': 0,
    'total_layers': 0,
    'temperatures': {
      'nozzle': _r1(nozzle + _wiggle(0.3, phase: 20)),
      'nozzle_target': 0.0,
      'bed': _r1(bed + _wiggle(0.2, phase: 55)),
      'bed_target': 0.0,
    },
    'cover_url': null,
    'hms_errors': const <Object>[],
    'ams': const <Object>[],
    'ams_exists': false,
    'vt_tray': const <Object>[],
    'door_open': false,
    'chamber_light': false,
    'chamber_light_supported': chamberLightSupported,
    'chamber_heater_supported': false,
    'supports_chamber_heater': false,
    'supports_drying': false,
    'awaiting_plate_clear': false,
    'tool_slots': const <Object>[],
    'wifi_signal': null,
  };

  /// A Moonraker: it reports where the toolhead is and the Z offset, and says
  /// it has no chamber light.
  Map<String, dynamic> _statusKlipper() => {
    ..._httpPrinterIdle(
      name: 'Voron 2.4',
      nozzle: 24.1,
      bed: 23.7,
      chamberLightSupported: false,
    ),
    'position': {'x': 175.0, 'y': 175.0, 'z': 20.0},
    'z_offset': 0.0,
  };

  /// An OctoPrint: temperatures and a state, and a light it does not say anything
  /// about (`null`, which is not a light).
  Map<String, dynamic> _statusOctoprint() =>
      _httpPrinterIdle(name: 'Ender 3 (OctoPrint)', nozzle: 22.4, bed: 22.0);

  /// A Snapmaker U1: four tool heads whose feeders arrive as one `ams` unit,
  /// named by the server (`Snapmaker U1 Feeders`), colours as `#RRGGBB` and an
  /// unknown remaining amount as -1 — the shape the Printbuddy source builds.
  Map<String, dynamic> _statusSnapmakerU1() {
    Map<String, dynamic> feeder(
      int i,
      String type,
      String sub,
      String color, {
      bool loaded = true,
      bool active = false,
    }) => {
      'id': i,
      'slot': 'U1-E$i',
      'tray_type': loaded ? type : '',
      'tray_sub_brands': loaded ? sub : '',
      'tray_color': loaded ? color : null,
      'remain': -1,
      'active': active,
      'state': loaded ? 11 : 9,
      'tray_uuid': 'snapmaker-u1-e$i',
      'tag_uid': '',
      'filament_detected': loaded,
      'loaded_to_feeder': loaded,
      'loaded_to_extruder': active,
    };
    return {
      ..._httpPrinterIdle(
        name: 'Snapmaker U1',
        nozzle: 25.0,
        bed: 24.0,
        chamberLightSupported: false,
      ),
      'ams_exists': true,
      'tray_now': 1,
      'active_extruder': 1,
      'nozzles': [
        for (var i = 0; i < 4; i++)
          {'nozzle_type': '', 'nozzle_diameter': '0.4'},
      ],
      'ams': [
        {
          'id': 0,
          'name': 'Snapmaker U1 Feeders',
          'module_type': 'snapmaker_u1',
          'tray': [
            feeder(0, 'PLA', 'Snapmaker PLA', '#E72F1D'),
            feeder(1, 'PETG', '', '#1D6FE7', active: true),
            feeder(2, '', '', '', loaded: false),
            feeder(3, 'PLA', 'Silk', '#F2C500'),
          ],
        },
      ],
    };
  }

  Map<String, dynamic> _statusAccessoryFans() => {
    ..._idleReport(4),
    'name': 'P2S',
    'model': 'P2S',
    'temperatures': {
      'nozzle': _r1(24.1 + _wiggle(0.3, phase: 20)),
      'nozzle_target': 0.0,
      'bed': _r1(23.9 + _wiggle(0.2, phase: 55)),
      'bed_target': 0.0,
      'chamber': _r1(25.4 + _wiggle(0.4, phase: 75)),
    },
    'cooling_fan_speed': _fanSpeeds['part'] ?? 0,
    'big_fan1_speed': _fanSpeeds['aux'] ?? 0,
    'left_aux_fan_speed': _fanSpeeds['aux2'] ?? 0,
    'big_fan2_speed': _fanSpeeds['chamber'] ?? 0,
    'exhaust_fan_present': true,
    'airduct_mode': _airductMode[4] ?? 0,
    'wifi_signal': -49,
    'ams_exists': false,
    'ams': const <Object>[],
    'vt_tray': const <Object>[],
    'firmware_version': '01.02.00.00',
    'supports_drying': false,
  };

  /// [tagUid] / [trayUuid] are what the AMS read off an RFID spool. Null on a
  /// third-party spool and on an empty slot, exactly as the server sends it —
  /// it nulls the firmware's empty and all-zero tags before they leave.
  Map<String, dynamic> _tray(
    int id,
    String? color,
    String? type, {
    String? subBrand,
    String? idName,
    String? infoIdx,
    int remain = -1,
    String? tagUid,
    String? trayUuid,
    bool present = false,
  }) => {
    'id': id,
    'tray_color': color,
    'tray_type': type,
    'tray_sub_brands': subBrand ?? '',
    'tray_id_name': idName ?? '',
    'tray_info_idx': infoIdx ?? '',
    'remain': remain,
    'tag_uid': tagUid,
    'tray_uuid': trayUuid,
    'nozzle_temp_min': type == null ? null : '190',
    'nozzle_temp_max': type == null ? null : '240',
    // [present]: a spool the AMS sees but nobody named — "?" on the card.
    'state': type == null && !present ? 9 : 11,
  };

  /// Whether an AMS tray reports the firmware's empty states, 9 or 10.
  static bool _readsEmpty(Map<String, dynamic> status, int amsId, int trayId) {
    for (final unit in (status['ams'] as List? ?? const [])) {
      if (unit['id'] != amsId) continue;
      for (final tray in (unit['tray'] as List? ?? const [])) {
        if (tray['id'] == trayId) {
          return tray['state'] == 9 || tray['state'] == 10;
        }
      }
    }
    return false;
  }

  // --- AMS slot configuration ---

  /// Long printer-preset name → short model code, as `/slicer/printer-models`
  /// serves it. The picker matches preset names against this.
  static const _printerModels = {
    'Bambu Lab X1 Carbon': 'X1C',
    'Bambu Lab X1': 'X1',
    'Bambu Lab P1S': 'P1S',
    'Bambu Lab P2S': 'P2S',
    'Bambu Lab A1 mini': 'A1M',
  };

  /// Bambu's built-in filament table. The ids match what the demo trays report,
  /// so a configured slot reopens on the preset it is actually set to.
  static const _builtinFilaments = [
    {'filament_id': 'GFA00', 'name': 'Bambu PLA Basic'},
    {'filament_id': 'GFA01', 'name': 'Bambu PLA Matte'},
    {'filament_id': 'GFA05', 'name': 'Bambu PLA Silk'},
    {'filament_id': 'GFG02', 'name': 'Bambu PETG HF'},
    {'filament_id': 'GFB00', 'name': 'Bambu ABS'},
    {'filament_id': 'GFU01', 'name': 'Bambu TPU 95A'},
    {'filament_id': 'GFL99', 'name': 'Generic PLA'},
    {'filament_id': 'GFG99', 'name': 'Generic PETG'},
    {'filament_id': 'GFB99', 'name': 'Generic ABS'},
  ];

  /// `POST /cloud/filament-info`: an entry for every id asked, named from the
  /// built-in table and empty where it has none, as the server answers without
  /// a cloud login. The detailed rows lead with these names.
  Map<String, dynamic> _filamentInfo(Object? ids) {
    final names = {
      for (final f in _builtinFilaments) f['filament_id']!: f['name']!,
    };
    return {
      for (final id in (ids is List ? ids : const []).whereType<String>())
        id: {'name': names[id] ?? '', 'k': null},
    };
  }

  /// Presets imported from a slicer bundle. The P1S one is here to show the
  /// printer filter doing something on the X1C card, and the ASA one to show a
  /// preset that declares no compatibility staying visible anyway.
  /// A local preset states its own range; Bambu's go by the material in their
  /// name.
  Map<String, dynamic> _presetNozzleRange(String preset) {
    for (final local in _localPresets) {
      if ('${local['id']}' != preset) continue;
      return {
        'nozzle_temp_min': local['nozzle_temp_min'],
        'nozzle_temp_max': local['nozzle_temp_max'],
        'source': 'local',
      };
    }
    final range = nozzleTemperaturesFor(
      _builtinFilaments.firstWhere(
        (f) => f['filament_id'] == preset,
        orElse: () => {'name': preset},
      )['name']!,
    );
    return {
      'nozzle_temp_min': range.min,
      'nozzle_temp_max': range.max,
      'source': 'system',
    };
  }

  static const _localPresets = [
    {
      'id': 1,
      'name': 'eSUN PLA+ @BBL X1C',
      'filament_type': 'PLA',
      'nozzle_temp_min': 205,
      'nozzle_temp_max': 225,
      'compatible_printers': '["Bambu Lab X1 Carbon 0.4 nozzle"]',
    },
    {
      'id': 2,
      'name': 'Devil Design PETG @BBL P1S',
      'filament_type': 'PETG',
      'nozzle_temp_min': 230,
      'nozzle_temp_max': 250,
      'compatible_printers': '["Bambu Lab P1S 0.4 nozzle"]',
    },
    {
      'id': 3,
      'name': 'Fiberlogy ASA @BBL X1C',
      'filament_type': 'ASA',
      'nozzle_temp_min': 250,
      'nozzle_temp_max': 270,
    },
  ];

  /// Calibrations the demo printer has stored. The 0.6 one is filtered out by
  /// every slot in this demo — it is here so the nozzle filter is visibly real
  /// rather than a parameter nothing depends on.
  static const _kProfiles = [
    {
      'slot_id': 1,
      'extruder_id': 0,
      'nozzle_id': 'HS00-0.4',
      'nozzle_diameter': '0.4',
      'filament_id': 'GFA00',
      'name': 'Bambu PLA Basic',
      'k_value': '0.020000',
      'setting_id': 'GFSA00_00',
    },
    {
      'slot_id': 2,
      'extruder_id': 0,
      'nozzle_id': 'HS00-0.4',
      'nozzle_diameter': '0.4',
      'filament_id': 'GFG02',
      'name': 'Bambu PETG HF',
      'k_value': '0.037000',
      'setting_id': 'GFSG02_00',
    },
    {
      'slot_id': 3,
      'extruder_id': 0,
      'nozzle_id': 'HS00-0.4',
      'nozzle_diameter': '0.4',
      'filament_id': 'GFA05',
      'name': 'Gold silk, slower',
      'k_value': '0.028000',
    },
    {
      'slot_id': 4,
      'extruder_id': 0,
      'nozzle_id': 'HS00-0.6',
      'nozzle_diameter': '0.6',
      'filament_id': 'GFA00',
      'name': 'PLA on the 0.6',
      'k_value': '0.022000',
    },
  ];

  /// The H3C files each calibration under the rack hotend it was measured on
  /// (`nozzle_pos` = 16 + position): hotends 1 and 2 share one name and K, and
  /// hotend 4 is its 0.6 high flow.
  static final _rackKProfiles = [
    for (final (slot, pos, flow, diameter) in const [
      (11, 16, 'HS00', '0.4'),
      (12, 17, 'HS00', '0.4'),
      (13, 19, 'HH00', '0.6'),
    ])
      {
        'slot_id': slot,
        'extruder_id': 0,
        'nozzle_id': '$flow-$diameter',
        'nozzle_diameter': diameter,
        'filament_id': 'GFA00',
        'name': 'Bambu PLA Basic',
        // The 0.6's value is the one the first demo spool carries.
        'k_value': diameter == '0.6' ? '0.022000' : '0.020000',
        'nozzle_pos': pos,
      },
  ];

  Map<String, dynamic> _kProfilesResponse(
    int printerId,
    String nozzleDiameter,
  ) => {
    'nozzle_diameter': nozzleDiameter,
    'profiles': [
      for (final p in printerId == 7 ? _rackKProfiles : _kProfiles)
        if (p['nozzle_diameter'] == nozzleDiameter) p,
    ],
  };

  String _slotKey(int printerId, int amsId, int trayId) =>
      '$printerId:$amsId:$trayId';

  /// `_slot_preset_key`: the slot's global tray id, the external inputs
  /// keeping their `255 * 4 + tray` key.
  int _serverSlotKey(int amsId, int trayId) => amsId == externalHolderUnit
      ? amsId * 4 + trayId
      : globalTrayId(amsId: amsId, trayId: trayId);

  /// `GET`/`PUT /printers/{id}/slot-presets/{ams}/{tray}`. An unmapped slot
  /// answers a bare `null`, which is what the real route does and what the
  /// picker reads as "nothing saved".
  DemoResult _slotPresetRoute(
    String m,
    int printerId,
    List<String> s,
    Map<String, String> q,
  ) {
    if (s.length < 5) {
      // The whole printer, keyed as `_slot_presets_by_key` keys it: an AMS-HT
      // by its unit, everything else (the external holder too) `ams * 4 + tray`.
      return demoOk({
        for (final MapEntry(:key, :value) in _slotPreset.entries)
          if (key.startsWith('$printerId:'))
            '${_serverSlotKey(value['ams_id'] as int, value['tray_id'] as int)}':
                value,
      });
    }
    final amsId = int.tryParse(s[3]) ?? 0;
    final trayId = int.tryParse(s[4]) ?? 0;
    final key = _slotKey(printerId, amsId, trayId);
    if (m == 'PUT') {
      _slotPreset[key] = {
        'ams_id': amsId,
        'tray_id': trayId,
        'preset_id': q['preset_id'] ?? '',
        'preset_name': q['preset_name'] ?? '',
        'preset_source': q['preset_source'],
        'tray_info_idx': q['tray_info_idx'],
      };
      return demoOk(const {'ok': true});
    }
    return demoOk(_slotPreset[key]);
  }

  /// `POST /printers/{id}/slots/{ams}/{tray}/configure`. The real route derives
  /// nothing either — it hands the query straight to the printer — so the demo
  /// keeps the values verbatim and lets them show on the card.
  DemoResult _configureSlot(
    int printerId,
    int amsId,
    int trayId,
    Map<String, String> q,
  ) {
    _slotConfig[_slotKey(printerId, amsId, trayId)] = {
      'tray_color': q['tray_color'],
      'tray_type': q['tray_type'],
      'tray_sub_brands': q['tray_sub_brands'] ?? '',
      'tray_info_idx': q['tray_info_idx'] ?? '',
      'nozzle_temp_min': q['nozzle_temp_min'],
      'nozzle_temp_max': q['nozzle_temp_max'],
      'cali_idx': int.tryParse(q['cali_idx'] ?? ''),
      'state': 11,
    };
    return demoOk(const {'success': true});
  }

  /// `POST /printers/{id}/ams/{ams}/tray/{tray}/reset` — empties the slot and
  /// drops its saved preset, the pair the real route undoes together.
  DemoResult _resetSlot(int printerId, int amsId, int trayId) {
    final key = _slotKey(printerId, amsId, trayId);
    _slotConfig[key] = const {
      'tray_color': null,
      'tray_type': null,
      'tray_sub_brands': '',
      'tray_info_idx': '',
      'cali_idx': null,
      'nozzle_temp_min': null,
      'nozzle_temp_max': null,
      'state': 9,
    };
    _slotPreset.remove(key);
    return demoOk(const {'success': true});
  }

  /// The fields a running cycle adds to its unit; none while it is idle.
  Map<String, dynamic> _dryCycleOf(int amsId, int left) {
    final cycle = left > 0 ? _dryCycle[amsId] : null;
    return cycle == null
        ? const {}
        : {
            'dry_target_temp': cycle.temp,
            'dry_filament': cycle.filament,
            'dry_duration_hours': cycle.hours,
          };
  }

  /// `GET /printers/{id}/external-slots` and `PUT …/{tray_id}` (#3874): what the
  /// server answers, checks (an input it knows, a name of at most
  /// [externalSlotNameMax], a link it would store) and forgets (both empty).
  DemoResult _externalSlotsRoute(
    int printerId,
    String method,
    List<String> segments,
    Map<String, dynamic> body,
  ) {
    final mine = _externalSlots.putIfAbsent(printerId, () => {});
    if (method == 'GET' && segments.length == 3) {
      return demoOk({
        for (final e in mine.entries)
          '${e.key}': {'name': e.value.name, 'link': e.value.link},
      });
    }
    final tray = segments.length == 4 ? int.tryParse(segments[3]) : null;
    if (method != 'PUT' || tray == null) return demoNotFound();
    if (tray < rackExternalFirst || tray > 255) {
      return demoRefuse(422, 'Not an external slot: $tray');
    }
    String? text(Object? v) {
      final t = v is String ? v.trim() : '';
      return t.isEmpty ? null : t;
    }

    final name = text(body['name']);
    final link = text(body['link']);
    if (name != null && name.runes.length > externalSlotNameMax) {
      return demoRefuse(422, 'name: at most $externalSlotNameMax characters');
    }
    if (link != null && safeExternalLink(link) == null) {
      return demoRefuse(422, 'Link must start with http:// or https://');
    }
    if (name == null && link == null) {
      mine.remove(tray);
    } else {
      mine[tray] = (name: name, link: link);
    }
    return demoOk({'name': name, 'link': link});
  }

  /// `GET /printers/{id}/ams/{ams}/drying-plan` (#3892).
  DemoResult _dryingPlan(int printerId, int? amsId, Map<String, String> q) {
    final units = (statusData(printerId)['ams'] as List?) ?? const [];
    final unit = [
      for (final u in units)
        if ((u as Map<String, dynamic>)['id'] == amsId) u,
    ].firstOrNull;
    if (unit == null) return demoRefuse(404, 'AMS unit not found');
    // As the server reads it: the query, else whether the printer prints now.
    final printing = switch (q['printing']) {
      'true' => true,
      'false' => false,
      _ => statusData(printerId)['state'] == 'RUNNING',
    };
    final plan = demoDryingPlan(
      printerId: printerId,
      unit: unit,
      printing: printing,
      spoolMaterial: (slot) {
        for (final a in _assignments) {
          if (a['printer_id'] == printerId &&
              a['ams_id'] == amsId &&
              a['tray_id'] == slot) {
            for (final spool in _spools) {
              // An archived spool is not planned (`assigned_trays`).
              if (spool['id'] == a['spool_id'] &&
                  spool['archived_at'] == null) {
                return spool['material'] as String?;
              }
            }
          }
        }
        return null;
      },
    );
    return plan == null
        ? demoRefuse(400, 'This AMS unit cannot dry')
        : demoOk(plan);
  }

  Map<String, dynamic> _amsUnit1() => {
    'id': 0,
    'humidity': 21 + (_wiggle(1.5, periodSec: 600)).round(),
    'temp': _r1(28.5 + _wiggle(0.5, periodSec: 300)),
    'is_ams_ht': false,
    'module_type': 'n3f', // AMS 2 Pro — drying-capable
    ...() {
      final left = _dryLeft(0);
      return {
        'dry_time': left,
        'dry_status': left > 0 ? 2 : 0,
        ..._dryCycleOf(0, left),
      };
    }(),
    'tray': [
      _tray(
        0,
        '000000FF',
        'PLA',
        subBrand: 'PLA Basic',
        idName: 'A00-K0',
        infoIdx: 'GFA00',
        remain: 66,
      ),
      _tray(
        1,
        'FF6A13FF',
        'PLA',
        subBrand: 'PLA Basic',
        idName: 'A00-A0',
        infoIdx: 'GFA00',
        remain: 88,
      ),
      _tray(2, 'FFFFFFFF', 'PETG', infoIdx: 'GFG02', remain: 78),
      _tray(3, null, null),
    ],
  };

  Map<String, dynamic> _amsUnit2() => {
    'id': 0,
    'humidity': 34,
    'temp': _r1(24.0 + _wiggle(0.4, periodSec: 420)),
    'is_ams_ht': false,
    'module_type': 'ams',
    'dry_time': 0,
    'dry_status': 0,
    'tray': [
      _tray(0, '0ACCB8FF', 'PETG', infoIdx: 'GFG02', remain: 92),
      _tray(
        1,
        'D4AF37FF',
        'PLA',
        subBrand: 'PLA Silk',
        infoIdx: 'GFA05',
        remain: 10,
      ),
      // A genuine Bambu spool the shelf has never seen: tagged, full, and
      // deliberately absent from `_assignments`. That is the one state the
      // slot sheet offers "add to inventory" from.
      _tray(
        2,
        '00AE42FF',
        'PLA',
        subBrand: 'PLA Basic',
        idName: 'A00-G1',
        infoIdx: 'GFA00',
        remain: 100,
        tagUid: 'B7A21C0439E5D168',
        trayUuid: '6F2C41D9A87B4E0359CD12FA8B76E430',
      ),
      _tray(3, null, null),
    ],
  };

  /// PLA in every filled slot — no PETG anywhere, which is what gives the
  /// second X1C a real filament mismatch against a PETG pipeline.
  Map<String, dynamic> _amsUnitPlaOnly() => {
    'id': 0,
    'humidity': 29,
    'temp': _r1(24.5 + _wiggle(0.4, periodSec: 380)),
    'is_ams_ht': false,
    'module_type': 'ams',
    'dry_time': 0,
    'dry_status': 0,
    'tray': [
      _tray(
        0,
        '2F4F9AFF',
        'PLA',
        subBrand: 'PLA Matte',
        infoIdx: 'GFA01',
        remain: 64,
      ),
      _tray(
        1,
        'E8E8E8FF',
        'PLA',
        subBrand: 'PLA Basic',
        infoIdx: 'GFA00',
        remain: 88,
      ),
      // Two spools the printer cannot name (#2527): slot 3 with one assigned
      // to it, which the card shows instead (#3434), slot 4 with none.
      _tray(2, null, null, present: true),
      _tray(3, null, null, present: true),
    ],
  };

  // --- Printer files (on-device storage) ---

  /// Filler standing in for a printer's file: the same size the listing claims,
  /// capped so a demo download stays a download rather than a memory test.
  ///
  /// Deliberately not a real 3MF. Demo mode fabricates the whole dataset, and
  /// what this exercises is the transfer — the progress it reports, the save
  /// dialog it ends in — not the contents, which no demo screen opens.
  Uint8List _printerFileBytes(String path, int printerId) {
    const cap = 2 * 1024 * 1024;
    final listed = _listedSize(path, printerId);
    final size = listed <= 0 ? 64 * 1024 : (listed > cap ? cap : listed);
    // A repeating pattern rather than zeroes, so a saved file is recognisably
    // this and not an empty allocation.
    return Uint8List.fromList(List<int>.generate(size, (i) => 0x30 + (i % 10)));
  }

  /// Size the listing gives [path], or 0 when nothing lists it.
  int _listedSize(String path, int printerId) {
    final parent = path.contains('/')
        ? path.substring(0, path.lastIndexOf('/'))
        : '';
    final listing = _printerFiles(parent.isEmpty ? '/' : parent, printerId);
    final files = (listing as Map)['files'] as List;
    for (final file in files.whereType<Map>()) {
      if (file['path'] == path) return (file['size'] as int?) ?? 0;
    }
    return 0;
  }

  /// One download preparation the demo server is holding, mirroring
  /// `PrinterFilesJobStatus`.
  ///
  /// Real preparations run in the background and are polled; here the polling
  /// *is* the clock — each `GET` stages one more file — so the demo shows the
  /// counter moving and the Cancel button doing something without a timer that
  /// would keep running after the screen is gone.
  final Map<String, _DemoDownloadJob> _downloadJobs = {};

  /// Tokens minted by finished jobs, each good for exactly one download, as on
  /// the real server.
  final Map<String, _DemoDownloadJob> _downloadTokens = {};

  /// Never reused, unlike a count of live jobs: cancelling one and starting
  /// another would otherwise hand out an id a job still on the map holds.
  int _downloadJobSeq = 0;

  DemoResult _startDownloadJob(int printerId, Map<String, dynamic> body) {
    final paths = (body['paths'] as List?)?.whereType<String>().toList();
    if (paths == null || paths.isEmpty) {
      return demoRefuse(400, 'No files specified');
    }
    final asZip = body['as_zip'] != false;
    if (!asZip && paths.length != 1) {
      return demoRefuse(400, 'Native downloads require exactly one file');
    }
    final job = _DemoDownloadJob(
      jobId: 'demo-job-${++_downloadJobSeq}',
      printerId: printerId,
      paths: paths,
      asZip: asZip,
      filename: toStringOrNull(body['filename']) ?? 'printer-files.zip',
    );
    _downloadJobs[job.jobId] = job;
    return demoOk(job.toJson());
  }

  DemoResult _downloadJobRoute(String method, int printerId, String jobId) {
    final job = _downloadJobs[jobId];
    if (job == null || job.printerId != printerId) return demoNotFound();
    if (method == 'DELETE') {
      _downloadJobs.remove(jobId);
      _downloadTokens.remove(job.token);
      return demoOk(const {'status': 'cancelled'});
    }
    if (method != 'GET') return _fallback(method);
    job.advance();
    if (job.token case final token?) _downloadTokens[token] = job;
    return demoOk(job.toJson());
  }

  DemoResult _preparedDownload(int printerId, String token) {
    final job = _downloadTokens.remove(token);
    if (job == null || job.printerId != printerId) return demoNotFound();
    _downloadJobs.remove(job.jobId);
    return job.asZip
        ? _file(_emptyZip(), 'application/zip')
        : _file(
            _printerFileBytes(job.paths.first, printerId),
            _demoContentType(job.paths.first),
          );
  }

  /// The 22 bytes of an empty ZIP — a valid archive every tool opens, which is
  /// the honest answer for a bundle of files that do not exist.
  Uint8List _emptyZip() => Uint8List.fromList([
    0x50, 0x4B, 0x05, 0x06, // end-of-central-directory signature
    ...List<int>.filled(18, 0),
  ]);

  String _demoContentType(String path) {
    final name = path.toLowerCase();
    if (name.endsWith('.3mf')) return 'model/3mf';
    if (name.endsWith('.gcode')) return 'text/x.gcode';
    if (name.endsWith('.mp4')) return 'video/mp4';
    return 'application/octet-stream';
  }

  /// What a Klipper's or an OctoPrint's storage lists: G-code files and a folder,
  /// not a Bambu's `cache` / `timelapse` / `ipcam`. A Klipper dates a file in ISO
  /// text, an OctoPrint in seconds since the epoch, as the real servers do.
  List<Map<String, dynamic>> _gcodeStorage(String path, String provider) {
    Object? mtime(int days) => provider == 'octoprint'
        ? _daysAgo(days).millisecondsSinceEpoch ~/ 1000
        : isoUtc(_daysAgo(days));
    Map<String, dynamic> file(String dir, String name, int size, int days) => {
      'name': name,
      'path': '$dir/$name',
      'is_directory': false,
      'size': size,
      'mtime': mtime(days),
    };
    return switch (path) {
      '/' => [
        {'name': 'calibration', 'path': '/calibration', 'is_directory': true},
        file('', 'Voron cube.gcode', 1843200, 1),
        file('', 'Cable chain.gcode', 3276800, 4),
      ],
      '/calibration' => [file('/calibration', 'Temp tower.gcode', 912384, 9)],
      _ => const [],
    };
  }

  /// The multipart body of the upload being answered right now, put here by
  /// `DemoUploadAdapter` because the shared adapter hands the backend no body
  /// for a form.
  FormData? uploadInFlight;

  /// Seeded files a replace took away, by printer, so the listing does not show
  /// the old one beside the new.
  final Map<int, Set<String>> _removedFiles = {};

  /// Files the demo's user sent to a printer's storage, by printer: `name`,
  /// `path`, `size` and `mtime` of each, listed beside the seeded ones.
  final Map<int, List<Map<String, dynamic>>> _uploadedFiles = {};

  /// `POST files/upload`: stores the name and size of what was sent, with the
  /// server's answers for a name that is already there (409 unless told to keep
  /// both or replace) and for a file that is not printable (400).
  DemoResult _uploadPrinterFile(
    int printerId,
    Map<String, String> q,
    Object? rawBody,
  ) {
    final file = rawBody is FormData
        ? rawBody.files.where((f) => f.key == 'file').firstOrNull?.value
        : null;
    if (file == null) return demoRefuse(422, 'file: field required');
    final name = (file.filename ?? 'upload.gcode').split('/').last;
    if (!isPrintablePrinterFile(name)) {
      return demoRefuse(400, 'Unsupported printer file type');
    }
    final dir =
        '/${(q['path'] ?? '/').split('/').where((p) => p.isNotEmpty).join('/')}'
            .replaceAll(RegExp(r'/$'), '');
    String join(String n) => '$dir/$n';
    final existing =
        _printerFiles(dir.isEmpty ? '/' : dir, printerId)
            as Map<String, dynamic>;
    final names = {
      for (final f in existing['files'] as List) (f as Map)['name'] as String,
    };
    var target = name;
    var renamed = false;
    var replaced = false;
    if (names.contains(name)) {
      switch (q['conflict_strategy']) {
        case 'rename':
          final dot = name.lastIndexOf('.');
          final stem = dot < 0 ? name : name.substring(0, dot);
          final ext = dot < 0 ? '' : name.substring(dot);
          var i = 1;
          while (names.contains('$stem($i)$ext')) {
            i++;
          }
          target = '$stem($i)$ext';
          renamed = true;
        case 'delete_replace':
          // This path only: the same name in another folder is another file.
          _uploadedFiles[printerId]?.removeWhere(
            (f) => f['path'] == join(name),
          );
          (_removedFiles[printerId] ??= {}).add(join(name));
          replaced = true;
        default:
          return demoRefuse(
            409,
            'File already exists on the printer: ${join(name)}. '
            'Choose upload as copy, delete the existing file, or cancel.',
          );
      }
    }
    (_uploadedFiles[printerId] ??= []).add({
      'name': target,
      'path': join(target),
      'is_directory': false,
      'size': file.length,
      'mtime': isoUtc(clock.now()),
    });
    return demoOk({
      'status': 'uploaded',
      'path': join(target),
      'filename': target,
      'renamed': ?(renamed ? true : null),
      'replaced': ?(replaced ? true : null),
    });
  }

  Object _printerFiles(String path, int printerId) {
    final dir = '/${path.split('/').where((p) => p.isNotEmpty).join('/')}'
        .replaceAll(RegExp(r'/$'), '');
    final listing =
        _seededPrinterFiles(dir.isEmpty ? '/' : dir, printerId)
            as Map<String, dynamic>;
    final removed = _removedFiles[printerId] ?? const <String>{};
    return {
      ...listing,
      // The key a Printbuddy's listing carries and a Bambuddy's does not: what
      // the app reads to know uploads and starts exist.
      'supported_print_extensions': const [
        '.3mf',
        '.bgcode',
        '.g',
        '.gco',
        '.gcode',
      ],
      'files': [
        for (final f in listing['files'] as List)
          if (!removed.contains((f as Map)['path'])) f,
        for (final f in _uploadedFiles[printerId] ?? const [])
          if ((f['path'] as String).substring(
                0,
                (f['path'] as String).lastIndexOf('/'),
              ) ==
              dir)
            f,
      ],
    };
  }

  Object _seededPrinterFiles(String path, int printerId) {
    final provider = rowById(_printers, printerId)?['provider'];
    if (provider is String && provider != 'bambu') {
      return {'path': path, 'files': _gcodeStorage(path, provider)};
    }
    final files = switch (path) {
      '/' => [
        {'name': 'cache', 'path': '/cache', 'is_directory': true, 'size': 0},
        {
          'name': 'timelapse',
          'path': '/timelapse',
          'is_directory': true,
          'size': 0,
        },
        {'name': 'ipcam', 'path': '/ipcam', 'is_directory': true, 'size': 0},
        {
          'name': 'Bag dispenser.gcode.3mf',
          'path': '/Bag dispenser.gcode.3mf',
          'is_directory': false,
          'size': 4318208,
          'mtime': isoUtc(_daysAgo(0, hours: 2)),
        },
      ],
      '/cache' => [
        {
          'name': 'Mikrus slot.gcode.3mf',
          'path': '/cache/Mikrus slot.gcode.3mf',
          'is_directory': false,
          'size': 2108509,
          'mtime': isoUtc(_daysAgo(3)),
        },
        {
          'name': 'Gridfinity bin 2×1×9.gcode.3mf',
          'path': '/cache/Gridfinity bin 2×1×9.gcode.3mf',
          'is_directory': false,
          'size': 1524736,
          'mtime': isoUtc(_daysAgo(6)),
        },
      ],
      // The two video directories are what a print leaves behind, so they are
      // generated from the demo's own prints rather than listed by hand: the
      // file the media sheet offers for an archive is then the same file this
      // listing shows, at the same path and the same size.
      '/timelapse' => [
        for (final print in _archives)
          if (print['printer_id'] == printerId) ?_printVideos(print).timelapse,
      ],
      '/ipcam' => [
        for (final print in _archives)
          if (print['printer_id'] == printerId) ..._printVideos(print).ipcam,
      ],
      _ => const <Object>[],
    };
    return {'path': path, 'files': files};
  }

  /// What one demo print left on its printer's storage.
  ///
  /// Three outcomes, keyed on the print's own id so a given archive always
  /// answers the same way — between them they are every face the media sheet
  /// has, which is the point of varying it at all:
  ///
  ///  * **0** — the card has been cleared since. Nothing, and nothing to
  ///    explain: the sheet says so and offers no download.
  ///  * **1** — the whole thing: the timelapse nobody attached, plus the camera
  ///    chunks either side of the halfway mark.
  ///  * **2** — the printer's camera recording is off, so there is a timelapse
  ///    and the sheet also has to say why there are no clips.
  ({
    Map<String, dynamic>? timelapse,
    List<Map<String, dynamic>> ipcam,
    List<String> warnings,
  })
  _printVideos(Map<String, dynamic> archive) {
    final started = DateTime.tryParse('${archive['started_at']}');
    final ran = archive['actual_time_seconds'];
    if (started == null || ran is! int) {
      return (timelapse: null, ipcam: const [], warnings: const []);
    }
    switch (((archive['id'] as int?) ?? 0) % 3) {
      case 0:
        return (timelapse: null, ipcam: const [], warnings: const []);
      case 2:
        return (
          timelapse: _video(started, 'timelapse'),
          ipcam: const [],
          warnings: const ['ipcam_unavailable'],
        );
      default:
        return (
          timelapse: _video(started, 'timelapse'),
          ipcam: [
            for (var i = 0; i < 2; i++)
              _video(started.add(Duration(seconds: ran ~/ 2 * i)), 'ipcam'),
          ],
          warnings: const [],
        );
    }
  }

  /// One recording, named the way a printer names them: `<kind>_<stamp>.mp4`
  /// under the directory of its kind.
  Map<String, dynamic> _video(DateTime at, String kind) {
    final name = '${kind == 'ipcam' ? 'ipcam' : 'video'}_${_stamp(at)}.mp4';
    return {
      'name': name,
      'path': '/$kind/$name',
      'is_directory': false,
      // Roughly what a printer writes: a rendered timelapse is a few tens of
      // megabytes, a camera chunk a few.
      'size': kind == 'ipcam' ? 6_291_456 : 18_446_592,
      'mtime': isoUtc(at),
      'kind': kind,
    };
  }

  /// `YYYYMMDD_HHMMSS`, the shape a printer stamps its recordings with.
  String _stamp(DateTime at) {
    String two(int v) => v.toString().padLeft(2, '0');
    return '${at.year}${two(at.month)}${two(at.day)}_'
        '${two(at.hour)}${two(at.minute)}${two(at.second)}';
  }

  // --- AMS history ---

  Map<String, dynamic> _amsHistory(int printerId, int amsId, int hours) {
    final now = clock.now();
    final points = <Map<String, dynamic>>[];
    final samples = math.min(hours * 12, 500); // every 5 min
    for (var i = samples; i >= 0; i--) {
      final t = now.subtract(Duration(minutes: i * 5));
      final phase = t.millisecondsSinceEpoch / 3600000 * 2 * math.pi / 6;
      points.add({
        'recorded_at': isoUtc(t),
        'humidity': _r1(22 + 3 * math.sin(phase)),
        'temperature': _r1(27.5 + 2 * math.sin(phase / 2 + 1)),
      });
    }
    return {
      'printer_id': printerId,
      'ams_id': amsId,
      'data': points,
      'min_humidity': 19.0,
      'max_humidity': 25.0,
      'avg_humidity': 22.0,
      'min_temperature': 25.5,
      'max_temperature': 29.5,
      'avg_temperature': 27.5,
    };
  }

  // --- Heater history ---

  /// One series per requested sensor: the printer idles, then runs a print over
  /// the last two hours, so the chart shows a ramp, a hold and the setpoint.
  Map<String, dynamic> _heaterHistory(
    int printerId,
    int hours,
    List<String> kinds,
  ) {
    const idle = {
      'nozzle': 26.0,
      'nozzle_2': 26.0,
      'bed': 24.0,
      'chamber': 28.0,
    };
    const hot = {
      'nozzle': 220.0,
      'nozzle_2': 218.0,
      'bed': 60.0,
      'chamber': 38.0,
    };
    const printMinutes = 120;
    const rampMinutes = 10;

    final now = clock.now();
    final samples = math.min(hours * 60, 1000); // every minute, as the server
    final series = <Map<String, dynamic>>[];

    for (final kind in kinds) {
      final cold = idle[kind];
      if (cold == null) continue;
      final points = <Map<String, dynamic>>[];
      var min = double.infinity;
      var max = -double.infinity;
      var sum = 0.0;
      for (var i = samples; i >= 0; i--) {
        final printing = i < printMinutes;
        final ramp = printing
            ? math.min(1.0, (printMinutes - i) / rampMinutes)
            : 0.0;
        final noise = math.sin(i / 7) * (printing ? 1.2 : 0.3);
        final value = _r1(cold + (hot[kind]! - cold) * ramp + noise);
        points.add({
          'recorded_at': isoUtc(now.subtract(Duration(minutes: i))),
          'value': value,
          'target': printing ? hot[kind] : 0.0,
        });
        min = math.min(min, value);
        max = math.max(max, value);
        sum += value;
      }
      series.add({
        'sensor_kind': kind,
        'data': points,
        'min_value': min,
        'max_value': max,
        'avg_value': _r1(sum / points.length),
      });
    }

    return {'printer_id': printerId, 'series': series};
  }

  // --- Queue ---

  late final List<Map<String, dynamic>> _queue = [
    _queueItem(
      id: 101,
      printerId: 1,
      position: 1,
      name: 'Gridfinity bin 2×1×9',
      status: 'pending',
      timeSec: 5520,
      grams: 42.3,
      type: 'PETG',
      color: '#FFFFFF',
      createdDaysAgo: 1,
      batchId: 1,
      batchName: 'Gridfinity bins ×8',
      libraryFileId: 5,
      // AMS-A slot 4 of the X1 Carbon, which is empty.
      amsMapping: const [3],
      // On a plate-swap rig: the queue row's "clears its plate" badge.
      clearsPlate: true,
      label: '#7652',
    ),
    _queueItem(
      id: 102,
      printerId: null,
      position: 2,
      name: 'Server rack – plate 13',
      status: 'pending',
      timeSec: 8340,
      grams: 68.9,
      type: 'PLA',
      color: '#FF6A13',
      createdDaysAgo: 0,
      // Shows the Staged chip; the demo's admin is never held for review.
      manualStart: true,
      libraryFileId: 2,
      label: '#7652',
    ),
    // Plate-swap job on the one model demo has snippets for: opening it shows
    // the injection checkbox already ticked, with no "nothing will be injected"
    // note. Move it to the X1C or the P1S and the note appears.
    _queueItem(
      id: 103,
      printerId: 3,
      position: 3,
      name: 'Server rack – plate 12 (plate swap)',
      status: 'pending',
      timeSec: 2760,
      grams: 12.4,
      type: 'PLA',
      color: '#1F8F4D',
      createdDaysAgo: 0,
      gcodeInjection: true,
      slicedForModel: 'A1 mini',
      libraryFileId: 1,
    ),
    // A failed print on the P1S, and the two jobs behind it that wanted it to
    // succeed: the scheduler skipped them with its gate message, which is what
    // puts the "Resume after failure" banner over the queue.
    _queueItem(
      id: 104,
      printerId: 2,
      position: 4,
      name: 'Server rack – plate 14',
      status: 'failed',
      timeSec: 5340,
      grams: 21.4,
      type: 'PLA',
      color: '#2D7FF9',
      createdDaysAgo: 1,
      libraryFileId: 3,
      slicedForModel: 'P1S',
      errorMessage: 'Filament ran out',
      label: '#7581',
      // Sent before its chamber was warm (#3839).
      preheatNote: const {
        'kind': 'max_wait',
        'waited_seconds': 900,
        'bed': 90.0,
        'bed_target': 90,
        'chamber': 38.0,
        'chamber_target': 45,
      },
      // The blue spool was empty, so the slot was sent with a yellow one.
      colorSubstitutions: const [
        {
          'slot_id': 1,
          'type': 'PLA',
          'wanted': '#2D7FF9',
          'got': '#E8B923',
          'tray': 2,
        },
      ],
    ),
    _queueItem(
      id: 105,
      printerId: 2,
      position: 5,
      name: 'Server rack – plate 14',
      status: 'skipped',
      timeSec: 5340,
      grams: 21.4,
      type: 'PLA',
      color: '#2D7FF9',
      createdDaysAgo: 1,
      libraryFileId: 3,
      slicedForModel: 'P1S',
      errorMessage: kPreviousFailureGate,
    ),
    _queueItem(
      id: 106,
      printerId: 2,
      position: 6,
      name: 'Bag dispenser',
      status: 'skipped',
      timeSec: 5400,
      grams: 96.2,
      type: 'PETG',
      color: '#FFFFFF',
      createdDaysAgo: 1,
      libraryFileId: 4,
      slicedForModel: 'P1S',
      errorMessage: kPreviousFailureGate,
    ),
    // For any X1C: no printer on it until the scheduler picks one, so the
    // controller's Queue view lists it beside the X1 Carbon's own job.
    _queueItem(
      id: 107,
      printerId: null,
      targetModel: 'X1C',
      extraTargetModels: const ['P1S'],
      position: 7,
      name: 'Cable chain links ×20',
      status: 'pending',
      timeSec: 3300,
      grams: 18.6,
      type: 'PLA',
      color: '#2C7FE0',
      createdDaysAgo: 0,
      libraryFileId: 5,
    ),
    // For any P1S, held by the failed print above: the only P1S is the one it
    // failed on, so the job waits instead of being skipped, which is what
    // puts the model's "Resume" banner over the queue.
    _queueItem(
      id: 108,
      printerId: null,
      targetModel: 'P1S',
      position: 8,
      name: 'Spool holder arm',
      status: 'pending',
      timeSec: 4200,
      grams: 44.0,
      type: 'PETG',
      color: '#FFFFFF',
      createdDaysAgo: 0,
      libraryFileId: 4,
      slicedForModel: 'P1S',
      waitingReason: kModelGateWaitReason,
      gateFailedModels: const ['P1S'],
    ),
    // One job offered in two versions (#671), each in its own colour: what the
    // card spells out per model.
    _queueItem(
      id: 109,
      printerId: null,
      position: 9,
      name: 'Cable clip (all versions)',
      status: 'pending',
      // The longest of the versions' times (#3823), as the server reports it.
      timeSec: 2700,
      grams: 9.8,
      type: 'PLA',
      color: '#E8B923',
      createdDaysAgo: 0,
      variants: const [
        {
          'library_file_id': 3,
          'filename': 'Server rack – plate 14.gcode.3mf',
          'target_model': 'P1S',
          'position': 0,
          'plate_id': null,
          'print_time_seconds': 1500,
          'file_available': true,
          'filament_overrides': [
            {'slot_id': 1, 'type': 'PLA', 'color': '#E8B923'},
          ],
        },
        {
          'library_file_id': 5,
          'filename': 'Gridfinity bin 2×1×9.gcode.3mf',
          'target_model': 'X1C',
          'position': 1,
          'plate_id': null,
          'print_time_seconds': 2700,
          'file_available': true,
          'filament_overrides': [
            {'slot_id': 1, 'type': 'PETG', 'color': '#2D7FF9'},
          ],
        },
      ],
    ),
    // What the second X1C is heating for (#3839).
    _queueItem(
      id: _preheatJobId,
      printerId: _preheatPrinterId,
      position: 8,
      name: 'Server rack – plate 12',
      status: 'pending',
      timeSec: 3540,
      grams: 15.8,
      type: 'ABS',
      color: '#161616',
      createdDaysAgo: 0,
      libraryFileId: 1,
    ),
    // Waits on the H3C for PETG in the slot of its 0.6 High Flow hotend: the
    // to-do list names that hotend (#3883).
    _queueItem(
      id: 111,
      printerId: 7,
      position: 9,
      name: 'Vase mode planter',
      status: 'pending',
      timeSec: 4800,
      grams: 36.0,
      type: 'PETG',
      color: '#000000',
      createdDaysAgo: 0,
      slicedForModel: 'H3C',
      libraryFileId: 1,
      waitingReason:
          'Waiting for filament: PETG Black (0.6mm High Flow hotend)',
    ),
  ];

  /// The shelf per material, colour and line, from the demo's own spools; a
  /// colour whose spools are all used up or archived reads as none left.
  Map<String, dynamic> _inventoryFilaments() {
    final entries = <String, Map<String, dynamic>>{};
    for (final spool in _spools) {
      final rgba = spool['rgba'] as String;
      final entry = entries.putIfAbsent(
        '${spool['material']}|${spool['subtype']}|$rgba',
        () => {
          'type': spool['material'],
          'color': '#${rgba.substring(0, 6)}',
          'tray_info_idx': '',
          'subtype': spool['subtype'],
          'color_name': spool['color_name'],
          'rgba': rgba,
          'extra_colors': spool['extra_colors'],
          'effect_type': spool['effect_type'],
          'spool_count': 0,
          'remaining_grams': 0.0,
        },
      );
      final left =
          (spool['label_weight'] as num) - (spool['weight_used'] as num);
      if (spool['archived_at'] != null || left <= 0) continue;
      entry['spool_count'] = (entry['spool_count'] as int) + 1;
      entry['remaining_grams'] =
          (entry['remaining_grams'] as double) + left.toDouble();
    }
    return {
      'inventory_available': true,
      'filaments': [...entries.values],
    };
  }

  /// Demo filaments "loaded on other printers of the model" — options for the
  /// Edit Queue Item filament-override dropdowns. Static set covering the common
  /// materials so the override UI is exercisable offline.
  List<Map<String, dynamic>> _availableFilaments() => const [
    {
      'type': 'PLA',
      'color': '#FFFFFF',
      'tray_info_idx': 'GFA00',
      'tray_sub_brands': 'Bambu PLA Basic',
      'extruder_id': null,
    },
    {
      'type': 'PLA',
      'color': '#1F8F4D',
      'tray_info_idx': 'GFA01',
      'tray_sub_brands': 'Bambu PLA Matte',
      'extruder_id': null,
    },
    {
      'type': 'PETG',
      'color': '#F55A74',
      'tray_info_idx': 'GFG00',
      'tray_sub_brands': 'Bambu PETG HF',
      'extruder_id': null,
    },
    {
      'type': 'TPU 95A',
      'color': '#34C46E',
      'tray_info_idx': 'GFU00',
      'tray_sub_brands': 'Bambu TPU 95A',
      'extruder_id': null,
    },
  ];

  Map<String, dynamic> _queueItem({
    required int id,
    required int? printerId,
    String? targetModel,
    // Models the job may also run on (#2590).
    List<String> extraTargetModels = const [],
    required int position,
    required String name,
    required String status,
    required int timeSec,
    required double grams,
    required String type,
    required String color,
    required int createdDaysAgo,
    bool gcodeInjection = false,
    bool confirmOutcome = false,
    bool manualStart = false,
    String slicedForModel = 'X1C',
    List<Map<String, dynamic>> variants = const [],
    // Slots dispatched with a spool of another colour (#3279); the server
    // sends null, not an empty list, when there are none.
    List<Map<String, dynamic>> colorSubstitutions = const [],
    int? batchId,
    String? batchName,
    // A job queued from the library, as the server shapes one: the file's
    // name and thumbnail in place of the archive's.
    int? libraryFileId,
    // The tray each 3MF slot was stored against; a tray the printer now
    // reports empty is the warning chip on the queue row.
    List<int> amsMapping = const [],
    int? costCenterId = 1,
    String? errorMessage,
    String? waitingReason,
    // What the scheduler holds the job on (#3965), as the server lists it.
    List<String> gateFailedModels = const [],
    // The job clears its own plate (#3576).
    bool clearsPlate = false,
    // The user's own label, such as an order number (#3847).
    String? label,
    Map<String, dynamic>? preheatNote,
  }) => {
    'id': id,
    'label': label,
    'preheat_note': preheatNote,
    'error_message': errorMessage,
    'waiting_reason': waitingReason,
    'gate_failed_models': gateFailedModels,
    'cost_center_id': costCenterId,
    'batch_id': batchId,
    'batch_name': batchName,
    'printer_id': printerId,
    'target_model': targetModel,
    'extra_target_models': extraTargetModels,
    'archive_id': null,
    'library_file_id': libraryFileId,
    'position': position,
    'status': status,
    'required_filament_types': [type],
    'ams_mapping': amsMapping,
    'use_ams': true,
    'manual_start': manualStart,
    'auto_off_after': false,
    'require_previous_success': false,
    'gcode_injection': gcodeInjection,
    'confirm_outcome': confirmOutcome,
    'clears_plate': clearsPlate,
    'filament_short': false,
    'color_substitutions': colorSubstitutions.isEmpty
        ? null
        : colorSubstitutions,
    // Tri-state strings, as bambuddy 1.2.5+ sends them — the shape whose
    // arrival emptied the real queue screen. Demo mode is where that
    // regression should surface first, so it speaks the current contract and
    // includes an `auto` rather than only the two easy values.
    'bed_levelling': 'auto',
    'flow_cali': 'off',
    'nozzle_offset_cali': 'auto',
    'vibration_cali': true,
    'layer_inspect': true,
    'timelapse': false,
    'created_at': isoUtc(_daysAgo(createdDaysAgo)),
    'archive_name': libraryFileId == null ? name : null,
    'archive_thumbnail': null,
    'library_file_name': libraryFileId == null ? null : name,
    'library_file_thumbnail': libraryFileId == null
        ? null
        : _libraryFiles.firstWhere(
            (f) => f['id'] == libraryFileId,
          )['thumbnail_path'],
    'archive_deleted': false,
    'printer_name': printerId == null
        ? null
        : _printers.firstWhere((p) => p['id'] == printerId)['name'],
    'print_time_seconds': timeSec,
    'filament_used_grams': grams,
    'filament_type': type,
    'filament_color': color,
    'layer_height': 0.2,
    'nozzle_diameter': 0.4,
    'sliced_for_model': slicedForModel,
    // Non-empty only for a cross-model job: the candidates the scheduler
    // may pick between, in priority order (server #671).
    'variants': variants,
  };

  /// The greatest positive whole number of [times], null when there is none.
  static int? _longest(Iterable<Object?> times) {
    final known = [
      for (final t in times)
        if (t is int && t > 0) t,
    ];
    return known.isEmpty ? null : known.reduce((a, b) => a > b ? a : b);
  }

  /// One queued copy for `POST /queue/`, into [batch] when there is one.
  void _addQueued(
    Map<String, dynamic> body,
    List<Map<String, dynamic>> variantFiles,
    Map<String, dynamic>? archive,
    Map<String, dynamic>? lead,
    String name,
    Map<String, dynamic>? batch,
  ) {
    // What the server stores (`print_queue.py`): the value sent, else the
    // alternatives' (all of them), else the library file's, else the archive's.
    final single = rowById(_libraryFiles, body['library_file_id']);
    final clears = body['clears_plate'] is bool
        ? body['clears_plate'] as bool
        : variantFiles.isNotEmpty
        ? variantFiles.every((f) => f['clears_plate'] == true)
        : (single?['clears_plate'] ?? archive?['clears_plate']) == true;
    _queue.add(
      _queueItem(
        id: _nextQueueId++,
        printerId: body['printer_id'] as int?,
        position: _queue.length + 1,
        name: name,
        status: 'pending',
        // Until a printer takes one, a job with alternatives shows the longest
        // of their times (#3823).
        timeSec:
            _longest([for (final f in variantFiles) f['print_time_seconds']]) ??
            (lead?['print_time_seconds'] as int?) ??
            (archive?['print_time_seconds'] as int?) ??
            3600,
        grams:
            (lead?['filament_used_grams'] as num?)?.toDouble() ??
            (archive?['filament_used_grams'] as num?)?.toDouble() ??
            20,
        type: (archive?['filament_type'] as String?) ?? 'PLA',
        color: (archive?['filament_color'] as String?) ?? '#808080',
        createdDaysAgo: 0,
        gcodeInjection: body['gcode_injection'] == true,
        confirmOutcome: body['confirm_outcome'] == true,
        clearsPlate: clears,
        label: _storedLabel(body['label']),
        targetModel: body['target_model'] as String?,
        extraTargetModels: [
          ...?(body['extra_target_models'] as List?)?.cast<String>(),
        ],
        slicedForModel: '${lead?['sliced_for_model'] ?? 'X1C'}',
        variants: [
          for (final (position, f) in variantFiles.indexed)
            {
              'library_file_id': f['id'],
              'filename': f['filename'],
              'target_model': f['sliced_for_model'],
              'position': position,
              // A sent value is every alternative's, else each file's own.
              'clears_plate': body['clears_plate'] is bool
                  ? body['clears_plate']
                  : f['clears_plate'] == true,
              'plate_id': null,
              'print_time_seconds': f['print_time_seconds'],
              'file_available': true,
              'filament_overrides': null,
            },
        ],
        batchId: batch?['id'] as int?,
        batchName: batch?['name'] as String?,
        costCenterId: body['cost_center_id'] as int?,
      ),
    );

    if (batch == null) return;
    final plates = (batch['plates'] as List).cast<Map<String, dynamic>>();
    final plate =
        plates.where((p) => p['plate_id'] == body['plate_id']).firstOrNull ??
        plates.first;
    plate['pending_count'] = (plate['pending_count'] as int) + 1;
    // A source to clone from, which only an order can use.
    if (batch['has_targets'] == true) plate['can_dispatch'] = true;
  }

  /// The batch `POST /queue/` puts its copies in: the one [batchId] names
  /// (404 / 400 as the server refuses it), a new grouping for several copies,
  /// or none.
  Object? _batchForCopies(int? batchId, int copies, String name) {
    if (batchId != null) {
      final batch = rowById(_batches, batchId);
      if (batch == null) {
        return demoRefuse(404, 'Batch not found');
      }
      if (batch['status'] != 'active') {
        return demoRefuse(400, 'Cannot add items to a non-active batch');
      }
      return batch;
    }
    if (copies < 2) return null;
    final batch = <String, dynamic>{
      'id': _nextBatchId++,
      'name': '$name ×$copies',
      'library_file_id': null,
      'status': 'active',
      'created_at': isoUtc(clock.now()),
      'completed_at': null,
      'created_by_username': 'demo',
      'project_id': null,
      'due_date': null,
      'notes': null,
      'external_source': null,
      'external_ref': null,
      'has_targets': false,
      'plates': [_demoPlate(null, null, target: 0)],
    };
    _batches.add(batch);
    return batch;
  }

  DemoResult? _queueRoute(
    String m,
    List<String> s,
    Map<String, String> q,
    Map<String, dynamic> body,
  ) {
    if (s.length == 1) {
      if (m == 'GET') {
        // One status per request, as the server filters. The queue screen asks
        // for `pending` and `printing`, the history for the other four.
        final status = q['status'];
        return demoOk([
          for (final item in [?_printingRow, ..._queue])
            if (status == null || item['status'] == status) _queueRow(item),
        ]);
      }
      if (m == 'POST') {
        // A cross-model job names itself after its first candidate and carries
        // the rest; anything else is an "add from archive" (reprint).
        final variantIds = [
          for (final v
              in (body['variants'] as List?)?.whereType<Map>() ?? const <Map>[])
            v['library_file_id'] as int?,
        ].nonNulls.toList();
        final variantFiles = [
          for (final id in variantIds)
            ..._libraryFiles.where((f) => f['id'] == id),
        ];
        final archive = rowById(_archives, body['archive_id']);
        final lead = variantFiles.firstOrNull;
        // As the server does: copies into the batch named by `batch_id`, or
        // into a new grouping when there are several and none was named.
        final copies = ((body['quantity'] as int?) ?? 1).clamp(1, 999);
        final name =
            (lead?['print_name'] as String?) ??
            (archive?['print_name'] as String?) ??
            'Reprint';
        // Before the batch is made, so a refused create leaves nothing behind.
        final grams =
            (lead?['filament_used_grams'] as num?)?.toDouble() ??
            (archive?['filament_used_grams'] as num?)?.toDouble() ??
            20;
        final overBudget = _budgetRefusal(
          body['cost_center_id'],
          grams * 0.025 * copies,
        );
        if (overBudget != null) return overBudget;
        if (_labelRefusal(body['label']) case final refused?) return refused;
        final extras = _extraModels(
          body['extra_target_models'] as List?,
          target: body['target_model'] as String?,
          slicedFor:
              (lead?['sliced_for_model'] ??
                      rowById(
                        _libraryFiles,
                        body['library_file_id'],
                      )?['sliced_for_model'] ??
                      archive?['sliced_for_model'])
                  as String?,
          printer: body['printer_id'],
          versions: variantFiles.isNotEmpty,
        );
        if (extras.refused case final refused?) return refused;
        final batch = _batchForCopies(body['batch_id'] as int?, copies, name);
        if (batch case DemoResult refused) return refused;
        final batchMap = batch as Map<String, dynamic>?;
        final first = _queue.length;
        for (var n = 0; n < copies; n++) {
          _addQueued(
            {...body, 'extra_target_models': extras.models},
            variantFiles,
            archive,
            lead,
            name,
            batchMap,
          );
        }
        // The server answers with the first copy.
        return demoOk(_queueRow(_queue[first]));
      }
    }
    if (s.length == 2 && s[1] == 'history' && m == 'GET') {
      return demoOk(_queueHistory(q));
    }
    if (s.length == 2 && s[1] == 'todo' && m == 'GET') {
      return demoOk(_queueTodo());
    }
    if (s.length == 3 && s[1] == 'history' && s[2] == 'clear' && m == 'POST') {
      bool gone(Map<String, dynamic> i) =>
          _inHistory(i) &&
          queueLabelMatches(i['label'] as String?, q['label'] ?? '');
      final cleared = _queue.where(gone).length;
      _queue.removeWhere(gone);
      return demoOk({'cleared': cleared, 'kept': 0});
    }
    if (s.length == 2 && s[1] == 'bulk' && m == 'PATCH') {
      return _bulkUpdate(body);
    }
    if (s.length == 4 && s[1] == 'printer' && s[3] == 'resume' && m == 'POST') {
      return _resumeAfterFailure(int.tryParse(s[2]));
    }
    if (s.length == 4 && s[1] == 'model' && s[3] == 'resume' && m == 'POST') {
      return _resumeModelAfterFailure(Uri.decodeComponent(s[2]));
    }
    if (s.length == 2 && s[1] == 'duplicate' && m == 'POST') {
      return _duplicateQueued(body);
    }
    if (s.length >= 2 && s[1] == 'reorder') {
      final items = body['items'];
      if (items is List) {
        for (final it in items.whereType<Map>()) {
          final match = rowById(_queue, it['id']);
          if (match != null) match['position'] = it['position'];
        }
        _queue.sort(
          (a, b) => (a['position'] as int).compareTo(b['position'] as int),
        );
      }
      return demoOk(const {'ok': true});
    }
    final itemId = int.tryParse(s[1]);
    if (itemId == null) return demoNotFound();
    if (itemId == _printingRowId && s.length >= 3 && s[2] == 'stop') {
      if (_printingRow == null) {
        return (
          status: 400,
          body: {
            'detail':
                "Can only stop items that are printing, current status: "
                "'completed'",
          },
        );
      }
      _stopPrint();
      return demoOk(const {'message': 'Print stopped'});
    }
    final item = rowById(_queue, itemId);
    if (item == null) return demoNotFound();
    // One row, which the watch's queue reads before a start or a mapping.
    if (m == 'GET' && s.length == 2) return demoOk(_queueRow(item));
    if (m == 'DELETE') {
      _queue.remove(item);
      return demoOk(const {'ok': true});
    }
    if (m == 'PATCH') {
      // Every edit is checked against the budget of the center it will have;
      // the right to bill it only when the job moves (`update_queue_item`).
      final center = body.containsKey('cost_center_id')
          ? body['cost_center_id']
          : item['cost_center_id'];
      final overBudget = _budgetRefusal(
        center,
        _jobCost(item),
        checkAccess: center != item['cost_center_id'],
      );
      if (overBudget != null) return overBudget;
      if (_labelRefusal(body['label']) case final refused?) return refused;
      // As `update_queue_item`: a new list is judged against the job it ends
      // up as, and a new target or a printer without one drops the models.
      final target = body.containsKey('target_model')
          ? body['target_model'] as String?
          : item['target_model'] as String?;
      final printer = body.containsKey('printer_id')
          ? body['printer_id']
          : item['printer_id'];
      final extras = _extraModels(
        body['extra_target_models'] as List?,
        target: target,
        slicedFor: item['sliced_for_model'] as String?,
        printer: printer,
        versions: (item['variants'] as List?)?.isNotEmpty ?? false,
      );
      if (extras.refused case final refused?) return refused;
      item['cost_center_id'] = center;
      if (body.containsKey('extra_target_models')) {
        item['extra_target_models'] = extras.models;
      } else if (printer != null ||
          target?.toLowerCase() !=
              (item['target_model'] as String?)?.toLowerCase()) {
        item['extra_target_models'] = const <String>[];
      }
      if (body.containsKey('target_model')) {
        item['target_model'] = body['target_model'];
      }
      if (body.containsKey('printer_id')) {
        item['printer_id'] = body['printer_id'];
        item['printer_name'] = rowById(_printers, body['printer_id'])?['name'];
      }
      if (body.containsKey('ams_mapping')) {
        item['ams_mapping'] = body['ams_mapping'];
      }
      if (body.containsKey('gcode_injection')) {
        item['gcode_injection'] = body['gcode_injection'];
      }
      if (body.containsKey('confirm_outcome')) {
        item['confirm_outcome'] = body['confirm_outcome'];
      }
      if (body['clears_plate'] is bool) {
        _setClearsPlate(item, body['clears_plate'] as bool);
      }
      if (body.containsKey('label')) {
        item['label'] = _storedLabel(body['label']);
      }
      return demoOk(_queueRow(item));
    }
    if (s.length >= 3 && s[2] == 'cancel') {
      item['status'] = 'cancelled';
      return demoOk(const {'ok': true});
    }
    if (s.length == 3 && s[2] == 'start-now') {
      if (itemId != _preheatJobId || !_preheating) {
        return demoRefuse(409, 'This job is not preheating');
      }
      item['status'] = 'printing';
      item['started_at'] = isoUtc(clock.now());
      return demoOk(const {'message': 'Starting now'});
    }
    if (s.length >= 3 && s[2] == 'start') {
      final overBudget = _budgetRefusal(item['cost_center_id'], _jobCost(item));
      if (overBudget != null) return overBudget;
      item['status'] = 'printing';
      item['started_at'] = isoUtc(clock.now());
      return demoOk(const {'ok': true});
    }
    return _fallback(m);
  }

  int _nextQueueId = 200;

  /// The server's `_extra_models_json`: the list to store (never null, no
  /// blanks or repeats, not the target) or its refusal.
  ({List<String> models, DemoResult? refused}) _extraModels(
    List<dynamic>? asked, {
    required String? target,
    required String? slicedFor,
    required Object? printer,
    required bool versions,
  }) {
    ({List<String> models, DemoResult? refused}) refuse(String detail) =>
        (models: const [], refused: demoRefuse(400, detail));
    if (asked == null || asked.isEmpty) {
      return (models: const [], refused: null);
    }
    if (versions) return refuse('Cannot combine more models with variants');
    if (printer != null || target == null || target.isEmpty) {
      return refuse('More models need a target model');
    }
    final seen = {target.toLowerCase()};
    final models = <String>[];
    for (final model in asked.cast<String>()) {
      if (model.isEmpty || !seen.add(model.toLowerCase())) continue;
      if (!isGcodeCompatible(target, model) ||
          !isGcodeCompatible(slicedFor, model)) {
        return refuse('Their G-code is not interchangeable');
      }
      final active = _printers.firstWhereOrNull(
        (p) =>
            p['is_active'] == true &&
            (p['model'] as String?)?.toLowerCase() == model.toLowerCase(),
      );
      if (active == null) {
        return refuse('No active printers for model: $model');
      }
      // In the printers' spelling, as the server stores it.
      models.add(active['model'] as String);
    }
    return (models: models, refused: null);
  }

  /// `POST /queue/duplicate`: a copy of each queued or printing job at the end
  /// of the queue, and a count of the ones it may not copy (not queued or
  /// printing, or a printer-card upload whose file goes with the original).
  DemoResult _duplicateQueued(Map<String, dynamic> body) {
    final asked = body['item_ids'];
    if (asked is! List || asked.isEmpty || asked.length > 500) {
      return demoRefuse(422, 'item_ids takes 1 to 500 ids');
    }
    final created = <int>[];
    for (final id in asked.toSet()) {
      final source = rowById([?_printingRow, ..._queue], id);
      final copiable =
          source != null &&
          (source['status'] == 'pending' || source['status'] == 'printing') &&
          source['archive_deleted'] != true &&
          !(source['cleanup_library_after_dispatch'] == true &&
              source['archive_id'] == null);
      if (!copiable) continue;
      final copy = {
        ...source,
        'id': _nextQueueId++,
        'status': 'pending',
        'position': _queue.length + 1,
        'started_at': null,
        'completed_at': null,
        'batch_id': null,
        'batch_name': null,
        'manual_start': false,
        'created_at': isoUtc(clock.now()),
      };
      _queue.add(copy);
      created.add(copy['id'] as int);
    }
    return demoOk({
      'created_ids': created,
      'skipped_count': asked.toSet().length - created.length,
    });
  }

  /// The job printer 1 is running, as the queue lists it while it runs: the
  /// card on the Printers tab and the top of the queue are the same print. Built
  /// on every read from the print simulation, so a stop or the idle gap after
  /// one takes it off the queue as the server would.
  static const _printingRowId = 100;
  Map<String, dynamic>? get _printingRow => _stopped || !_printsNow(1)
      ? null
      : {
          ..._queueItem(
            id: _printingRowId,
            printerId: 1,
            position: 0,
            name: 'Bag dispenser',
            status: 'printing',
            timeSec: _printCycleSec,
            grams: 96.2,
            type: 'PETG',
            color: '#7B2FF7',
            createdDaysAgo: 0,
            libraryFileId: 4,
            amsMapping: const [3],
          ),
          'started_at': isoUtc(
            clock.now().subtract(Duration(seconds: _elapsedSec)),
          ),
        };

  /// An edit of `clears_plate` on a job: the item column and every alternative
  /// of a cross-model job, as `_apply_clears_plate_update` does.
  void _setClearsPlate(Map<String, dynamic> item, bool value) {
    item['clears_plate'] = value;
    for (final v
        in (item['variants'] as List?)?.whereType<Map>() ?? const <Map>[]) {
      v['clears_plate'] = value;
    }
  }

  /// `PATCH /queue/bulk` (`bulk_update_queue_items`): the same keys on every
  /// pending item named, the others only counted. A calibration sent as a
  /// boolean is stored as the string it maps to, as the server's validator does.
  DemoResult _bulkUpdate(Map<String, dynamic> body) {
    final ids = (body['item_ids'] as List?)?.whereType<int>().toList() ?? [];
    if (ids.isEmpty) {
      return demoRefuse(400, 'No item IDs provided');
    }
    final changes = {...body}..remove('item_ids');
    if (changes.isEmpty) {
      return demoRefuse(400, 'No fields to update');
    }
    if (_labelRefusal(changes['label']) case final refused?) return refused;
    final printerId = changes['printer_id'];
    final printer = rowById(_printers, printerId);
    if (printerId != null && printer == null) {
      return demoRefuse(400, 'Printer not found');
    }
    Object? stored(String key, Object? value) => switch (key) {
      'label' => _storedLabel(value),
      'bed_levelling' ||
      'flow_cali' ||
      'nozzle_offset_cali' when value is bool => value ? 'on' : 'off',
      _ => value,
    };
    var updated = 0;
    var skipped = 0;
    for (final item in _queue.where((e) => ids.contains(e['id']))) {
      if (item['status'] != 'pending') {
        skipped++;
        continue;
      }
      for (final e in changes.entries) {
        item[e.key] = stored(e.key, e.value);
      }
      if (changes['clears_plate'] is bool) {
        _setClearsPlate(item, changes['clears_plate'] as bool);
      }
      if (changes.containsKey('printer_id')) {
        item['printer_name'] = printer?['name'];
      }
      updated++;
    }
    return demoOk({
      'updated_count': updated,
      'skipped_count': skipped,
      'message': 'Updated $updated items',
    });
  }

  static const _historyStatuses = {
    'completed',
    'failed',
    'skipped',
    'cancelled',
  };

  static bool _inHistory(Map<String, dynamic> item) =>
      _historyStatuses.contains(item['status']);

  /// The 422 `QueueLabel` answers a label it cannot take with.
  static DemoResult? _labelRefusal(Object? value) =>
      value == null ||
          value is String && value.trim().runes.length <= queueLabelMaxLength
      ? null
      : demoRefuse(422, 'label: at most $queueLabelMaxLength characters');

  /// A label as the server stores it: trimmed, a blank one as null.
  static String? _storedLabel(Object? value) {
    final text = value is String ? value.trim() : '';
    return text.isEmpty ? null : text;
  }

  /// `GET /queue/history` as `list_queue_history` shapes it: the page in
  /// `sort_by` order, then the other runs of the batches on it.
  Map<String, dynamic> _queueHistory(Map<String, String> q) {
    final reverse = q['reverse'] == 'true';
    final limit = intQuery(q, 'limit', 50);
    String text(Map<String, dynamic> i, String key) =>
        ((i[key] ?? '') as String).toLowerCase();
    String when(Map<String, dynamic> i) =>
        (i['completed_at'] ?? i['created_at'] ?? '') as String;
    final all =
        _queue
            .where(
              (i) =>
                  _inHistory(i) &&
                  queueLabelMatches(i['label'] as String?, q['label'] ?? ''),
            )
            .toList()
          ..sort((a, b) {
            final cmp = switch (q['sort_by']) {
              'name' =>
                text(
                  a,
                  a['archive_name'] == null
                      ? 'library_file_name'
                      : 'archive_name',
                ).compareTo(
                  text(
                    b,
                    b['archive_name'] == null
                        ? 'library_file_name'
                        : 'archive_name',
                  ),
                ),
              'printer' => text(
                a,
                'printer_name',
              ).compareTo(text(b, 'printer_name')),
              _ => when(b).compareTo(when(a)),
            };
            return reverse ? -cmp : cmp;
          });
    final page = all.take(limit).toList();
    final batches = {for (final i in page) ?i['batch_id']};
    return {
      'items': [
        ...page,
        for (final i in all.skip(limit))
          if (batches.contains(i['batch_id'])) i,
      ],
      'total': all.length,
      'locations': const <String>[],
    };
  }

  /// `POST /queue/printer/{id}/resume`: the failed prints behind the gate stop
  /// holding it, and what it skipped goes back to `pending` — the two things
  /// `resume_queue_after_failure` does, counted as it counts them.
  DemoResult _resumeAfterFailure(int? printerId) {
    if (_printers.every((p) => p['id'] != printerId)) return demoNotFound();
    var acknowledged = 0;
    var restored = 0;
    for (final item in _queue) {
      if (item['printer_id'] != printerId) continue;
      final status = item['status'];
      if ((status == 'failed' || status == 'aborted') &&
          item['gate_acknowledged'] != true) {
        item['gate_acknowledged'] = true;
        acknowledged++;
      } else if (status == 'skipped' &&
          item['error_message'] == kPreviousFailureGate) {
        item['status'] = 'pending';
        item['error_message'] = null;
        item['completed_at'] = null;
        restored++;
      }
    }
    return demoOk({'acknowledged': acknowledged, 'restored': restored});
  }

  /// `POST /queue/model/{model}/resume`: the gate cleared on every printer of
  /// [model], as `resume_model_queue_after_failure` counts it. The server's next
  /// scheduler pass drops the waiting reason; the demo has none, so it does that
  /// here.
  DemoResult _resumeModelAfterFailure(String model) {
    final ids = {
      for (final p in _printers)
        if (p['model'] == model) p['id'],
    };
    var acknowledged = 0;
    for (final item in _queue) {
      final status = item['status'];
      if (ids.contains(item['printer_id']) &&
          (status == 'failed' || status == 'aborted') &&
          item['gate_acknowledged'] != true) {
        item['gate_acknowledged'] = true;
        acknowledged++;
      }
      final held = item['gate_failed_models'];
      if (held is List && held.contains(model)) {
        // The scheduler's next pass drops just this model from the list.
        final remaining = [
          for (final m in held)
            if (m != model) m,
        ];
        item['gate_failed_models'] = remaining;
        if (remaining.isEmpty &&
            item['waiting_reason'] == kModelGateWaitReason) {
          item['waiting_reason'] = null;
        }
      }
    }
    return demoOk({'acknowledged': acknowledged, 'printers': ids.length});
  }

  // --- Batches and orders (#342) ---

  /// Stored as the server stores them: targets per plate plus how each plate's
  /// runs ended. Everything else the response carries is derived in
  /// [_batchResponse], as `load_progress` derives it.
  late final List<Map<String, dynamic>> _batches = [
    {
      'id': 1,
      'name': 'Gridfinity bins ×8',
      'library_file_id': null,
      'status': 'active',
      'created_at': isoUtc(_daysAgo(2)),
      'completed_at': null,
      'created_by_username': 'demo',
      'project_id': 1,
      'due_date': isoUtc(_daysAgo(-3)),
      'notes': 'Two bags of four for the workshop drawers.',
      'external_source': null,
      'external_ref': null,
      'has_targets': true,
      'plates': [
        _demoPlate(null, null, target: 8, completed: 5, failed: 1, pending: 1),
      ],
    },
    // A shop order: the integration pair and a stranded plate, whose last
    // queue item was deleted, so only the other two can be dispatched.
    {
      'id': 2,
      'name': 'Keychain set · 3 plates',
      'library_file_id': 3,
      'status': 'active',
      'created_at': isoUtc(_daysAgo(4)),
      'completed_at': null,
      'created_by_username': 'demo',
      'project_id': null,
      'due_date': isoUtc(_daysAgo(1)),
      'notes': null,
      'external_source': 'shopify',
      'external_ref': '#1042',
      'has_targets': true,
      'plates': [
        _demoPlate(1, 'Tags', target: 4, completed: 4),
        _demoPlate(2, 'Rings', target: 4, completed: 1, failed: 1),
        _demoPlate(3, 'Charms', target: 2, canDispatch: false),
      ],
    },
    // What `POST /queue/` with `quantity: 3` makes on its own: a grouping.
    {
      'id': 3,
      'name': 'IKEA SAMLA box clips ×3',
      'library_file_id': null,
      'status': 'completed',
      'created_at': isoUtc(_daysAgo(9)),
      'completed_at': isoUtc(_daysAgo(8)),
      'created_by_username': 'demo',
      'project_id': null,
      'due_date': null,
      'notes': null,
      'external_source': null,
      'external_ref': null,
      'has_targets': false,
      'plates': [_demoPlate(null, null, target: 0, completed: 3)],
    },
  ];

  int _nextBatchId = 10;

  Map<String, dynamic> _demoPlate(
    int? plateId,
    String? name, {
    required int target,
    int completed = 0,
    int failed = 0,
    int pending = 0,
    bool canDispatch = true,
  }) => {
    'plate_id': plateId,
    'plate_name': name,
    'quantity_target': target,
    'completed_count': completed,
    'failed_count': failed,
    'pending_count': pending,
    'printing_count': 0,
    'cancelled_count': 0,
    'can_dispatch': canDispatch,
  };

  Map<String, dynamic> _batchResponse(Map<String, dynamic> b) {
    final hasTargets = b['has_targets'] == true;
    final plates = [
      for (final p in (b['plates'] as List).cast<Map<String, dynamic>>())
        () {
          final target = p['quantity_target'] as int;
          final dispatched =
              (p['completed_count'] as int) +
              (p['pending_count'] as int) +
              (p['printing_count'] as int);
          final remaining = (target - dispatched).clamp(0, 999);
          return {
            ...p,
            'dispatched': dispatched,
            'remaining': remaining,
            'skipped_count': 0,
            'actual_cost': (p['completed_count'] as int) == 0
                ? null
                : (p['completed_count'] as int) * 0.42,
            'estimated_remaining_cost': remaining * 0.42,
            'filament_used_grams': (p['completed_count'] as int) * 5.3,
            'print_time_seconds': (p['completed_count'] as int) * 1380,
            'can_dispatch': remaining > 0 && p['can_dispatch'] == true,
          };
        }(),
    ];
    int sum(String key) => plates.fold(0, (a, p) => a + (p[key] as int));
    final remaining = hasTargets ? sum('remaining') : 0;
    final dispatchable = hasTargets
        ? plates
              .where((p) => p['can_dispatch'] == true)
              .fold(0, (a, p) => a + (p['remaining'] as int))
        : 0;
    double? costOf(String key) {
      final values = [for (final p in plates) p[key] as double?].nonNulls;
      return values.isEmpty ? null : values.fold<double>(0, (a, v) => a + v);
    }

    return {
      for (final e in b.entries)
        if (e.key != 'plates') e.key: e.value,
      'archive_id': null,
      'quantity': hasTargets
          ? sum('quantity_target')
          : [
              'completed_count',
              'pending_count',
              'printing_count',
              'failed_count',
              'cancelled_count',
            ].fold(0, (a, key) => a + sum(key)),
      'created_by_id': 1,
      'pending_count': sum('pending_count'),
      'printing_count': sum('printing_count'),
      'completed_count': sum('completed_count'),
      'failed_count': sum('failed_count'),
      'cancelled_count': sum('cancelled_count'),
      'skipped_count': 0,
      'target_count': hasTargets ? sum('quantity_target') : 0,
      'remaining_count': remaining,
      'dispatchable_count': dispatchable,
      'actual_cost': costOf('actual_cost'),
      'estimated_remaining_cost': hasTargets
          ? costOf('estimated_remaining_cost')
          : null,
      'filament_used_grams': costOf('filament_used_grams'),
      'print_time_seconds': sum('print_time_seconds'),
      'plates': hasTargets ? plates : const <Object>[],
    };
  }

  DemoResult? _batchRoute(
    String m,
    List<String> s,
    Map<String, String> q,
    Map<String, dynamic> body,
  ) {
    if (s.length == 2) {
      if (m == 'GET') {
        final status = q['status'];
        return demoOk([
          for (final b in _batches.reversed)
            if (status == null || b['status'] == status) _batchResponse(b),
        ]);
      }
      if (m == 'POST') return _createBatch(body);
      return _fallback(m);
    }
    final batch = _batches.where((b) => b['id'] == int.tryParse(s[2]));
    if (batch.isEmpty) {
      return demoRefuse(404, 'Batch not found');
    }
    final b = batch.first;
    final plates = (b['plates'] as List).cast<Map<String, dynamic>>();
    if (s.length == 3 && m == 'GET') return demoOk(_batchResponse(b));
    if (s.length == 3 && m == 'PATCH') {
      for (final key in ['name', 'notes', 'due_date', 'project_id', 'status']) {
        if (body[key] != null) b[key] = body[key];
      }
      final targets = body['plates'];
      if (targets is List) {
        final old = {for (final p in plates) p['plate_id']: p};
        b['plates'] = [
          for (final t in targets.whereType<Map>())
            {
              ...?old[t['plate_id']],
              if (old[t['plate_id']] == null)
                ..._demoPlate(
                  t['plate_id'] as int?,
                  t['plate_name'] as String?,
                  target: 0,
                ),
              'quantity_target': t['quantity_target'],
            },
        ];
      }
      return demoOk(_batchResponse(b));
    }
    if (s.length == 3 && m == 'DELETE') {
      b['status'] = 'cancelled';
      for (final p in plates) {
        p['cancelled_count'] =
            (p['cancelled_count'] as int) + (p['pending_count'] as int);
        p['pending_count'] = 0;
      }
      for (final i in _queue) {
        if (i['batch_id'] == b['id'] && i['status'] == 'pending') {
          i['status'] = 'cancelled';
        }
      }
      return demoOk({'message': 'Batch cancelled'});
    }
    if (s.length == 4 && s[3] == 'ungroup' && m == 'POST') {
      final members = _queue.where((i) => i['batch_id'] == b['id']).toList();
      for (final i in members) {
        i['batch_id'] = null;
        i['batch_name'] = null;
      }
      _batches.remove(b);
      return demoOk({
        'ungrouped_count': members.length,
        'message': 'Ungrouped ${members.length} item(s)',
      });
    }
    if (s.length == 4 && s[3] == 'dispatch' && m == 'POST') {
      if (b['status'] == 'cancelled') {
        return demoRefuse(400, 'Cannot dispatch a cancelled batch');
      }
      final onlyPlate = body['only_plate'] == true;
      final response = _batchResponse(b);
      final owed = [
        for (final (i, p) in (response['plates'] as List).indexed)
          if ((p as Map)['remaining'] as int > 0 &&
              (!onlyPlate || p['plate_id'] == body['plate_id']))
            (plates[i], p),
      ];
      final stranded = [
        for (final (_, p) in owed)
          if (p['can_dispatch'] != true) p,
      ];
      if (owed.isNotEmpty && stranded.length == owed.length) {
        final names = stranded
            .map((p) => p['plate_name'] ?? 'Plate ${p['plate_id'] ?? 1}')
            .join(', ');
        return (
          status: 400,
          body: {
            'detail':
                '$names ${stranded.length > 1 ? 'have' : 'has'} no queued or '
                'finished run to copy settings '
                'from. Queue the plate once from the file, then dispatch the '
                'rest from here.',
          },
        );
      }
      for (final (stored, p) in owed) {
        if (p['can_dispatch'] != true) continue;
        final runs = p['remaining'] as int;
        stored['pending_count'] = (stored['pending_count'] as int) + runs;
        for (var n = 0; n < runs; n++) {
          _queue.add(
            _queueItem(
              id: _nextQueueId++,
              printerId: null,
              position: _queue.length + 1,
              name: '${b['name']}',
              status: 'pending',
              timeSec: 1380,
              grams: 5.3,
              type: 'PLA',
              color: '#1F8F4D',
              createdDaysAgo: 0,
              batchId: b['id'] as int,
              batchName: b['name'] as String,
            ),
          );
        }
      }
      return demoOk(_batchResponse(b));
    }
    return _fallback(m);
  }

  DemoResult _createBatch(Map<String, dynamic> body) {
    final name = (body['name'] as String?)?.trim() ?? '';
    if (name.isEmpty) {
      return demoRefuse(400, 'Batch name is required');
    }
    final id = _nextBatchId++;
    final itemIds = (body['item_ids'] as List?)?.whereType<int>().toSet();
    var grouped = 0;
    for (final i in _queue) {
      if (itemIds != null &&
          itemIds.contains(i['id']) &&
          i['status'] == 'pending' &&
          i['batch_id'] == null) {
        i['batch_id'] = id;
        i['batch_name'] = name;
        grouped++;
      }
    }
    final targets = (body['plates'] as List?)?.whereType<Map>().toList();
    _batches.add({
      'id': id,
      'name': name,
      'library_file_id': body['library_file_id'],
      'status': 'active',
      'created_at': isoUtc(clock.now()),
      'completed_at': null,
      'created_by_username': 'demo',
      'project_id': body['project_id'],
      'due_date': body['due_date'],
      'notes': body['notes'],
      'external_source': null,
      'external_ref': null,
      'has_targets': targets != null,
      'plates': [
        if (targets == null)
          _demoPlate(null, null, target: 0, pending: grouped)
        else
          for (final t in targets)
            _demoPlate(
              t['plate_id'] as int?,
              t['plate_name'] as String?,
              target: t['quantity_target'] as int,
            ),
      ],
    });
    return demoOk(_batchResponse(_batches.last));
  }

  // --- Archives + stats ---

  late final List<Map<String, dynamic>> _archiveRows = _buildArchives();

  /// Reading the archives builds the print log first: the run totals on each
  /// row are summed from it (`_setRunTotals`).
  List<Map<String, dynamic>> get _archives {
    _printLog;
    return _archiveRows;
  }

  List<Map<String, dynamic>> _buildArchives() {
    var id = 40;
    Map<String, dynamic> a(
      String name,
      int printerId,
      int daysAgo, {
      required int estSec,
      required double grams,
      String type = 'PLA',
      String color = '#000000',
      String status = 'completed',
      String? failureReason,
      double? cost,
      double? energyKwh,
      int quantity = 1,
      int? plateId,
      // What the run actually drew — what the print log stores and every
      // statistic sums, as against the whole-file estimate in [grams]. The two
      // are the same figure for a print that ran to the end without a tracked
      // spool, which is the usual case and the default here. [actualGrams] is
      // for one that stopped partway; [noUsageRecorded] for one that stopped
      // before it drew anything, where the server keeps no figure at all rather
      // than a zero.
      double? actualGrams,
      bool noUsageRecorded = false,
      // The outcome prompt (#1898): whether the run asked for one, and the
      // verdict it got with where it came from.
      bool confirmRequested = false,
      // The print cleared its own plate (#3576); a reprint inherits it.
      bool clearsPlate = false,
      String? verdict,
      String? verdictSource,
      // What the archive detail shows beyond the numbers: the project chip,
      // the user's tags and note, the link button, the run-count chip and the
      // per-slot filament lines a sliced multi-material file carries.
      int? projectId,
      String? tags,
      String? notes,
      String? externalUrl,
      int runCount = 1,
      // How the runs ended, for a print with more than one (see
      // `_buildPrintLog`, which logs the extra ones).
      int? goodRuns,
      int? failedRuns,
      List<Map<String, dynamic>>? filamentSlots,
      // The picture keys in `assets/demo/`: [media] for the render, [photos]
      // for what the camera saw when the print ended.
      String? media,
      List<String> photos = const [],
      bool favorite = false,
    }) {
      final started = _daysAgo(daysAgo, hours: 3);
      final actualSec = status == 'completed'
          ? (estSec * 1.06).round()
          : (estSec * 0.4).round();
      return {
        'id': id++,
        'printer_id': printerId,
        'project_id': projectId,
        'project_name': projectId == null
            ? null
            : _projects.firstWhere((p) => p['id'] == projectId)['name'],
        'filename': '$name.gcode.3mf',
        'file_path': 'archive/demo/$name.gcode.3mf',
        'file_size': 1500000 + name.length * 37000,
        'thumbnail_path': media == null ? null : 'archive/demo/$media.png',
        'timelapse_path': null,
        'duplicate_count': 0,
        'duplicate_sequence': 0,
        'object_count': quantity,
        'print_name': name,
        'plate_id': plateId,
        'print_time_seconds': estSec,
        'actual_time_seconds': actualSec,
        'time_accuracy': status == 'completed'
            ? _r1(estSec / actualSec * 100)
            : null,
        'filament_used_grams': grams,
        'filament_type': type,
        'filament_color': color,
        'layer_height': 0.2,
        'total_layers': (estSec / 40).round(),
        'nozzle_diameter': 0.4,
        'bed_type': 'Textured PEI Plate',
        'nozzle_temperature': type == 'PETG' ? 240 : 220,
        'sliced_for_model': printerId == 2 ? 'P1S' : 'X1C',
        'status': status,
        'started_at': isoUtc(started),
        'completed_at': isoUtc(started.add(Duration(seconds: actualSec))),
        'extra_data': <String, dynamic>{'filament_slots': ?filamentSlots},
        'external_url': externalUrl,
        'is_favorite': favorite,
        'tags': tags,
        'notes': notes,
        'cost': cost ?? _r1(grams * 0.025),
        'photos': [for (final key in photos) '$key.jpg'],
        'failure_reason': failureReason,
        'quantity': quantity,
        'energy_kwh': energyKwh ?? _r1(estSec / 3600 * 0.11),
        'energy_cost': _r1((energyKwh ?? estSec / 3600 * 0.11) * 0.3),
        // Only printer 1 has a wear rate, so the other printers' runs show
        // the "no rate set" half of the field.
        'wear_cost': printerId == 1
            ? _r1(actualSec / 3600 * _demoWearCostPerHour)
            : null,
        'created_at': isoUtc(started),
        'created_by_username': DemoConfig.username,
        'run_count': runCount,
        'last_run_at': isoUtc(started),
        'total_filament_actual_grams': noUsageRecorded
            ? null
            : (actualGrams ?? grams),
        'successful_run_count': goodRuns ?? (status == 'completed' ? 1 : 0),
        'failed_run_count': failedRuns ?? (status == 'failed' ? 1 : 0),
        'confirm_requested': confirmRequested,
        'clears_plate': clearsPlate,
        'user_verdict': verdict,
        'user_verdict_source': verdictSource,
        'user_verdict_at': verdict == null
            ? null
            : isoUtc(started.add(Duration(seconds: actualSec + 600))),
      };
    }

    return [
      // The one multi-plate print in the demo: without it the plate line on the
      // detail sheet and the plate picker in the print form have nothing to
      // stand on, and both are part of what the demo is showing off.
      a(
        'Bag dispenser',
        1,
        1,
        estSec: 5400,
        grams: 96.2,
        color: '#000000,#FFFFFF',
        plateId: 2,
        projectId: 1,
        tags: 'workshop,storage',
        notes: 'Plate 1 printed separately; the lids go on plate 2.',
        runCount: 3,
        goodRuns: 2,
        failedRuns: 1,
        media: 'bag-dispenser',
        clearsPlate: true,
        photos: const ['bag-dispenser'],
        // Listed per plate, as the server's parser stores a multi-plate
        // export: slot 1 twice, which the app sums.
        filamentSlots: const [
          {'slot_id': 1, 'used_g': 48.1, 'type': 'PLA', 'color': '#000000'},
          {'slot_id': 1, 'used_g': 33.6, 'type': 'PLA', 'color': '#000000'},
          {'slot_id': 2, 'used_g': 14.5, 'type': 'PLA', 'color': '#FFFFFF'},
        ],
      ),
      a(
        'Mikrus slot',
        1,
        2,
        estSec: 3540,
        grams: 15.8,
        color: '#1F5FD8',
        confirmRequested: true,
        externalUrl: 'https://www.printables.com/',
        media: 'mikrus-slot',
        photos: const ['mikrus-slot'],
      ),
      a(
        'Xbox controller lid',
        2,
        3,
        estSec: 7920,
        grams: 48.4,
        type: 'PETG',
        color: '#CFC5A8',
        media: 'controller-lid',
        photos: const ['controller-lid'],
      ),
      a(
        'Dreame L10s bumper support',
        1,
        4,
        estSec: 4260,
        grams: 31.7,
        color: '#FFFFFF',
        confirmRequested: true,
        verdict: 'reject',
        verdictSource: 'link',
        media: 'bumper-support',
        photos: const ['bumper-support'],
      ),
      a(
        'Box – plate 2',
        2,
        6,
        estSec: 10680,
        grams: 88.1,
        color: '#3B3B3B',
        media: 'box-plate-2',
        status: 'failed',
        failureReason: 'Spaghetti detected',
        actualGrams: 35.2,
      ),
      a(
        'Monitor alignment clip x8',
        1,
        7,
        estSec: 5520,
        grams: 42.3,
        type: 'PETG',
        color: '#3B3B3B',
        quantity: 8,
        media: 'monitor-clip',
      ),
      a(
        'Pet feeder – plate 2',
        2,
        9,
        estSec: 12480,
        grams: 132.5,
        color: '#FFFFFF',
        media: 'pet-feeder-plate-2',
        photos: const ['pet-feeder-plate-2', 'pet-feeder'],
      ),
      a(
        'RJ45 needle',
        1,
        12,
        estSec: 3120,
        grams: 22.9,
        color: '#7B2FF2',
        media: 'rj45-needle',
        photos: const ['rj45-needle'],
      ),
      a(
        'IKEA SAMLA box clips',
        3,
        15,
        estSec: 8340,
        grams: 68.9,
        color: '#FFFFFF',
        confirmRequested: true,
        verdict: 'good',
        verdictSource: 'plate_clear',
        media: 'samla-clips',
        photos: const ['samla-clips'],
      ),
      // Stopped on the first layer, so there is no measured figure at all —
      // the case the archive sheet has a line for.
      a(
        'Handle',
        1,
        18,
        estSec: 4980,
        grams: 38.2,
        type: 'PETG',
        color: '#FFFFFF',
        status: 'failed',
        failureReason: 'Bed adhesion',
        noUsageRecorded: true,
        media: 'handle',
      ),
      a(
        'Box',
        2,
        22,
        estSec: 9840,
        grams: 104.6,
        color: '#000000',
        media: 'box',
        photos: const ['box'],
      ),
      a(
        'Vacuum diffuser',
        1,
        26,
        estSec: 14400,
        grams: 156.3,
        type: 'TPU',
        color: '#0ACC38',
        media: 'vacuum-diffuser',
        // The one the purge preview counts as kept.
        favorite: true,
      ),
      // The same file printed again before each print was a run of one
      // archive: the duplicate "Merge duplicates" offers to fold into the
      // failed first try. Last, so no other demo archive changes its id.
      a(
        'Handle',
        1,
        16,
        estSec: 4980,
        grams: 38.2,
        type: 'PETG',
        color: '#FFFFFF',
        media: 'handle',
      ),
    ];
  }

  // --- Print log ---

  /// One row per run, built from the archives plus the runs whose archive is
  /// gone — the orphans are the half of this table nothing else in the app can
  /// reach, so the demo would misrepresent the screen without them.
  ///
  /// Carries `cost` / `energy_kwh` / `energy_cost` because the reported version
  /// is past 1.2.5.3, which sends them (server #2636). The archives already hold both
  /// figures, so a run reads the same here as it does in the statistics.
  late final List<Map<String, dynamic>> _printLog = _buildPrintLog();

  List<Map<String, dynamic>> _buildPrintLog() {
    var id = 900;
    Map<String, dynamic> row(
      Map<String, dynamic> archive, {
      String? failureReason,
    }) => {
      'id': id++,
      'archive_id': archive['id'],
      'print_name': archive['print_name'],
      'printer_name': _printerName(archive['printer_id'] as int?),
      'printer_id': archive['printer_id'],
      'status': archive['status'],
      'started_at': archive['started_at'],
      'completed_at': archive['completed_at'],
      'duration_seconds': archive['actual_time_seconds'],
      'filament_type': archive['filament_type'],
      'filament_color': archive['filament_color'],
      // The run's own figure, not the file's estimate — the same
      // distinction the server keeps, and what makes the archive sheet's
      // second line agree with this table.
      'filament_used_grams': archive['total_filament_actual_grams'],
      'cost': archive['cost'],
      'energy_kwh': archive['energy_kwh'],
      'energy_cost': archive['energy_cost'],
      'wear_cost': archive['wear_cost'],
      'failure_reason': failureReason ?? archive['failure_reason'],
      'thumbnail_path': archive['thumbnail_path'],
      'created_by_id': 1,
      'created_by_username': DemoConfig.username,
      'created_at': archive['created_at'],
      // What each print keeps of its own since the archive redesign (1.3.0):
      // the latest print holds the archive's finish photos.
      'plate_id': archive['plate_id'],
      'user_verdict': archive['user_verdict'],
      'user_verdict_source': archive['user_verdict_source'],
      'confirm_requested': archive['confirm_requested'],
      'duration_unmeasured': false,
      'quantity': archive['quantity'],
      'notes': null,
      'photos': archive['photos'],
      'timelapse_path': null,
    };

    // The earlier prints of a file printed more than once: the multi-plate
    // demo print ran plate 1 on its own, and plate 2 once before it worked.
    Map<String, dynamic> earlier(
      Map<String, dynamic> archive, {
      required int plateId,
      required int daysAgo,
      required String status,
      String? verdict,
      String? notes,
      String? failureReason,
    }) {
      final started = _daysAgo(daysAgo, hours: 6);
      final seconds = status == 'completed' ? 2700 : 1100;
      return {
        ...row(archive, failureReason: failureReason),
        'status': status,
        'started_at': isoUtc(started),
        'completed_at': isoUtc(started.add(Duration(seconds: seconds))),
        'duration_seconds': seconds,
        'filament_used_grams': status == 'completed' ? 48.1 : 19.6,
        'cost': status == 'completed' ? 1.2 : 0.49,
        'created_at': isoUtc(started),
        'plate_id': plateId,
        'user_verdict': verdict,
        'user_verdict_source': verdict == null ? null : 'dialog',
        'confirm_requested': verdict != null,
        'notes': notes,
        'photos': const <String>[],
      };
    }

    final multi = _archiveRows.firstWhere((a) => a['run_count'] == 3);

    Map<String, dynamic> orphan(
      String name,
      int printerId,
      int daysAgo, {
      required String status,
      String? failureReason,
      int durationSeconds = 1800,
      double? energyKwh,
    }) {
      final started = _daysAgo(daysAgo, hours: 5);
      return {
        'id': id++,
        // The archive is gone; the run survived it (`ON DELETE SET NULL`).
        'archive_id': null,
        'print_name': name,
        'printer_name': _printerName(printerId),
        'printer_id': printerId,
        'status': status,
        'started_at': isoUtc(started),
        'completed_at': isoUtc(started.add(Duration(seconds: durationSeconds))),
        'duration_seconds': durationSeconds,
        'filament_type': 'PLA',
        'filament_color': '#0ACCB8',
        'filament_used_grams': 18.4,
        'cost': _r1(18.4 * 0.025),
        // A run on a printer with a smart plug behind it. The orphan below is
        // deliberately left without one — a null there is "no plug", and the
        // screen has to read differently from a zero.
        'energy_kwh': energyKwh,
        'energy_cost': energyKwh == null ? null : _r1(energyKwh * 0.3),
        'failure_reason': failureReason,
        'thumbnail_path': null,
        'created_by_id': null,
        'created_by_username': null,
        'created_at': isoUtc(started),
      };
    }

    final log = [
      // Newest first, the order the server sorts by.
      orphan(
        'Bracket v3 (deleted archive)',
        1,
        0,
        status: 'failed',
        failureReason: 'cloggedNozzle',
        energyKwh: 0.06,
      ),
      for (final a in _archiveRows) row(a),
      earlier(
        multi,
        plateId: 1,
        daysAgo: 2,
        status: 'completed',
        verdict: 'good',
        notes: 'Lids snap on without sanding.',
      ),
      earlier(
        multi,
        plateId: 2,
        daysAgo: 3,
        status: 'failed',
        failureReason: 'adhesionFailure',
      ),
      orphan('Test cube', 2, 30, status: 'cancelled', durationSeconds: 420),
    ];
    for (final a in _archiveRows) {
      _setRunTotals(a, log);
    }
    return log;
  }

  /// The run counts and totals of an archive whose prints were moved or
  /// deleted, read again from the print log.
  void _syncRuns(Map<String, dynamic> archive) {
    final runs = _printLog.where((e) => e['archive_id'] == archive['id']);
    archive['run_count'] = runs.length;
    archive['successful_run_count'] = runs
        .where((e) => e['status'] == 'completed')
        .length;
    archive['failed_run_count'] = runs
        .where((e) => e['status'] == 'failed')
        .length;
    _setRunTotals(archive, _printLog);
  }

  /// The four `total_*` figures the server sums over an archive's prints
  /// (`_load_run_aggregates`, #3609); null where no print has the figure.
  void _setRunTotals(
    Map<String, dynamic> archive,
    List<Map<String, dynamic>> log,
  ) {
    final runs = log.where((e) => e['archive_id'] == archive['id']);
    double? sum(String key, int digits) {
      final values = [
        for (final r in runs)
          if (r[key] case final num v) v,
      ];
      if (values.isEmpty) return null;
      final total = values.reduce((a, b) => a + b);
      return double.parse(total.toStringAsFixed(digits));
    }

    archive['total_cost'] = sum('cost', 2);
    archive['total_energy_kwh'] = sum('energy_kwh', 3);
    archive['total_energy_cost'] = sum('energy_cost', 2);
    archive['total_wear_cost'] = sum('wear_cost', 2);
  }

  String? _printerName(int? printerId) {
    for (final p in _printers) {
      if (p['id'] == printerId) return '${p['name']}';
    }
    return null;
  }

  /// The demo refuses what the real server refuses, or the editor would look
  /// like it accepts anything. Both lists are the ones the app itself offers
  /// (`print_run.dart`), so the demo cannot drift into accepting a value the
  /// picker no longer shows. `''` is extra here and only here: clearing the
  /// cause is an action, not a cause, so it is not part of the vocabulary.
  static final _printLogReasons = {'', ...printLogFailureReasons};

  DemoResult? _printLogRoute(
    String m,
    List<String> s,
    Map<String, String> q,
    Map<String, dynamic> body,
  ) {
    if (s.length == 1) {
      if (m == 'GET') {
        final matched = _sortPrintLog(_filterPrintLog(q), q);
        final offset = intQuery(q, 'offset', 0);
        final limit = intQuery(q, 'limit', 50);
        final page = offset >= matched.length
            ? const <Map<String, dynamic>>[]
            : matched.sublist(offset, math.min(offset + limit, matched.length));
        return demoOk({'items': page, 'total': matched.length});
      }
      if (m == 'DELETE') {
        // Clears every row, ignoring the filters above — as the route does.
        final deleted = _printLog.length;
        _printLog.clear();
        _archives.forEach(_syncRuns);
        return demoOk({'deleted': deleted});
      }
      return _fallback(m);
    }

    final entryId = int.tryParse(s[1]);
    final entry = rowById(_printLog, entryId);
    if (s.length >= 3 && s[2] == 'thumbnail') return demoNotFound();
    if (entry == null) return demoNotFound();

    if (m == 'DELETE') {
      _printLog.remove(entry);
      final owner = rowById(_archives, entry['archive_id']);
      if (owner != null) _syncRuns(owner);
      return demoOk({'status': 'deleted', 'id': entryId});
    }
    if (m == 'PATCH') {
      if (body.containsKey('failure_reason')) {
        final reason = '${body['failure_reason'] ?? ''}';
        if (!_printLogReasons.contains(reason)) {
          return demoRefuse(400, "Unknown failure_reason: '$reason'");
        }
        entry['failure_reason'] = reason.isEmpty ? null : reason;
      }
      if (body.containsKey('notes')) {
        final notes = '${body['notes'] ?? ''}'.trim();
        entry['notes'] = notes.isEmpty ? null : notes;
      }
      if (body['status'] != null) {
        final status = '${body['status']}';
        if (!printLogStatuses.contains(status)) {
          return demoRefuse(400, "Unknown status: '$status'");
        }
        entry['status'] = status;
      }
      return demoOk(entry);
    }
    return _fallback(m);
  }

  /// Orders a filtered log the way `_SORTABLE_COLUMNS` does, nulls last in both
  /// directions.
  ///
  /// Served rather than ignored because the app only shows the sort control on
  /// a server that honours it — a demo that took the parameters and returned
  /// the same order would be exactly the silent drop the version gate exists to
  /// avoid.
  List<Map<String, dynamic>> _sortPrintLog(
    List<Map<String, dynamic>> rows,
    Map<String, String> q,
  ) {
    final column = q['sort_by'];
    if (column == null) return rows;
    Comparable<Object>? key(Map<String, dynamic> e) => switch (column) {
      'date' => '${e['started_at'] ?? e['created_at']}',
      'print_name' => '${e['print_name'] ?? ''}'.toLowerCase(),
      'printer' => '${e['printer_name'] ?? ''}'.toLowerCase(),
      'user' => '${e['created_by_username'] ?? ''}'.toLowerCase(),
      'status' => '${e['status']}',
      'duration' => e['duration_seconds'] as int?,
      'completed_at' => e['completed_at'] as String?,
      'filament' => '${e['filament_type'] ?? ''}',
      'filament_used' => (e['filament_used_grams'] as num?)?.toDouble(),
      'cost' => (e['cost'] as num?)?.toDouble(),
      'energy' => (e['energy_kwh'] as num?)?.toDouble(),
      'energy_cost' => (e['energy_cost'] as num?)?.toDouble(),
      'wear_cost' => (e['wear_cost'] as num?)?.toDouble(),
      _ => null,
    };
    final descending = q['sort_dir'] != 'asc';
    final sorted = [...rows]
      ..sort((a, b) {
        final ka = key(a);
        final kb = key(b);
        // Nulls last whichever way the column is pointing, as the server does:
        // an empty column must not bury the rows that do have a value.
        if (ka == null) return kb == null ? 0 : 1;
        if (kb == null) return -1;
        final cmp = ka.compareTo(kb as Object);
        return descending ? -cmp : cmp;
      });
    return sorted;
  }

  /// A `date_from` / `date_to` query value as the instant it means.
  ///
  /// The app sends those without a zone marker on purpose — the real server's
  /// columns are naive UTC and a tz-aware bind param compares against them
  /// differently per database. Dart reads a zoneless string as **local**, so
  /// taking it as written moved the filter boundary by the device's offset
  /// against the demo's own timestamps, which are tagged UTC.
  static DateTime? _utcQueryInstant(String? value) {
    if (value == null || value.isEmpty) return null;
    final zoned = RegExp(r'([Zz]|[+-]\d{2}:?\d{2})$').hasMatch(value);
    return DateTime.tryParse(zoned ? value : '${value}Z');
  }

  List<Map<String, dynamic>> _filterPrintLog(Map<String, String> q) {
    final search = (q['search'] ?? '').toLowerCase();
    final printerId = int.tryParse(q['printer_id'] ?? '');
    final status = q['status'];
    final username = q['created_by_username'];
    final from = _utcQueryInstant(q['date_from']);
    final to = _utcQueryInstant(q['date_to']);
    return _printLog.where((e) {
      if (search.isNotEmpty &&
          !'${e['print_name'] ?? ''}'.toLowerCase().contains(search)) {
        return false;
      }
      if (printerId != null && e['printer_id'] != printerId) return false;
      if (status != null && e['status'] != status) return false;
      if (username != null && e['created_by_username'] != username) {
        return false;
      }
      final created = DateTime.tryParse('${e['created_at']}');
      if (created == null) return true;
      if (from != null && created.isBefore(from)) return false;
      if (to != null && created.isAfter(to)) return false;
      return true;
    }).toList();
  }

  DemoResult? _archivesRoute(
    String m,
    List<String> s,
    Map<String, String> q,
    Map<String, dynamic> body,
  ) {
    if (s.length == 1 && m == 'GET') return demoOk(_pageArchives(q));
    if (s.length >= 2) {
      switch (s[1]) {
        case 'search':
          final query = (q['q'] ?? '').toLowerCase();
          return demoOk(
            _archives
                .where(
                  (a) =>
                      ('${a['print_name']}'.toLowerCase()).contains(query) ||
                      ('${a['filename']}'.toLowerCase()).contains(query),
                )
                .toList(),
          );
        case 'stats':
          return demoOk(_archiveStats());
        case 'slim':
          return demoOk([
            for (final a in _pageArchives(q))
              {
                'status': a['status'],
                'created_at': a['created_at'],
                'printer_id': a['printer_id'],
                'print_name': a['print_name'],
                'print_time_seconds': a['print_time_seconds'],
                'actual_time_seconds': a['actual_time_seconds'],
                'filament_used_grams': a['filament_used_grams'],
                'filament_type': a['filament_type'],
                'filament_color': a['filament_color'],
                'started_at': a['started_at'],
                'completed_at': a['completed_at'],
                'cost': a['cost'],
                'quantity': a['quantity'],
              },
          ]);
        case 'analysis':
          return demoOk(_failureAnalysis(q));
        case 'prints':
          return demoOk(_demoPrints(q));
        case 'merge-count':
          return demoOk({'groups': _mergeGroups().length});
        case 'merge-preview':
          return demoOk({
            'groups': [
              for (final g in _mergeGroups())
                {
                  'survivor': _mergeBrief(g.first),
                  'merged': [for (final a in g.skip(1)) _mergeBrief(a)],
                  'skipped': null,
                },
            ],
          });
        case 'merge' when m == 'POST':
          return demoOk(_merge(body));
        case 'purge':
          if (s.length >= 3 && s[2] == 'preview') {
            final days = intQuery(q, 'older_than_days', 0);
            // Favourites are never purged, only counted (#3700).
            final past = _archivesOlderThan(days);
            final old = [
              for (final a in past)
                if (a['is_favorite'] != true) a,
            ];
            return demoOk({
              'count': old.length,
              'total_bytes': old.fold<int>(
                0,
                (sum, a) => sum + (a['file_size'] as int),
              ),
              'sample_filenames': [for (final a in old.take(3)) a['filename']],
              'older_than_days': days,
              'favorites_kept': past.length - old.length,
            });
          }
          if (m == 'POST') return demoOk(const {'deleted': 0});
      }
      final aid = int.tryParse(s[1]);
      if (aid != null) {
        final archive = rowById(_archives, aid);
        if (archive == null) return demoNotFound();
        if (m == 'DELETE') {
          _archives.remove(archive);
          return demoOk(const {'ok': true});
        }
        if (s.length >= 3 && s[2] == 'capabilities') {
          return demoOk({
            'has_model': false,
            'has_gcode': true,
            // Only the one archive kept the project file it was sliced from,
            // which is the whole of what `sliceable` asks about — every other
            // demo archive is a plain `gcode.3mf` print output, and the server
            // answers false for those too.
            'has_source': aid == _sliceableArchiveId,
          });
        }
        if (s.length >= 3 && s[2] == 'slice' && m == 'POST') {
          if (aid != _sliceableArchiveId) {
            return demoRefuse(400, 'Archive has no source file to slice');
          }
          return _startSlice(isArchive: true, source: archive, body: body);
        }
        if (s.length >= 3 && s[2] == 'filament-requirements') {
          return demoOk(_archiveFilaments(archive));
        }
        if (s.length >= 3 && s[2] == 'plates') {
          return demoOk(_demoPlates(archive));
        }
        if (s.length == 3 && s[2] == 'runs' && m == 'GET') {
          return demoOk(_archiveRuns(archive));
        }
        if (s.length == 3 && s[2] == 'printer-media' && m == 'GET') {
          return demoOk(_archiveMedia(archive));
        }
        if (s.length == 2 && m == 'GET') return demoOk(archive);
        // The demo stands in for a current server, so it knows the key and
        // answers with the row as stored — which is what tells the app the
        // edit landed. `containsKey`, not a null check: a present null is how
        // the weight is cleared.
        if (s.length == 2 && m == 'PATCH' && body['run_id'] != null) {
          return _patchArchiveRun(archive, body);
        }
        if (s.length == 2 && m == 'PATCH') {
          if (body.containsKey('filament_used_grams')) {
            archive['filament_used_grams'] = body['filament_used_grams'];
          }
          if (body.containsKey('user_verdict')) {
            final verdict = body['user_verdict'];
            archive['user_verdict'] = verdict;
            archive['user_verdict_source'] = verdict == null
                ? null
                : body['user_verdict_source'] ?? 'api';
            archive['user_verdict_at'] = verdict == null
                ? null
                : isoUtc(clock.now());
          }
          if (body.containsKey('failure_reason')) {
            archive['failure_reason'] = body['failure_reason'];
          }
          return demoOk(archive);
        }
      }
    }
    return _fallback(m);
  }

  /// `PATCH /archives/{id}` with `run_id`: that print's outcome only. Answered
  /// as any `PATCH` is, with the archive as its latest print shows it.
  DemoResult _patchArchiveRun(
    Map<String, dynamic> archive,
    Map<String, dynamic> body,
  ) {
    final run = _printLog
        .where(
          (e) => e['id'] == body['run_id'] && e['archive_id'] == archive['id'],
        )
        .firstOrNull;
    if (run == null) return demoRefuse(404, 'Run not found');
    const outcome = {
      'run_id',
      'user_verdict',
      'user_verdict_source',
      'failure_reason',
      'status',
    };
    if (body.keys.any((k) => !outcome.contains(k))) {
      return (
        status: 400,
        body: {
          'detail':
              "run_id applies to a run's outcome only: its verdict, status and failure reason",
        },
      );
    }
    if (body.containsKey('user_verdict')) {
      final verdict = body['user_verdict'];
      run['user_verdict'] = verdict;
      run['user_verdict_source'] = verdict == null
          ? null
          : body['user_verdict_source'] ?? 'api';
    }
    if (body.containsKey('failure_reason')) {
      run['failure_reason'] = body['failure_reason'];
    }
    final latest = _archiveRuns(archive)['items'] as List;
    if ((latest.firstOrNull as Map?)?['id'] == run['id']) {
      archive['user_verdict'] = run['user_verdict'];
      archive['user_verdict_source'] = run['user_verdict_source'];
      archive['failure_reason'] = run['failure_reason'];
    }
    return demoOk(archive);
  }

  /// `GET /archives/prints`: the runs of live archives that ended in the date
  /// range, by id. The demo reads the days in the device's own zone.
  Map<String, dynamic> _demoPrints(Map<String, String> q) {
    final from = DateTime.tryParse(q['date_from'] ?? '');
    final to = DateTime.tryParse(q['date_to'] ?? '');
    final printer = int.tryParse(q['printer_id'] ?? '');
    final live = {for (final a in _archives) a['id']};
    final rows = [
      for (final run in _printLog)
        if (live.contains(run['archive_id']) &&
            (printer == null || run['printer_id'] == printer))
          if (DateTime.tryParse(
                '${run['completed_at'] ?? run['created_at']}',
              )?.toLocal()
              case final ended?)
            if ((from == null || !ended.isBefore(from)) &&
                (to == null || ended.isBefore(to.add(const Duration(days: 1)))))
              run,
    ]..sort((a, b) => (a['id'] as int) - (b['id'] as int));
    return {'items': rows, 'total': rows.length};
  }

  /// Archives of the same file, oldest first; the demo has no content hash, so
  /// the file name stands for it.
  List<List<Map<String, dynamic>>> _mergeGroups() {
    final byFile = <Object?, List<Map<String, dynamic>>>{};
    for (final a in _archives) {
      (byFile[a['filename']] ??= []).add(a);
    }
    return [
      for (final g in byFile.values)
        if (g.length > 1)
          g..sort((a, b) => (a['id'] as int) - (b['id'] as int)),
    ]..sort((a, b) => (a.first['id'] as int) - (b.first['id'] as int));
  }

  Map<String, dynamic> _mergeBrief(Map<String, dynamic> a) => {
    'id': a['id'],
    'print_name': a['print_name'],
    'filename': a['filename'],
    'created_at': a['created_at'],
    'run_count': _printLog.where((e) => e['archive_id'] == a['id']).length,
  };

  /// `POST /archives/merge`: each group's prints move to its oldest archive and
  /// the others go.
  Map<String, dynamic> _merge(Map<String, dynamic> body) {
    final asked = body['survivor_ids'];
    final groups = {for (final g in _mergeGroups()) g.first['id']: g};
    final merged = <Map<String, dynamic>>[];
    final skipped = <Map<String, dynamic>>[];
    for (final id in asked is List ? asked : const []) {
      final group = groups[id];
      if (group == null) {
        skipped.add({'survivor_id': id, 'reason': 'not_a_group'});
        continue;
      }
      final survivor = group.first;
      final others = group.skip(1).toList();
      for (final run in _printLog) {
        if (others.any((a) => a['id'] == run['archive_id'])) {
          run['archive_id'] = survivor['id'];
        }
      }
      _syncRuns(survivor);
      _archives.removeWhere(others.contains);
      merged.add({
        'survivor_id': survivor['id'],
        'merged_ids': [for (final a in others) a['id']],
      });
    }
    return {'merged': merged, 'skipped': skipped};
  }

  /// `GET /archives/{id}/runs`: the archive's prints from the print log,
  /// newest first, each with its plate's slicer estimate as the server adds
  /// it (#3375).
  Map<String, dynamic> _archiveRuns(Map<String, dynamic> archive) {
    final plates = {
      for (final p in (_demoPlates(archive)['plates'] as List).cast<Map>())
        p['index']: p,
    };
    final runs =
        _printLog.where((e) => e['archive_id'] == archive['id']).toList()..sort(
          (a, b) => '${b['started_at']}'.compareTo('${a['started_at']}'),
        );
    final items = [
      for (final run in runs)
        {
          ...run,
          'estimate_seconds':
              plates[run['plate_id'] ?? 1]?['print_time_seconds'],
          'estimate_grams':
              plates[run['plate_id'] ?? 1]?['filament_used_grams'],
        },
    ];
    return {'items': items, 'total': items.length};
  }

  /// Recordings the demo offers for one print.
  ///
  /// No `local_timelapse` and no photos on any demo archive: both would be
  /// rows that open a viewer, and a viewer loads its image or video straight
  /// over the network — which in demo mode goes to `http://demo` and resolves
  /// nowhere. So the demo shows the half it can actually serve, and the
  /// printer half is the new one anyway.
  ///
  /// The files come from [_printVideos], the same generator the printer's own
  /// `/timelapse` and `/ipcam` listings use, so what the sheet offers here can
  /// be found in the file manager at the same path and the same size.
  Map<String, dynamic> _archiveMedia(Map<String, dynamic> archive) {
    final printerId = archive['printer_id'];
    if (printerId == null) {
      return {
        'archive_id': archive['id'],
        'printer_id': null,
        'local_timelapse': null,
        'remote_files': const <Object>[],
        'warnings': const <String>[],
      };
    }
    final videos = _printVideos(archive);
    return {
      'archive_id': archive['id'],
      'printer_id': printerId,
      'local_timelapse': null,
      'remote_files': [?videos.timelapse, ...videos.ipcam],
      'warnings': videos.warnings,
    };
  }

  /// What is on each plate of the demo's multi-plate print.
  static const _demoPlateObjects = [
    ['Dispenser body'],
    ['Lid', 'Lid'],
    ['Wall bracket'],
  ];

  /// Plates of a demo archive. Three for the one print that carries a
  /// `plate_id`, one for everything else — a single-plate answer is what the
  /// picker reads as "nothing to choose", which is the state most prints are in.
  Map<String, dynamic> _demoPlates(Map<String, dynamic> archive) {
    final multi = archive['plate_id'] != null;
    final grams = (archive['filament_used_grams'] as num).toDouble();
    final seconds = archive['print_time_seconds'] as int;
    final count = multi ? 3 : 1;
    return {
      'archive_id': archive['id'],
      'filename': archive['filename'],
      'plates': [
        for (var i = 1; i <= count; i++)
          {
            'index': i,
            'name': null,
            'objects': multi ? _demoPlateObjects[i - 1] : <String>[],
            'object_count': i,
            'has_thumbnail': false,
            'thumbnail_url': null,
            'print_time_seconds': (seconds / count).round(),
            'filament_used_grams': _r1(grams / count),
            'filaments': [
              if (multi) ...[
                {'slot_id': 1, 'type': 'PLA', 'color': '#000000'},
                if (i == 2) {'slot_id': 2, 'type': 'PLA', 'color': '#FFFFFF'},
              ],
            ],
            'bed_type': archive['bed_type'],
          },
      ],
      'is_multi_plate': multi,
      'has_gcode': true,
      'embedded_printer': null,
      'embedded_process': null,
      'design_overrides': <Object>[],
      'design_filament_setting_overrides': <Object>[],
    };
  }

  List<Map<String, dynamic>> _pageArchives(Map<String, String> q) {
    final offset = intQuery(q, 'offset', 0);
    final limit = intQuery(q, 'limit', 50);
    var list = _archives;
    final printerId = int.tryParse(q['printer_id'] ?? '');
    if (printerId != null) {
      list = list.where((a) => a['printer_id'] == printerId).toList();
    }
    if (offset >= list.length) return const [];
    return list.sublist(offset, math.min(offset + limit, list.length));
  }

  List<Map<String, dynamic>> _archivesOlderThan(int days) {
    final cutoff = _daysAgo(days);
    return _archives
        .where(
          (a) => DateTime.parse(a['created_at'] as String).isBefore(cutoff),
        )
        .toList();
  }

  Map<String, dynamic> _archiveStats() {
    final completed = _archives.where((a) => a['status'] == 'completed').length;
    final failed = _archives.where((a) => a['status'] == 'failed').length;
    final byType = <String, int>{};
    final byPrinter = <String, int>{};
    var hours = 0.0, grams = 0.0, cost = 0.0, kwh = 0.0, wear = 0.0;
    for (final a in _archives) {
      byType.update('${a['filament_type']}', (v) => v + 1, ifAbsent: () => 1);
      final printerName = rowById(_printers, a['printer_id'])?['name'] ?? '?';
      byPrinter.update('$printerName', (v) => v + 1, ifAbsent: () => 1);
      // Coerced, not cast: a re-sliced archive has never run, so the fields a
      // completed print fills are null on it — and the server sends that row
      // in the same list as every other.
      hours += toDouble(a['actual_time_seconds']) / 3600;
      grams += toDouble(a['filament_used_grams']);
      cost += toDouble(a['cost']);
      kwh += toDouble(a['energy_kwh']);
      wear += toDouble(a['wear_cost']);
    }
    return {
      'total_prints': _archives.length,
      'successful_prints': completed,
      'failed_prints': failed,
      'cancelled_prints': 0,
      'total_print_time_hours': _r1(hours),
      'total_filament_grams': _r1(grams),
      'total_cost': _r1(cost),
      'prints_by_filament_type': byType,
      'prints_by_printer': byPrinter,
      'average_time_accuracy': 94.4,
      'total_energy_kwh': _r1(kwh),
      'total_energy_cost': _r1(kwh * 0.3),
      'total_wear_cost': _r1(wear),
      'energy_data_warming_up': false,
    };
  }

  Map<String, dynamic> _failureAnalysis(Map<String, String> q) {
    final failed = _archives.where((a) => a['status'] == 'failed');
    final byReason = <String, int>{};
    final byFilament = <String, int>{};
    final byPrinter = <String, int>{};
    for (final a in failed) {
      byReason.update(
        '${a['failure_reason'] ?? 'Unknown'}',
        (v) => v + 1,
        ifAbsent: () => 1,
      );
      byFilament.update(
        '${a['filament_type']}',
        (v) => v + 1,
        ifAbsent: () => 1,
      );
      byPrinter.update(
        '${rowById(_printers, a['printer_id'])?['name'] ?? '?'}',
        (v) => v + 1,
        ifAbsent: () => 1,
      );
    }
    return {
      'period_days': intQuery(q, 'days', 30),
      'total_prints': _archives.length,
      'failed_prints': failed.length,
      'failure_rate': _archives.isEmpty
          ? 0
          : _r1(failed.length * 100 / _archives.length),
      'failures_by_reason': byReason,
      'failures_by_filament': byFilament,
      'failures_by_printer': byPrinter,
      'failures_by_hour': const {'14': 1, '19': 1},
    };
  }

  // --- Smart plugs ---

  /// `/location-ha-sensors/` — the Home Assistant sensors bound to a storage
  /// location. Read-only here as in the app: the demo has no Home Assistant to
  /// pick an entity from.
  ///
  /// Bound to "Dry box" (location 3), the one demo location the reading is
  /// about, and the three rows cover the three states the pills draw
  /// differently: a plain reading, one over its threshold, and one the poller
  /// could not reach.
  static const _locationSensors = [
    {
      'id': 1,
      'location_id': 3,
      'name': 'Temperature',
      'entity_id': 'sensor.dry_box_temperature',
      'kind': 'numeric',
      'device_class': 'temperature',
      'unit': '°C',
      'show_on_card': true,
      'sort_order': 0,
    },
    {
      'id': 2,
      'location_id': 3,
      'name': 'Humidity',
      'entity_id': 'sensor.dry_box_humidity',
      'kind': 'numeric',
      'device_class': 'humidity',
      'unit': '%',
      'alert_above': 45.0,
      'show_on_card': true,
      'sort_order': 1,
    },
    {
      'id': 3,
      'location_id': 3,
      'name': 'Battery',
      'entity_id': 'sensor.dry_box_battery',
      'kind': 'numeric',
      'device_class': 'battery',
      'unit': '%',
      'show_on_card': true,
      'sort_order': 2,
    },
  ];

  List<Map<String, dynamic>> _locationSensorReadings(int locationId) => [
    for (final sensor in _locationSensors)
      if (sensor['location_id'] == locationId)
        {
          ...sensor,
          'state': switch (sensor['id']) {
            1 => '24.4',
            2 => '47.2',
            _ => '78',
          },
          'value': switch (sensor['id']) {
            1 => 24.4,
            2 => 47.2,
            _ => 78.0,
          },
          'alerting': sensor['id'] == 2,
          // The battery sensor is the one the demo leaves unreachable, so
          // its last value is shown under the struck-through sensor icon
          // instead of passing for a current one.
          'reachable': sensor['id'] != 3,
          'last_changed': isoUtc(_minutesAgo(sensor['id'] == 3 ? 240 : 6)),
        },
  ];

  // --- Slicer pipelines + runs ---

  /// The saved bundles, seeded on first read.
  ///
  /// Two, chosen for the two states the screen has to show: one fully targeted
  /// at the X1C **class** (which is why the fleet carries two X1Cs), and one
  /// with no target at all — what every pipeline saved from the slice form
  /// looks like, and the only way to reach the amber "set a target" line and
  /// the edit screen behind it.
  List<Map<String, dynamic>> get _pipelines => _pipelinesStore ??= [
    {
      'id': 1,
      'name': 'Gridfinity PETG',
      'description': 'Bins and baseplates, 0.20mm, engineering plate.',
      'printer_preset': {'source': 'local', 'id': 'p-x1c-04'},
      'process_preset': {'source': 'local', 'id': 'q-020-std'},
      'filament_presets': [
        {'source': 'local', 'id': 'f-petg-white'},
      ],
      'bed_type': 'Engineering Plate',
      'target_kind': 'printer_class',
      'target_printer_id': null,
      'target_model_class': 'X1C',
      'fanout_strategy': 'max_parallel',
      'created_by': 1,
      'created_at': isoUtc(_daysAgo(21)),
      'updated_at': isoUtc(_daysAgo(3)),
    },
    {
      'id': 2,
      'name': 'Nightly ASA brackets',
      'description': null,
      'printer_preset': {'source': 'local', 'id': 'p-x1c-04'},
      'process_preset': {'source': 'local', 'id': 'q-028-draft'},
      'filament_presets': [
        {'source': 'local', 'id': 'f-asa-black'},
      ],
      'bed_type': null,
      // Untargeted, as `SlicerPipelineCreate` leaves every new bundle: the
      // create schema declares none of these four fields.
      'target_kind': 'printer_class',
      'target_printer_id': null,
      'target_model_class': null,
      'fanout_strategy': 'max_parallel',
      'created_by': 1,
      'created_at': isoUtc(_daysAgo(2)),
      'updated_at': isoUtc(_daysAgo(2)),
    },
  ];

  /// `/slicer-pipelines` — CRUD, the pre-flight, and dispatch.
  DemoResult? _pipelineRoute(
    String m,
    List<String> s,
    Map<String, dynamic> body,
  ) {
    if (s.length == 1) {
      if (m == 'GET') return demoOk({'pipelines': _pipelines});
      if (m == 'POST') {
        // Only the bundle: the real create schema declares no target fields and
        // Pydantic drops what it does not declare, so echoing them back would
        // tell the app a write happened that did not.
        final row = <String, dynamic>{
          'id': _nextPipelineId++,
          'name': '${body['name'] ?? 'Pipeline'}'.trim(),
          'description': body['description'],
          'printer_preset': body['printer_preset'],
          'process_preset': body['process_preset'],
          'filament_presets': body['filament_presets'] ?? const <Object>[],
          'bed_type': body['bed_type'],
          'target_kind': 'printer_class',
          'target_printer_id': null,
          'target_model_class': null,
          'fanout_strategy': 'max_parallel',
          'created_by': 1,
          'created_at': isoUtc(clock.now()),
          'updated_at': isoUtc(clock.now()),
        };
        _pipelines.insert(0, row);
        return (status: 201, body: row);
      }
      return _fallback(m);
    }

    final pipelineId = int.tryParse(s[1]);
    if (pipelineId == null) return demoNotFound();
    final row = rowById(_pipelines, pipelineId);

    if (s.length == 2) {
      if (row == null) return demoNotFound();
      if (m == 'GET') return demoOk(row);
      if (m == 'PUT') {
        // Field by field under an `is not None` guard, like the real route: a
        // key the caller omitted and a key sent as null are the same request,
        // which is why the app clears a target with the sentinels below.
        for (final key in const [
          'name',
          'description',
          'printer_preset',
          'process_preset',
          'filament_presets',
          'bed_type',
          'target_kind',
          'fanout_strategy',
        ]) {
          if (body[key] != null) row[key] = body[key];
        }
        // `0` clears the pinned printer and `''` clears the class — the two
        // sentinels the API defines, because null cannot reach the column.
        if (body['target_printer_id'] != null) {
          row['target_printer_id'] = body['target_printer_id'] == 0
              ? null
              : body['target_printer_id'];
        }
        if (body['target_model_class'] != null) {
          final asked = '${body['target_model_class']}';
          row['target_model_class'] = asked.isEmpty ? null : asked;
        }
        row['updated_at'] = isoUtc(clock.now());
        return demoOk(row);
      }
      if (m == 'DELETE') {
        // Soft, like the server: the row leaves the listing and every run that
        // referenced it keeps its name.
        _pipelines.remove(row);
        return (status: 204, body: null);
      }
      return _fallback(m);
    }

    if (s.length == 3 && m == 'POST' && s[2] == 'check-eligibility') {
      if (row == null) return demoNotFound();
      return demoOk(_eligibility(row));
    }
    if (s.length == 3 && m == 'POST' && s[2] == 'run') {
      if (row == null) return demoNotFound();
      return _startRun(row, body);
    }
    if (s.length == 3 && m == 'GET' && s[2] == 'runs') {
      return demoOk({
        'runs': [
          for (final r in _pipelineRuns)
            if (r['pipeline_id'] == pipelineId) r,
        ],
        'total': _pipelineRuns
            .where((r) => r['pipeline_id'] == pipelineId)
            .length,
      });
    }
    return _fallback(m);
  }

  /// The pre-flight, computed against the fleet rather than fabricated.
  ///
  /// A class target enumerates every printer whose `model` matches and reports
  /// each one; the specific-printer path answers for that one machine in
  /// `issues` and sends no `printer_reports`, which is the split the real
  /// matcher makes.
  Map<String, dynamic> _eligibility(Map<String, dynamic> pipeline) {
    final kind = '${pipeline['target_kind']}';
    final wanted = _pipelineFilamentType(pipeline);

    if (kind == 'specific_printer') {
      final id = pipeline['target_printer_id'];
      if (id == null) {
        return {
          'ok': false,
          'target_kind': kind,
          'issues': [
            {'kind': 'printer_not_set'},
          ],
          'printer_reports': const <Object>[],
        };
      }
      final printer = rowById(_printers, id);
      if (printer == null) {
        return {
          'ok': false,
          'target_kind': kind,
          'target_printer_id': id,
          'issues': [
            {'kind': 'printer_not_found'},
          ],
          'printer_reports': const <Object>[],
        };
      }
      final issues = _printerIssues(printer, wanted);
      return {
        'ok': issues.isEmpty,
        'target_kind': kind,
        'target_printer_id': id,
        'target_printer_name': printer['name'],
        'issues': issues,
        'printer_reports': const <Object>[],
      };
    }

    final modelClass = pipeline['target_model_class'];
    if (modelClass == null) {
      return {
        'ok': false,
        'target_kind': kind,
        'issues': [
          {'kind': 'class_not_set'},
        ],
        'printer_reports': const <Object>[],
      };
    }
    final candidates = _printers
        .where((p) => p['model'] == modelClass)
        .toList();
    if (candidates.isEmpty) {
      return {
        'ok': false,
        'target_kind': kind,
        'target_model_class': modelClass,
        'issues': [
          {'kind': 'no_class_matches'},
        ],
        'printer_reports': const <Object>[],
      };
    }
    final reports = [
      for (final p in candidates)
        {
          'printer_id': p['id'],
          'printer_name': p['name'],
          'ok': _printerIssues(p, wanted).isEmpty,
          'issues': _printerIssues(p, wanted),
        },
    ];
    return {
      'ok': reports.any((r) => r['ok'] == true),
      'target_kind': kind,
      'target_model_class': modelClass,
      // Empty on the class path, exactly as the matcher leaves it: every
      // problem belongs to a printer, so pooling them here would lose which.
      'issues': const <Object>[],
      'printer_reports': reports,
    };
  }

  /// What the pipeline's first filament slot asks for, by type.
  String? _pipelineFilamentType(Map<String, dynamic> pipeline) {
    final slots = pipeline['filament_presets'];
    if (slots is! List || slots.isEmpty) return null;
    final first = slots.first;
    if (first is! Map) return null;
    final filaments =
        (_slicerPresets['local']?['filament'] ?? const []) as List;
    for (final preset in filaments) {
      if (preset is Map && preset['id'] == first['id']) {
        return preset['filament_type'] as String?;
      }
    }
    return null;
  }

  /// One printer measured against a wanted filament type — offline first,
  /// because a machine that cannot be reached says nothing about its trays.
  List<Map<String, dynamic>> _printerIssues(
    Map<String, dynamic> printer,
    String? wantedType,
  ) {
    final id = printer['id'] as int;
    if (printer['is_active'] != true) {
      return [
        {'kind': 'printer_disabled'},
      ];
    }
    final status = statusData(id);
    if (status['connected'] != true) {
      return [
        {'kind': 'printer_offline'},
      ];
    }
    if (wantedType == null) return [];
    final loaded = <String>[];
    for (final unit in (status['ams'] as List? ?? const [])) {
      if (unit is! Map) continue;
      for (final tray in (unit['tray'] as List? ?? const [])) {
        if (tray is Map && tray['tray_type'] is String) {
          loaded.add(tray['tray_type'] as String);
        }
      }
    }
    if (loaded.contains(wantedType)) return [];
    return [
      {
        'kind': 'filament_type_mismatch',
        'slot_index': 0,
        'expected': wantedType,
        'actual': loaded.isEmpty ? null : loaded.first,
      },
    ];
  }

  /// `POST /{id}/run` — 409 with the report when the pre-flight blocks and the
  /// caller did not force, otherwise a 202 and a live run.
  DemoResult _startRun(
    Map<String, dynamic> pipeline,
    Map<String, dynamic> body,
  ) {
    final report = _eligibility(pipeline);
    final forced = body['force'] == true;
    if (report['ok'] != true && !forced) {
      return (status: 409, body: {'detail': report});
    }
    final copies = (body['copies'] as num?)?.toInt() ?? 1;
    final assigned = _pipelineAssignments(pipeline, copies);
    final run = <String, dynamic>{
      'id': _nextPipelineRunId++,
      'pipeline_id': pipeline['id'],
      'pipeline_name': pipeline['name'],
      'source_library_file_id': body['source_library_file_id'],
      'source_archive_id': body['source_archive_id'],
      'source_filename': _pipelineSourceName(body),
      'parent_run_id': null,
      'copies': copies,
      // Dispatching, with nothing finished: the demo has no clock a printer
      // answers to, so a fresh run stays here — which is the state the screen's
      // poll exists for, and the one Cancel acts on.
      'status': 'dispatching',
      'slice_job_id': _nextPipelineRunId,
      'sliced_library_file_id': null,
      'eligibility_overridden': forced && report['ok'] != true,
      'error_message': null,
      'created_by': 1,
      'created_at': isoUtc(clock.now()),
      'started_at': isoUtc(clock.now()),
      'completed_at': null,
      'jobs': [
        for (var i = 0; i < copies; i++)
          {
            'id': _nextPipelineJobId++,
            'pipeline_run_id': _nextPipelineRunId - 1,
            'copy_index': i,
            'assigned_printer_id': assigned[i].$1,
            'assigned_printer_name': assigned[i].$2,
            'queue_entry_id': null,
            'status': 'queued',
            'error_message': null,
            'dispatched_at': isoUtc(clock.now()),
            'completed_at': null,
          },
      ],
      'target_kind': pipeline['target_kind'],
      'target_printer_id': pipeline['target_printer_id'],
      'target_model_class': pipeline['target_model_class'],
      'fanout_strategy': pipeline['fanout_strategy'],
    };
    _pipelineRuns.insert(0, run);
    return (status: 202, body: run);
  }

  /// Which printer each copy went to, per the pipeline's fanout strategy.
  ///
  /// `max_parallel` pins nothing — the real scheduler hands each queue item to
  /// whichever matching printer frees up first, so the copy has no printer name
  /// until it does.
  List<(int?, String?)> _pipelineAssignments(
    Map<String, dynamic> pipeline,
    int copies,
  ) {
    if (pipeline['target_kind'] == 'specific_printer') {
      final id = pipeline['target_printer_id'] as int?;
      final name = rowById(_printers, id)?['name'] as String?;
      return [for (var i = 0; i < copies; i++) (id, name)];
    }
    final candidates = _printers
        .where((p) => p['model'] == pipeline['target_model_class'])
        .toList();
    return switch ('${pipeline['fanout_strategy']}') {
      'round_robin' => [
        for (var i = 0; i < copies; i++)
          candidates.isEmpty
              ? (null, null)
              : (
                  candidates[i % candidates.length]['id'] as int,
                  candidates[i % candidates.length]['name'] as String,
                ),
      ],
      'fill_one_first' => [
        for (var i = 0; i < copies; i++)
          candidates.isEmpty
              ? (null, null)
              : (
                  candidates.first['id'] as int,
                  candidates.first['name'] as String,
                ),
      ],
      _ => [for (var i = 0; i < copies; i++) (null, null)],
    };
  }

  String? _pipelineSourceName(Map<String, dynamic> body) {
    final libraryId = body['source_library_file_id'];
    if (libraryId != null) {
      return rowById(_libraryFiles, libraryId)?['filename'] as String?;
    }
    final archiveId = body['source_archive_id'];
    if (archiveId == null) return null;
    final archive = rowById(_archives, archiveId);
    return (archive?['print_name'] ?? archive?['filename']) as String?;
  }

  /// The run history, seeded on first read.
  ///
  /// Four hand-written runs for the four states the card renders differently,
  /// then filler so `total` passes the 25-row page and the paginator is
  /// reachable at all:
  ///
  /// * one **in flight** across both X1Cs — the progress bar, per-copy rows and
  ///   Cancel;
  /// * one **partial failure** with a copy to re-attempt — Retry;
  /// * one partial failure whose **source has been deleted** (both source ids
  ///   null, as `ondelete="SET NULL"` leaves them) — the run that must *not*
  ///   offer Retry, because the server would answer 400;
  /// * one **failed at the slice**, carrying the error the card shows.
  List<Map<String, dynamic>> get _pipelineRuns => _pipelineRunsStore ??= [
    _runRow(
      id: 91,
      status: 'in_progress',
      copies: 4,
      jobStatuses: const ['completed', 'printing', 'queued', 'queued'],
      printerIds: const [1, 5, null, null],
      minutesAgo: 26,
    ),
    _runRow(
      id: 90,
      status: 'partial_failure',
      copies: 3,
      jobStatuses: const ['completed', 'failed', 'completed'],
      printerIds: const [1, 5, 1],
      minutesAgo: 190,
      completed: true,
    ),
    _runRow(
      id: 89,
      status: 'partial_failure',
      copies: 2,
      jobStatuses: const ['completed', 'failed'],
      printerIds: const [1, 5],
      minutesAgo: 1450,
      completed: true,
      sourceGone: true,
    ),
    _runRow(
      id: 88,
      status: 'failed',
      copies: 2,
      jobStatuses: const ['failed', 'failed'],
      printerIds: const [null, null],
      minutesAgo: 2880,
      completed: true,
      error:
          'Slicing failed: filament preset is not compatible with the '
          'selected printer',
    ),
    // Filler: enough finished runs that the list crosses one page, so
    // "load more" and the row count under it are reachable.
    for (var i = 0; i < 26; i++)
      _runRow(
        id: 62 - i,
        status: 'completed',
        copies: 1,
        jobStatuses: const ['completed'],
        printerIds: const [1],
        minutesAgo: 4320 + i * 180,
        completed: true,
      ),
  ];

  /// One run row, with the roll-up counted from the per-copy statuses the way
  /// `_materialise_run` counts it — so the card's progress and the numbers
  /// under it cannot disagree.
  Map<String, dynamic> _runRow({
    required int id,
    required String status,
    required int copies,
    required List<String> jobStatuses,
    required List<int?> printerIds,
    required int minutesAgo,
    bool completed = false,
    bool sourceGone = false,
    String? error,
  }) {
    final created = _minutesAgo(minutesAgo);
    int count(String s) => jobStatuses.where((j) => j == s).length;
    return {
      'id': id,
      'pipeline_id': 1,
      'pipeline_name': 'Gridfinity PETG',
      // File 6 is the demo library's only un-sliced `.3mf` — the one thing in
      // it a pipeline could actually re-slice. Its name is read back rather
      // than repeated so the two cannot drift.
      'source_library_file_id': sourceGone ? null : _pipelineSourceFileId,
      'source_archive_id': null,
      'source_filename': sourceGone
          ? null
          : rowById(_libraryFiles, _pipelineSourceFileId)?['filename'],
      'parent_run_id': null,
      'copies': copies,
      'copies_completed': count('completed'),
      'copies_failed': count('failed'),
      'copies_cancelled': count('cancelled'),
      'copies_in_progress': count('printing') + count('queued'),
      'status': status,
      'slice_job_id': 400 + id,
      'sliced_library_file_id': sourceGone ? null : 1,
      'eligibility_overridden': id == 90,
      'error_message': error,
      'created_by': 1,
      'created_at': isoUtc(created),
      'started_at': isoUtc(created.add(const Duration(seconds: 12))),
      'completed_at': completed
          ? isoUtc(created.add(const Duration(minutes: 74)))
          : null,
      'jobs': [
        for (var i = 0; i < jobStatuses.length; i++)
          {
            'id': id * 10 + i,
            'pipeline_run_id': id,
            'copy_index': i,
            'assigned_printer_id': printerIds[i],
            'assigned_printer_name': printerIds[i] == null
                ? null
                : rowById(_printers, printerIds[i])?['name'],
            'queue_entry_id': null,
            'status': jobStatuses[i],
            'error_message': jobStatuses[i] == 'failed'
                ? 'Print failed on layer 41'
                : null,
            'dispatched_at': isoUtc(created),
            'completed_at':
                jobStatuses[i] == 'completed' || jobStatuses[i] == 'failed'
                ? isoUtc(created.add(const Duration(minutes: 68)))
                : null,
          },
      ],
      'target_kind': 'printer_class',
      'target_printer_id': null,
      'target_model_class': 'X1C',
      'fanout_strategy': 'max_parallel',
    };
  }

  /// The source every seeded run was sliced from.
  static const _pipelineSourceFileId = 6;

  /// Finished, as the app's own model reads it (`pipeline_run.dart`) — a run
  /// and one copy of it answer the question with different vocabularies, and
  /// the demo used the run's for both. Same rule as [_printLogReasons]: the
  /// demo decides with the constant the screens decide with, or it drifts into
  /// a state no screen can show.
  static bool _runFinished(String? status) =>
      PipelineRunStatus.parse(status).isTerminal;

  static bool _jobFinished(String? status) =>
      PipelineJobStatus.parse(status).isTerminal;

  /// `/pipeline-runs` — the dashboard's list with its four filters, one run,
  /// cancel, retry-failed and the history purge.
  DemoResult? _pipelineRunsRoute(
    String m,
    List<String> s,
    Map<String, String> q,
  ) {
    if (s.length == 1 && m == 'GET') {
      final pipelineId = int.tryParse(q['pipeline_id'] ?? '');
      final status = q['status'];
      final targetPrinterId = int.tryParse(q['target_printer_id'] ?? '');
      final targetModelClass = q['target_model_class'];
      // Filtered on the pipeline's *current* target, joined the way the route
      // joins it — so re-targeting a pipeline moves its whole history, and a
      // run whose pipeline is gone drops out of a target-filtered query.
      Map<String, dynamic>? pipelineOf(Map<String, dynamic> run) =>
          rowById(_pipelines, run['pipeline_id']);
      final matched = [
        for (final run in _pipelineRuns)
          if ((pipelineId == null || run['pipeline_id'] == pipelineId) &&
              (status == null || run['status'] == status) &&
              (targetPrinterId == null ||
                  pipelineOf(run)?['target_printer_id'] == targetPrinterId) &&
              (targetModelClass == null ||
                  pipelineOf(run)?['target_model_class'] == targetModelClass))
            run,
      ];
      // Clamped 1..100 silently, like the route — a caller asking for more gets
      // the cap and a `total` that still describes the whole filtered set.
      final limit = intQuery(q, 'limit', 25).clamp(1, 100);
      final offset = intQuery(q, 'offset', 0).clamp(0, 1 << 30);
      return demoOk({
        'runs': matched.skip(offset).take(limit).toList(),
        'total': matched.length,
      });
    }

    if (s.length == 2 && m == 'POST' && s[1] == 'clear') {
      final before = _pipelineRuns.length;
      _pipelineRuns.removeWhere((r) => _runFinished(r['status']));
      return demoOk({'deleted': before - _pipelineRuns.length});
    }

    final runId = int.tryParse(s.length > 1 ? s[1] : '');
    if (runId == null) return demoNotFound();
    final run = rowById(_pipelineRuns, runId);
    if (run == null) return demoNotFound();

    if (s.length == 2 && m == 'GET') return demoOk(run);

    if (s.length == 3 && m == 'POST' && s[2] == 'cancel') {
      // Idempotent: a run already finished comes back untouched rather than
      // refused, which is what lets the button be pressed twice safely.
      if (_runFinished(run['status'])) return demoOk(run);
      run['status'] = 'cancelled';
      run['completed_at'] = isoUtc(clock.now());
      run['error_message'] ??= 'Cancelled by operator';
      for (final job in (run['jobs'] as List)) {
        if (job is Map && !_jobFinished(job['status'])) {
          job['status'] = 'cancelled';
        }
      }
      run['copies_cancelled'] = (run['jobs'] as List)
          .where((j) => j is Map && j['status'] == 'cancelled')
          .length;
      run['copies_in_progress'] = 0;
      return demoOk(run);
    }

    if (s.length == 3 && m == 'POST' && s[2] == 'retry-failed') {
      // The three preconditions the route checks, each a 400 — the source one
      // is why run 89 exists in the seed.
      if (run['pipeline_id'] == null) {
        return demoRefuse(400, 'Original pipeline was deleted; cannot retry');
      }
      if (run['source_library_file_id'] == null &&
          run['source_archive_id'] == null) {
        return demoRefuse(400, 'Original source was deleted; cannot retry');
      }
      final failed = (run['jobs'] as List)
          .where(
            (j) =>
                j is Map &&
                (j['status'] == 'failed' || j['status'] == 'cancelled'),
          )
          .length;
      if (failed == 0) {
        return demoRefuse(400, 'No failed copies to retry');
      }
      final retry = _runRow(
        id: _nextPipelineRunId++,
        status: 'dispatching',
        copies: failed,
        jobStatuses: [for (var i = 0; i < failed; i++) 'queued'],
        printerIds: [for (var i = 0; i < failed; i++) null],
        minutesAgo: 0,
      );
      retry['parent_run_id'] = run['id'];
      // Forced past the pre-flight: the operator already accepted it on the
      // parent, which is what the route does too.
      retry['eligibility_overridden'] = true;
      _pipelineRuns.insert(0, retry);
      return (status: 202, body: retry);
    }
    return _fallback(m);
  }

  /// `/scheduled-dryings` — list, schedule, cancel. Served because the demo
  /// reports 1.2.6b1, past the 1.2.5.4 that shipped the route: a version that
  /// offers the sheet's "later" modes over a 404 would be the one thing the
  /// gate exists to prevent.
  DemoResult? _scheduledDryingRoute(
    String m,
    List<String> s,
    Map<String, String> q,
    Map<String, dynamic> body,
  ) {
    if (s.length == 1 && m == 'GET') {
      final printerId = int.tryParse(q['printer_id'] ?? '');
      return demoOk([
        for (final row in _scheduledDryings)
          if (printerId == null || row['printer_id'] == printerId) row,
      ]);
    }
    if (s.length == 1 && m == 'POST') {
      // Echoed with the `Z` the real schema appends, not as the app sent it:
      // the client writes naive UTC because that is what the column compares
      // against, and reading its own spelling back would hide a parser that
      // only handles one of the two.
      final asked = dateTimeFromJson(body['start_after']);
      final row = <String, dynamic>{
        'id': _nextScheduledDryingId++,
        'printer_id': body['printer_id'] ?? 1,
        'ams_id': body['ams_id'] ?? 0,
        'temp': body['temp'] ?? 45,
        'duration_hours': body['duration_hours'] ?? 4,
        'filament': body['filament'] ?? '',
        'rotate_tray': body['rotate_tray'] ?? false,
        'start_after': asked == null ? null : isoUtc(asked),
        'status': 'pending',
        'waiting_reason': null,
        'error_message': null,
        'created_at': isoUtc(clock.now()),
        'started_at': null,
        'completed_at': null,
      };
      _scheduledDryings.add(row);
      return demoOk(row);
    }
    final rowId = int.tryParse(s.length > 1 ? s[1] : '');
    if (rowId != null && m == 'DELETE') {
      final before = _scheduledDryings.length;
      _scheduledDryings.removeWhere((row) => row['id'] == rowId);
      if (_scheduledDryings.length == before) return demoNotFound();
      return demoOk({'status': 'cancelled', 'id': rowId});
    }
    return _fallback(m);
  }

  DemoResult? _plugsRoute(String m, List<String> s, Map<String, dynamic> body) {
    if (s.length == 1 && m == 'GET') {
      return demoOk([
        _plug(1, 'Workshop plug', 'tasmota', 1),
        _plug(2, 'Office plug', 'homeassistant', 2),
        // The dual-nozzle H2D, so the controller shows its fullest overview:
        // four readings, the light and a plug.
        _plug(3, 'H2D plug', 'tasmota', 6),
      ]);
    }
    final plugId = int.tryParse(s.length > 1 ? s[1] : '');
    if (plugId == null || !_plugOn.containsKey(plugId)) return demoNotFound();
    if (s.length >= 3 && s[2] == 'status') {
      final on = _plugOn[plugId]!;
      final printing = plugId == 1 && !_stopped && !_paused || plugId == 3;
      return demoOk({
        'state': on ? 'ON' : 'OFF',
        'reachable': true,
        'device_name': _plugName(plugId),
        'energy': {
          'power': !on ? 0.0 : (printing ? _r1(96 + _wiggle(9)) : 8.2),
          'voltage': _r1(231 + _wiggle(1.2)),
          'current': !on ? 0.0 : 0.42,
          'today': plugId == 1 ? 0.84 : 0.05,
          'yesterday': plugId == 1 ? 1.62 : 0.11,
          'total': plugId == 1 ? 143.2 : 38.6,
        },
      });
    }
    if (s.length >= 3 && s[2] == 'control' && m == 'POST') {
      final action = body['action'];
      _plugOn[plugId] = switch (action) {
        'on' => true,
        'off' => false,
        _ => !_plugOn[plugId]!,
      };
      return demoOk(const {'ok': true});
    }
    if (s.length == 2 && m == 'GET') {
      return demoOk(
        _plug(
          plugId,
          _plugName(plugId),
          plugId == 2 ? 'homeassistant' : 'tasmota',
          plugId == 3 ? 6 : plugId,
        ),
      );
    }
    return _fallback(m);
  }

  String _plugName(int id) => switch (id) {
    1 => 'Workshop plug',
    2 => 'Office plug',
    _ => 'H2D plug',
  };

  Map<String, dynamic> _plug(int id, String name, String type, int printerId) =>
      {
        'id': id,
        'name': name,
        'plug_type': type,
        'printer_id': printerId,
        'enabled': true,
        'last_state': _plugOn[id]! ? 'ON' : 'OFF',
        'show_on_printer_card': true,
        'show_in_switchbar': true,
      };

  // --- Maintenance ---

  final List<Map<String, dynamic>> _maintenanceTypes = [
    {
      'id': 1,
      'name': 'Lubricate Carbon Rods',
      'description': 'Wipe and lubricate the X/Y carbon rods.',
      'default_interval_hours': 250.0,
      'interval_type': 'hours',
      'icon': 'Droplet',
      'wiki_url': null,
      'is_system': true,
    },
    {
      'id': 2,
      'name': 'Clean Nozzle/Hotend',
      'description': 'Remove filament residue from the nozzle and hotend.',
      'default_interval_hours': 100.0,
      'interval_type': 'hours',
      'icon': 'Flame',
      'wiki_url': null,
      'is_system': true,
    },
    {
      'id': 3,
      'name': 'Grease Lead Screws',
      'description': 'Apply grease to the Z lead screws.',
      'default_interval_hours': 500.0,
      'interval_type': 'hours',
      'icon': 'Wrench',
      'wiki_url': null,
      'is_system': true,
    },
    {
      'id': 4,
      'name': 'Deep Clean & Inspect',
      'description': 'Full cleaning pass and visual inspection.',
      'default_interval_hours': 720.0,
      'interval_type': 'hours',
      'icon': 'Search',
      'wiki_url': null,
      'is_system': true,
    },
    // The other three units, as a user's own tasks.
    {
      'id': 5,
      'name': 'Empty Purge Chute',
      'description': null,
      'default_interval_hours': 1000.0,
      'interval_type': 'grams',
      'icon': 'Filter',
      'wiki_url': null,
      'is_system': false,
    },
    {
      'id': 6,
      'name': 'Clean Build Plate',
      'description': null,
      'default_interval_hours': 50.0,
      'interval_type': 'prints',
      'icon': 'Sparkles',
      'wiki_url': null,
      'is_system': false,
    },
    {
      'id': 7,
      'name': 'Replace Desiccant',
      'description': null,
      'default_interval_hours': 90.0,
      'interval_type': 'days',
      'icon': 'Wind',
      'wiki_url': null,
      'is_system': false,
    },
  ];

  /// itemId → {printer_id, type_id, since, enabled, last_performed_at}; [since]
  /// is in the unit of the task: hours, days, prints or grams.
  late final Map<int, Map<String, dynamic>> _maintenanceItems = {
    10: {'printer_id': 1, 'type_id': 1, 'since': 236.0, 'enabled': true},
    11: {'printer_id': 1, 'type_id': 2, 'since': 112.0, 'enabled': true},
    12: {'printer_id': 1, 'type_id': 3, 'since': 310.0, 'enabled': true},
    20: {'printer_id': 2, 'type_id': 1, 'since': 41.0, 'enabled': true},
    21: {'printer_id': 2, 'type_id': 2, 'since': 63.0, 'enabled': true},
    30: {'printer_id': 3, 'type_id': 2, 'since': 12.0, 'enabled': true},
    13: {'printer_id': 1, 'type_id': 5, 'since': 2200.0, 'enabled': true},
    14: {'printer_id': 1, 'type_id': 6, 'since': 38.0, 'enabled': true},
    22: {'printer_id': 2, 'type_id': 7, 'since': 45.0, 'enabled': true},
  };

  static const Map<int, double> _printerHours = {1: 412.5, 2: 96.3, 3: 44.1};

  Map<String, dynamic> _maintenanceStatus(int itemId) {
    final item = _maintenanceItems[itemId]!;
    final type = _maintenanceTypes.firstWhere(
      (t) => t['id'] == item['type_id'],
    );
    final printer = _printers.firstWhere((p) => p['id'] == item['printer_id']);
    final interval =
        (item['custom_interval_hours'] as double?) ??
        type['default_interval_hours'] as double;
    final unit =
        (item['custom_interval_type'] as String?) ??
        type['interval_type'] as String;
    final since = item['since'] as double;
    final until = interval - since;
    // Each unit fills its own fields, as `_get_printer_maintenance_internal`
    // does: on every other unit nothing is left in hours, while the hours run
    // since the reset are still counted.
    final counted = unit == 'prints' || unit == 'grams';
    return {
      'id': itemId,
      'printer_id': printer['id'],
      'printer_name': printer['name'],
      'printer_model': printer['model'],
      'maintenance_type_id': type['id'],
      'maintenance_type_name': type['name'],
      'maintenance_type_icon': type['icon'],
      'maintenance_type_wiki_url': type['wiki_url'],
      'enabled': item['enabled'],
      'interval_hours': interval,
      'interval_type': unit,
      'current_hours': _printerHours[printer['id']],
      'hours_since_maintenance': unit == 'hours' ? _r1(since) : 61.5,
      'hours_until_due': unit == 'hours' ? _r1(until) : 0,
      'days_since_maintenance': unit == 'days' ? since : null,
      'days_until_due': unit == 'days' ? until : null,
      'count_since_maintenance': counted ? since : null,
      'count_until_due': counted ? until : null,
      'is_due': until <= 0,
      'is_warning': until > 0 && until <= interval * 0.1,
      'last_performed_at': item['last_performed_at'],
    };
  }

  Map<String, dynamic> _maintenanceOverviewFor(int printerId) {
    final printer = _printers.firstWhere((p) => p['id'] == printerId);
    final items = [
      for (final id in _maintenanceItems.keys)
        if (_maintenanceItems[id]!['printer_id'] == printerId)
          _maintenanceStatus(id),
    ];
    return {
      'printer_id': printerId,
      'printer_name': printer['name'],
      'printer_model': printer['model'],
      'total_print_hours': _printerHours[printerId],
      // A muted task counts as neither, as on the server (`if enabled`).
      'due_count': items
          .where((i) => i['enabled'] == true && i['is_due'] == true)
          .length,
      'warning_count': items
          .where((i) => i['enabled'] == true && i['is_warning'] == true)
          .length,
      'maintenance_items': items,
    };
  }

  DemoResult? _maintenanceRoute(
    String m,
    List<String> s,
    Map<String, String> q,
    Map<String, dynamic> body,
  ) {
    if (s.length >= 2 && s[1] == 'log') return _maintenanceLogRoute(m, s, q);
    if (s.length >= 4 && s[1] == 'printers' && s[3] == 'log') {
      return _maintenanceLogRoute(m, s, q);
    }
    if (s.length >= 2 && s[1] == 'overview') {
      return demoOk([
        for (final p in _printers) _maintenanceOverviewFor(p['id'] as int),
      ]);
    }
    if (s.length >= 3 && s[1] == 'printers') {
      final pid = int.tryParse(s[2]);
      if (pid != null && rowById(_printers, pid) == null) return demoNotFound();
      if (pid == null) return demoNotFound();
      if (s.length >= 5 && s[3] == 'assign') {
        final typeId = int.tryParse(s[4]);
        if (typeId != null) {
          final newId =
              _maintenanceItems.keys.fold<int>(0, (a, b) => math.max(a, b)) + 1;
          _maintenanceItems[newId] = {
            'printer_id': pid,
            'type_id': typeId,
            'since': 0.0,
            'enabled': true,
            'last_performed_at': isoUtc(clock.now()),
          };
        }
        return demoOk(const {'ok': true});
      }
      return demoOk(_maintenanceOverviewFor(pid));
    }
    if (s.length >= 2 && s[1] == 'types') {
      if (s.length == 2 && m == 'GET') return demoOk(_maintenanceTypes);
      if (s.length == 2 && m == 'POST') {
        final newId =
            _maintenanceTypes.fold<int>(
              0,
              (a, t) => math.max(a, t['id'] as int),
            ) +
            1;
        final type = {
          'id': newId,
          'name': body['name'] ?? 'Custom task',
          'description': body['description'],
          'default_interval_hours':
              (body['default_interval_hours'] as num?)?.toDouble() ?? 100.0,
          'interval_type': body['interval_type'] ?? 'hours',
          'icon': body['icon'],
          'wiki_url': body['wiki_url'],
          'is_system': false,
        };
        _maintenanceTypes.add(type);
        return demoOk(type);
      }
      final typeId = int.tryParse(s[2]);
      final type = rowById(_maintenanceTypes, typeId);
      if (type != null && m == 'PATCH') {
        for (final k in [
          'name',
          'description',
          'icon',
          'wiki_url',
          'interval_type',
        ]) {
          if (body.containsKey(k)) type[k] = body[k];
        }
        if (body['default_interval_hours'] is num) {
          type['default_interval_hours'] =
              (body['default_interval_hours'] as num).toDouble();
        }
        return demoOk(type);
      }
      if (type != null && m == 'DELETE') {
        if (type['is_system'] != true) _maintenanceTypes.remove(type);
        return demoOk(const {'ok': true});
      }
      return _fallback(m);
    }
    if (s.length >= 3 && s[1] == 'items') {
      final itemId = int.tryParse(s[2]);
      final item = itemId == null ? null : _maintenanceItems[itemId];
      if (item == null) return demoNotFound();
      if (s.length >= 4 && s[3] == 'perform') {
        item['since'] = 0.0;
        item['last_performed_at'] = isoUtc(clock.now());
        _logReset(itemId!, body['notes'] as String?);
        return demoOk(_maintenanceStatus(itemId));
      }
      if (s.length >= 4 && s[3] == 'history') {
        final last = item['last_performed_at'];
        return demoOk([
          if (last != null)
            {
              'id': 1,
              'printer_maintenance_id': itemId,
              'performed_at': last,
              'notes': null,
              'hours_at_maintenance': _printerHours[item['printer_id']],
            },
        ]);
      }
      if (m == 'PATCH') {
        if (body.containsKey('enabled')) item['enabled'] = body['enabled'];
        if (body.containsKey('custom_interval_hours')) {
          final v = body['custom_interval_hours'];
          item['custom_interval_hours'] = (v as num?)?.toDouble();
        }
        if (body.containsKey('custom_interval_type')) {
          item['custom_interval_type'] = body['custom_interval_type'];
        }
        return demoOk(_maintenanceStatus(itemId!));
      }
      if (m == 'DELETE') {
        _maintenanceItems.remove(itemId);
        return demoOk(const {'ok': true});
      }
    }
    return _fallback(m);
  }

  /// The log of resets, newest first as the server lists it: a few from the
  /// past, and one more for every reset made in the demo.
  late final List<Map<String, dynamic>> _maintenanceLog = [
    for (final (id, printer, type, days, hours, notes) in const [
      (6, 3, 2, 5, 40.0, null),
      (5, 2, 2, 10, 90.5, null),
      (4, 1, 3, 20, 390.0, 'Replaced the PTFE tube'),
      (3, 2, 1, 45, 50.0, 'Cleaned the rods'),
      (2, 1, 2, 60, 300.0, null),
      (1, 1, 1, 120, 176.5, 'Cleaned and greased the rods'),
    ])
      _logEntry(
        id: id,
        printerId: printer,
        typeId: type,
        performedAt: _daysAgo(days),
        hours: hours,
        notes: notes,
      ),
  ];
  int _nextLogId = 7;

  Map<String, dynamic> _logEntry({
    required int id,
    required int printerId,
    required int typeId,
    required DateTime performedAt,
    required double hours,
    String? notes,
  }) => {
    'id': id,
    'printer_id': printerId,
    'printer_name': rowById(_printers, printerId)?['name'],
    'maintenance_type_id': typeId,
    'maintenance_type_name': rowById(_maintenanceTypes, typeId)?['name'],
    'hours_at_maintenance': hours,
    'notes': notes,
    'performed_by_id': 1,
    'performed_by_username': DemoConfig.username,
    'performed_at': isoUtc(performedAt),
  };

  /// A reset of item [itemId] enters the log, as the server writes it.
  void _logReset(int itemId, String? notes) {
    final item = _maintenanceItems[itemId];
    if (item == null) return;
    final printerId = item['printer_id'] as int;
    _maintenanceLog.insert(
      0,
      _logEntry(
        id: _nextLogId++,
        printerId: printerId,
        typeId: item['type_id'] as int,
        performedAt: clock.now(),
        hours: _printerHours[printerId] ?? 0,
        notes: (notes ?? '').isEmpty ? null : notes,
      ),
    );
  }

  /// The routes of the log, in the server's order of checks: 404 for a printer
  /// that is not there, 422 for a query out of range.
  DemoResult _maintenanceLogRoute(
    String m,
    List<String> s,
    Map<String, String> q,
  ) {
    // `printers/{id}/log[/export]` or `log[/export|/{entry}]`.
    final perPrinter = s[1] == 'printers';
    final printerId = perPrinter ? int.tryParse(s[2]) : null;
    if (perPrinter && rowById(_printers, printerId) == null) {
      return demoRefuse(404, 'Printer not found');
    }
    final tail = s.skip(perPrinter ? 4 : 2).toList();
    final rows = [
      for (final e in _maintenanceLog)
        if (printerId == null || e['printer_id'] == printerId) e,
    ];
    if (tail.isEmpty && m == 'GET' && perPrinter) {
      final limit = intQuery(q, 'limit', 50);
      final offset = intQuery(q, 'offset', 0);
      if (limit < 1 || limit > 500 || offset < 0) {
        return demoRefuse(422, 'limit takes 1..500 and offset 0 or more');
      }
      return demoOk({
        'items': rows.skip(offset).take(limit).toList(),
        'total': rows.length,
      });
    }
    if (tail.length == 1 && tail.first == 'export' && m == 'GET') {
      final lines = [
        'Performed at (UTC),Printer,Task,Performed by,Print hours,Comment',
        for (final e in rows)
          [
            e['performed_at'],
            e['printer_name'],
            e['maintenance_type_name'],
            e['performed_by_username'],
            (e['hours_at_maintenance'] as num).toStringAsFixed(1),
            e['notes'] ?? '',
          ].map((v) => '"$v"').join(','),
      ];
      return _file(
        Uint8List.fromList([
          0xEF,
          0xBB,
          0xBF,
          ...utf8.encode('${lines.join('\n')}\n'),
        ]),
        'text/csv; charset=utf-8',
      );
    }
    if (tail.isEmpty && m == 'DELETE') {
      final days = int.tryParse(q['older_than_days'] ?? '');
      if (days == null || days < 1 || days > 36500) {
        return demoRefuse(422, 'older_than_days takes 1..36500');
      }
      final cutoff = clock.now().subtract(Duration(days: days));
      final gone = rows
          .where(
            (e) => DateTime.parse(e['performed_at'] as String).isBefore(cutoff),
          )
          .toList();
      _maintenanceLog.removeWhere(gone.contains);
      return demoOk({'deleted': gone.length});
    }
    if (!perPrinter && tail.length == 1 && m == 'DELETE') {
      final entry = rowById(_maintenanceLog, int.tryParse(tail.first));
      if (entry == null) {
        return demoRefuse(404, 'Maintenance log entry not found');
      }
      _maintenanceLog.remove(entry);
      return demoOk({'status': 'deleted', 'id': entry['id']});
    }
    return _fallback(m);
  }

  // --- Inventory (native) ---

  late final List<Map<String, dynamic>> _spools = _buildSpools();
  int _nextSpoolId = 100;

  List<Map<String, dynamic>> _buildSpools() {
    var id = 1;
    Map<String, dynamic> spool(
      String material,
      String? subtype,
      String colorName,
      String rgba, {
      String brand = 'Bambu Lab',
      int label = 1000,
      double used = 0,
      double cost = 25.99,
      String? location,
      String? effect,
      String? archivedAt,
      int? lowStockPct,
      double baseline = 0,
      String? tagUid,
      List<Object> kProfiles = const [],
    }) => {
      'id': id++,
      'material': material,
      'subtype': subtype,
      'color_name': colorName,
      'rgba': rgba,
      'extra_colors': null,
      'effect_type': effect,
      'brand': brand,
      'label_weight': label,
      'core_weight': 250,
      'weight_used': used,
      'weight_used_baseline': baseline,
      'cost_per_kg': cost,
      'low_stock_threshold_pct': lowStockPct,
      'storage_location': location,
      'category': null,
      'note': null,
      'nozzle_temp_min': material == 'PETG' ? 230 : 190,
      'nozzle_temp_max': material == 'PETG' ? 260 : 230,
      'tag_uid': tagUid,
      'archived_at': archivedAt,
      'last_used': isoUtc(_daysAgo(id % 6)),
      'created_at': isoUtc(_daysAgo(30 + id)),
      'k_profiles': kProfiles,
      'suppliers': <Map<String, dynamic>>[],
      'material_number': null,
      'last_dried_at': null,
      'last_dried_temp': null,
      'last_dried_hours': null,
    };

    final spools = [
      spool(
        'PLA',
        'Basic',
        'Black',
        '000000FF',
        used: 340,
        location: 'Shelf A',
        // What the demo's NFC reader holds to the phone (`demo_nfc.dart`).
        tagUid: demoNfcSpoolTag,
        // Measured on the H3C's fourth hotend, so the details name it (#3828).
        kProfiles: [
          {
            'id': 1,
            'printer_id': 7,
            'extruder': 0,
            'nozzle_diameter': '0.6',
            'nozzle_type': 'HH',
            'nozzle_pos': 19,
            'k_value': 0.022,
            'name': 'Bambu PLA Basic',
          },
        ],
      ),
      spool(
        'PLA',
        'Basic',
        'Orange',
        'FF6A13FF',
        used: 120,
        location: 'Shelf A',
      ),
      spool(
        'PLA',
        'Matte',
        'Charcoal',
        '3B3B3BFF',
        used: 610,
        location: 'Shelf B',
      ),
      spool(
        'PETG',
        'HF',
        'White',
        'FFFFFFFF',
        used: 220,
        cost: 29.99,
        location: 'Dry box',
      ),
      spool(
        'PETG',
        'Translucent',
        'Teal',
        '0ACCB8FF',
        used: 80,
        cost: 29.99,
        location: 'Dry box',
      ),
      spool(
        'TPU',
        '95A',
        'Green',
        '0ACC38FF',
        used: 445,
        cost: 34.99,
        location: 'Shelf B',
        lowStockPct: 20,
      ),
      // The one spool whose counter has been reset before: consumed (405 g)
      // reads lower than used (905 g), which is the split the reset action
      // makes and the only way to see it without pressing the button.
      spool(
        'PLA',
        'Silk',
        'Gold',
        'D4AF37FF',
        used: 905,
        baseline: 500,
        effect: 'silk',
        location: 'Shelf A',
      ),
      spool(
        'ABS',
        null,
        'Red',
        'C12E1FFF',
        used: 380,
        archivedAt: isoUtc(_daysAgo(10)),
      ),
      // Put in the X1 Carbon's empty fourth slot without feeding its filament,
      // so the drying plan has a spool that is "not loaded" to count. The one
      // spool the shelf has no use for elsewhere: the unassigned TPU is the
      // loose spool of the assign flow.
      spool(
        'PA',
        'CF',
        'Black',
        '1A1A1AFF',
        used: 60,
        cost: 49.99,
        location: 'Dry box',
      ),
      // A restock: new and alike, so "Group identical spools" has something to
      // fold, and the first spool's colour adds up in "Stock by color".
      for (final shelf in ['Shelf A', 'Shelf A', 'Shelf B'])
        spool('PLA', 'Basic', 'Black', '000000FF', location: shelf),
    ];
    // Bought from the Bambu store with Filament24 as the alternative, bought
    // at Filament24, and nothing at all — the three states the spool card and
    // the supplier filter have to show. Printed Solid stays unassigned, so the
    // supplier list has one row that can be deleted and two that cannot.
    // Two spools of one product share a number, a third product has its own,
    // and the rest stay blank: the filter, the tile and the card all have
    // something to show without the demo hiding what an unnumbered shelf is.
    // A note and a material number are lines a label can carry; a spool that
    // has neither would draw nothing for them, and the choice would look dead.
    spools[0]['note'] = 'Dry box 2';
    spools[2]['note'] = 'Opened, use first';
    spools[0]['material_number'] = '15';
    spools[1]['material_number'] = '15';
    spools[2]['material_number'] = '22';
    spools[3]['material_number'] = 'A-104';
    for (final restock in spools.skip(9)) {
      restock['material_number'] = '15';
    }
    // The three ways a date arrives: an AMS run Bambuddy started (all three
    // figures), one started on the printer (hours only; it never echoes the
    // temperature), and one typed by hand (the date alone). The rest: never.
    spools[0]['last_dried_at'] = isoUtc(_daysAgo(3));
    spools[0]['last_dried_temp'] = 55;
    spools[0]['last_dried_hours'] = 7.5;
    spools[1]['last_dried_at'] = isoUtc(_daysAgo(9));
    spools[1]['last_dried_hours'] = 4.0;
    spools[2]['last_dried_at'] = isoUtc(_daysAgo(40));
    _linkSeed(spools[0], [
      (1, 'GFA00-K0', 24.99, true),
      (2, 'BL-PLA-BK-1', 22.90, false),
    ]);
    _linkSeed(spools[1], [(1, null, 24.99, true)]);
    _linkSeed(spools[3], [(2, 'BL-PETG-HF-W', 27.50, true)]);
    _linkSeed(spools[7], [(2, null, null, true)]);
    return spools;
  }

  void _linkSeed(
    Map<String, dynamic> spool,
    List<(int, String?, double?, bool)> links,
  ) {
    spool['suppliers'] = [
      for (final (supplierId, article, price, bought) in links)
        _supplierLink(supplierId, {
          'supplier_article_number': article,
          'quoted_price_per_kg': price,
          'is_purchase_source': bought,
        }),
    ];
  }

  // --- Suppliers (#2988) ---

  late final List<Map<String, dynamic>> _suppliers = [
    _supplierRow(1, 'Bambu Lab Store', website: 'https://store.bambulab.com'),
    _supplierRow(
      2,
      'Filament24',
      website: 'https://filament24.example',
      customerNumber: 'K-10442',
    ),
    _supplierRow(3, 'Printed Solid', note: 'Ships from the US'),
  ];
  int _nextSupplierId = 10;
  int _nextSupplierLinkId = 1;

  Map<String, dynamic> _supplierRow(
    int id,
    String name, {
    String? website,
    String? customerNumber,
    String? note,
  }) => {
    'id': id,
    'name': name,
    'website': website,
    'customer_number': customerNumber,
    'note': note,
    'created_at': isoUtc(_daysAgo(60)),
    'updated_at': isoUtc(_daysAgo(60)),
  };

  Map<String, dynamic> _supplierLink(
    int supplierId,
    Map<dynamic, dynamic> input,
  ) => {
    'id': _nextSupplierLinkId++,
    'supplier_id': supplierId,
    'supplier_name': rowById(_suppliers, supplierId)?['name'] ?? '',
    'supplier_article_number': input['supplier_article_number'],
    'quoted_price_per_kg': input['quoted_price_per_kg'],
    'is_purchase_source': input['is_purchase_source'] == true,
  };

  Iterable<Map<String, dynamic>> _linksOf(Map<String, dynamic> spool) =>
      (spool['suppliers'] as List? ?? const []).cast<Map<String, dynamic>>();

  int _supplierSpoolCount(int supplierId) => _spools
      .where((sp) => _linksOf(sp).any((l) => l['supplier_id'] == supplierId))
      .length;

  Map<String, dynamic> _supplierResponse(Map<String, dynamic> row) => {
    ...row,
    'spool_count': _supplierSpoolCount(row['id'] as int),
  };

  bool _supplierNameTaken(Object? name, {int? except}) {
    final key = '$name'.trim().toLowerCase();
    return _suppliers.any(
      (x) => x['id'] != except && '${x['name']}'.toLowerCase() == key,
    );
  }

  static final _duplicateSupplier = demoRefuse(
    409,
    'A supplier with this name already exists',
  );

  /// Styled locations, keyed by name. A location the printers carry without a
  /// row here is listed too, unstyled — as the real route does — and `Storage`
  /// is the empty one, which the printers cannot show.
  final Map<String, Map<String, dynamic>> _locationRows = {
    'Workshop': {'id': 1, 'icon': 'wrench', 'color': '#f97316'},
    'Office': {'id': 2, 'icon': 'home', 'color': null},
    'Storage': {'id': 3, 'icon': 'folder', 'color': '#3b82f6'},
  };
  int _nextLocationId = 4;

  static final _duplicateLocation = demoRefuse(
    409,
    'A location with this name already exists',
  );

  int _printersAt(String name) =>
      _printers.where((p) => p['location'] == name).length;

  Map<String, dynamic> _locationResponse(String name) => {
    'id': _locationRows[name]?['id'],
    'name': name,
    'icon': _locationRows[name]?['icon'],
    'color': _locationRows[name]?['color'],
    'printer_count': _printersAt(name),
  };

  /// Every name, case-insensitively, that a new or renamed location could
  /// collide with: the styled rows and the ones only printers carry.
  bool _locationNameTaken(String name, {String? except}) {
    final key = name.toLowerCase();
    final names = {
      ..._locationRows.keys,
      for (final p in _printers)
        if (p['location'] case final String l when l.isNotEmpty) l,
    };
    return names.any((n) => n != except && n.toLowerCase() == key);
  }

  /// `/printer-locations/` with the 409 on a name taken, the 404 on a missing
  /// location, and the rename that moves the printers along with it.
  DemoResult _printerLocationsRoute(
    String m,
    List<String> s,
    Map<String, dynamic> body,
  ) {
    final sub = s.length > 1 ? s[1] : '';
    if (s.length == 1 && m == 'GET') {
      final names = {
        ..._locationRows.keys,
        for (final p in _printers)
          if (p['location'] case final String l when l.isNotEmpty) l,
      }.toList()..sort(compareIgnoringCase);
      return demoOk([for (final n in names) _locationResponse(n)]);
    }
    if (s.length == 1 && m == 'POST') {
      final name = '${body['name']}'.trim();
      if (_locationNameTaken(name)) return _duplicateLocation;
      _locationRows[name] = {
        'id': _nextLocationId++,
        'icon': body['icon'],
        'color': body['color'],
      };
      return (status: 201, body: _locationResponse(name));
    }
    if (s.length == 1 && m == 'PATCH') {
      var name = '${body['name']}'.trim();
      final exists = _locationRows.containsKey(name) || _printersAt(name) > 0;
      if (!exists) {
        return demoRefuse(404, 'Location not found');
      }
      final newName = (body['new_name'] as String?)?.trim();
      if (newName != null && newName.isNotEmpty && newName != name) {
        if (_locationNameTaken(newName, except: name)) {
          return _duplicateLocation;
        }
        // The other demo's machines keep their place in step.
        for (final p in _fleet) {
          if (p['location'] == name) p['location'] = newName;
        }
        final row = _locationRows.remove(name);
        if (row != null) _locationRows[newName] = row;
        name = newName;
      }
      final row = _locationRows.putIfAbsent(
        name,
        () => {'id': _nextLocationId++, 'icon': null, 'color': null},
      );
      if (body.containsKey('icon')) row['icon'] = body['icon'];
      if (body.containsKey('color')) row['color'] = body['color'];
      return demoOk(_locationResponse(name));
    }
    if (sub == 'delete' && m == 'POST') {
      final names = [for (final n in body['names'] as List) '$n'];
      var ungrouped = 0;
      var deleted = 0;
      for (final n in names) {
        final existed = _locationRows.remove(n) != null || _printersAt(n) > 0;
        if (existed) deleted++;
        ungrouped += _printersAt(n);
        for (final p in _fleet) {
          if (p['location'] == n) p['location'] = null;
        }
      }
      return demoOk({'deleted': deleted, 'printers_ungrouped': ungrouped});
    }
    if (sub == 'assign' && m == 'POST') {
      final ids = [for (final i in body['printer_ids'] as List) i as int];
      final location = (body['location'] as String?)?.trim();
      final target = location == null || location.isEmpty ? null : location;
      final known = {for (final p in _printers) p['id'] as int};
      final missing = [
        for (final i in ids)
          if (!known.contains(i)) i,
      ];
      if (missing.isNotEmpty) {
        return demoRefuse(404, 'Printer not found: ${missing.join(', ')}');
      }
      var moved = 0;
      for (final p in _printers) {
        // The route's `rowcount` counts every matched row, a printer already
        // there included.
        if (ids.contains(p['id'])) {
          p['location'] = target;
          moved++;
        }
      }
      return demoOk({'moved': moved});
    }
    return demoNotFound();
  }

  /// `/inventory/suppliers` and `/inventory/suppliers/{id}`, with the two 409s
  /// the real routes answer: a name taken case-insensitively, and a delete of a
  /// supplier some spool still references.
  DemoResult _suppliersRoute(
    String m,
    List<String> s,
    Map<String, dynamic> body,
  ) {
    if (s.length == 2) {
      if (m == 'GET') {
        final rows = [..._suppliers]
          ..sort((a, b) => compareIgnoringCase('${a['name']}', '${b['name']}'));
        return demoOk([for (final r in rows) _supplierResponse(r)]);
      }
      if (m == 'POST') {
        if (_supplierNameTaken(body['name'])) return _duplicateSupplier;
        final row = _supplierRow(
          _nextSupplierId++,
          '${body['name']}'.trim(),
          website: body['website'] as String?,
          customerNumber: body['customer_number'] as String?,
          note: body['note'] as String?,
        );
        _suppliers.add(row);
        return (status: 201, body: _supplierResponse(row));
      }
    }
    final id = int.tryParse(s.length > 2 ? s[2] : '');
    final row = rowById(_suppliers, id);
    if (row == null || s.length != 3) return demoNotFound();
    if (m == 'PATCH') {
      if (body.containsKey('name') &&
          _supplierNameTaken(body['name'], except: id)) {
        return _duplicateSupplier;
      }
      for (final key in ['website', 'customer_number', 'note']) {
        if (body.containsKey(key)) row[key] = body[key];
      }
      if (body.containsKey('name')) row['name'] = '${body['name']}'.trim();
      row['updated_at'] = isoUtc(clock.now());
      // The links carry the name flattened, as `supplier_name` does server-side.
      for (final spool in _spools) {
        for (final link in _linksOf(spool)) {
          if (link['supplier_id'] == id) link['supplier_name'] = row['name'];
        }
      }
      return demoOk(_supplierResponse(row));
    }
    if (m == 'DELETE') {
      if (_supplierSpoolCount(id!) > 0) {
        return (
          status: 409,
          body: {
            'detail': 'Supplier has spools assigned and cannot be deleted',
          },
        );
      }
      _suppliers.remove(row);
      return demoOk(const {'status': 'deleted'});
    }
    return _fallback(m);
  }

  /// `PUT /inventory/spools/{id}/suppliers` — replace-all, with the route's two
  /// 400s so the form's one-purchase-source rule is not the only guard.
  DemoResult _replaceSpoolSuppliers(
    Map<String, dynamic> spool,
    Object? rawBody,
  ) {
    final sent = (rawBody is List ? rawBody : const []).whereType<Map>();
    final ids = [for (final l in sent) l['supplier_id']];
    if (ids.toSet().length != ids.length) {
      return demoRefuse(400, 'Duplicate supplier in assignment list');
    }
    if (sent.where((l) => l['is_purchase_source'] == true).length > 1) {
      return demoRefuse(400, 'Only one assignment can be the purchase source');
    }
    if (ids.any((id) => !_suppliers.any((x) => x['id'] == id))) {
      return demoNotFound();
    }
    spool['suppliers'] = [
      for (final l in sent) _supplierLink(l['supplier_id'] as int, l),
    ];
    return demoOk(spool['suppliers']);
  }

  /// `GET /inventory/stats/suppliers`: grouped by the purchase source only.
  DemoResult _supplierStats(Map<String, String> q) => _stockAggregate(
    q,
    group: (spool) {
      final bought = _linksOf(
        spool,
      ).where((l) => l['is_purchase_source'] == true).firstOrNull;
      return bought == null
          ? null
          : {
              'supplier_id': bought['supplier_id'],
              'supplier_name': bought['supplier_name'],
            };
    },
    sortKey: (row) => '${row['supplier_name']}'.toLowerCase(),
  );

  /// `GET /inventory/stats/material-numbers`: grouped by the number, spools
  /// without one left out.
  DemoResult _materialNumberStats(Map<String, String> q) => _stockAggregate(
    q,
    group: (spool) => spool['material_number'] == null
        ? null
        : {'material_number': spool['material_number']},
    sortKey: (row) => '${row['material_number']}',
  );

  /// The aggregate both stats routes share: stock from active spools,
  /// consumption and cost from the usage rows inside the date range - archived
  /// spools included, as their use happened - heaviest consumer first and
  /// [sortKey] to break a tie. [group] names the row a spool belongs to, or
  /// null for a spool the route leaves out; its first entry is the row's
  /// identity.
  DemoResult _stockAggregate(
    Map<String, String> q, {
    required Map<String, Object?>? Function(Map<String, dynamic> spool) group,
    required String Function(Map<String, dynamic> row) sortKey,
  }) {
    final from = DateTime.tryParse(q['date_from'] ?? '');
    final to = DateTime.tryParse(q['date_to'] ?? '');
    final rows = <Object?, Map<String, dynamic>>{};
    for (final spool in _spools) {
      final identity = group(spool);
      if (identity == null) continue;
      final row = rows.putIfAbsent(
        identity.values.first,
        () => {
          ...identity,
          'spool_count': 0,
          'remaining_g': 0.0,
          'consumed_g': 0.0,
          'cost': 0.0,
        },
      );
      if (spool['archived_at'] == null) {
        final left =
            (spool['label_weight'] as num) - (spool['weight_used'] as num);
        row['spool_count'] = (row['spool_count'] as int) + 1;
        row['remaining_g'] =
            (row['remaining_g'] as double) + (left > 0 ? left : 0);
      }
      for (final use in _spoolUsage(spool['id'] as int)) {
        final at = DateTime.parse(use['created_at'] as String).toLocal();
        final day = DateTime(at.year, at.month, at.day);
        if (from != null && day.isBefore(from)) continue;
        if (to != null && day.isAfter(to)) continue;
        row['consumed_g'] =
            (row['consumed_g'] as double) + (use['weight_used'] as num);
        row['cost'] = (row['cost'] as double) + (use['cost'] as num);
      }
    }
    final out = rows.values.toList()
      ..sort((a, b) {
        final byUse = (b['consumed_g'] as double).compareTo(
          a['consumed_g'] as double,
        );
        return byUse != 0 ? byUse : sortKey(a).compareTo(sortKey(b));
      });
    return demoOk(out);
  }

  late final List<Map<String, dynamic>> _assignments = [
    {
      'spool_id': 1,
      'printer_id': 1,
      'ams_id': 0,
      'tray_id': 0,
      'printer_name': 'X1 Carbon',
    },
    {
      'spool_id': 2,
      'printer_id': 1,
      'ams_id': 0,
      'tray_id': 1,
      'printer_name': 'X1 Carbon',
    },
    {
      'spool_id': 4,
      'printer_id': 1,
      'ams_id': 0,
      'tray_id': 2,
      'printer_name': 'X1 Carbon',
    },
    // A spool put in the X1 Carbon's empty fourth slot without feeding its
    // filament: the printer reports the slot blank, and the drying plan counts
    // the spool (`assigned_not_loaded`).
    {
      'spool_id': 9,
      'printer_id': 1,
      'ams_id': 0,
      'tray_id': 3,
      'printer_name': 'X1 Carbon',
    },
    {
      'spool_id': 5,
      'printer_id': 2,
      'ams_id': 0,
      'tray_id': 0,
      'printer_name': 'P1S',
    },
    {
      'spool_id': 3,
      'printer_id': 5,
      'ams_id': 0,
      'tray_id': 2,
      'printer_name': 'X1 Carbon #2',
    },
    {
      'spool_id': 7,
      'printer_id': 2,
      'ams_id': 0,
      'tray_id': 1,
      'printer_name': 'P1S',
    },
  ];

  /// Per-printer-model preset overrides, by spool id — written by the spool
  /// form's PUT and read back by its next open, so the demo shows the replace
  /// semantics the real route has rather than a list that never changes.
  final Map<int, List<Map<String, dynamic>>> _presetOverrides = {};

  static final List<Map<String, dynamic>> _coreWeights = [
    {'id': 1, 'name': 'Bambu Lab – Plastic', 'weight': 250, 'is_default': true},
    {'id': 2, 'name': 'Generic – Plastic', 'weight': 200, 'is_default': false},
    {'id': 3, 'name': 'Cardboard', 'weight': 140, 'is_default': false},
  ];

  static final List<Map<String, dynamic>> _colorCatalog = [
    {
      'id': 1,
      'manufacturer': 'Bambu Lab',
      'color_name': 'Black',
      'hex_color': '#000000',
      'material': 'PLA',
      'is_default': true,
    },
    {
      'id': 2,
      'manufacturer': 'Bambu Lab',
      'color_name': 'Jade White',
      'hex_color': '#FFFFFF',
      'material': 'PLA',
      'is_default': true,
    },
    {
      'id': 3,
      'manufacturer': 'Bambu Lab',
      'color_name': 'Orange',
      'hex_color': '#FF6A13',
      'material': 'PLA',
      'is_default': true,
    },
    {
      'id': 4,
      'manufacturer': 'Bambu Lab',
      'color_name': 'Bambu Green',
      'hex_color': '#00AE42',
      'material': 'PLA',
      'is_default': true,
    },
    {
      'id': 5,
      'manufacturer': 'Bambu Lab',
      'color_name': 'Red',
      'hex_color': '#C12E1F',
      'material': 'PLA',
      'is_default': true,
    },
    {
      'id': 6,
      'manufacturer': 'Bambu Lab',
      'color_name': 'Blue Grey',
      'hex_color': '#5B6579',
      'material': 'PETG',
      'is_default': true,
    },
    {
      'id': 7,
      'manufacturer': 'Bambu Lab',
      'color_name': 'Gold',
      'hex_color': '#D4AF37',
      'material': 'PLA',
      'is_default': true,
      'effect_type': 'silk',
    },
  ];

  static final List<Map<String, dynamic>> _filamentPresets = [
    {
      'id': 1,
      'name': 'Bambu PLA Basic',
      'type': 'PLA',
      'brand': 'Bambu Lab',
      'color_hex': '#000000',
      'cost_per_kg': 25.99,
      'spool_weight_g': 1000.0,
      'print_temp_min': 190,
      'print_temp_max': 230,
    },
    {
      'id': 2,
      'name': 'Bambu PLA Matte',
      'type': 'PLA',
      'brand': 'Bambu Lab',
      'color_hex': '#3B3B3B',
      'cost_per_kg': 26.99,
      'spool_weight_g': 1000.0,
      'print_temp_min': 190,
      'print_temp_max': 230,
    },
    {
      'id': 3,
      'name': 'Bambu PETG HF',
      'type': 'PETG',
      'brand': 'Bambu Lab',
      'color_hex': '#FFFFFF',
      'cost_per_kg': 29.99,
      'spool_weight_g': 1000.0,
      'print_temp_min': 230,
      'print_temp_max': 260,
    },
    {
      'id': 4,
      'name': 'Bambu TPU 95A',
      'type': 'TPU',
      'brand': 'Bambu Lab',
      'color_hex': '#0ACC38',
      'cost_per_kg': 34.99,
      'spool_weight_g': 1000.0,
      'print_temp_min': 200,
      'print_temp_max': 250,
    },
  ];

  /// `POST /inventory/labels`, answered with what the server checks and sends
  /// (`LabelRequest` and `_render_response` in its `labels.py`): the same
  /// refusals, and the file the options ask for.
  DemoResult _renderLabels(Map<String, dynamic> body) {
    final ids = [
      for (final id in body['spool_ids'] as List? ?? const [])
        if (id is num) id.toInt(),
    ];
    if (ids.isEmpty || ids.length > maxSpoolLabelsPerRequest) {
      return demoRefuse(
        422,
        'spool_ids must hold 1 to $maxSpoolLabelsPerRequest ids',
      );
    }
    final template = SpoolLabelTemplate.values
        .where((t) => t.wire == body['template'])
        .firstOrNull;
    if (template == null) {
      return demoRefuse(422, 'unknown template ${body['template']}');
    }

    // `LabelOptions.layout_only_for_custom`: a layout goes with the custom
    // template and with no other, and one the renderer cannot fit is refused.
    final rawLayout = body['layout'];
    final layout = rawLayout is Map<String, dynamic>
        ? SheetLayout.tryFromJson(rawLayout)
        : null;
    if ((template == SpoolLabelTemplate.custom) != (rawLayout != null)) {
      return demoRefuse(
        422,
        'layout is required for template "custom" and not allowed otherwise',
      );
    }
    if (rawLayout != null && (layout == null || layout.problem != null)) {
      return demoRefuse(422, 'invalid sheet layout');
    }

    // `roll_only_for_roll`.
    final rawRoll = body['roll'];
    if ((template == SpoolLabelTemplate.roll) != (rawRoll is Map)) {
      return demoRefuse(
        422,
        'roll is required for template "roll" and not allowed otherwise',
      );
    }
    final tape = rawRoll is Map ? LabelTape.of('${rawRoll['tape']}') : null;
    final length = rawRoll is Map
        ? (rawRoll['length_mm'] as num?)?.toDouble()
        : null;
    if (rawRoll != null &&
        (tape == null ||
            length == null ||
            length < rollMinLengthMm ||
            length > rollMaxLengthMm)) {
      return demoRefuse(422, 'invalid roll');
    }

    final capacity = layout?.capacity ?? template.sheetCapacity;
    final start = (body['starting_position'] as num?)?.toInt() ?? 1;
    if (start < 1 || start > (capacity ?? 1)) {
      return demoRefuse(
        422,
        capacity == null
            ? 'starting_position is only supported for sheet label templates'
            : 'starting_position must be between 1 and $capacity '
                  'for template ${template.wire}',
      );
    }

    final format = body['format'] ?? 'pdf';
    final dpi = (body['dpi'] as num?)?.toInt() ?? 300;
    if (format != 'pdf' && format != 'png') {
      return demoRefuse(422, 'unknown format');
    }
    if (!spoolLabelDpiChoices.contains(dpi)) {
      return demoRefuse(422, 'unknown dpi');
    }

    final wanted = body['fields'];
    final known = {for (final f in SpoolLabelField.values) f.wire};
    if (wanted != null &&
        (wanted is! List || wanted.any((f) => !known.contains(f)))) {
      return demoRefuse(422, 'unknown label field');
    }
    final fields = wanted == null
        ? {for (final f in SpoolLabelField.defaults) f.wire}
        : {for (final f in wanted as List) f as String};

    final missing = [
      for (final id in ids)
        if (!_spools.any((x) => x['id'] == id)) id,
    ];
    if (missing.isNotEmpty) {
      return demoRefuse(404, 'Spool(s) not found: $missing');
    }

    final file = renderDemoLabels(
      spools: [
        for (final id in ids)
          DemoLabelSpool.fromJson(_spools.firstWhere((x) => x['id'] == id)),
      ],
      template: template,
      roll: tape == null || length == null
          ? null
          : (
              widthMm: (tape.widthMm ?? int.parse(tape.id)).toDouble(),
              lengthMm: tape.lengthMm?.toDouble() ?? length,
            ),

      layout: layout,
      fields: fields,
      monochrome: body['monochrome'] == true,
      startingPosition: start,
      png: format == 'png',
      dpi: dpi,
    );
    return _file(file.bytes, file.contentType);
  }

  final List<Map<String, dynamic>> _spoolbuddies = [
    {
      'id': 1,
      'device_id': 'sb-0001',
      'hostname': 'spoolbuddy-bench',
      'has_scale': true,
      'scan_start_weight': 20,
      'online': true,
    },
    {
      'id': 2,
      'device_id': 'sb-0002',
      'hostname': 'spoolbuddy-shelf',
      'has_scale': true,
      'scan_start_weight': 150,
      'online': false,
    },
  ];

  /// `GET /spoolbuddy/devices` and `PUT /spoolbuddy/devices/{id}/scale`; the
  /// body is validated before the device is looked up, as on the server.
  DemoResult _spoolbuddyRoute(
    String m,
    List<String> s,
    Map<String, dynamic> body,
  ) {
    if (s.length == 2 && s[1] == 'devices' && m == 'GET') {
      return demoOk([
        for (final d in _spoolbuddies)
          {...d, 'last_seen': isoUtc(_daysAgo(d['online'] == true ? 0 : 2))},
      ]);
    }
    if (s.length == 4 && s[1] == 'devices' && s[3] == 'scale' && m == 'PUT') {
      final grams = body['scan_start_weight'];
      if (grams is! int || grams < 5 || grams > 250 || grams % 5 != 0) {
        return demoRefuse(422, 'scan_start_weight: 5 to 250, a multiple of 5');
      }
      final device = _spoolbuddies
          .where((d) => d['device_id'] == s[2])
          .firstOrNull;
      if (device == null) return demoRefuse(404, 'Device not registered');
      device['scan_start_weight'] = grams;
      return demoOk({'status': 'ok', 'scan_start_weight': grams});
    }
    return demoNotFound();
  }

  DemoResult? _inventoryRoute(
    String m,
    List<String> s,
    Map<String, String> q,
    Map<String, dynamic> body,
    Object? rawBody,
  ) {
    if (s.length < 2) return demoNotFound();
    switch (s[1]) {
      case 'labels':
        if (m == 'POST' && s.length == 3 && s[2] == 'print') {
          return _queueLabelPrint(
            (body['spool_ids'] as List? ?? const []).length,
            body,
          );
        }
        return m == 'POST' && s.length == 2
            ? _renderLabels(body)
            : demoNotFound();
      case 'spools':
        if (s.length == 2) {
          if (m == 'GET') {
            final includeArchived = q['include_archived'] == 'true';
            return demoOk(
              includeArchived
                  ? _spools
                  : _spools.where((x) => x['archived_at'] == null).toList(),
            );
          }
          if (m == 'POST') return demoOk(_createSpool(body));
        }
        if (s.length >= 3 && s[2] == 'from-slot' && m == 'POST') {
          return _createSpoolFromSlot(body);
        }
        if (s.length >= 3 && s[2] == 'bulk' && m == 'POST') {
          final quantity = (body['quantity'] as num?)?.toInt() ?? 1;
          final draft = body['spool'];
          return demoOk([
            for (var i = 0; i < quantity; i++)
              _createSpool(draft is Map<String, dynamic> ? draft : const {}),
          ]);
        }
        // Before the id lookup below: `bulk-archive` and friends are siblings
        // of `{spool_id}` in the path, and would otherwise be read as an id.
        if (s.length == 3 && m == 'POST') {
          final bulk = _bulkSpools(s[2], body);
          if (bulk != null) return bulk;
        }
        final spoolId = int.tryParse(s.length > 2 ? s[2] : '');
        final spool = rowById(_spools, spoolId);
        if (spool == null) return demoNotFound();
        if (s.length == 3) {
          if (m == 'GET') return demoOk(spool);
          if (m == 'PATCH') {
            _normalizeMaterialNumber(body);
            // A date typed by hand is not the AMS cycle the temperature and
            // hours describe, so they go with it (`routes/inventory.py`).
            if (body.containsKey('last_dried_at')) {
              spool['last_dried_temp'] = null;
              spool['last_dried_hours'] = null;
            }
            body.forEach((k, v) => spool[k] = v);
            return demoOk(spool);
          }
          if (m == 'DELETE') {
            _spools.remove(spool);
            _assignments.removeWhere((a) => a['spool_id'] == spoolId);
            _presetOverrides.remove(spoolId);
            return demoOk(const {'ok': true});
          }
        }
        if (s.length >= 4) {
          switch (s[3]) {
            case 'archive':
              spool['archived_at'] = isoUtc(clock.now());
              return demoOk(spool);
            case 'restore':
              spool['archived_at'] = null;
              return demoOk(spool);
            // Stamps the baseline the "Total Consumed" display counts from,
            // and leaves `weight_used` — so remaining does NOT jump back to
            // the label weight. That is what the route does since it was
            // renamed from `/reset-usage`, which zeroed the weight instead
            // (server issue #1644); the old name is gone there, so it is gone
            // here too and the app's fallback to it stays honest.
            case 'reset-consumed-counter':
              spool['weight_used_baseline'] = spool['weight_used'] ?? 0.0;
              return demoOk(spool);
            case 'usage':
              return demoOk(_spoolUsage(spoolId!));
            case 'k-profiles':
              return demoOk(const <Object>[]);
            case 'suppliers':
              if (m == 'PUT') return _replaceSpoolSuppliers(spool, rawBody);
            case 'filament-presets':
              if (m == 'GET') {
                return demoOk(_presetOverrides[spoolId] ?? const <Object>[]);
              }
              if (m == 'PUT') {
                // A replace, like the route: whatever arrives becomes the whole
                // list, and an empty body clears it.
                final sent = rawBody is List ? rawBody : const [];
                final rows = <Map<String, dynamic>>[
                  for (final (i, row) in sent.whereType<Map>().indexed)
                    {
                      'id': i + 1,
                      'spool_id': spoolId,
                      'printer_model': row['printer_model'],
                      'nozzle_diameter': row['nozzle_diameter'] ?? '',
                      'slicer_filament': row['slicer_filament'],
                      'slicer_filament_name': row['slicer_filament_name'],
                      'created_at': isoUtc(clock.now()),
                    },
                ];
                _presetOverrides[spoolId!] = rows;
                return demoOk(rows);
              }
          }
        }
        return _fallback(m);

      case 'assignments':
        if (s.length == 2) {
          if (m == 'GET') {
            // The server sends each row with its spool inside
            // (`SpoolAssignmentResponse.spool`), which the slot picker reads.
            // `printer_id` narrows the list, as it does on the server.
            final only = int.tryParse(q['printer_id'] ?? '');
            return demoOk([
              for (final a in _assignments)
                if (only == null || a['printer_id'] == only)
                  {...a, 'spool': rowById(_spools, a['spool_id'])},
            ]);
          }
          if (m == 'POST') {
            // `move`: the spool leaves every other slot in the same commit.
            if (body['move'] == true) {
              _assignments.removeWhere(
                (a) => a['spool_id'] == body['spool_id'],
              );
            }
            _assignments.removeWhere(
              (a) =>
                  a['printer_id'] == body['printer_id'] &&
                  a['ams_id'] == body['ams_id'] &&
                  a['tray_id'] == body['tray_id'],
            );
            _assignments.add({
              'spool_id': body['spool_id'],
              'printer_id': body['printer_id'],
              'ams_id': body['ams_id'],
              'tray_id': body['tray_id'],
              'printer_name': rowById(_printers, body['printer_id'])?['name'],
            });
            // As `slot_assignment.py`: nothing is sent to a slot that reads
            // empty, and an offline printer gets nothing until it is back
            // (#3771).
            final status = statusData(toInt(body['printer_id']));
            final empty = _readsEmpty(
              status,
              toInt(body['ams_id']),
              toInt(body['tray_id']),
            );
            final offline = !empty && status['connected'] != true;
            return demoOk({
              ..._assignments.last,
              'configured': !empty && !offline,
              'pending_config': empty || offline,
              'printer_offline': offline,
            });
          }
        }
        if (s.length == 5 && m == 'DELETE') {
          _assignments.removeWhere(
            (a) =>
                '${a['printer_id']}' == s[2] &&
                '${a['ams_id']}' == s[3] &&
                '${a['tray_id']}' == s[4],
          );
          return demoOk(const {'ok': true});
        }
        return _fallback(m);

      case 'suppliers':
        return _suppliersRoute(m, s, body);
      case 'profile-defaults':
        return _profileDefaultsRoute(m, s, q, body);
      case 'stats':
        if (s.length == 3 && s[2] == 'suppliers' && m == 'GET') {
          return _supplierStats(q);
        }
        if (s.length == 3 && s[2] == 'material-numbers' && m == 'GET') {
          return _materialNumberStats(q);
        }
        return _fallback(m);
      case 'catalog':
        return demoOk(_coreWeights);
      case 'colors':
        return demoOk(_colorCatalog);
      case 'preset-nozzle-range':
        return demoOk(_presetNozzleRange('${q['slicer_filament']}'));
      case 'locations':
        return demoOk(const [
          {'id': 1, 'name': 'Shelf A', 'spool_count': 3},
          {'id': 2, 'name': 'Shelf B', 'spool_count': 2},
          {'id': 3, 'name': 'Dry box', 'spool_count': 2},
        ]);
    }
    return _fallback(m);
  }

  /// The `/inventory/spools/bulk-*` routes plus `reset-consumed-counter-bulk`,
  /// answering in the shapes the native backend answers in: a count, the ids it
  /// could not find, and — for archive/restore — the ids that were already in
  /// the state asked for. Returns null for a path segment that is not one of
  /// them, so the caller can go on reading it as a spool id.
  ///
  /// The refusals are copied deliberately, like [_createSpoolFromSlot]'s: an
  /// empty selection and an empty patch are both 400 on the server, and a demo
  /// that accepted them would leave the app's wording for them untried.
  DemoResult? _bulkSpools(String action, Map<String, dynamic> body) {
    // `reset-consumed-counter-bulk` is the one route keyed on `spool_ids`.
    final isReset = action == 'reset-consumed-counter-bulk';
    if (!isReset &&
        !const {
          'bulk-update',
          'bulk-delete',
          'bulk-archive',
          'bulk-restore',
        }.contains(action)) {
      return null;
    }

    final key = isReset ? 'spool_ids' : 'ids';
    final ids = [
      for (final raw in body[key] as List? ?? const [])
        if (raw is num) raw.toInt(),
    ];
    if (ids.isEmpty) {
      return demoRefuse(400, '$key must be a non-empty list');
    }
    if (ids.length > 500) {
      return demoRefuse(422, '$key accepts at most 500 entries');
    }

    final found = [for (final id in ids) ?rowById(_spools, id)];
    final foundIds = {for (final spool in found) spool['id']};
    final notFound = [
      for (final id in ids)
        if (!foundIds.contains(id)) id,
    ];

    switch (action) {
      case 'bulk-update':
        final update = body['update'];
        if (update is! Map || update.isEmpty) {
          return demoRefuse(400, 'update must include at least one field');
        }
        final fields = update.cast<String, dynamic>();
        _normalizeMaterialNumber(fields);
        for (final spool in found) {
          fields.forEach((k, v) => spool[k] = v);
        }
        return demoOk({'updated': found.length, 'not_found': notFound});

      case 'bulk-delete':
        for (final spool in found) {
          _spools.remove(spool);
          _assignments.removeWhere((a) => a['spool_id'] == spool['id']);
        }
        return demoOk({'deleted': found.length, 'not_found': notFound});

      case 'bulk-archive':
        final already = [
          for (final spool in found)
            if (spool['archived_at'] != null) spool['id'],
        ];
        final now = isoUtc(clock.now());
        for (final spool in found) {
          spool['archived_at'] ??= now;
        }
        return demoOk({
          'archived': found.length - already.length,
          'already_archived': already,
          'not_found': notFound,
        });

      case 'bulk-restore':
        final already = [
          for (final spool in found)
            if (spool['archived_at'] == null) spool['id'],
        ];
        for (final spool in found) {
          spool['archived_at'] = null;
        }
        return demoOk({
          'restored': found.length - already.length,
          'already_active': already,
          'not_found': notFound,
        });

      default:
        // Reset counts the rows it found and reports nothing else, exactly as
        // the server does — the app reads the gap against what it asked for.
        for (final spool in found) {
          spool['weight_used_baseline'] = spool['weight_used'] ?? 0.0;
        }
        return demoOk({'reset': found.length});
    }
  }

  /// `POST /inventory/spools/from-slot` — registers what the AMS reports in one
  /// slot and pins it there, in one call, like the server does.
  ///
  /// The two refusals are copied from it deliberately: they are what the app's
  /// wording for this action is built on, and a demo that always succeeded
  /// would leave both untested by hand.
  DemoResult _createSpoolFromSlot(Map<String, dynamic> body) {
    final printerId = (body['printer_id'] as num?)?.toInt();
    final amsId = (body['ams_id'] as num?)?.toInt();
    final trayId = (body['tray_id'] as num?)?.toInt();
    if (printerId == null || amsId == null || trayId == null) {
      return demoRefuse(400, 'Provide printer_id, ams_id and tray_id');
    }

    final units = statusData(printerId)['ams'];
    Map<String, dynamic>? tray;
    if (units is List) {
      for (final unit in units) {
        if (unit is! Map || (unit['id'] as num?)?.toInt() != amsId) continue;
        for (final t in (unit['tray'] as List? ?? const [])) {
          if (t is Map && (t['id'] as num?)?.toInt() == trayId) {
            tray = Map<String, dynamic>.from(t);
            break;
          }
        }
        if (tray != null) break;
      }
    }

    final material = (tray?['tray_type'] as String?)?.trim() ?? '';
    if (tray == null || material.isEmpty) {
      return demoRefuse(400, 'Slot is empty or has no readable tray data');
    }
    final tagUid = tray['tag_uid'] as String?;
    final trayUuid = tray['tray_uuid'] as String?;
    if ((tagUid ?? '').isEmpty && (trayUuid ?? '').isEmpty) {
      return demoRefuse(400, 'Slot has no RFID tag');
    }

    // "PLA Basic" → subtype "Basic", the same split the server makes.
    final subBrands = (tray['tray_sub_brands'] as String?)?.trim() ?? '';
    final subtype =
        subBrands.toUpperCase().startsWith('${material.toUpperCase()} ')
        ? subBrands.substring(material.length + 1)
        : null;

    // The AMS reports RRGGBBAA; the colour catalogue is keyed on #RRGGBB.
    final rgba = (tray['tray_color'] as String?) ?? 'FFFFFFFF';
    final hex = rgba.length >= 6 ? '#${rgba.substring(0, 6)}' : null;

    final spool = _createSpool({
      'material': material,
      'subtype': ?subtype,
      'brand': 'Bambu Lab',
      'color_name': _colorCatalog
          .where((c) => c['hex_color'] == hex)
          .firstOrNull?['color_name'],
      'rgba': rgba,
      'label_weight': 1000,
      'tag_uid': tagUid,
      'tray_uuid': trayUuid,
    });

    _assignments.removeWhere(
      (a) =>
          a['printer_id'] == printerId &&
          a['ams_id'] == amsId &&
          a['tray_id'] == trayId,
    );
    _assignments.add({
      'spool_id': spool['id'],
      'printer_id': printerId,
      'ams_id': amsId,
      'tray_id': trayId,
      'printer_name': rowById(_printers, printerId)?['name'],
    });
    return demoOk(spool);
  }

  /// The server trims `material_number` and stores a blank as NULL, on every
  /// write path (`schemas/spool.py::normalize_material_number`).
  void _normalizeMaterialNumber(Map<String, dynamic> fields) {
    final raw = fields['material_number'];
    if (raw is String) {
      fields['material_number'] = raw.trim().isEmpty ? null : raw.trim();
    }
  }

  Map<String, dynamic> _createSpool(Map<String, dynamic> draft) {
    final spool = <String, dynamic>{
      'id': _nextSpoolId++,
      'material': draft['material'] ?? 'PLA',
      'label_weight': draft['label_weight'] ?? 1000,
      'core_weight': draft['core_weight'] ?? 250,
      'weight_used': draft['weight_used'] ?? 0.0,
      'created_at': isoUtc(clock.now()),
      'k_profiles': const <Object>[],
      ...draft,
    };
    _normalizeMaterialNumber(spool);
    spool.putIfAbsent('material_number', () => null);
    for (final key in const [
      'last_dried_at',
      'last_dried_temp',
      'last_dried_hours',
    ]) {
      spool.putIfAbsent(key, () => null);
    }
    // The number is inherited from the most recently added spool of the same
    // product when the draft names none (`services/material_number.py`).
    if (spool['material_number'] == null) {
      final numbered = _spools.lastWhere(
        (x) =>
            x['material_number'] != null &&
            [
              'material',
              'subtype',
              'brand',
              'color_name',
            ].every((k) => x[k] == spool[k]),
        orElse: () => const {},
      );
      spool['material_number'] = numbered['material_number'];
    }
    // The server's inheritance (`services/supplier_links.py`): the newest spool
    // of the same product that has any sources lends them, never where it was
    // bought.
    final donor = _spools.lastWhere(
      (x) =>
          _linksOf(x).isNotEmpty &&
          [
            'material',
            'subtype',
            'brand',
            'color_name',
          ].every((k) => x[k] == spool[k]),
      orElse: () => const {},
    );
    spool['suppliers'] = [
      for (final link in _linksOf(donor))
        _supplierLink(link['supplier_id'] as int, {
          ...link,
          'is_purchase_source': false,
        }),
    ];
    _spools.add(spool);
    _startFromProfileDefault(spool);
    return spool;
  }

  /// Profile defaults (#1326), seeded so the spool form's prefill and the
  /// settings list have something to show. A saved one replaces the whole row,
  /// as the route does.
  late final List<Map<String, dynamic>> _profileDefaults = [
    {
      'id': 1,
      'brand': 'Bambu Lab',
      'material': 'PLA',
      'subtype': 'Basic',
      'color_name': '',
      'slicer_filament': 'GFA00',
      'slicer_filament_name': 'Bambu PLA Basic',
      'presets': [
        {
          'printer_model': 'X1C',
          'nozzle_diameter': '',
          'slicer_filament': 'Bambu PLA Basic @BBL X1C',
          'slicer_filament_name': 'Bambu PLA Basic @BBL X1C',
        },
      ],
      'k_profiles': [
        {
          'printer_id': 1,
          'extruder': 0,
          'nozzle_diameter': '0.4',
          'nozzle_type': null,
          'k_value': 0.02,
          'name': 'Bambu PLA Basic',
          'cali_idx': null,
          'setting_id': null,
        },
      ],
      'updated_at': isoUtc(DateTime.utc(2026, 10, 20, 9)),
    },
    {
      'id': 2,
      'brand': 'Bambu Lab',
      'material': 'PLA',
      'subtype': 'Basic',
      'color_name': 'Red',
      'slicer_filament': null,
      'slicer_filament_name': null,
      'presets': const <Object>[],
      'k_profiles': const <Object>[],
      'updated_at': isoUtc(DateTime.utc(2026, 10, 21, 18)),
    },
  ];
  int _nextProfileDefaultId = 10;

  /// `profile_defaults.match_key`: trimmed, case-folded.
  static String _productKey(Map<String, dynamic> row, {bool colour = true}) => [
    row['brand'],
    row['material'],
    row['subtype'],
    if (colour) row['color_name'],
  ].map((v) => '${v ?? ''}'.trim().toLowerCase()).join('\x1f');

  /// The all-colours row as the base, the colour's own laid over it: its preset
  /// replaces the base's, and each of its models replaces the base's for the
  /// same `(model, nozzle)`. Null when neither exists.
  Map<String, dynamic>? _resolveProfileDefault(Map<String, dynamic> product) {
    if ('${product['material'] ?? ''}'.trim().isEmpty) return null;
    final key = _productKey(product, colour: false);
    final colour = '${product['color_name'] ?? ''}'.trim().toLowerCase();
    final rows =
        [
          for (final row in _profileDefaults)
            if (_productKey(row, colour: false) == key &&
                ('${row['color_name']}'.isEmpty ||
                    '${row['color_name']}'.trim().toLowerCase() == colour))
              row,
        ]..sort(
          (a, b) => '${a['color_name']}'.length - '${b['color_name']}'.length,
        );
    if (rows.isEmpty) return null;
    String? preset;
    String? presetName;
    final presets = <String, Map<String, dynamic>>{};
    for (final row in rows) {
      if ('${row['slicer_filament'] ?? ''}'.isNotEmpty) {
        preset = row['slicer_filament'] as String;
        presetName = row['slicer_filament_name'] as String?;
      }
      for (final p in (row['presets'] as List).cast<Map<String, dynamic>>()) {
        presets['${p['printer_model']}|${p['nozzle_diameter'] ?? ''}'] = p;
      }
    }
    return {
      'slicer_filament': preset,
      'slicer_filament_name': presetName,
      'presets': presets.values.toList(),
      'k_profiles': [for (final row in rows) ...(row['k_profiles'] as List)],
      'default_ids': [for (final row in rows) row['id']],
    };
  }

  /// What the server does on every create: a spool that names no preset of its
  /// own starts with the default's, and gets its per-model rows.
  void _startFromProfileDefault(Map<String, dynamic> spool) {
    final resolved = _resolveProfileDefault(spool);
    if (resolved == null) return;
    if ('${spool['slicer_filament'] ?? ''}'.isEmpty) {
      spool['slicer_filament'] = resolved['slicer_filament'];
      spool['slicer_filament_name'] = resolved['slicer_filament_name'];
    }
    _fillPresetOverrides(spool['id'] as int, resolved['presets'] as List);
  }

  /// Adds the models a spool has no row for yet; never overwrites. Whether it
  /// added any.
  bool _fillPresetOverrides(int spoolId, List presets) {
    final rows = _presetOverrides.putIfAbsent(spoolId, () => []);
    var added = false;
    for (final p in presets.cast<Map<String, dynamic>>()) {
      final exists = rows.any(
        (r) =>
            r['printer_model'] == p['printer_model'] &&
            (r['nozzle_diameter'] ?? '') == (p['nozzle_diameter'] ?? ''),
      );
      if (exists) continue;
      added = true;
      rows.add({
        'id': rows.length + 1,
        'spool_id': spoolId,
        'printer_model': p['printer_model'],
        'nozzle_diameter': p['nozzle_diameter'] ?? '',
        'slicer_filament': p['slicer_filament'],
        'slicer_filament_name': p['slicer_filament_name'],
        'created_at': isoUtc(clock.now()),
      });
    }
    return added;
  }

  DemoResult _profileDefaultsRoute(
    String m,
    List<String> s,
    Map<String, String> q,
    Map<String, dynamic> body,
  ) {
    if (s.length == 2) {
      if (m == 'GET') {
        final rows = [..._profileDefaults]
          ..sort((a, b) => _productKey(a).compareTo(_productKey(b)));
        return demoOk(rows);
      }
      if (m == 'PUT') {
        if ('${body['material'] ?? ''}'.trim().isEmpty) {
          return demoRefuse(422, 'material must not be empty');
        }
        final models = <String>{};
        for (final p in (body['presets'] as List? ?? const [])) {
          final key = '${p['printer_model']}|${p['nozzle_diameter'] ?? ''}';
          if (!models.add(key)) {
            return demoRefuse(
              422,
              'Duplicate override for model ${p['printer_model']}',
            );
          }
        }
        final row = {
          'brand': '${body['brand'] ?? ''}'.trim(),
          'material': '${body['material']}'.trim(),
          'subtype': '${body['subtype'] ?? ''}'.trim(),
          'color_name': '${body['color_name'] ?? ''}'.trim(),
          'slicer_filament': body['slicer_filament'],
          'slicer_filament_name': body['slicer_filament_name'],
          'presets': body['presets'] ?? const <Object>[],
          'k_profiles': body['k_profiles'] ?? const <Object>[],
          'updated_at': isoUtc(clock.now()),
        };
        final at = _profileDefaults.indexWhere(
          (x) => _productKey(x) == _productKey(row),
        );
        final saved = {
          'id': at < 0 ? _nextProfileDefaultId++ : _profileDefaults[at]['id'],
          ...row,
        };
        at < 0 ? _profileDefaults.add(saved) : _profileDefaults[at] = saved;
        return demoOk(saved);
      }
    }
    if (s.length == 3 && s[2] == 'resolve' && m == 'GET') {
      if ((q['material'] ?? '').isEmpty) {
        return demoRefuse(422, 'material is required');
      }
      return demoOk(
        _resolveProfileDefault({
          'brand': q['brand'],
          'material': q['material'],
          'subtype': q['subtype'],
          'color_name': q['color_name'],
        }),
      );
    }
    final id = int.tryParse(s.length > 2 ? s[2] : '');
    final row = rowById(_profileDefaults, id);
    if (row == null) {
      return demoRefuse(404, 'Profile default not found');
    }
    if (s.length == 3 && m == 'DELETE') {
      _profileDefaults.remove(row);
      return demoOk(const {'status': 'deleted'});
    }
    if (s.length == 4 && s[3] == 'apply' && m == 'POST') {
      var updated = 0;
      final colour = '${row['color_name']}'.trim().toLowerCase();
      for (final spool in _spools) {
        if (spool['archived_at'] != null ||
            _productKey(spool, colour: false) !=
                _productKey(row, colour: false) ||
            (colour.isNotEmpty &&
                '${spool['color_name'] ?? ''}'.trim().toLowerCase() !=
                    colour)) {
          continue;
        }
        var changed = false;
        if ('${spool['slicer_filament'] ?? ''}'.isEmpty &&
            '${row['slicer_filament'] ?? ''}'.isNotEmpty) {
          spool['slicer_filament'] = row['slicer_filament'];
          spool['slicer_filament_name'] = row['slicer_filament_name'];
          changed = true;
        }
        changed =
            _fillPresetOverrides(spool['id'] as int, row['presets'] as List) ||
            changed;
        if (changed) updated++;
      }
      return demoOk({'updated': updated});
    }
    return _fallback(m);
  }

  List<Map<String, dynamic>> _spoolUsage(int spoolId) {
    // A couple of plausible usage rows tied to real archive names.
    if (spoolId > 4) return const [];
    return [
      {
        'id': spoolId * 10 + 1,
        'print_name': 'Bag dispenser',
        'weight_used': 96.2,
        'percent_used': 10,
        'status': 'completed',
        'cost': 2.4,
        'created_at': isoUtc(_daysAgo(1)),
      },
      {
        'id': spoolId * 10 + 2,
        'print_name': 'Mikrus slot',
        'weight_used': 15.8,
        'percent_used': 2,
        'status': 'completed',
        'cost': 0.4,
        'created_at': isoUtc(_daysAgo(2)),
      },
    ];
  }

  // --- Firmware ---

  static final List<Map<String, dynamic>> _firmware = [
    {
      'printer_id': 1,
      'printer_name': 'X1 Carbon',
      'model': 'X1C',
      'current_version': '01.08.02.00',
      'latest_version': '01.08.02.00',
      'update_available': false,
    },
    {
      'printer_id': 2,
      'printer_name': 'P1S',
      'model': 'P1S',
      'current_version': '01.07.01.00',
      'latest_version': '01.07.02.00',
      'update_available': true,
    },
    {
      'printer_id': 3,
      'printer_name': 'A1 mini',
      'model': 'A1 mini',
      'current_version': '01.04.00.00',
      'latest_version': '01.04.00.00',
      'update_available': false,
    },
  ];

  // --- AI failure detection ---

  /// `GET /octoeverywhere/printer-status`: every printer monitored, an entry
  /// per running print as the server keeps them. The demo's own print is rated
  /// well; the second machine carries a warning, so both colours are on screen
  /// with the default two printers printing.
  Map<String, dynamic> _aiDetectionStatus() {
    final known = printerIds.toSet();
    final running = [
      for (final id in _printOrder)
        if (known.contains(id) && _printsNow(id) && !(id == 1 && _stopped)) id,
    ];
    return {
      'enabled': true,
      'monitored_printers': null,
      'per_printer': {
        for (final (i, id) in running.indexed)
          '$id': {
            // Waits while the live view shows another camera than its own.
            if (id == _twoCameraPrinterId && _detectionWaits) ...{
              'class': 'error',
              'print_quality': null,
              'error_code': 'camera_not_live',
            } else ...{
              'class': i == 1 ? 'warning' : 'safe',
              'print_quality': i == 1 ? 4 : 9,
              'error_code': null,
            },
            'frame_count': _elapsedSec ~/ 10,
            'error': null,
          },
      },
      'last_error': null,
      'last_error_code': null,
    };
  }

  // --- Manyfold ---

  /// The sidebar apps of a print farm: one with a count, one past the 99+ cap,
  /// one that reports nothing and one an older server would send without the
  /// field. No uploaded icons — the screen then draws each name's first letter.
  late final _externalLinks = <Map<String, dynamic>>[
    _demoExternalLink(1, 'Bambuddy Orders', 'http://orders.farm.lan:8080', 3),
    _demoExternalLink(2, 'Spoolman', 'http://spoolman.farm.lan:7912', 0),
    _demoExternalLink(3, 'Home Assistant', 'http://ha.farm.lan:8123', 128),
    _demoExternalLink(4, 'Print farm wiki', 'https://wiki.farm.lan', null),
  ];

  /// Two unread messages at different levels, for the dot, the count and the
  /// level labels, and an expired one under "Earlier".
  late final _announcements = <Map<String, dynamic>>[
    _demoAnnouncement(
      'demo-important',
      'important',
      en: (
        'An important message from the Bambuddy team',
        'Messages from the people who make Bambuddy land here. Opening one '
            'marks it read, here and on the web.',
      ),
      pl: (
        'Ważna wiadomość od zespołu Bambuddy',
        'Tutaj trafiają wiadomości od twórców Bambuddy. Otwarcie oznacza '
            'wiadomość jako przeczytaną, tu i w przeglądarce.',
      ),
      daysAgo: 1,
    ),
    _demoAnnouncement(
      'demo-info',
      'info',
      en: (
        'A regular update from the Bambuddy team',
        'While anything is unread, the menu button carries a dot.',
      ),
      pl: (
        'Zwykła informacja od zespołu Bambuddy',
        'Dopóki coś jest nieprzeczytane, przycisk menu ma kropkę.',
      ),
      daysAgo: 9,
    ),
    _demoAnnouncement(
      'demo-expired',
      'info',
      en: (
        'An expired message',
        'Messages past their expiry stay here as history.',
      ),
      pl: (
        'Wygasła wiadomość',
        'Wiadomości po terminie zostają tutaj jako historia.',
      ),
      daysAgo: 45,
      expired: true,
    ),
  ];

  static Map<String, dynamic> _demoExternalLink(
    int id,
    String name,
    String url,
    int? badge,
  ) => {
    'id': id,
    'name': name,
    'url': url,
    'icon': 'link',
    'custom_icon': null,
    'open_in_new_tab': true,
    'sort_order': id,
    'created_at': isoUtc(_daysAgo(30)),
    'updated_at': isoUtc(_daysAgo(30)),
    'badge_count': badge,
  };

  static Map<String, dynamic> _demoAnnouncement(
    String id,
    String level, {
    required (String, String) en,
    required (String, String) pl,
    required int daysAgo,
    bool expired = false,
  }) => {
    'id': id,
    'level': level,
    'texts': {
      'en': {'title': en.$1, 'body': en.$2},
      'pl': {'title': pl.$1, 'body': pl.$2},
    },
    'link_url': 'https://github.com/maziggy/bambuddy',
    'published_at': isoUtc(_daysAgo(daysAgo)),
    'expires_at': expired ? isoUtc(_daysAgo(daysAgo - 30)) : null,
    'archived': expired,
    'read': expired,
  };

  late final _manyfold = DemoManyfold(
    libraryFileFor: (key) =>
        _libraryFiles.where((f) => f[_manyfoldKey] == key).firstOrNull,
  );

  /// Which Manyfold file a library row came from — the server keeps it in
  /// `source_url`; a private key here, since nothing in the app reads it.
  static const _manyfoldKey = '_manyfold_source';

  /// `routes/manyfold.py::import_file`: a file still in the library is answered
  /// as it is, and no folder means a top-level "Manyfold" one.
  DemoResult _manyfoldImport(Map<String, dynamic> body) {
    final key = '${body['model_id']}/${body['file_id']}';
    final existing = _libraryFiles.where((f) => f[_manyfoldKey] == key);
    if (existing.firstOrNull case final file?) {
      return demoOk(_manyfoldImported(file, existing: true));
    }
    final source = _manyfold.fileFor(
      '${body['model_id']}',
      '${body['file_id']}',
    );
    if (source.error case final refused?) return refused;
    final name = source.name!;
    final ext = name.split('.').last.toLowerCase();
    final file = _libFile(
      _nextLibraryFileId++,
      name,
      toIntOrNull(body['folder_id']) ?? _manyfoldFolderId(),
      400000 + name.length * 9973,
      fileType: ext == 'stp' ? 'step' : ext,
      model: null,
    )..[_manyfoldKey] = key;
    _libraryFiles.add(file);
    return demoOk(_manyfoldImported(file, existing: false));
  }

  Map<String, dynamic> _manyfoldImported(
    Map<String, dynamic> file, {
    required bool existing,
  }) => {
    'library_file_id': file['id'],
    'filename': file['filename'],
    'folder_id': file['folder_id'],
    'was_existing': existing,
  };

  int _manyfoldFolderId() {
    final found = _libraryFolders.where(
      (f) => f['name'] == 'Manyfold' && f['parent_id'] == null,
    );
    if (found.firstOrNull case final folder?) return folder['id'] as int;
    final folder = {
      'id': _nextFolderId++,
      'name': 'Manyfold',
      'parent_id': null,
      'file_count': 0,
      'children': const <Object>[],
    };
    _libraryFolders.add(folder);
    return folder['id']! as int;
  }

  // --- Library ---

  late final List<Map<String, dynamic>> _libraryFolders = [
    {
      'id': 1,
      'name': 'Server rack',
      'parent_id': null,
      'project_id': 1,
      'file_count': 3,
      'children': <Object>[],
    },
    {
      'id': 2,
      'name': 'Household',
      'parent_id': null,
      'file_count': 3,
      'children': <Object>[],
    },
  ];

  /// The models are spread across the demo fleet on purpose: a variant group is
  /// the same job sliced for *different* printers, and the server refuses two
  /// members that target the same one — so a library sliced entirely for the
  /// X1C could never demonstrate the feature.
  late final List<Map<String, dynamic>> _libraryFiles = [
    _libFile(
      1,
      'Server rack – plate 12.gcode.3mf',
      1,
      2108509,
      printCount: 3,
      timeSec: 3540,
      grams: 15.8,
      media: 'rack-plate-12',
    ),
    _libFile(
      2,
      'Server rack – plate 13.gcode.3mf',
      1,
      812340,
      printCount: 1,
      timeSec: 1620,
      grams: 6.1,
      media: 'rack-plate-13',
      clearsPlate: true,
    ),
    _libFile(
      3,
      'Server rack – plate 14.gcode.3mf',
      1,
      1430200,
      printCount: 1,
      timeSec: 5340,
      grams: 21.4,
      model: 'P1S',
      media: 'rack-plate-14',
    ),
    _libFile(
      4,
      'Bag dispenser.gcode.3mf',
      2,
      4318208,
      printCount: 2,
      timeSec: 5400,
      grams: 96.2,
      model: 'P1S',
      media: 'bag-dispenser',
    ),
    _libFile(
      5,
      'Gridfinity bin 2×1×9.gcode.3mf',
      2,
      1524736,
      printCount: 1,
      timeSec: 5520,
      grams: 42.3,
      model: 'P2S',
      media: 'gridfinity-bin',
    ),
    // The un-sliced sources — the only files the Slice button is offered on,
    // since anything already `gcode.3mf` is printable and cannot be re-sliced.
    // Three of them because the form looks different for each: a plain 3MF
    // fills one filament slot, the two-tone one fills four (two of which its
    // plates never touch), and an STL has no plates and so no "as designed".
    _libFile(
      6,
      'Crimper 24 mm.3mf',
      null,
      634212,
      fileType: '3mf',
      model: null,
      media: 'crimper',
    ),
    _libFile(
      7,
      'Mop station.3mf',
      null,
      2204160,
      fileType: '3mf',
      model: null,
      media: 'mop-station',
    ),
    _libFile(
      8,
      'Rack rails.stl',
      null,
      1841664,
      fileType: 'stl',
      model: null,
      // The server renders a thumbnail for an STL on upload; not for STEP.
      media: 'rack-rails',
    ),
    // Uploaded straight from CAD, and refused before a byte is read: neither
    // slicer CLI loads STEP. The button is still offered — the file is not
    // printable — which is exactly the state the server's own message is for.
    _libFile(
      9,
      'Server rack – plate 22.step',
      null,
      412160,
      fileType: 'step',
      model: null,
    ),
    // One job sliced for two printers, grouped, with the second kept in a
    // folder: what the file manager folds into a card (#3628).
    for (final (id, folder, model, timeSec) in [
      (10, null, 'X1C', 1500),
      (11, 2, 'P1S', 1860),
    ])
      _libFile(
          id,
          'Cable clip – $model.gcode.3mf',
          folder,
          412500,
          timeSec: timeSec,
          grams: 14,
          model: model,
        )
        ..['variant_group_id'] = 1
        ..['variant_count'] = 2,
  ];

  final List<Map<String, dynamic>> _libraryTrash = [];
  int _nextFolderId = 10;

  /// Ids for the rows a slice files in the library. Above the fixtures so a
  /// sliced output never collides with one.
  int _nextLibraryFileId = 20;

  Map<String, dynamic> _libFile(
    int id,
    String filename,
    int? folderId,
    int size, {
    int printCount = 0,
    int? timeSec,
    double? grams,
    String fileType = 'gcode.3mf',
    // Null for a source that has never been through a slicer — the field
    // records which printer the *output* was built for, so an un-sliced
    // upload has no answer to give.
    String? model = 'X1C',
    String? media,
    // Marked as clearing its own plate (#3576): a plate-swap rig's file.
    bool clearsPlate = false,
  }) => {
    'id': id,
    'folder_id': folderId,
    'filename': filename,
    'file_type': fileType,
    'file_size': size,
    'thumbnail_path': media == null ? null : 'library/demo/$media.png',
    'print_count': printCount,
    'duplicate_count': 0,
    'created_by_username': DemoConfig.username,
    'created_at': isoUtc(_daysAgo(id * 2)),
    'print_name': filename.split('.').first,
    'print_time_seconds': timeSec,
    'filament_used_grams': grams,
    'sliced_for_model': model,
    'variant_group_id': null,
    'variant_count': 0,
    'clears_plate': clearsPlate,
    // #3077 — the listing and the detail are one map here, so both halves
    // of the contract ride on it.
    'external_url': null,
    'has_notes': false,
    'notes': null,
    'photo_count': 0,
    'photos': const <String>[],
  };

  /// Cross-model variant groups (server #671), served because the demo now
  /// reports 1.2.6 — the file manager's grouping button appears at that version
  /// and a button that answers nothing is worse than one that is absent.
  ///
  /// Refuses what the real route refuses: fewer than two members, a file that
  /// is already grouped, a file that is not sliced output, and two members
  /// sliced for the same printer — the last one being the whole point, since a
  /// group of two X1C files expresses no choice for the scheduler.
  late final List<Map<String, dynamic>> _variantGroups = [
    {
      'id': 1,
      'name': 'Cable clip',
      'members': [
        for (final (position, id, model) in [(0, 10, 'X1C'), (1, 11, 'P1S')])
          {
            'library_file_id': id,
            'filename': 'Cable clip – $model.gcode.3mf',
            'target_model': model,
            'position': position,
            'clears_plate': false,
          },
      ],
    },
  ];
  int _nextVariantGroupId = 2;

  /// What `with_variant_members` adds to a listing (#3628): the group's name,
  /// each version's place, and the versions kept elsewhere.
  List<Map<String, dynamic>> _withVariantMembers(
    List<Map<String, dynamic>> shown,
  ) {
    final ids = {for (final f in shown) f['id']};
    final groups = {for (final f in shown) ?f['variant_group_id']};
    final rows = [
      ...shown,
      for (final f in _libraryFiles)
        if (groups.contains(f['variant_group_id']) && !ids.contains(f['id']))
          {
            ...f,
            'variant_elsewhere': true,
            'folder_name': rowById(_libraryFolders, f['folder_id'])?['name'],
          },
    ];
    return [
      for (final f in rows)
        if (rowById(_variantGroups, f['variant_group_id']) case final group?)
          {
            ...f,
            'variant_group_name': group['name'],
            'variant_position': (group['members'] as List).indexWhere(
              (m) => (m as Map)['library_file_id'] == f['id'],
            ),
            'variant_group_editable': true,
          }
        else
          f,
    ];
  }

  /// Takes deleted or removed files out of their groups; a group left with one
  /// version is dissolved, as on the server.
  void _leaveVariantGroups(Iterable<Object?> fileIds) {
    final gone = fileIds.toSet();
    for (final group in [..._variantGroups]) {
      final members = group['members'] as List;
      final kept = [
        for (final m in members)
          if (!gone.contains((m as Map)['library_file_id'])) m,
      ];
      if (kept.length == members.length) continue;
      final left = kept.length < 2
          ? <Object?>{}
          : {for (final m in kept) m['library_file_id']};
      for (final f in _libraryFiles) {
        if (f['variant_group_id'] != group['id']) continue;
        if (!left.contains(f['id'])) f['variant_group_id'] = null;
        f['variant_count'] = left.contains(f['id']) ? left.length : 0;
      }
      group['members'] = kept;
      if (kept.length < 2) _variantGroups.remove(group);
    }
  }

  DemoResult _variantGroupRoute(
    String m,
    List<String> s,
    Map<String, dynamic> body,
  ) {
    if (s.length == 2 && m == 'POST') {
      final members = (body['members'] as List?) ?? const [];
      final ids = [
        for (final member in members.whereType<Map>())
          member['library_file_id'] as int?,
      ].nonNulls.toList();
      if (ids.length < 2) {
        return demoRefuse(400, 'A variant group needs at least 2 members');
      }
      final files = [
        for (final id in ids) ..._libraryFiles.where((f) => f['id'] == id),
      ];
      if (files.length != ids.length) {
        return demoRefuse(404, 'Library file not found');
      }
      final models = <String, String>{};
      for (final f in files) {
        if (f['file_type'] != 'gcode.3mf' && f['file_type'] != 'gcode') {
          return (
            status: 400,
            body: {
              'detail':
                  '${f['filename']} is not a sliced file — only sliced '
                  'output can be a print variant',
            },
          );
        }
        if (f['variant_group_id'] != null) {
          return (
            status: 409,
            body: {
              'detail': '${f['filename']} already belongs to a variant group',
            },
          );
        }
        final model = '${f['sliced_for_model']}';
        final clash = models[model];
        if (clash != null) {
          return (
            status: 400,
            body: {
              'detail':
                  '${f['filename']} and $clash are both sliced for '
                  '$model — variants must target different printers',
            },
          );
        }
        models[model] = '${f['filename']}';
      }

      final group = {
        'id': _nextVariantGroupId++,
        'name': body['name'] ?? files.first['filename'],
        'members': [
          for (final (position, f) in files.indexed)
            {
              'library_file_id': f['id'],
              'filename': f['filename'],
              'target_model': f['sliced_for_model'],
              'position': position,
              'clears_plate': f['clears_plate'] == true,
            },
        ],
      };
      _variantGroups.add(group);
      for (final f in files) {
        f['variant_group_id'] = group['id'];
        f['variant_count'] = files.length;
      }
      return demoOk(group);
    }

    if (s.length == 4 && s[2] == 'by-file' && m == 'GET') {
      final fileId = int.tryParse(s[3]);
      final file = rowById(_libraryFiles, fileId);
      final groupId = file?['variant_group_id'];
      final group = rowById(_variantGroups, groupId);
      // 404 is the ordinary answer for an ungrouped file, not an error.
      return group == null ? demoNotFound() : demoOk(group);
    }

    final groupId = int.tryParse(s.length > 2 ? s[2] : '');
    final group = rowById(_variantGroups, groupId);
    if (group == null) return demoNotFound();
    if (s.length == 5 && s[3] == 'members' && m == 'DELETE') {
      final fileId = int.tryParse(s[4]);
      final inGroup = (group['members'] as List).any(
        (m) => (m as Map)['library_file_id'] == fileId,
      );
      if (!inGroup) return demoNotFound();
      _leaveVariantGroups([fileId]);
      return demoOk(const {'ok': true});
    }
    if (s.length == 3 && m == 'GET') return demoOk(group);
    if (s.length == 3 && m == 'DELETE') {
      _variantGroups.remove(group);
      for (final f in _libraryFiles) {
        if (f['variant_group_id'] != groupId) continue;
        f['variant_group_id'] = null;
        f['variant_count'] = 0;
      }
      return demoOk(const {'ok': true});
    }
    return _fallback(m);
  }

  DemoResult? _libraryRoute(
    String m,
    List<String> s,
    Map<String, String> q,
    Map<String, dynamic> body,
  ) {
    if (s.length < 2) return demoNotFound();
    switch (s[1]) {
      case 'files':
        if (s.length == 2 && m == 'GET') {
          if (q['project_id'] case final String pid) {
            return demoOk(_projectFiles(int.tryParse(pid)));
          }
          final folderId = int.tryParse(q['folder_id'] ?? '');
          // include_root=false → whole library; otherwise root level only.
          final shown = folderId == null && q['include_root'] == 'false'
              ? _libraryFiles
              : _libraryFiles.where((f) => f['folder_id'] == folderId).toList();
          return demoOk(
            q['with_variant_members'] == 'true'
                ? _withVariantMembers(shown)
                : shown,
          );
        }
        if (s.length == 2 && m == 'POST') {
          return demoRefuse(501, 'Upload unavailable in demo');
        }
        if (s.length >= 3 && s[2] == 'move' && m == 'POST') {
          final ids = (body['file_ids'] as List?) ?? const [];
          for (final f in _libraryFiles) {
            if (ids.contains(f['id'])) f['folder_id'] = body['folder_id'];
          }
          return demoOk(const {'ok': true});
        }
        if (s.length >= 3 && s[2] == 'add-to-queue' && m == 'POST') {
          final ids = (body['file_ids'] as List?) ?? const [];
          final added = <Map<String, dynamic>>[];
          for (final f in _libraryFiles) {
            if (!ids.contains(f['id'])) continue;
            added.add({
              'file_id': f['id'],
              'filename': f['filename'],
              'queue_item_id': _nextQueueId,
            });
            _queue.add(
              _queueItem(
                id: _nextQueueId++,
                printerId: body['printer_id'] as int?,
                position: _queue.length + 1,
                name: '${f['print_name']}',
                status: 'pending',
                timeSec: (f['print_time_seconds'] as int?) ?? 3600,
                grams: (f['filament_used_grams'] as num?)?.toDouble() ?? 20,
                type: 'PLA',
                color: '#808080',
                createdDaysAgo: 0,
                clearsPlate: f['clears_plate'] == true,
              ),
            );
          }
          return demoOk({'added': added, 'errors': const <Object>[]});
        }
        final fileId = int.tryParse(s.length > 2 ? s[2] : '');
        final file = rowById(_libraryFiles, fileId);
        if (file == null) return _fallback(m);
        if (s.length == 3) {
          if (m == 'GET') return demoOk(file);
          if (m == 'PUT') {
            if (body.containsKey('filename')) {
              file['filename'] = body['filename'];
            }
            if (body['clears_plate'] is bool) {
              file['clears_plate'] = body['clears_plate'];
            }
            // An empty string clears either, as on the server.
            final url = body['external_url'];
            if (url is String) file['external_url'] = url.isEmpty ? null : url;
            final notes = body['notes'];
            if (notes is String) {
              file['notes'] = notes.isEmpty ? null : notes;
              file['has_notes'] = notes.isNotEmpty;
            }
            return demoOk(file);
          }
          if (m == 'DELETE') {
            _leaveVariantGroups([file['id']]);
            _libraryFiles.remove(file);
            _libraryTrash.add({
              'id': file['id'],
              'filename': file['filename'],
              'file_size': file['file_size'],
              'thumbnail_path': null,
              'deleted_at': isoUtc(clock.now()),
            });
            return demoOk(const {'ok': true});
          }
        }
        if (s.length >= 4 && s[3] == 'photos' && m == 'POST') {
          return demoRefuse(501, 'Upload unavailable in demo');
        }
        if (s.length >= 4 && s[3] == 'plates') {
          return demoOk(_libraryPlates(file));
        }
        if (s.length >= 4 && s[3] == 'filament-requirements') {
          return demoOk(_libraryFilaments(file, q));
        }
        if (s.length >= 4 && s[3] == 'slice' && m == 'POST') {
          return _startSlice(isArchive: false, source: file, body: body);
        }
        if (s.length >= 4 && s[3] == 'print') {
          return demoOk(const {'ok': true});
        }
        return _fallback(m);

      case 'variant-groups':
        return _variantGroupRoute(m, s, body);

      case 'folders':
        if (s.length == 2 && m == 'GET') return demoOk(_libraryFolders);
        if (s.length == 2 && m == 'POST') {
          final folder = {
            'id': _nextFolderId++,
            'name': body['name'] ?? 'New folder',
            'parent_id': body['parent_id'],
            'file_count': 0,
            'children': const <Object>[],
          };
          _libraryFolders.add(folder);
          return demoOk(folder);
        }
        if (s.length >= 3 && s[2] == 'by-project') {
          final pid = int.tryParse(s.length > 3 ? s[3] : '');
          return demoOk([
            for (final f in _libraryFolders)
              if (pid != null && f['project_id'] == pid) f,
          ]);
        }
        final folderId = int.tryParse(s.length > 2 ? s[2] : '');
        final folder = rowById(_libraryFolders, folderId);
        if (folder == null) return _fallback(m);
        if (m == 'PUT') {
          if (body.containsKey('name')) folder['name'] = body['name'];
          if (body['project_id'] case final int project) {
            folder['project_id'] = project == 0 ? null : project;
          }
          // `0` lifts the folder to the root, as on the server.
          if (body['parent_id'] case final int parent) {
            folder['parent_id'] = parent == 0 ? null : parent;
          }
          return demoOk(folder);
        }
        if (m == 'DELETE') {
          _libraryFolders.remove(folder);
          _libraryFiles.removeWhere((f) => f['folder_id'] == folderId);
          return demoOk(const {'ok': true});
        }
        return _fallback(m);

      case 'stats':
        return demoOk({
          'total_files': _libraryFiles.length,
          'total_folders': _libraryFolders.length,
          'total_size': _libraryFiles.fold<int>(
            0,
            (sum, f) => sum + (f['file_size'] as int),
          ),
          'free_bytes': 52 * 1024 * 1024 * 1024,
        });

      case 'bulk-delete':
        final fileIds = (body['file_ids'] as List?) ?? const [];
        _leaveVariantGroups(fileIds);
        _libraryFiles.removeWhere((f) => fileIds.contains(f['id']));
        return demoOk(const {'ok': true});

      case 'trash':
        if (s.length == 2 && m == 'GET') {
          return demoOk({
            'items': _libraryTrash,
            'total': _libraryTrash.length,
            'retention_days': 30,
          });
        }
        if (s.length == 2 && m == 'DELETE') {
          _libraryTrash.clear();
          return demoOk(const {'ok': true});
        }
        if (s.length >= 4 && s[3] == 'restore') {
          final tid = int.tryParse(s[2]);
          final t = rowById(_libraryTrash, tid);
          if (t != null) {
            _libraryTrash.remove(t);
            _libraryFiles.add(
              _libFile(
                t['id'] as int,
                t['filename'] as String,
                null,
                t['file_size'] as int,
              ),
            );
          }
          return demoOk(const {'ok': true});
        }
        if (s.length == 3 && m == 'DELETE') {
          _libraryTrash.removeWhere((f) => '${f['id']}' == s[2]);
          return demoOk(const {'ok': true});
        }
        return _fallback(m);
    }
    return _fallback(m);
  }

  // --- Projects ---

  late final List<Map<String, dynamic>> _projects = [
    {
      'id': 1,
      'name': 'Workshop organizers',
      'description': 'Drawer and wall organizers for the workshop.',
      'color': '#2196F3',
      'status': 'active',
      'target_count': 12,
      'target_parts_count': null,
      'target_sets': 4,
      'budget': 60.0,
      'priority': 'normal',
      'tags': 'organization,workshop',
      'notes': 'Match the 25 mm grid on the tool wall.',
      'created_at': isoUtc(_daysAgo(20)),
      'updated_at': isoUtc(_daysAgo(1)),
    },
    {
      'id': 2,
      'name': 'Birthday gifts',
      'description': 'Flexi animals for the kids.',
      'color': '#9C27B0',
      'status': 'completed',
      'target_count': 5,
      'target_parts_count': null,
      'budget': null,
      'priority': 'high',
      'tags': 'gifts',
      'notes': null,
      'created_at': isoUtc(_daysAgo(40)),
      'updated_at': isoUtc(_daysAgo(25)),
    },
  ];

  late final Map<int, List<Map<String, dynamic>>> _projectBom = {
    1: [
      {
        'id': 1,
        'project_id': 1,
        'name': 'M3x12 screws',
        'quantity_needed': 24,
        'quantity_acquired': 24,
        'unit_price': 0.05,
        'sort_order': 0,
        'is_complete': true,
      },
      {
        'id': 2,
        'project_id': 1,
        'name': 'Rubber feet',
        'quantity_needed': 12,
        'quantity_acquired': 4,
        'unit_price': 0.2,
        'sort_order': 1,
        'is_complete': false,
      },
    ],
  };
  int _nextBomId = 10;
  int _nextProjectId = 10;

  /// The files of the folders linked to [projectId].
  List<Map<String, dynamic>> _projectFiles(int? projectId) {
    // An unreadable id is no project, not every folder without one.
    final linked = {
      for (final f in _libraryFolders)
        if (projectId != null && f['project_id'] == projectId) f['id'],
    };
    return [
      for (final f in _libraryFiles)
        if (linked.contains(f['folder_id'])) f,
    ];
  }

  /// `get_project_file_progress`: one file done, one printing with another job
  /// waiting and a failed run, one waiting with a rejected run. A file with
  /// nothing would be left out.
  List<Map<String, dynamic>> _fileProgress(int projectId) {
    const counts = {
      1: (done: 4, queued: 0, printing: 0, failed: 0, rejected: 0),
      2: (done: 1, queued: 1, printing: 1, failed: 1, rejected: 0),
      3: (done: 0, queued: 2, printing: 0, failed: 0, rejected: 1),
    };
    return [
      for (final f in _projectFiles(projectId))
        if (counts[f['id']] case final c?)
          {
            'file_id': f['id'],
            'completed_count': c.done,
            'queued_count': c.queued,
            'printing_count': c.printing,
            'failed_count': c.failed,
            'rejected_count': c.rejected,
          },
    ];
  }

  Map<String, dynamic> _projectListJson(Map<String, dynamic> p) {
    final isFirst = p['id'] == 1;
    final previews = isFirst
        ? _archives
              .take(3)
              .map(
                (a) => {
                  'id': a['id'],
                  'print_name': a['print_name'],
                  'thumbnail_path': a['thumbnail_path'],
                  'status': a['status'],
                  'filament_type': a['filament_type'],
                  'filament_color': a['filament_color'],
                },
              )
              .toList()
        : const <Object>[];
    return {
      ...p,
      'archive_count': isFirst ? 8 : 5,
      'total_items': isFirst ? 8 : 5,
      'completed_count': isFirst ? 7 : 5,
      'failed_count': isFirst ? 1 : 0,
      'queue_count': isFirst ? 2 : 0,
      'progress_percent': isFirst ? 58.3 : 100.0,
      'archives': previews,
      'url': null,
      // The key of the render in `assets/demo/` the cover is drawn from.
      'cover_image_filename': isFirst
          ? 'gridfinity-bin.png'
          : 'controller-lid.png',
    };
  }

  Map<String, dynamic> _projectDetailJson(Map<String, dynamic> p) {
    final isFirst = p['id'] == 1;
    final bom = _projectBom[p['id']] ?? const [];
    return {
      ..._projectListJson(p),
      'attachments': const <Object>[],
      'due_date': null,
      'is_template': false,
      'parent_id': null,
      'parent_name': null,
      'children': const <Object>[],
      'stats': {
        'total_archives': isFirst ? 8 : 5,
        'total_items': isFirst ? 8 : 5,
        'completed_prints': isFirst ? 7 : 5,
        'failed_prints': isFirst ? 1 : 0,
        'queued_prints': isFirst ? 2 : 0,
        'in_progress_prints': isFirst ? 1 : 0,
        'total_print_time_hours': isFirst ? 14.6 : 9.2,
        'total_filament_grams': isFirst ? 512.4 : 341.0,
        'progress_percent': isFirst ? 58.3 : 100.0,
        'parts_progress_percent': null,
        'estimated_cost': isFirst ? 12.8 : 8.5,
        'total_energy_kwh': isFirst ? 1.6 : 1.0,
        'total_energy_cost': isFirst ? 0.5 : 0.3,
        'total_wear_cost': isFirst ? 3.7 : 2.3,
        'remaining_prints': isFirst ? 5 : 0,
        'remaining_parts': null,
        'bom_total_items': bom.length,
        'bom_completed_items': bom
            .where((b) => b['is_complete'] == true)
            .length,
        'bom_cost': 2.6,
      },
    };
  }

  DemoResult? _projectsRoute(
    String m,
    List<String> s,
    Map<String, String> q,
    Map<String, dynamic> body,
  ) {
    if (m == 'POST' && s.length == 3 && s[1] == 'labels' && s[2] == 'print') {
      return _queueLabelPrint(
        (body['items'] as List? ?? const []).length,
        body,
      );
    }
    if (s.length == 1) {
      if (m == 'GET') {
        var list = _projects;
        final status = q['status'];
        if (status != null && status.isNotEmpty) {
          list = list.where((p) => p['status'] == status).toList();
        }
        return demoOk([for (final p in list) _projectListJson(p)]);
      }
      if (m == 'POST') {
        final project = <String, dynamic>{
          'id': _nextProjectId++,
          'status': 'active',
          'priority': body['priority'] ?? 'normal',
          'created_at': isoUtc(clock.now()),
          'updated_at': isoUtc(clock.now()),
          ...body,
        };
        _projects.add(project);
        return demoOk(_projectDetailJson(project));
      }
    }
    if (s.length >= 2 && s[1] == 'templates') return demoOk(const <Object>[]);
    // Uploads are refused, like the library's. Left to the fallback they would
    // be a 200 with an empty body: the import screen cannot parse that and does
    // not catch the TypeError, and the attachment and cover screens would
    // report a file saved that went nowhere.
    if (s.length >= 2 && s[1] == 'import' && m == 'POST') {
      return demoRefuse(501, 'Upload unavailable in demo');
    }
    final pid = int.tryParse(s.length > 1 ? s[1] : '');
    final project = rowById(_projects, pid);
    if (project == null) return _fallback(m);
    if (s.length == 2) {
      if (m == 'GET') return demoOk(_projectDetailJson(project));
      if (m == 'PATCH') {
        body.forEach((k, v) => project[k] = v);
        project['updated_at'] = isoUtc(clock.now());
        return demoOk(_projectDetailJson(project));
      }
      if (m == 'DELETE') {
        _projects.remove(project);
        return demoOk(const {'ok': true});
      }
    }
    if (s.length >= 3) {
      switch (s[2]) {
        case 'archives':
          return demoOk(
            (_projectListJson(project)['archives'] as List?) ?? const [],
          );
        case 'queue':
          return demoOk(const <Object>[]);
        case 'file-progress':
          return demoOk(_fileProgress(pid!));
        case 'timeline':
          return demoOk(const <Object>[]);
        case 'bom':
          final bom = _projectBom.putIfAbsent(pid!, () => []);
          if (s.length == 3) {
            if (m == 'GET') return demoOk(bom);
            if (m == 'POST') {
              bom.add({
                'id': _nextBomId++,
                'project_id': pid,
                'name': body['name'] ?? 'Item',
                'quantity_needed': body['quantity_needed'] ?? 1,
                'quantity_acquired': body['quantity_acquired'] ?? 0,
                'unit_price': body['unit_price'],
                'sort_order': bom.length,
                'is_complete': false,
              });
              return demoOk(bom.last);
            }
          }
          final bomId = int.tryParse(s.length > 3 ? s[3] : '');
          final item = rowById(bom, bomId);
          if (item != null && m == 'PATCH') {
            body.forEach((k, v) => item[k] = v);
            final needed = (item['quantity_needed'] as num?) ?? 1;
            final acquired = (item['quantity_acquired'] as num?) ?? 0;
            item['is_complete'] = acquired >= needed;
            return demoOk(item);
          }
          if (item != null && m == 'DELETE') {
            bom.remove(item);
            return demoOk(const {'ok': true});
          }
          return _fallback(m);
        case 'add-archives':
        case 'remove-archives':
        case 'add-queue':
        case 'create-template':
          return demoOk(const {'ok': true});
        case 'attachments':
        case 'cover-image':
          if (m == 'POST') {
            return demoRefuse(501, 'Upload unavailable in demo');
          }
      }
    }
    return _fallback(m);
  }

  // --- Helpers ---

  static DateTime _daysAgo(int days, {int hours = 0}) =>
      clock.now().subtract(Duration(days: days, hours: hours));

  static DateTime _minutesAgo(int minutes) =>
      clock.now().subtract(Duration(minutes: minutes));
}

/// State of one demo download preparation. Advanced by polling it — see
/// [DemoBackend._downloadJobs].
class _DemoDownloadJob {
  _DemoDownloadJob({
    required this.jobId,
    required this.printerId,
    required this.paths,
    required this.asZip,
    required this.filename,
  });

  final String jobId;
  final int printerId;
  final List<String> paths;
  final bool asZip;
  final String filename;

  int staged = 0;
  String? token;

  /// Stages one more file, and mints the token once every file is in.
  void advance() {
    if (staged < paths.length) staged++;
    if (staged >= paths.length) token ??= 'demo-token-$jobId';
  }

  String get state => token == null ? 'preparing' : 'ready';

  Map<String, dynamic> toJson() => {
    'job_id': jobId,
    'printer_id': printerId,
    'state': state,
    'requested': paths.length,
    'successful': staged,
    'failed': 0,
    'token': token,
    'filename': filename,
    'message': null,
  };
}

/// The bundled picture that stands in for an image route of the demo server,
/// or null where the real server would have none either.
///
/// Phone-only on purpose: the watch build prunes `assets/demo/`, and
/// `tool/check_wear_apk.py` fails if this path reaches the watch snapshot.
String? demoAssetFor(String route) {
  final picture = DemoBackend.instance.pictureFor(route);
  return picture == null ? null : 'assets/demo/$picture.webp';
}

/// The demo camera's frames for [printerId], as asset paths — a loop while
/// the printer prints, one still otherwise, none when it has no picture.
List<String> demoCameraFrames(int printerId) => [
  for (final frame in DemoBackend.instance.cameraFrames(printerId))
    'assets/demo/$frame.webp',
];
