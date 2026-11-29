import 'package:app_util/app_util.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// [address] when it is a MakerWorld model page, null for any other page and for
/// anything that is not a web address. It comes from a browser, so it is checked
/// here. Hosts and path as the server accepts them
/// (`model_providers/makerworld/url.py`), over `https` only.
String? makerWorldModelUrl(String address) {
  final uri = Uri.tryParse(address);
  if (uri == null || !uri.isScheme('https')) return null;
  final ours =
      uri.host == 'makerworld.com' || uri.host.endsWith('.makerworld.com');
  return ours && RegExp(r'/models/\d').hasMatch(uri.path) ? address : null;
}

/// Brings up Model Sources, whose MakerWorld tab takes the picked page. The tab
/// was opened from there, so it is normally still on screen; a tap that
/// restarted the app has to open it.
void showModelSources(GoRouter router) {
  const path = '/model-sources';
  final matches = router.routerDelegate.currentConfiguration;
  if (matches.isNotEmpty && matches.last.matchedLocation == path) return;
  router.push(path);
}

/// MakerWorld in the browser's Custom Tab, with an import button under the page
/// (`MakerWorldBrowser.kt`, which has the why). Phone only.
class MakerWorldBrowser {
  const MakerWorldBrowser([
    this._query = const PlatformQuery(
      MethodChannel('page.codeberg.morganmlgman.bambuddy/makerworld_browser'),
    ),
  ]);

  final PlatformQuery _query;

  /// False when the phone has no browser to open.
  Future<bool> open({
    required String button,
    required Color accent,
    required Color onAccent,
    required Color bar,
  }) => _query.ask<bool>(
    'open',
    fallback: false,
    arguments: {
      'button': button,
      'accent': accent.toARGB32(),
      'onAccent': onAccent.toARGB32(),
      'bar': bar.toARGB32(),
    },
  );

  /// Hands [onPage] the address of every page the import button was tapped on,
  /// one tapped before this call included: that tap may have started the app.
  void listen(void Function(String address) onPage) {
    Future<void> take() async {
      final address = await _query.ask<String>('take', fallback: '');
      if (address.isNotEmpty) onPage(address);
    }

    _query.channel.setMethodCallHandler((_) => take());
    take();
  }

  void stopListening() => _query.channel.setMethodCallHandler(null);
}

final makerWorldBrowserProvider = Provider<MakerWorldBrowser>(
  (_) => const MakerWorldBrowser(),
);

/// The page the import button was tapped on, until the MakerWorld tab takes it.
final makerWorldPickedProvider =
    NotifierProvider<MakerWorldPickedNotifier, String?>(
      MakerWorldPickedNotifier.new,
    );

class MakerWorldPickedNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void picked(String address) => state = address;

  String? take() {
    final address = state;
    state = null;
    return address;
  }
}
