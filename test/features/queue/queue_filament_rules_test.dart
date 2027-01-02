import 'package:bambuddy_mobile/core/ams/filament_scope.dart';
import 'package:bambuddy_mobile/core/models/available_filament.dart';
import 'package:bambuddy_mobile/core/models/current_user.dart';
import 'package:bambuddy_mobile/core/models/filament_requirement.dart';
import 'package:bambuddy_mobile/core/models/queue_item.dart';
import 'package:bambuddy_mobile/features/queue/queue_edit_screen.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers.dart';
import 'queue_form_harness.dart';

/// The print form for a user whose group limits filaments (#3522).
const _blockBasic = [
  FilamentPolicy(mode: 'block', rules: [FilamentRule('filament_id', 'GFG00')]),
];

CurrentUser _user(List<FilamentPolicy>? policies) => CurrentUser(
  id: 5,
  username: 'u',
  isAdmin: false,
  permissions: const {'queue:create', 'queue:start_unreviewed'},
  filamentPolicies: policies,
);

const _petg = [
  FilamentRequirement(
    slotId: 1,
    type: 'PETG',
    color: '#FF0000',
    trayInfoIdx: 'GFG00',
  ),
];

const _loaded = [
  AvailableFilament(
    type: 'PETG',
    color: '#FF0000',
    traySubBrands: 'PETG Basic',
    trayInfoIdx: 'GFG00',
  ),
  AvailableFilament(
    type: 'PETG',
    color: '#0000FF',
    traySubBrands: 'PETG HF',
    trayInfoIdx: 'GFG02',
  ),
];

final _blockedLine = pl.filamentBlockedFile('PETG (GFG00)');

void main() {
  setUp(setUpQueueForm);

  Future<void> pump(
    WidgetTester tester, {
    List<FilamentPolicy>? policies = _blockBasic,
    String? targetModel,
    List<FilamentRequirement> requirements = _petg,
    List<AvailableFilament> loaded = _loaded,
    QueueEditMode mode = QueueEditMode.create,
    double textScale = 1,
  }) async {
    await tester.pumpWidget(
      queueFormScreen(
        targetModel == null
            ? archiveDraft()
            : QueueItem.fromJson({
                'id': 5,
                'position': 0,
                'status': 'pending',
                'archive_id': 77,
                'target_model': targetModel,
              }),
        mode: mode,
        requirements: requirements,
        availableFilaments: loaded,
        textScale: textScale,
        extra: [currentUserOverride(_user(policies))],
      ),
    );
    await tester.pumpAndSettle();
  }

  FilledButton submit(WidgetTester tester, {bool edit = false}) =>
      tester.widget<FilledButton>(
        find.widgetWithText(
          FilledButton,
          edit ? pl.queueEditSave : pl.queueCreateSubmit,
        ),
      );

  for (final scale in testTextScales) {
    testWidgets('a file with a blocked filament says so and cannot be sent '
        '(text $scale)', (tester) async {
      await pump(tester, textScale: scale);
      await tester.scrollUntilVisible(
        find.text(_blockedLine),
        200,
        scrollable: find.byType(Scrollable).first,
      );

      expect(find.text(_blockedLine), findsOneWidget);
      expect(submit(tester).onPressed, isNull);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('nothing is said to a user without limits', (tester) async {
    await pump(tester, policies: null);

    expect(find.textContaining('GFG00'), findsNothing);
    expect(submit(tester).onPressed, isNotNull);
  });

  testWidgets('a file that is not read is left to the server', (tester) async {
    await pump(tester, requirements: const []);

    expect(submit(tester).onPressed, isNotNull);
  });

  testWidgets('an edit cannot be saved either, as on the web', (tester) async {
    await pump(tester, targetModel: 'X2D', mode: QueueEditMode.edit);

    expect(submit(tester, edit: true).onPressed, isNull);
  });

  for (final scale in testTextScales) {
    testWidgets('swapping to an allowed spool lifts the block, and the blocked '
        'one cannot be picked (text $scale)', (tester) async {
      await pump(
        tester,
        targetModel: 'X2D',
        mode: QueueEditMode.edit,
        textScale: scale,
      );
      final field = find.text('${pl.queueEditOriginal}: PETG');
      await tester.scrollUntilVisible(
        field,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(field);
      await tester.pumpAndSettle();
      await tester.tap(field);
      await tester.pumpAndSettle();

      final reason = find.text(pl.filamentBlockedSlot('PETG (GFG00)'));
      expect(reason, findsOneWidget);
      final blockedRow = find.ancestor(
        of: reason,
        matching: find.byType(MenuItemButton),
      );
      expect(tester.widget<MenuItemButton>(blockedRow).onPressed, isNull);

      await tester.ensureVisible(find.text('PETG HF'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('PETG HF'));
      await tester.pumpAndSettle();

      expect(find.text(_blockedLine), findsNothing);
      await submitQueueForm(tester, edit: true);
      expect(
        (capturedBody?['filament_overrides'] as List).single,
        containsPair('tray_info_idx', 'GFG02'),
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('two listings under one row are off only when both are', (
    tester,
  ) async {
    const twins = [
      AvailableFilament(
        type: 'PETG',
        color: '#0000FF',
        traySubBrands: 'PETG HF',
        trayInfoIdx: 'GFG02',
      ),
      AvailableFilament(
        type: 'PETG',
        color: '#0000FF',
        traySubBrands: 'PETG HF',
        trayInfoIdx: 'GFG98',
      ),
    ];
    Future<void> openList(String blockedId, {String? alsoBlocked}) async {
      await tester.pumpWidget(const SizedBox());
      await pump(
        tester,
        targetModel: 'X2D',
        mode: QueueEditMode.edit,
        loaded: twins,
        policies: [
          FilamentPolicy(
            mode: 'block',
            rules: [
              FilamentRule('filament_id', blockedId),
              if (alsoBlocked != null) FilamentRule('filament_id', alsoBlocked),
            ],
          ),
        ],
      );
      final field = find.text('${pl.queueEditOriginal}: PETG');
      await tester.ensureVisible(field);
      await tester.pumpAndSettle();
      await tester.tap(field);
      await tester.pumpAndSettle();
    }

    MenuItemButton row() => tester.widget<MenuItemButton>(
      find.ancestor(
        of: find.text('PETG HF'),
        matching: find.byType(MenuItemButton),
      ),
    );

    await openList('GFG02');
    expect(row().onPressed, isNotNull);

    await openList('GFG02', alsoBlocked: 'GFG98');
    expect(row().onPressed, isNull);
  });

  testWidgets('the mapping sheet judges what the form would send', (
    tester,
  ) async {
    // A swap made for "Any X2D" survives the switch to one printer, and the
    // job then needs nothing blocked.
    await pump(tester, targetModel: 'X2D', mode: QueueEditMode.edit);
    final field = find.text('${pl.queueEditOriginal}: PETG');
    await tester.ensureVisible(field);
    await tester.pumpAndSettle();
    await tester.tap(field);
    await tester.pumpAndSettle();
    await tester.tap(find.text('PETG HF'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text(pl.queueEditSpecificPrinter),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text(pl.queueEditSpecificPrinter));
    await tester.pumpAndSettle();
    await tester.tap(find.text(pl.queueEditSpecificPrinter));
    await tester.pumpAndSettle();
    await openQueueFormPrinterSelect(tester);
    await tester.tap(find.text(printerX2D.name).last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(byLogId('queue_edit.mapping'));
    await tester.pumpAndSettle();
    await tester.tap(byLogId('queue_edit.mapping'));
    await tester.pumpAndSettle();

    expect(byLogId('queue_mapping.confirm'), findsOneWidget);
    expect(find.text(pl.mappingStatusBlocked), findsNothing);
    expect(find.text(_blockedLine), findsNothing);
  });

  testWidgets('a rule arriving while the sheet is open shows in it', (
    tester,
  ) async {
    await pump(tester, policies: null);
    await tester.ensureVisible(byLogId('queue_edit.mapping'));
    await tester.pumpAndSettle();
    await tester.tap(byLogId('queue_edit.mapping'));
    await tester.pumpAndSettle();
    expect(find.text(pl.mappingStatusBlocked), findsNothing);

    ProviderScope.containerOf(tester.element(byLogId('queue_mapping.confirm')))
        .read(currentUserProvider.notifier)
        .adopt(_user(_blockBasic), serverId: null);
    await tester.pumpAndSettle();

    expect(find.text(pl.mappingStatusBlocked), findsOneWidget);
  });

  testWidgets('opening the form reads the rules again', (tester) async {
    var reads = 0;
    await tester.pumpWidget(
      queueFormScreen(
        archiveDraft(),
        extra: [
          currentUserProvider.overrideWith(() => _Counting(() => reads++)),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(reads, 1);
  });
}

class _Counting extends CurrentUserNotifier {
  _Counting(this.onReread);

  final void Function() onReread;

  @override
  Future<CurrentUser?> build() async => _user(_blockBasic);

  @override
  Future<void> rereadFilamentRules() async => onReread();
}
