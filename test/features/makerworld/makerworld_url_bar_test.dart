import 'package:bambuddy_mobile/core/models/makerworld.dart';
import 'package:bambuddy_mobile/features/model_sources/model_sources_screen.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers.dart';

void main() {
  testWidgets('the resolve button is exactly as tall as the URL field', (
    tester,
  ) async {
    // It used to be forced to a constant 56, eight pixels taller than the
    // field next to it — and a constant would drift again the moment the
    // system font size changed the field's height.
    await pumpPhone(
      tester,
      const ModelSourcesScreen(),
      overrides: [
        makerworldStatusProvider.overrideWith(
          (ref) async =>
              const MakerWorldStatus(hasCloudToken: true, canDownload: true),
        ),
      ],
    );
    await tester.pumpAndSettle();

    final field = tester.getSize(find.byType(TextField));
    final button = tester.getSize(
      find.descendant(
        of: byLogId('makerworld.resolve'),
        matching: find.bySubtype<ButtonStyleButton>(),
      ),
    );

    expect(button.height, field.height);
  });
}
