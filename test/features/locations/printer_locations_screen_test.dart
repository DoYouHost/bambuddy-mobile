import 'package:bambuddy_mobile/core/models/current_user.dart';
import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/core/models/printer_location.dart';
import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/data/printer_locations_repository.dart';
import 'package:bambuddy_mobile/data/printers_repository.dart';
import 'package:bambuddy_mobile/features/dashboard/providers.dart';
import 'package:bambuddy_mobile/features/locations/printer_locations_screen.dart';
import 'package:bambuddy_mobile/features/locations/printer_locations_widgets.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:dash_kit/dash_kit.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';

import '../../helpers.dart';

const _path = '/api/v1/printer-locations/';

final _locations = <Map<String, dynamic>>[
  {
    'id': 1,
    'name': 'Workshop',
    'icon': 'wrench',
    'color': '#f97316',
    'printer_count': 2,
  },
  {'id': 2, 'name': 'Attic', 'icon': null, 'color': null, 'printer_count': 0},
  {'id': null, 'name': 'Office', 'printer_count': 1},
];

PrinterWithStatus _printer(int id, String name, String? location) =>
    PrinterWithStatus(
      printer: Printer(id: id, name: name, model: 'X1C', location: location),
      status: PrinterStatus(id: id, connected: true, state: 'IDLE'),
    );

final _farm = [
  _printer(1, 'Bench', 'Workshop'),
  _printer(2, 'Bench 2', ' Workshop '),
  _printer(3, 'Desk', 'Office'),
  _printer(4, 'Spare', null),
];

/// A server answer the app cannot read: the write fails with something that is
/// not an `AppApiException`.
class _UnreadableLocations extends PrinterLocationsRepository {
  _UnreadableLocations(super.dio);

  @override
  Future<PrinterLocation> create(PrinterLocationDraft draft) async =>
      throw StateError('unreadable answer');
}

void main() {
  late RequestLog sent;
  late DioAdapter adapter;

  Future<void> pumpScreen(
    WidgetTester tester, {
    AuthMode authMode = AuthMode.none,
    CurrentUser? user,
    double textScale = 1,
    PrinterLocationsRepository Function(Dio dio)? repoOn,
  }) async {
    final dio = testDio();
    adapter = mockServer(dio);
    sent = captureRequests(dio);
    adapter.onGet(_path, (s) => s.reply(200, _locations));
    await pumpPhone(
      tester,
      const PrinterLocationsScreen(),
      overrides: [
        fakeServerProfileOverride(authMode: authMode),
        printerLocationsRepositoryProvider.overrideWithValue(
          repoOn?.call(dio) ?? PrinterLocationsRepository(dio),
        ),
        fixedDashboardOverride(DashboardState(printers: _farm)),
        inertStatusesOverride,
        if (user != null) currentUserOverride(user),
      ],
      builder: textScaled(textScale),
    );
    await tester.pumpAndSettle();
  }

  for (final scale in testTextScales) {
    testWidgets('the selection bar holds its count and buttons at text '
        '$scale', (tester) async {
      tester.view.physicalSize = const Size(411, 4000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pumpScreen(tester, textScale: scale);
      await tester.tap(byLogId('locations.printer_select'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      final move = tester.getRect(byLogId('locations.move_selected'));
      expect(move.right, lessThanOrEqualTo(411));
      if (scale == testTextScales.last) {
        final count = tester.getRect(find.text(pl.printerLocationsSelected(1)));
        expect(
          move.top,
          greaterThanOrEqualTo(count.bottom),
          reason: 'the buttons go under the count and share the full width',
        );
        expect(move.width, greaterThan(411 / 2 - 40));
      }
    });
  }

  for (final scale in testTextScales) {
    testWidgets('a folded card is its header target top to bottom at text '
        '$scale', (tester) async {
      tester.view.physicalSize = const Size(411, 4000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pumpScreen(tester, textScale: scale);

      final header = find
          .ancestor(of: find.text('Workshop'), matching: find.byType(InkWell))
          .first;
      final card = find
          .ancestor(
            of: header,
            matching: find.byWidgetPredicate(
              (w) => w is Container && w.decoration is BoxDecoration,
            ),
          )
          .first;
      final h = tester.getRect(header);
      // Inside the 1 dp border, the header and then delete reach every edge.
      final c = tester.getRect(card).deflate(1);
      expect(h.top, c.top);
      expect(h.bottom, c.bottom);
      expect(h.left, c.left);
      final delete = find.descendant(
        of: card,
        matching: byLogId('locations.delete'),
      );
      expect(tester.getRect(delete).right, c.right);
      expect(tester.takeException(), isNull);

      // Two lines at 2.0x outgrow 48 dp; they still keep off the border.
      final content = tester.getRect(
        find.descendant(of: header, matching: find.byType(Row)).first,
      );
      expect(content.top - h.top, greaterThanOrEqualTo(DashSpace.xs));
      expect(h.bottom - content.bottom, greaterThanOrEqualTo(DashSpace.xs));

      // A tap at the very top, where the old padding used to swallow it.
      await tester.tapAt(Offset(h.center.dx, c.top + 2));
      await tester.pumpAndSettle();
      expect(find.text('Bench'), findsOneWidget);
    });
  }

  testWidgets('lists the locations with their counts and the printers '
      'that have none', (tester) async {
    await pumpScreen(tester);
    final l = pl;

    expect(find.text('Workshop'), findsOneWidget);
    expect(find.text(l.printerLocationsPrinterCount(2)), findsOneWidget);
    // Natural order: Attic, Office, Workshop.
    expect(
      tester.getTopLeft(find.text('Attic')).dy,
      lessThan(tester.getTopLeft(find.text('Workshop')).dy),
    );
    // A trailing space on a stored location still files the printer.
    expect(find.text(l.printerLocationsSubtitle(3, 1)), findsOneWidget);
    expect(find.text(l.printerLocationsUngrouped(1)), findsOneWidget);
    expect(find.text('Spare'), findsOneWidget);
  });

  testWidgets('a card opens onto its printers, and an empty one says so', (
    tester,
  ) async {
    await pumpScreen(tester);
    final l = pl;

    await tester.tap(find.text('Workshop'));
    await tester.pumpAndSettle();
    expect(find.text('Bench'), findsOneWidget);
    expect(find.text('Bench 2'), findsOneWidget);

    await tester.tap(find.text('Attic'));
    await tester.pumpAndSettle();
    expect(find.text(l.printerLocationsNoPrinters), findsOneWidget);
    // One card open at a time, as on the web page.
    expect(find.text('Bench'), findsNothing);
  });

  testWidgets('search narrows the list and says when nothing is left', (
    tester,
  ) async {
    await pumpScreen(tester);
    final l = pl;

    await tester.enterText(byLogId('locations.search'), 'zzz');
    await tester.pumpAndSettle();
    expect(find.text('Workshop'), findsNothing);
    expect(find.text(l.printerLocationsNoResults), findsNothing);
    // The printers without a location stay, so the list is not empty.
    expect(find.text('Spare'), findsOneWidget);
  });

  testWidgets('hide empty drops the location with no printer', (tester) async {
    await pumpScreen(tester);

    await tester.tap(byLogId('locations.hide_empty'));
    await tester.pumpAndSettle();

    expect(find.text('Attic'), findsNothing);
    expect(find.text('Workshop'), findsOneWidget);
  });

  testWidgets('moving a ticked printer posts its id and the chosen '
      'location', (tester) async {
    await pumpScreen(tester);
    adapter.onPost(
      '${_path}assign',
      (s) => s.reply(200, {'moved': 1}),
      data: {
        'printer_ids': [4],
        'location': 'Office',
      },
    );

    await tester.tap(byLogId('locations.printer_select'));
    await tester.pumpAndSettle();
    await tester.tap(byLogId('locations.move_selected'));
    await tester.pumpAndSettle();
    await tester.tap(byLogId('location_move.target'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Office').last);
    await tester.pumpAndSettle();
    await tester.tap(byLogId('location_move.confirm'));
    await tester.pumpAndSettle();

    final posts = sent.requests.where((r) => r.method == 'POST').toList();
    expect(posts.single.path, '${_path}assign');
    expect(posts.single.data, {
      'printer_ids': [4],
      'location': 'Office',
    });
  });

  testWidgets('taking a printer out of a location sends a null location', (
    tester,
  ) async {
    await pumpScreen(tester);
    adapter.onPost(
      '${_path}assign',
      (s) => s.reply(200, {'moved': 1}),
      data: {
        'printer_ids': [3],
        'location': null,
      },
    );

    await tester.tap(find.text('Office'));
    await tester.pumpAndSettle();
    await tester.tap(byLogId('locations.printer_remove'));
    await tester.pumpAndSettle();

    final posts = sent.requests.where((r) => r.method == 'POST').toList();
    expect(posts.single.data, {
      'printer_ids': [3],
      'location': null,
    });
  });

  testWidgets('deleting asks first, then sends the name', (tester) async {
    await pumpScreen(tester);
    adapter.onPost(
      '${_path}delete',
      (s) => s.reply(200, {'deleted': 1, 'printers_ungrouped': 0}),
      data: {
        'names': ['Attic'],
      },
    );

    await tester.tap(byLogId('locations.delete').at(0));
    await tester.pumpAndSettle();
    expect(sent.requests.where((r) => r.method == 'POST'), isEmpty);

    await tester.tap(byLogId('locations.delete_confirm.confirm'));
    await tester.pumpAndSettle();

    final posts = sent.requests.where((r) => r.method == 'POST').toList();
    expect(posts.single.data, {
      'names': ['Attic'],
    });
  });

  testWidgets('an API-key session can read the list and change nothing', (
    tester,
  ) async {
    await pumpScreen(tester, authMode: AuthMode.apiKey);
    final l = pl;

    expect(find.text('Workshop'), findsOneWidget);
    expect(find.text(l.printerLocationsReadOnly), findsOneWidget);
    expect(byLogId('locations.new'), findsNothing);
    expect(byLogId('locations.edit'), findsNothing);
    expect(byLogId('locations.delete'), findsNothing);
    expect(byLogId('locations.select_mode'), findsNothing);
  });

  testWidgets('a user without printers:update sees no controls', (
    tester,
  ) async {
    await pumpScreen(
      tester,
      user: const CurrentUser(
        id: 2,
        username: 'viewer',
        isAdmin: false,
        permissions: {'printers:read'},
      ),
    );

    expect(find.text('Workshop'), findsOneWidget);
    expect(byLogId('locations.new'), findsNothing);
    expect(byLogId('locations.printer_select'), findsNothing);
  });

  testWidgets('a save that fails with an unexpected error unlocks the form, '
      'and still reports it', (tester) async {
    await pumpScreen(tester, repoOn: _UnreadableLocations.new);

    await tester.tap(byLogId('locations.new'));
    await tester.pumpAndSettle();
    await tester.enterText(byLogId('location_form.name'), 'Garage');
    final errors = await tapCapturingErrors(
      tester,
      byLogId('location_form.save'),
    );

    expect(errors.single, isA<StateError>());
    expect(buttonAt(tester, 'location_form.save').onPressed, isNotNull);
  });

  testWidgets('the icon and colour choices are read by name', (tester) async {
    await pumpScreen(tester);

    await tester.tap(byLogId('locations.new'));
    await tester.pumpAndSettle();

    expect(find.byTooltip(pl.pickerIconName('filetext')), findsOneWidget);
    expect(find.byTooltip(pl.colorFamilyRed), findsOneWidget);
    expect(find.byTooltip(pl.colorNameTeal), findsOneWidget);
    expect(find.byTooltip('#ef4444'), findsNothing);
  });

  testWidgets('a name already taken is shown on the name field', (
    tester,
  ) async {
    await pumpScreen(tester);
    final l = pl;
    adapter.onPost(
      _path,
      (s) =>
          s.reply(409, {'detail': 'A location with this name already exists'}),
      data: {'name': 'Attic', 'icon': null, 'color': null},
    );

    await tester.tap(byLogId('locations.new'));
    await tester.pumpAndSettle();
    await tester.enterText(byLogId('location_form.name'), 'Attic');
    await tester.tap(byLogId('location_form.save'));
    await tester.pumpAndSettle();

    expect(find.text(l.printerLocationsNameTaken), findsOneWidget);
  });

  testWidgets('moving one printer from its row keeps the other ticks', (
    tester,
  ) async {
    await pumpScreen(tester);
    adapter.onPost(
      '${_path}assign',
      (s) => s.reply(200, {'moved': 1}),
      data: {
        'printer_ids': [3],
        'location': 'Attic',
      },
    );

    // Spare (id 4) is ticked; Desk (id 3) is then moved on its own.
    await tester.tap(byLogId('locations.printer_select'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Office'));
    await tester.pumpAndSettle();
    await tester.tap(byLogId('locations.printer_move').first);
    await tester.pumpAndSettle();
    await tester.tap(byLogId('location_move.target'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Attic').last);
    await tester.pumpAndSettle();
    await tester.tap(byLogId('location_move.confirm'));
    await tester.pumpAndSettle();

    expect(
      sent.requests.where((r) => r.method == 'POST').single.data,
      containsPair('printer_ids', [3]),
    );
    expect(byLogId('locations.move_selected'), findsOneWidget);
  });

  testWidgets('a printer taken out of its location is no longer ticked', (
    tester,
  ) async {
    await pumpScreen(tester);
    adapter.onPost(
      '${_path}assign',
      (s) => s.reply(200, {'moved': 1}),
      data: {
        'printer_ids': [3],
        'location': null,
      },
    );

    await tester.tap(find.text('Office'));
    await tester.pumpAndSettle();
    // The unlocated printer's row is on screen too: tick the one in Office.
    await tester.tap(
      find.descendant(
        of: find.ancestor(
          of: find.text('Office'),
          matching: find.byType(LocationCard),
        ),
        matching: byLogId('locations.printer_select'),
      ),
    );
    await tester.pumpAndSettle();
    expect(byLogId('locations.move_selected'), findsOneWidget);

    await tester.tap(byLogId('locations.printer_remove'));
    await tester.pumpAndSettle();

    expect(byLogId('locations.move_selected'), findsNothing);
  });

  testWidgets('a server that answered 404 to the listing offers no writes', (
    tester,
  ) async {
    final dio = testDio();
    mockServer(dio).onGet(_path, (s) => s.reply(404, {'detail': 'Not Found'}));
    await pumpPhone(
      tester,
      const PrinterLocationsScreen(),
      overrides: [
        fakeServerProfileOverride(),
        printerLocationsRepositoryProvider.overrideWithValue(
          PrinterLocationsRepository(dio),
        ),
        fixedDashboardOverride(DashboardState(printers: _farm)),
        inertStatusesOverride,
      ],
    );
    await tester.pumpAndSettle();

    expect(byLogId('locations.new'), findsNothing);
  });

  testWidgets('an edit sends the style the location keeps along with the '
      'rename', (tester) async {
    await pumpScreen(tester);
    adapter.onPatch(
      _path,
      (s) => s.reply(200, {
        'id': 1,
        'name': 'Workshop 2',
        'icon': 'wrench',
        'color': '#f97316',
        'printer_count': 2,
      }),
      data: {
        'name': 'Workshop',
        'new_name': 'Workshop 2',
        'icon': 'wrench',
        'color': '#f97316',
      },
    );

    // Attic, Office, Workshop: the third card.
    await tester.tap(byLogId('locations.edit').at(2));
    await tester.pumpAndSettle();
    await tester.enterText(byLogId('location_form.name'), 'Workshop 2');
    await tester.tap(byLogId('location_form.save'));
    await tester.pumpAndSettle();

    final patches = sent.requests.where((r) => r.method == 'PATCH').toList();
    expect(patches.single.data, containsPair('icon', 'wrench'));
    expect(patches.single.data, containsPair('color', '#f97316'));
    expect(patches.single.data, containsPair('new_name', 'Workshop 2'));
  });
}
