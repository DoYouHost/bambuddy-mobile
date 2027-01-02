/// The 3D page behind the object editor (server #3971): a WebView the app
/// composes, as for the G-code preview, drawing the model from the server's own
/// file. See `tool/gcode_viewer/src/model_entry.js`.
library;

import 'dart:async';
import 'dart:convert';

import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../core/api/api_exceptions.dart';
import '../../core/api/loopback_proxy.dart';
import '../../core/auth/auth_headers.dart';
import '../../core/demo/demo_model.dart';
import '../../core/slicer/object_transform.dart';
import '../../l10n/app_localizations.dart';
import '../../providers.dart';
import '../gcode/gcode_viewer_page.dart';
import '../gcode/web_page.dart';

const _shellAsset = 'assets/gcode/model.html';
const _bundleAsset = 'assets/gcode/model.js';

/// The model the editor draws.
typedef ModelSource = ({String path, bool isStl, List<String> colours});

/// One object the page found in the file.
typedef ModelObject = ({int index, String? name, int? plate});

/// What the page is to show.
typedef PreviewState = ({
  int? plate,
  int? selected,
  bool moving,
  bool lockRotate,
  bool lockMove,
  Map<int, ObjectTransform> edits,
});

/// What the page reports.
sealed class PreviewEvent {
  const PreviewEvent();
}

class ObjectsLoaded extends PreviewEvent {
  const ObjectsLoaded(this.objects);
  final List<ModelObject> objects;
}

class ObjectTapped extends PreviewEvent {
  const ObjectTapped(this.index);
  final int index;
}

/// A finger turned an object by its handles.
class ObjectRotated extends PreviewEvent {
  const ObjectRotated(this.index, this.x, this.y, this.z);
  final int index;
  final double x, y, z;
}

class ObjectMoved extends PreviewEvent {
  const ObjectMoved(this.index, this.x, this.y);
  final int index;
  final double x, y;
}

class PreviewFailed extends PreviewEvent {
  const PreviewFailed({this.status, this.refused});

  /// The HTTP status, when the server refused the file.
  final int? status;

  /// Set when it was the login gateway that refused it.
  final EdgeAccessException? refused;
}

/// Reads a message of the page; null for anything not in the protocol.
PreviewEvent? parsePreviewEvent(String message) {
  final Object? json;
  try {
    json = jsonDecode(message);
  } on FormatException {
    return null;
  }
  if (json is! Map<String, dynamic>) return null;
  int? whole(Object? v) => v is num && v.isFinite ? v.toInt() : null;
  double? number(Object? v) => v is num && v.isFinite ? v.toDouble() : null;
  final index = whole(json['index']);
  return switch (json['type']) {
    'objects' when json['objects'] is List => ObjectsLoaded([
      for (final o in json['objects'] as List)
        if (o is Map && whole(o['index']) != null)
          (
            index: whole(o['index'])!,
            name: o['name'] is String ? o['name'] as String : null,
            plate: whole(o['plate']),
          ),
    ]),
    'select' when index != null => ObjectTapped(index),
    'rotate' when index != null => switch ((
      number(json['x']),
      number(json['y']),
      number(json['z']),
    )) {
      (final x?, final y?, final z?) => ObjectRotated(index, x, y, z),
      _ => null,
    },
    'move' when index != null => switch ((
      number(json['x']),
      number(json['y']),
    )) {
      (final x?, final y?) => ObjectMoved(index, x, y),
      _ => null,
    },
    'error' => PreviewFailed(status: whole(json['status'])),
    _ => null,
  };
}

/// [state] as `window.bbApply` takes it.
Map<String, Object?> previewStateJson(PreviewState state) => {
  'plate': state.plate,
  'selected': state.selected,
  'mode': state.moving ? 'move' : 'rotate',
  'lockRotate': state.lockRotate,
  'lockMove': state.lockMove,
  'rotations': {
    for (final MapEntry(:key, :value) in state.edits.entries)
      '$key': {'x': value.x, 'y': value.y, 'z': value.z},
  },
  'positions': {
    for (final MapEntry(:key, :value) in state.edits.entries)
      '$key': {'x': value.moveX, 'y': value.moveY},
  },
};

typedef ObjectPreviewBuilder =
    Widget Function({
      required ModelSource source,
      required PreviewState state,
      required ValueChanged<PreviewEvent> onEvent,
    });

/// A test answers for the page here: a WebView cannot be built in one.
final objectPreviewProvider = Provider<ObjectPreviewBuilder>(
  (_) =>
      ({required source, required state, required onEvent}) =>
          _ObjectPreview(source: source, state: state, onEvent: onEvent),
);

class _ObjectPreview extends ConsumerStatefulWidget {
  const _ObjectPreview({
    required this.source,
    required this.state,
    required this.onEvent,
  });

  final ModelSource source;
  final PreviewState state;
  final ValueChanged<PreviewEvent> onEvent;

  @override
  ConsumerState<_ObjectPreview> createState() => _ObjectPreviewState();
}

class _ObjectPreviewState extends ConsumerState<_ObjectPreview> {
  /// Name the page posts to. Must match `model_entry.js`.
  static const _channel = 'BambuddyModel';

  /// How long the page may take to list the objects: a large 3MF is downloaded
  /// and parsed in that time.
  static const _timeout = Duration(seconds: 120);

  WebViewController? _controller;
  LoopbackLease? _lease;
  Timer? _watchdog;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(_ObjectPreview old) {
    super.didUpdateWidget(old);
    _apply();
  }

  @override
  void dispose() {
    _watchdog?.cancel();
    unawaited(_lease?.release());
    super.dispose();
  }

  void _apply() {
    if (!_loaded) return;
    final json = jsonEncode(previewStateJson(widget.state));
    unawaited(_controller?.runJavaScript('window.bbApply($json)'));
  }

  /// As `GcodeViewerScreen._load`: everything above the `mounted` gate only
  /// reads, and the lease and the WebView are made below it.
  Future<void> _load() async {
    final profile = ref.read(serverProfileProvider);
    if (profile == null) {
      // Not from `initState`: the listener rebuilds.
      return Future.microtask(() => _fail(const PreviewFailed()));
    }
    final headers = await authHeaders(
      profile.authMode,
      ref.read(credentialsStoreProvider).forServer(profile.id),
    );
    final shell = await rootBundle.loadString(_shellAsset);
    final bundle = await rootBundle.loadString(_bundleAsset);
    if (!mounted) return;
    final serverUrl = ref.read(serverUrlProvider) ?? profile.baseUrl;

    final lease = await leaseForPage(serverUrl);
    if (!mounted) return lease?.release();
    _lease = lease;
    final source = viewerSource(
      serverUrl: serverUrl,
      path: widget.source.path,
      headers: headers,
      lease: lease,
    );
    final background = webPageBackground(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final document = buildPageDocument(
      shell: shell,
      bundle: bundle,
      config: {
        'url': profile.isDemo ? demoModelUrl() : source.gcodeUrl,
        'headers': profile.isDemo ? const <String, String>{} : source.headers,
        'fileType': widget.source.isStl || profile.isDemo ? 'stl' : '3mf',
        'colors': widget.source.colours,
        'dark': dark,
        'state': previewStateJson(widget.state),
      },
    );
    final controller = composedPage(
      document: document,
      baseUrl: source.baseUrl,
      background: background,
      channel: _channel,
      onMessage: (m) => _onMessage(m.message),
      navigation: NavigationDelegate(
        // A main-frame error is this page failing; the model request is the
        // page's own, and it reports that one itself.
        onWebResourceError: (error) {
          if (error.isForMainFrame == true) _fail(const PreviewFailed());
        },
      ),
    );
    _watchdog = Timer(_timeout, () => _fail(const PreviewFailed()));
    setState(() => _controller = controller);
  }

  void _fail(PreviewFailed failure) {
    if (!mounted) return;
    _watchdog?.cancel();
    DiagnosticRecorder.active?.add(
      LogSource.app,
      'object_preview',
      lvl: LogLevel.warn,
      fields: {'status': failure.status},
    );
    // The page was only told that the bridge got nothing.
    widget.onEvent(
      PreviewFailed(status: failure.status, refused: _lease?.refused),
    );
  }

  void _onMessage(String message) {
    final event = parsePreviewEvent(message);
    if (event == null || !mounted) return;
    if (event is PreviewFailed) return _fail(event);
    if (event is ObjectsLoaded) {
      _watchdog?.cancel();
      _loaded = true;
      _apply();
      setState(() {});
    }
    widget.onEvent(event);
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    return Stack(
      children: [
        if (controller != null)
          Semantics(
            label: AppLocalizations.of(context).sliceObjects,
            child: WebViewWidget(controller: controller),
          ),
        if (!_loaded)
          ColoredBox(
            color: Theme.of(context).colorScheme.surface,
            child: const Center(child: CircularProgressIndicator()),
          ),
      ],
    );
  }
}
