/// What the app's own WebView pages share: the G-code preview and the object
/// editor's model preview.
library;

import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../core/api/loopback_proxy.dart';
import '../../core/settings/server_profile.dart';

/// The page's `--bg`, so Flutter's ground and the WebView's agree.
Color webPageBackground(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? const Color(0xFF0B0F0C)
    : const Color(0xFFF6F8F4);

/// The loopback bridge a page of [profile]'s server has to fetch through, or
/// null where the WebView can reach the server itself. The caller releases it.
///
/// The WebView's own network stack knows nothing of an imported CA, a client
/// certificate or a login gateway's credential, so for such a server the page
/// fetches from the app instead, which fetches through `dart:io`
/// (`LoopbackProxy`).
Future<LoopbackLease?> leaseForPage(ServerProfile profile) async =>
    needsLoopbackBridge(Uri.parse(profile.baseUrl))
    ? await LoopbackProxy.lease()
    : null;

/// A WebView holding [document], which posts to [channel].
WebViewController composedPage({
  required String document,
  required String baseUrl,
  required Color background,
  required String channel,
  required void Function(JavaScriptMessage) onMessage,
  NavigationDelegate? navigation,
}) {
  final controller = WebViewController()
    ..setJavaScriptMode(JavaScriptMode.unrestricted)
    // So the WebView does not flash the wrong ground before the first frame.
    ..setBackgroundColor(background)
    ..addJavaScriptChannel(channel, onMessageReceived: onMessage);
  if (navigation != null) controller.setNavigationDelegate(navigation);
  return controller..loadHtmlString(document, baseUrl: baseUrl);
}

/// Where the page loads from and what it fetches its file from.
///
/// Normally the server itself: the page is its origin, the path is relative, and
/// the credentials ride as headers of the page's `fetch`. With a [lease] on the
/// loopback bridge the page is the bridge's origin and the path is the one the
/// bridge serves the file under, with the headers kept in the bridge, which
/// sends them through `dart:io`.
({String gcodeUrl, Map<String, String> headers, String baseUrl}) viewerSource({
  required ServerProfile profile,
  required String path,
  required Map<String, String> headers,
  LoopbackLease? lease,
}) {
  if (lease == null) {
    return (gcodeUrl: path, headers: headers, baseUrl: profile.baseUrl);
  }
  final bridged = lease.expose(
    Uri.parse('${profile.baseUrl}$path'),
    headers: headers,
  );
  return (gcodeUrl: bridged.path, headers: const {}, baseUrl: lease.origin);
}
