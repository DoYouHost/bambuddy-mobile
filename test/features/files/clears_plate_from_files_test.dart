import 'package:bambuddy_mobile/core/api/api_client.dart';
import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/core/settings/settings_repository.dart';
import 'package:bambuddy_mobile/features/files/file_manager_screen.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers.dart';
import '../queue/queue_form_harness.dart';

/// A user who goes from Files straight to the print form, on a server whose
/// version cannot be read and whose queue was never opened: the file listing is
/// the only thing that has said whether a job can clear its own plate (#3576).
/// The repositories, the gate and "change server" are the app's own; only the
/// two servers are scripted.
const _newer = ServerProfile(
  baseUrl: fakeServerBaseUrl,
  authMode: AuthMode.none,
);
const _older = ServerProfile(
  baseUrl: 'http://old.local:8000',
  authMode: AuthMode.none,
);

void main() {
  setUp(setUpQueueForm);

  late List<RequestOptions> writes;

  Dio serverDio(ServerProfile server) {
    final hasFeature = server.baseUrl == _newer.baseUrl;
    final dio = Dio(BaseOptions(baseUrl: server.baseUrl));
    dio.httpClientAdapter = ScriptedAdapter((o) {
      if (o.method != 'GET') {
        writes.add(o);
        return jsonReply(null);
      }
      return switch (o.path) {
        '/api/v1/library/files' => jsonReply([
          {
            'id': hasFeature ? 5 : 6,
            'filename': hasFeature ? 'new.gcode.3mf' : 'old.gcode.3mf',
            'file_type': 'gcode',
            'file_size': 1024,
            'print_count': 0,
            'sliced_for_model': 'X2D',
            if (hasFeature) 'clears_plate': false,
          },
        ]),
        '/api/v1/library/folders' ||
        '/api/v1/library/tags' => jsonReply(const <Object>[]),
        _ => jsonReply(const <String, Object>{}),
      };
    });
    return dio;
  }

  Future<ProviderContainer> openFiles(WidgetTester tester) async {
    writes = [];
    // The form's list builds only what fits, and the switch is near its end.
    usePhoneWindow(tester, dp: 3000);
    await SettingsRepository(queueFormPrefs).saveProfile(_newer);
    await pumpPhone(
      tester,
      const FileManagerScreen(),
      overrides: [
        credentialsStoreProvider.overrideWithValue(InMemoryCredentialsStore()),
        apiClientProvider.overrideWith((ref) {
          final profile = ref.watch(serverProfileProvider)!;
          return ApiClient(
            profile: profile,
            credentials: InMemoryCredentialsStore(),
            dio: serverDio(profile),
          );
        }),
        for (final o in queueFormOverrides())
          if (o.origin != queueRepositoryProvider) o,
      ],
    );
    await tester.pumpAndSettle();
    return ProviderScope.containerOf(
      tester.element(find.byType(FileManagerScreen)),
    );
  }

  Future<void> openPrintForm(WidgetTester tester, String filename) async {
    await tester.tap(find.textContaining(filename));
    await tester.pumpAndSettle();
    await tester.tap(byLogId('file_actions.print'));
    await tester.pumpAndSettle();
  }

  testWidgets('the switch is on the form, and a ticked one is sent', (
    tester,
  ) async {
    await openFiles(tester);
    await openPrintForm(tester, 'new');

    await tester.tap(byLogId('queue_edit.clears_plate'));
    await tester.pumpAndSettle();
    await openQueueFormPrinterSelect(tester);
    await tester.tap(
      find.descendant(
        of: byLogId('queue_edit.printer'),
        matching: find.text(printerX2D.name),
      ),
    );
    await tester.pumpAndSettle();
    await submitQueueForm(tester);

    final job = writes.singleWhere((r) => r.path == '/api/v1/queue/');
    expect((job.data as Map)['clears_plate'], isTrue);
  });

  testWidgets('after changing to an older server the switch is gone', (
    tester,
  ) async {
    final container = await openFiles(tester);
    await openPrintForm(tester, 'new');
    expect(byLogId('queue_edit.clears_plate'), findsOneWidget);
    // The system back button.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    await container.read(serverProfileProvider.notifier).save(_older);
    await tester.pumpAndSettle();
    await openPrintForm(tester, 'old');

    expect(byLogId('queue_edit.clears_plate'), findsNothing);
    // Its neighbour is there, so the form is open and the absence means something.
    expect(byLogId('queue_edit.power_off'), findsOneWidget);
  });
}
