import 'package:bambuddy_mobile/wear/screens/wear_printer_control_screen.dart';
import 'package:bambuddy_mobile/wear/wear_providers.dart';
import 'package:bambuddy_mobile/wear/wear_transport.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';

/// The fleet as the phone relays it: a finished printer that waits for its
/// plate, with or without the server's setting beside it.
WearFleet _relayed({bool? plateGate}) => wearFleetFromJson({
  'printers': [
    {
      'printer': {'id': 7, 'name': 'X1C'},
      'status': {
        'id': 7,
        'connected': true,
        'state': 'FINISH',
        'awaiting_plate_clear': true,
      },
    },
  ],
  'plateGate': ?plateGate,
});

/// A watch with no server of its own, and nothing overriding the setting: what
/// the screen knows is what the relay told it. Every other test of this button
/// overrides the setting, which is how it went unseen that the watch never
/// asked the phone for it.
Future<FakeWearTransport> _pump(WidgetTester tester, WearFleet fleet) async {
  final transport = FakeWearTransport(fleet: fleet);
  await pumpWear(
    tester,
    const WearPrinterControlScreen(printerId: 7),
    overrides: [
      noServerProfileOverride,
      wearTransportProvider.overrideWith(
        (ref) => HybridWearTransport(relay: transport),
      ),
    ],
  );
  return transport;
}

Future<void> _leave(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 10));
}

void main() {
  testWidgets('a relayed fleet whose server asks for a clear plate offers the '
      'button, and it clears', (tester) async {
    final transport = await _pump(tester, _relayed(plateGate: true));

    final button = find.widgetWithText(FilledButton, pl.wearClearPlate);
    await tapOnWatch(tester, button);
    await tester.pumpAndSettle();

    expect(transport.commands, ['clearPlate:7']);
    await _leave(tester);
  });

  for (final (name, gate) in [
    ('does not ask for one', false),
    // A phone older than the field, on a watch that cannot ask for itself.
    ('was not asked', null),
  ]) {
    testWidgets('no button when the server $name', (tester) async {
      await _pump(tester, _relayed(plateGate: gate));

      expect(find.text(pl.wearClearPlate), findsNothing);
      await _leave(tester);
    });
  }
}
