import 'package:bambuddy_mobile/features/common/picture_token.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers.dart';

void main() {
  late WidgetRef ref;
  late int mints;

  Future<void> pump(WidgetTester tester) async {
    mints = 0;
    await pumpPhone(
      tester,
      Consumer(
        builder: (_, r, _) {
          ref = r;
          r.watch(cameraTokenProvider);
          return const SizedBox();
        },
      ),
      overrides: [
        serverProfileProvider.overrideWith(
          () => SwitchableProfile.at('http://a.lan'),
        ),
        // The same on both servers, so only who minted it tells them apart.
        cameraTokenProvider.overrideWith((ref) async {
          ref.watch(cameraTokenServiceProvider);
          mints++;
          return 'tok';
        }),
      ],
    );
    await tester.pumpAndSettle();
  }

  testWidgets('a refused token is minted again', (tester) async {
    await pump(tester);
    expect(await remintCameraToken(ref, 'tok'), isTrue);
    await tester.pumpAndSettle();
    expect(mints, 2);
  });

  testWidgets('one replaced already is kept', (tester) async {
    await pump(tester);
    expect(await remintCameraToken(ref, 'old'), isFalse);
    await tester.pumpAndSettle();
    expect(mints, 1);
  });

  testWidgets('a refusal by the last server does not cost the next its token', (
    tester,
  ) async {
    await pump(tester);
    final asked = remintCameraToken(ref, 'tok');
    (ref.read(serverProfileProvider.notifier) as SwitchableProfile).moveTo(
      'http://b.lan',
    );
    expect(await asked, isFalse);
    await tester.pumpAndSettle();
    expect(mints, 2);
  });
}
