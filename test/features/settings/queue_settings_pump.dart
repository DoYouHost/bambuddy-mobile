import 'package:bambuddy_mobile/core/api/endpoints.dart';
import 'package:bambuddy_mobile/core/models/current_user.dart';
import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/data/server_settings_repository.dart';
import 'package:bambuddy_mobile/features/settings/queue_settings_screen.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers.dart';

/// The switch belonging to the row titled [title].
Switch switchFor(WidgetTester tester, String title) => tester.widget<Switch>(
  find.descendant(
    of: find.ancestor(of: find.text(title), matching: find.byType(Row)),
    matching: find.byType(Switch),
  ),
);

/// The queue settings screen over the real repository and a mock server that
/// answers [served], so that the requests are the app's own. [routes] adds the
/// writes a test expects.
Future<RequestLog> pumpQueueSettings(
  WidgetTester tester,
  Map<String, dynamic> served, {
  AuthMode authMode = AuthMode.none,
  double textScale = 1,
  void Function(DioAdapter server)? routes,
  Widget screen = const QueueSettingsScreen(),
  CurrentUser? user,
}) async {
  usePhoneWindow(tester, dp: 2400);
  final dio = testDio();
  final server = mockServer(dio)
    ..onGet(Endpoints.appSettings, (s) => s.reply(200, served));
  routes?.call(server);
  final log = captureRequests(dio);
  await pumpPhone(
    tester,
    screen,
    builder: textScaled(textScale),
    overrides: [
      fakeServerProfileOverride(authMode: authMode),
      currentUserOverride(user),
      serverSettingsRepositoryProvider.overrideWithValue(
        ServerSettingsRepository(dio),
      ),
    ],
  );
  await tester.pumpAndSettle();
  return log;
}
