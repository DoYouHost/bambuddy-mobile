import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/demo/demo_backend.dart';
import '../dashboard/ws_providers.dart';

/// The demo's camera: the frames it ships for the printer, cycled at the two
/// frames a second a busy chamber stream manages. [empty] stands in for a
/// printer with no picture at all.
class DemoCameraFeed extends ConsumerWidget {
  const DemoCameraFeed({
    super.key,
    required this.printerId,
    required this.empty,
    this.fit = BoxFit.contain,
    this.cacheWidth,
  });

  static const frameEvery = Duration(milliseconds: 500);

  final int printerId;
  final Widget empty;
  final BoxFit fit;
  final int? cacheWidth;

  @override
  Widget build(BuildContext context, WidgetRef ref) => _DemoFrames(
    // Another live camera has other frames (#3870).
    key: ValueKey(
      ref.watch(
        printerStatusesProvider.select((m) => m[printerId]?.activeCamera),
      ),
    ),
    feed: this,
  );
}

class _DemoFrames extends StatefulWidget {
  const _DemoFrames({super.key, required this.feed});

  final DemoCameraFeed feed;

  @override
  State<_DemoFrames> createState() => _DemoFramesState();
}

class _DemoFramesState extends State<_DemoFrames> {
  late final List<String> _frames = demoCameraFrames(widget.feed.printerId);
  Timer? _timer;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    if (_frames.length > 1) {
      _timer = Timer.periodic(
        DemoCameraFeed.frameEvery,
        (_) => setState(() => _index = (_index + 1) % _frames.length),
      );
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Decoded up front, or the first pass through the loop flickers while
    // each frame loads.
    for (final frame in _frames.skip(1)) {
      unawaited(precacheImage(_provider(frame), context));
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  ImageProvider _provider(String asset) => ResizeImage.resizeIfNeeded(
    widget.feed.cacheWidth,
    null,
    AssetImage(asset),
  );

  @override
  Widget build(BuildContext context) {
    if (_frames.isEmpty) return widget.feed.empty;
    return Image(
      image: _provider(_frames[_index]),
      fit: widget.feed.fit,
      gaplessPlayback: true,
    );
  }
}
