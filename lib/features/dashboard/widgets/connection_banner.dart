import 'package:material_ui/material_ui.dart';

import '../../../core/theme/dash_theme.dart';

/// Banner weight: error (server unreachable — data stale) vs info
/// (WS resuming connection, but polling data still fresh).
enum BannerTone { error, info }

/// Connection status banner — shown ABOVE last good data,
/// never instead of it. A [DashBanner]: [message] is its title, and the one
/// thing to do about it ([actionLabel], run by [onAction]) its action label, the
/// whole row being the target. With no [onAction] it is a statement, and a label
/// still showing is the action under way.
class ConnectionBanner extends StatelessWidget {
  const ConnectionBanner({
    super.key,
    required this.id,
    required this.message,
    this.tone = BannerTone.error,
    this.actionLabel,
    this.onAction,
    this.icon,
  });

  /// The name a tap records under in the diagnostic log.
  final String id;
  final String message;
  final BannerTone tone;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// Replaces the tone's own icon, for a banner that is not about the
  /// connection.
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final (dashTone, glyph) = switch (tone) {
      BannerTone.error => (DashBannerTone.error, Icons.cloud_off),
      BannerTone.info => (DashBannerTone.info, Icons.sync),
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        DashSpace.gutter,
        DashSpace.sm,
        DashSpace.gutter,
        DashSpace.xs,
      ),
      child: DashBanner(
        id: id,
        title: message,
        actionLabel: actionLabel,
        tone: dashTone,
        icon: icon ?? glyph,
        onTap: onAction,
      ),
    );
  }
}
