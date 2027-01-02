import 'dart:async';

import 'package:bambuddy_mobile/core/demo/demo_backend.dart';
import 'package:bambuddy_mobile/core/models/current_user.dart';
import 'package:bambuddy_mobile/core/models/library_file.dart';
import 'package:bambuddy_mobile/core/models/library_tag.dart';
import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/core/models/queue_item.dart';
import 'package:bambuddy_mobile/core/models/trash_file.dart';
import 'package:bambuddy_mobile/core/settings/appearance_prefs.dart';
import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/data/pipelines_repository.dart';
import 'package:bambuddy_mobile/features/admin/api_key_form_screen.dart';
import 'package:bambuddy_mobile/features/admin/group_detail_screen.dart';
import 'package:bambuddy_mobile/features/admin/group_form_screen.dart';
import 'package:bambuddy_mobile/features/admin/user_form_screen.dart';
import 'package:bambuddy_mobile/features/admin/users_screen.dart';
import 'package:bambuddy_mobile/features/archive/archive_merge_sheet.dart';
import 'package:bambuddy_mobile/features/archive/outcome_sheet.dart';
import 'package:bambuddy_mobile/features/controller/controller_file_dialog.dart';
import 'package:bambuddy_mobile/features/controller/controller_print.dart';
import 'package:bambuddy_mobile/features/dashboard/add_printer_screen.dart';
import 'package:bambuddy_mobile/features/dashboard/controls_providers.dart';
import 'package:bambuddy_mobile/features/dashboard/print_lifecycle.dart';
import 'package:bambuddy_mobile/features/files/file_manager_providers.dart';
import 'package:bambuddy_mobile/features/files/file_manager_screen.dart';
import 'package:bambuddy_mobile/features/files/tag_sheets.dart';
import 'package:bambuddy_mobile/features/files/trash_screen.dart';
import 'package:bambuddy_mobile/features/finance/finance_forms.dart';
import 'package:bambuddy_mobile/features/finance/finance_screen.dart';
import 'package:bambuddy_mobile/features/inventory/inventory_screen.dart';
import 'package:bambuddy_mobile/features/locations/printer_location_form.dart';
import 'package:bambuddy_mobile/features/maintenance/maintenance_settings.dart';
import 'package:bambuddy_mobile/features/orders/order_edit_screen.dart';
import 'package:bambuddy_mobile/features/orders/orders_group_sheet.dart';
import 'package:bambuddy_mobile/features/pipelines/pipeline_edit_screen.dart';
import 'package:bambuddy_mobile/features/pipelines/pipeline_run_screen.dart';
import 'package:bambuddy_mobile/features/pipelines/pipelines_providers.dart';
import 'package:bambuddy_mobile/features/print_log/print_log_screen.dart';
import 'package:bambuddy_mobile/features/projects/project_detail_screen.dart';
import 'package:bambuddy_mobile/features/queue/queue_bulk_edit_screen.dart';
import 'package:bambuddy_mobile/features/queue/queue_edit_screen.dart';
import 'package:bambuddy_mobile/features/settings/server_screen.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:dio/dio.dart';
import 'package:flutter/scheduler.dart' show timeDilation;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../a11y/a11y_harness.dart';
import '../../helpers.dart';
import '../../helpers/server_page_rig.dart';
import '../../helpers/two_addresses.dart';

/// A window that sends a write and closes itself on the answer.
class _Window {
  const _Window(
    this.name, {
    this.open,
    this.host,
    this.fill,
    required this.save,
    this.under,
    this.overrides = const [],
    this.answer,
    this.savesQuietly = false,
    this.ownRefusalText = false,
  });

  final String name;

  /// Opens it from a plain button; null when [fill] reaches it from [host].
  final FutureOr<void> Function(BuildContext context)? open;

  /// The app screen under it, where only that screen can open it.
  final Widget? host;

  final Future<void> Function(WidgetTester tester)? fill;

  /// What is tapped to send, a confirmation included. The first one names the
  /// window: it is what has to be gone at the end.
  final List<String> save;

  /// A control of the sheet directly under it, where that is not the host.
  final String? under;

  final List<Override> overrides;

  /// What the server answers, where the demo has no such route.
  final Object? answer;

  /// Its closing is the only confirmation, dismissed or not.
  final bool savesQuietly;

  /// It words a refusal itself instead of quoting the server.
  final bool ownRefusalText;
}

const _hostKey = Key('host');

Finder _field(String id) =>
    find.descendant(of: byLogId(id), matching: find.byType(EditableText));

Future<void> _type(WidgetTester tester, String id, String text) async {
  await tester.enterText(_field(id).first, text);
  await a11ySettle(tester, const Duration(milliseconds: 300));
}

Future<void> _tapAll(WidgetTester tester, List<String> ids) async {
  for (final id in ids) {
    await a11yTap(tester, byLogId(id));
  }
}

Future<void> _pick(WidgetTester tester, String id, String option) async {
  await a11yTap(tester, byLogId(id));
  await tester.tap(find.text(option).last);
  await a11ySettle(tester, const Duration(milliseconds: 500));
}

void _push(BuildContext context, Widget page) => unawaited(
  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page)),
);

LibraryFile _crimper() => const LibraryFile(
  id: 6,
  filename: 'Crimper 24 mm.3mf',
  fileType: '3mf',
  fileSize: 1000,
  printCount: 0,
);

Future<void> _adminFinance(WidgetTester tester) =>
    a11yTap(tester, find.text(pl.financeAdminView));

final _asAdmin = [
  currentUserOverride(
    const CurrentUser(
      id: 1,
      username: 'admin',
      isAdmin: true,
      permissions: {'users:read', 'groups:read'},
    ),
  ),
];

/// The demo's library has no tag catalogue.
final _withTags = [
  libraryTagsSupportedProvider.overrideWithValue(const AsyncData(true)),
  libraryTagsProvider.overrideWith(
    (ref) async => const [LibraryTag(id: 1, name: 'gift')],
  ),
];

final _windows = <_Window>[
  _Window(
    'API key form',
    open: openApiKeyCreate,
    fill: (t) => _type(t, 'api_key_form.name', 'Shelf display'),
    save: ['api_key_form.save'],
  ),
  _Window(
    'group form',
    open: openGroupCreate,
    fill: (t) => _type(t, 'group_form.name', 'Night shift'),
    save: ['group_form.save'],
  ),
  _Window(
    'user form',
    open: openUserCreate,
    fill: (t) async {
      await _type(t, 'user_form.username', 'nightshift');
      await _type(t, 'user_form.password', 'Abcdef12!');
      await _type(t, 'user_form.confirm_password', 'Abcdef12!');
    },
    save: ['user_form.save'],
    answer: const {'id': 9, 'username': 'nightshift', 'role': 'user'},
  ),
  _Window(
    'user details, delete',
    host: const UsersScreen(),
    fill: (t) => a11yTap(t, find.text('leo')),
    save: ['user_detail.delete', 'user_delete.confirm'],
    overrides: _asAdmin,
  ),
  _Window(
    'group details, delete',
    open: (context) async {
      final groups = await ProviderScope.containerOf(
        context,
      ).read(groupsRepositoryProvider).list();
      if (!context.mounted) return;
      final own = groups.firstWhere((g) => !g.isSystem);
      _push(context, GroupDetailScreen(groupId: own.id));
    },
    fill: (t) => a11yTap(t, find.byIcon(Icons.more_vert)),
    save: ['group_detail.delete', 'group_delete.confirm'],
    overrides: _asAdmin,
  ),
  _Window(
    'archive merge',
    open: showArchiveMergeSheet,
    save: ['archive.merge.confirm', 'archive.merge.confirm_dialog.confirm'],
  ),
  _Window(
    'print outcome',
    open: (context) => showOutcomeSheet(context, 41),
    save: ['outcome.good'],
  ),
  _Window(
    'controller file dialog, delete',
    open: (context) => unawaited(
      showControllerFileDialog(context, printerId: 1, file: _crimper()),
    ),
    save: [
      'controller.files.dialog.delete',
      'controller.files.delete_confirm.confirm',
    ],
  ),
  _Window(
    'controller print',
    open: (context) => unawaited(
      openControllerPrint(
        context,
        printer: const Printer(id: 1, name: 'X1C Workshop'),
        draft: QueueItem.draft(libraryFileId: 6, name: 'Crimper 24 mm'),
      ),
    ),
    save: ['controller.print.submit'],
  ),
  _Window(
    'printer form',
    open: (context) => _push(context, const AddPrinterScreen()),
    fill: (t) async {
      for (final (i, text) in [
        'Bench X1',
        '192.168.4.30',
        '01P00A111111111',
        '12345678',
      ].indexed) {
        await t.enterText(find.byType(TextFormField).at(i), text);
      }
    },
    save: ['add_printer.submit'],
    ownRefusalText: true,
  ),
  _Window(
    'printer form, edit',
    open: (context) async {
      final printers = await ProviderScope.containerOf(
        context,
      ).read(printersRepositoryProvider).fetchPrinters();
      if (!context.mounted) return;
      _push(context, AddPrinterScreen(printer: printers.first));
    },
    fill: (t) => t.enterText(find.byType(TextFormField).first, 'Bench X1'),
    save: ['add_printer.submit'],
  ),
  _Window(
    'file tags',
    open: (context) => unawaited(showFileTagsSheet(context, _crimper())),
    fill: (t) => a11yTap(t, byLogId('file_tags.tag')),
    save: ['file_tags.save'],
    overrides: _withTags,
    savesQuietly: true,
  ),
  _Window(
    'bulk tags',
    open: (context) => unawaited(showBulkTagsSheet(context, [6, 7])),
    fill: (t) => a11yTap(t, byLogId('bulk_tags.tag')),
    save: ['bulk_tags.add'],
    overrides: _withTags,
  ),
  _Window(
    'cost center form',
    open: openCostCenterForm,
    fill: (t) => _type(t, 'finance_form.name', 'Garage'),
    save: ['finance_form.save_center'],
  ),
  _Window(
    'transaction form',
    host: const FinanceScreen(),
    fill: (t) async {
      await _adminFinance(t);
      await a11yTap(t, byLogId('finance.transaction_menu'));
      await a11yTap(t, byLogId('finance.transaction_menu.edit'));
      await _type(t, 'finance_form.description', 'Corrected');
    },
    save: ['finance_form.save_transaction'],
  ),
  _Window(
    'wallet adjustment',
    open: openWalletAdjust,
    fill: (t) async {
      await _pick(t, 'finance_form.user', 'anna');
      await _type(t, 'finance_form.amount', '5');
      await _type(t, 'finance_form.description', 'Deposit');
    },
    save: ['finance_form.save_adjust'],
  ),
  _Window(
    'manual print charge',
    open: openManualPrint,
    fill: (t) async {
      await _pick(t, 'finance_form.user', 'anna');
      await _pick(t, 'finance_form.center', 'Workshop');
      await _type(t, 'finance_form.amount', '5');
      await _type(t, 'finance_form.description', 'Bracket');
    },
    save: ['finance_form.save_manual'],
  ),
  _Window(
    'location form',
    open: (context) => unawaited(openPrinterLocationForm(context)),
    fill: (t) => _type(t, 'location_form.name', 'Attic'),
    save: ['location_form.save'],
  ),
  _Window(
    'maintenance type form',
    open: openTypeForm,
    fill: (t) async {
      await _type(t, 'maintenance_type_form.name', 'Grease the rods');
      await _type(t, 'maintenance_type_form.interval', '50');
    },
    save: ['maintenance_type_form.save'],
  ),
  _Window(
    'order form',
    open: (context) => _push(context, const OrderEditScreen(batchId: 2)),
    fill: (t) => _type(t, 'order_edit.name', 'Rack, second run'),
    save: ['order_edit.save'],
  ),
  _Window(
    'order group sheet',
    open: showGroupSheet,
    fill: (t) async {
      await _type(t, 'orders_group.name', 'Rack parts');
      await a11yTap(t, byLogId('orders_group.item').at(0));
      await a11yTap(t, byLogId('orders_group.item').at(1));
    },
    save: ['orders_group.confirm'],
  ),
  _Window(
    'pipeline form',
    open: (context) async {
      final pipelines = await ProviderScope.containerOf(
        context,
      ).read(pipelinesProvider.future);
      if (!context.mounted) return;
      _push(context, PipelineEditScreen(pipeline: pipelines.first));
    },
    fill: (t) => _type(t, 'pipeline_edit.name', 'Gridfinity PETG 2'),
    save: ['pipeline_edit.save'],
  ),
  _Window(
    'pipeline run',
    open: (context) => unawaited(
      showPipelineRunScreen(
        context,
        source: const PipelineSource.libraryFile(6),
        sourceName: 'Crimper 24 mm.3mf',
      ),
    ),
    fill: (t) async {
      await a11yTap(t, byLogId('pipeline_run.pick'));
      await a11yTap(t, find.text('Gridfinity PETG'));
    },
    save: ['pipeline_run.start'],
  ),
  _Window(
    'print log classification',
    host: const PrintLogScreen(),
    fill: (t) async {
      await a11yTap(t, find.text('Bag dispenser'));
      await a11yTap(t, byLogId('print_log.classify.reason'));
      await a11yTap(t, byLogId('print_log.classify.reason.option').last);
    },
    save: ['print_log.classify.save'],
    savesQuietly: true,
    ownRefusalText: true,
  ),
  _Window(
    'print log, delete run',
    host: const PrintLogScreen(),
    fill: (t) => a11yTap(t, find.text('Bag dispenser')),
    save: ['print_log.classify.delete', 'print_log.delete.confirm'],
    savesQuietly: true,
    ownRefusalText: true,
  ),
  _Window(
    'project details, delete',
    open: (context) => _push(context, const ProjectDetailScreen(projectId: 1)),
    save: ['project.overflow_menu', 'project.delete', 'project_delete.confirm'],
  ),
  _Window(
    'project label',
    host: const ProjectDetailScreen(projectId: 1),
    fill: (t) => _tapAll(t, ['project.overflow_menu', 'project.print_label']),
    save: ['project_label.print'],
  ),
  _Window(
    'queue bulk edit',
    open: (context) => unawaited(openQueueBulkEdit(context, [101, 102])),
    fill: (t) => a11yTap(
      t,
      find.descendant(
        of: byLogId('queue_bulk.timelapse'),
        matching: find.text(pl.commonOn),
      ),
    ),
    save: ['queue_bulk.apply'],
  ),
  _Window(
    'queue job edit',
    open: (context) async {
      final queue = await ProviderScope.containerOf(
        context,
      ).read(queueRepositoryProvider).fetchActive();
      if (!context.mounted) return;
      unawaited(
        openQueueEdit(context, queue.firstWhere((i) => i.status == 'pending')),
      );
    },
    save: ['queue_edit.save'],
  ),
  _Window(
    'queue job create',
    open: (context) => unawaited(
      openQueueCreate(
        context,
        draft: QueueItem.draft(
          libraryFileId: 6,
          name: 'Crimper 24 mm',
          printerId: 1,
        ),
      ),
    ),
    save: ['queue_create.save'],
  ),
  _Window(
    'spool bulk edit',
    host: const InventoryScreen(),
    fill: (t) async {
      await a11yLongPress(t, find.text('Bambu Lab TPU 95A'));
      await a11yTap(t, byLogId('inventory.bulk_menu'));
      await a11yTap(t, find.text(pl.inventoryBulkEdit));
      await _type(t, 'bulk_edit.note', 'Moved to the shelf');
    },
    save: ['bulk_edit.apply', 'bulk_edit.apply.confirm'],
  ),
  _Window(
    'spool assignment',
    host: const InventoryScreen(),
    fill: (t) async {
      await a11yTap(t, find.text('Bambu Lab TPU 95A'));
      await a11yTap(t, byLogId('spool_actions.assign'));
    },
    save: ['spool_assign.save'],
  ),
  _Window(
    'supplier form',
    host: const InventoryScreen(),
    fill: (t) async {
      await a11yTap(t, byLogId('inventory.suppliers'));
      await a11yTap(t, byLogId('suppliers.add'));
      await _type(t, 'supplier_form.name', 'Corner shop');
    },
    save: ['supplier_form.save'],
    under: 'suppliers.add',
  ),
  _Window(
    'label sheet, delete',
    host: const InventoryScreen(),
    fill: (t) => _tapAll(t, [
      'inventory.print_labels_all',
      'labels.print',
      'labels.edit_template',
    ]),
    save: ['label_sheet.delete', 'label_sheet.delete_confirm.confirm'],
    under: 'labels.edit_template',
  ),
  // Not windows that close themselves, but writes that used to end unsaid once
  // their screen was left.
  _Window(
    'trash, restore',
    open: (context) => _push(context, const TrashScreen()),
    save: ['trash.restore'],
    overrides: [
      libraryTrashProvider.overrideWith(
        (ref) async => const [
          TrashFile(id: 2, filename: 'Crimper 24 mm.3mf', fileSize: 634212),
        ],
      ),
    ],
    answer: const <String, dynamic>{},
  ),
  _Window(
    'file manager, new folder',
    open: (context) => _push(context, const FileManagerScreen()),
    fill: (t) async {
      await a11yTap(t, byLogId('files.create'));
      await a11yTap(t, byLogId('files.new_folder'));
      await t.enterText(find.byType(EditableText).last, 'Spare parts');
      await a11ySettle(t, const Duration(milliseconds: 300));
    },
    save: ['name_prompt.save'],
    savesQuietly: true,
  ),
  _Window(
    'print, pause',
    open: (context) => _push(
      context,
      Scaffold(
        body: Consumer(
          builder: (context, ref, _) => TextButton(
            onPressed: () =>
                runPrintAction(context, ref, 1, ControlAction.pause),
            child: const Text('pause'),
          ).tagged('test.pause'),
        ),
      ),
    ),
    save: ['test.pause'],
    savesQuietly: true,
  ),
];

/// Holds the writes sent once it is armed, to be answered by hand.
class _HeldWrites extends Interceptor {
  bool armed = false;
  final held = <(RequestOptions, RequestInterceptorHandler)>[];

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    // A printer edit is checked first; leaving during that check saves nothing.
    final check = options.path.endsWith('/diagnostic');
    if (armed && options.method != 'GET' && !check) {
      held.add((options, handler));
    } else {
      handler.next(options);
    }
  }

  void answer({required bool refused, Object? data}) {
    armed = false;
    for (final (options, handler) in held) {
      if (refused) {
        handler.reject(
          DioException.badResponse(
            statusCode: 403,
            requestOptions: options,
            response: Response(
              requestOptions: options,
              statusCode: 403,
              data: {'detail': 'Not allowed'},
            ),
          ),
          true,
        );
      } else if (data != null) {
        handler.resolve(
          Response(requestOptions: options, statusCode: 200, data: data),
          true,
        );
      } else {
        handler.next(options);
      }
    }
  }
}

/// Opens [window], sends its write, and returns with that write unanswered.
Future<_HeldWrites> _send(WidgetTester tester, _Window window) async {
  DemoBackend.instance = DemoBackend.fresh();
  await a11yPump(
    tester,
    A11yLauncher(
      (context) => _push(
        context,
        KeyedSubtree(
          key: _hostKey,
          child:
              window.host ??
              A11yLauncher((context) => unawaited(_opened(window, context))),
        ),
      ),
    ),
    AccentSource.bambuddy,
    Brightness.light,
    overrides: [
      a11yDemoProfileOverride,
      ...a11yPlatformOverrides,
      ...window.overrides,
    ],
  );
  await a11yOpenLauncher(tester, settle: const Duration(seconds: 2));
  if (window.open != null) {
    await a11yOpenLauncher(tester, settle: const Duration(seconds: 2));
  }
  await window.fill?.call(tester);
  await a11ySettle(tester, const Duration(seconds: 1));

  final writes = _HeldWrites();
  ProviderScope.containerOf(
    tester.element(find.byKey(_hostKey, skipOffstage: false)),
  ).read(apiClientProvider).dio.interceptors.insert(0, writes);
  await _tapAll(tester, window.save.sublist(0, window.save.length - 1));
  writes.armed = true;
  await _tapAll(tester, [window.save.last]);
  expect(writes.held, isNotEmpty, reason: 'nothing was sent');
  return writes;
}

Future<void> _opened(_Window window, BuildContext context) async =>
    window.open!(context);

Future<void> _finish(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(milliseconds: 200));
}

void _expectUnderStays(_Window window) {
  expect(find.byKey(_hostKey), findsOneWidget);
  if (window.under case final under?) expect(byLogId(under), findsWidgets);
}

void main() {
  for (final window in _windows) {
    group(window.name, () {
      testWidgets('answered while it slides away: the screen under it stays', (
        tester,
      ) async {
        final writes = await _send(tester, window);
        // The slide outlasts every answer and the refreshes that follow it.
        timeDilation = 30;
        try {
          await tester.binding.handlePopRoute();
          await tester.pump(const Duration(milliseconds: 20));
          final leaving = find.byType(ModalBarrier, skipOffstage: false);
          expect(leaving, findsWidgets);
          writes.answer(refused: false, data: window.answer);
          await a11ySettle(tester, const Duration(seconds: 2));
        } finally {
          timeDilation = 1;
        }
        await a11ySettle(tester, const Duration(seconds: 2));

        expect(tester.takeException(), isNull);
        _expectUnderStays(window);
        expect(byLogId(window.save.first), findsNothing);
        await _finish(tester);
      });

      for (final refused in [false, true]) {
        testWidgets(
          'gone before the answer, ${refused ? 'refused' : 'saved'}: the '
          'screen under it stays',
          (tester) async {
            final writes = await _send(tester, window);
            await tester.binding.handlePopRoute();
            await a11ySettle(tester, const Duration(seconds: 1));
            writes.answer(refused: refused, data: window.answer);
            await a11ySettle(tester, const Duration(milliseconds: 1500));

            expect(tester.takeException(), isNull);
            _expectUnderStays(window);
            final quiet = !refused && window.savesQuietly;
            expect(
              find.byType(SnackBar),
              quiet ? findsNothing : findsOneWidget,
            );
            if (!quiet) {
              expect(
                find.textContaining('Not allowed'),
                refused && !window.ownRefusalText
                    ? findsOneWidget
                    : findsNothing,
              );
            }
            await _finish(tester);
          },
        );
      }
    });
  }

  // These write to the phone, not to the server: the store is what is held.
  for (final (name, ids) in [
    ('server address', ['server.address_default', 'server.address_save']),
    (
      'server address, remove',
      ['server.address_local', 'server.address_remove'],
    ),
  ]) {
    testWidgets('$name: dragged away mid-write, the page under it stays', (
      tester,
    ) async {
      final rig = ServerPageRig();
      final store = _HeldNetworks();
      await rig.pump(
        tester,
        localUrl: pageLocalUrl,
        home: ['Home'],
        extra: [homeNetworksStoreProvider.overrideWithValue(store)],
      );
      await rig.tap(tester, ids.first);
      await tester.tap(byLogId(ids.last));
      await tester.pump(const Duration(milliseconds: 100));
      expect(store.gate.isCompleted, isFalse);

      // Back waits for the write; a drag does not.
      await tester.binding.handlePopRoute();
      await tester.pump(const Duration(milliseconds: 500));
      expect(byLogId(ids.last), findsOneWidget);
      await tester.fling(
        find.text(
          ids.last.endsWith('remove')
              ? serverPl.serverLocalTitle
              : serverPl.serverDefaultTitle,
        ),
        const Offset(0, 600),
        2000,
      );
      await tester.pump();
      store.gate.complete();
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(byLogId(ids.last), findsNothing);
      expect(find.byType(ServerScreen), findsOneWidget);
      expect(
        rig.profile!.localUrl,
        ids.last.endsWith('remove') ? isNull : pageLocalUrl,
      );
    });
  }

  testWidgets('server removal: left before it is done, the screen under it '
      'stays', (tester) async {
    final rig = ServerPageRig();
    final store = _HeldNetworks();
    await rig.pump(
      tester,
      others: const [
        ServerProfile(
          id: 'two',
          baseUrl: 'https://two.example.com',
          authMode: AuthMode.none,
        ),
      ],
      page: 'two',
      extra: [homeNetworksStoreProvider.overrideWithValue(store)],
    );
    await rig.tap(tester, 'server.sign_out_remove');
    await rig.tap(tester, 'server.remove_confirm.confirm');
    await tester.binding.handlePopRoute();
    // Still sliding away.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    store.gate.complete();
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(ServerScreen), findsNothing);
    expect(find.text('UNDER'), findsOneWidget);
    expect(rig.container.read(serversProvider).map((s) => s.id), ['srv']);
  });
}

class _HeldNetworks extends FakeHomeNetworks {
  final gate = Completer<void>();

  @override
  Future<void> write(String serverId, List<String> ssids) async {
    await gate.future;
    await super.write(serverId, ssids);
  }
}
