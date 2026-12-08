import 'package:bambuddy_mobile/core/ams/filament_scope.dart';
import 'package:bambuddy_mobile/core/models/current_user.dart';
import 'package:bambuddy_mobile/core/models/group_summary.dart';
import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/data/groups_repository.dart';
import 'package:bambuddy_mobile/features/admin/group_filament_access_screen.dart';
import 'package:bambuddy_mobile/features/admin/group_form_screen.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';

import '../../contract/sent_writes.dart';
import '../../helpers.dart';

/// Limiting a group to some filaments (#3522), on the real repository: what the
/// admin sees, and what reaches the server.
Map<String, dynamic> _row(
  int id,
  String name, {
  bool system = false,
  bool rules = true,
  bool limited = false,
}) => {
  'id': id,
  'name': name,
  'is_system': system,
  'permissions': <String>[],
  if (rules) ...{
    'restrict_filaments': limited,
    'filament_rule_mode': 'block',
    'filament_rules': [
      if (limited) {'match': 'material', 'value': 'ABS'},
    ],
  },
};

class _Admin extends CurrentUserNotifier {
  _Admin(this.onRefresh);

  final void Function() onRefresh;

  @override
  Future<CurrentUser?> build() async =>
      const CurrentUser(id: 1, username: 'admin', isAdmin: true);

  @override
  Future<void> refresh() async => onRefresh();
}

void main() {
  late RequestLog sent;
  late GroupsRepository repo;
  late int identityReads;

  setUp(() => identityReads = 0);

  /// The server, with [rules] false for one without the setting.
  Future<void> server(
    WidgetTester tester, {
    bool rules = true,
    int patchStatus = 200,
    Duration? patchDelay,
  }) async {
    final dio = testDio();
    sent = captureRequests(dio);
    mockServer(dio)
      ..onGet(
        '/api/v1/groups/',
        (s) => s.reply(200, [_row(1, 'Administrators', rules: rules)]),
      )
      ..onGet(
        '/api/v1/groups/permissions',
        (s) => s.reply(200, {'categories': [], 'all_permissions': []}),
      )
      ..onPost(
        '/api/v1/groups/',
        (s) => s.reply(200, _row(4, 'Students', rules: rules)),
        data: Matchers.any,
      )
      ..onPatch(
        '/api/v1/groups/3',
        (s) => s.reply(
          patchStatus,
          patchStatus == 200
              ? {
                  ..._row(3, 'Students'),
                  'restrict_filaments': true,
                  'filament_rule_mode': 'allow',
                  'filament_rules': [
                    {'match': 'material', 'value': 'PETG'},
                  ],
                }
              : {'detail': 'Refused by the server'},
          delay: patchDelay,
        ),
        data: Matchers.any,
      );
    repo = GroupsRepository(dio);
    // The list is what the form is opened from, and what answers the gate.
    await tester.runAsync(repo.list);
  }

  Future<void> pump(
    WidgetTester tester, {
    GroupSummary? existing,
    double textScale = 1,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        retry: neverRetry,
        overrides: [
          groupsRepositoryProvider.overrideWithValue(repo),
          currentUserProvider.overrideWith(() => _Admin(() => identityReads++)),
          fakeServerProfileOverride(authMode: AuthMode.jwt),
          usersListOverride(const []),
        ],
        child: plApp(
          GroupFormScreen(existing: existing),
          builder: textScaled(textScale),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  GroupSummary students({bool limited = false}) =>
      GroupSummary.fromJson(_row(3, 'Students', limited: limited));

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> openRules(WidgetTester tester) =>
      tap(tester, byLogId('group_form.filaments'));

  Future<void> type(WidgetTester tester, String text) async {
    final field = find.descendant(
      of: byLogId('group_filaments.value'),
      matching: find.byType(EditableText),
    );
    await tester.ensureVisible(field);
    await tester.pumpAndSettle();
    await tester.enterText(field, text);
    await tester.pumpAndSettle();
  }

  /// The save action of whichever of the two screens is on top.
  Future<void> save(WidgetTester tester) => tap(
    tester,
    find.byType(GroupFilamentAccessScreen).evaluate().isEmpty
        ? byLogId('group_form.save')
        : byLogId('group_filaments.save'),
  );

  List<SentWrite> writes() => writesOf(sent.requests);

  testWidgets('a value typed and never added is saved with the group', (
    tester,
  ) async {
    await server(tester);
    await pump(tester, existing: students());
    expect(find.text(pl.groupFilamentsSummaryOpen), findsOneWidget);

    await openRules(tester);
    await tap(tester, find.text(pl.groupFilamentsLimit));
    await tap(tester, find.text(pl.groupFilamentsAllowMode));
    expect(find.text(pl.groupFilamentsEmptyAllow), findsOneWidget);
    await type(tester, ' petg ');
    await save(tester);

    expectSentAsRecorded('group_filaments_update', writes());
    expect(find.byType(GroupFilamentAccessScreen), findsNothing);
    expect(find.text(pl.groupFilamentsSummaryAllow('PETG')), findsOneWidget);
  });

  testWidgets('a new group is created with the rules picked for it', (
    tester,
  ) async {
    await server(tester);
    await pump(tester);
    await tester.enterText(
      find.descendant(
        of: byLogId('group_form.name'),
        matching: find.byType(EditableText),
      ),
      'Students',
    );

    await openRules(tester);
    await tap(tester, find.text(pl.groupFilamentsLimit));
    await type(tester, 'abs');
    await tap(tester, find.text(pl.groupFilamentsAddRule));
    await type(tester, 'tpu');
    await tap(tester, find.text(pl.groupFilamentsAddRule));
    await tap(tester, find.byTooltip(pl.groupFilamentsRemoveRule('TPU')));
    expect(find.text(pl.groupFilamentsDone), findsOneWidget);
    await save(tester);

    // Nothing is written until the group itself is saved.
    expect(writes(), isEmpty);
    expect(find.text(pl.groupFilamentsSummaryBlock('ABS')), findsOneWidget);
    await save(tester);
    expectSentAsRecorded('group_filaments_create', writes());
  });

  testWidgets('leaving without saving changes nothing', (tester) async {
    await server(tester);
    await pump(tester, existing: students(limited: true));

    await openRules(tester);
    await tap(tester, find.text(pl.groupFilamentsLimit));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(writes(), isEmpty);
    expect(find.text(pl.groupFilamentsSummaryBlock('ABS')), findsOneWidget);
  });

  testWidgets('switching the limit off forgets what was only typed', (
    tester,
  ) async {
    await server(tester);
    await pump(tester, existing: students(limited: true));

    await openRules(tester);
    await type(tester, 'pla');
    // Off and on again: the value went with the input that held it.
    await tap(tester, find.text(pl.groupFilamentsLimit));
    await tap(tester, find.text(pl.groupFilamentsLimit));
    await save(tester);

    expect((writes().single.body as Map)['filament_rules'], [
      {'match': 'material', 'value': 'ABS'},
    ]);
  });

  testWidgets('a refused save stays on the screen and can be tried again', (
    tester,
  ) async {
    await server(tester, patchStatus: 400);
    await pump(tester, existing: students(limited: true));

    await openRules(tester);
    await save(tester);

    expect(find.byType(GroupFilamentAccessScreen), findsOneWidget);
    expect(find.textContaining('Refused by the server'), findsOneWidget);
    // Nothing changed, so who we are is not asked again.
    expect(identityReads, 0);
    // Unlocked: a second try reaches the server.
    await save(tester);
    expect(writes(), hasLength(2));
  });

  testWidgets('Back waits for the write, so the form gets what was saved', (
    tester,
  ) async {
    await server(tester, patchDelay: const Duration(seconds: 1));
    await pump(tester, existing: students());
    await openRules(tester);
    await tap(tester, find.text(pl.groupFilamentsLimit));
    await tester.tap(byLogId('group_filaments.save'));
    await tester.pump();

    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(GroupFilamentAccessScreen), findsOneWidget);

    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.byType(GroupFilamentAccessScreen), findsNothing);
    expect(find.text(pl.groupFilamentsSummaryAllow('PETG')), findsOneWidget);
    expect(identityReads, 1);
  });

  testWidgets('a double tap writes once', (tester) async {
    await server(tester);
    await pump(tester, existing: students(limited: true));
    await openRules(tester);

    final button = byLogId('group_filaments.save');
    await tester.tap(button);
    await tester.tap(button, warnIfMissed: false);
    await tester.pumpAndSettle();

    expect(writes(), hasLength(1));
  });

  testWidgets('administrators are told why there is nothing to set', (
    tester,
  ) async {
    await server(tester);
    await pump(
      tester,
      existing: GroupSummary.fromJson(_row(1, 'Administrators', system: true)),
    );

    expect(find.text(pl.groupFilamentsAdmins), findsOneWidget);
    await openRules(tester);
    expect(find.byType(GroupFilamentAccessScreen), findsNothing);
  });

  testWidgets('a server without the setting offers none and gets no keys', (
    tester,
  ) async {
    await server(tester, rules: false);
    await pump(tester);
    expect(byLogId('group_form.filaments'), findsNothing);

    await tester.enterText(
      find.descendant(
        of: byLogId('group_form.name'),
        matching: find.byType(EditableText),
      ),
      'Students',
    );
    await save(tester);

    expect(
      (writes().single.body as Map).keys,
      isNot(contains('filament_rules')),
    );
    expect(
      (writes().single.body as Map).keys,
      isNot(contains('restrict_filaments')),
    );
  });

  for (final scale in const [1.0, 1.5, 2.0]) {
    testWidgets('the rules screen fits at $scale text', (tester) async {
      useLogicalWindow(tester, const Size(320, 640));
      await server(tester);
      await pump(tester, existing: students(limited: true), textScale: scale);
      await openRules(tester);
      await type(tester, 'PAHT-CF with a very long preset name');
      await tap(tester, find.text(pl.groupFilamentsAddRule));
      await tester.scrollUntilVisible(
        find.text(pl.groupFilamentsHint),
        200,
        scrollable: find.byType(Scrollable).first,
      );

      expect(tester.takeException(), isNull);
    });
  }

  test('a rule is stored once, a material upper-cased, nothing blank', () {
    var rules = withFilamentRule(const [], 'material', ' petg ');
    expect(rules.single.value, 'PETG');
    expect(withFilamentRule(rules, 'material', 'Petg'), same(rules));
    expect(withFilamentRule(rules, 'material', '   '), same(rules));
    rules = withFilamentRule(rules, 'filament_id', 'PETG');
    expect(rules, hasLength(2));
    expect(withFilamentRule(rules, 'filament_id', 'Gfg03').last.value, 'Gfg03');
  });
}
