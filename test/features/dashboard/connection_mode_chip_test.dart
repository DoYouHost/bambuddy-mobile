import 'package:bambuddy_mobile/core/api/ws_client.dart';
import 'package:bambuddy_mobile/features/dashboard/widgets/connection_mode_chip.dart';
import 'package:bambuddy_mobile/features/dashboard/ws_providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bambuddy_mobile/providers.dart';

import '../../helpers.dart';

Widget _chip(WsConnectionState? state) => ProviderScope(
  retry: neverRetry,
  overrides: [
    wsConnectionStateProvider.overrideWith(
      (ref) => state == null ? const Stream.empty() : Stream.value(state),
    ),
  ],
  child: plApp(const Scaffold(body: ConnectionModeChip())),
);

void main() {
  testWidgets('WS connected → "Live" label', (tester) async {
    await tester.pumpWidget(_chip(WsConnectionState.connected));
    await tester.pump();

    expect(find.text(pl.connLive), findsOneWidget);
    expect(find.text(pl.connPolling), findsNothing);
    // Live pill uses a green status dot (no sync icon).
    expect(find.byIcon(Icons.sync), findsNothing);
  });

  testWidgets('WS disconnected → "Refreshing" label (polling)', (tester) async {
    await tester.pumpWidget(_chip(WsConnectionState.waitingRetry));
    await tester.pump();

    expect(find.text(pl.connPolling), findsOneWidget);
    expect(find.byIcon(Icons.sync), findsOneWidget);
  });

  testWidgets('no state data → treated as polling', (tester) async {
    await tester.pumpWidget(_chip(null));
    await tester.pump();

    expect(find.text(pl.connPolling), findsOneWidget);
  });

  for (final scale in testTextScales) {
    testWidgets('the label sits in the middle of the pill at ${scale}x text', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpPhone(
        tester,
        Scaffold(
          appBar: AppBar(actions: const [Center(child: ConnectionModeChip())]),
        ),
        overrides: [
          wsConnectionStateProvider.overrideWith(
            (_) => Stream.value(WsConnectionState.connected),
          ),
        ],
      );
      await settle(tester);

      final pill = tester.getRect(
        find
            .descendant(
              of: find.byType(ConnectionModeChip),
              matching: find.byType(Container),
            )
            .first,
      );
      final label = tester.getRect(find.byType(Text));
      expect(label.center.dy, closeTo(pill.center.dy, 0.5));
      // A pill of its own height, not a bar the toolbar's full height.
      expect(pill.height, lessThan(kToolbarHeight));
      // A squeezed label keeps a centred box but draws its line from the top,
      // past the box's bottom — so the box has to be as tall as the line.
      final paragraph = tester.renderObject<RenderParagraph>(
        find.byType(RichText),
      );
      expect(
        paragraph.size.height,
        greaterThanOrEqualTo(paragraph.textSize.height),
      );
    });
  }
}
