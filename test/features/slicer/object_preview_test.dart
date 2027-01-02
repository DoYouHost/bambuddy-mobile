import 'package:bambuddy_mobile/core/demo/demo_model.dart';
import 'package:bambuddy_mobile/core/slicer/object_transform.dart';
import 'package:bambuddy_mobile/features/slicer/object_editor_screen.dart';
import 'package:bambuddy_mobile/features/slicer/object_preview.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers.dart';

void main() {
  group('parsePreviewEvent', () {
    test('reads what the page posts', () {
      final loaded =
          parsePreviewEvent(
                '{"type":"objects","objects":[{"index":0,"name":"Clip",'
                '"plate":2},{"index":1,"name":null,"plate":null},{"name":"x"}]}',
              )!
              as ObjectsLoaded;
      expect(loaded.objects, [
        (index: 0, name: 'Clip', plate: 2),
        (index: 1, name: null, plate: null),
      ]);
      expect(
        (parsePreviewEvent('{"type":"select","index":3}')! as ObjectTapped)
            .index,
        3,
      );
      final turn =
          parsePreviewEvent('{"type":"rotate","index":1,"x":1,"y":2.5,"z":-3}')!
              as ObjectRotated;
      expect((turn.x, turn.y, turn.z), (1.0, 2.5, -3.0));
      final move =
          parsePreviewEvent('{"type":"move","index":1,"x":4,"y":-5}')!
              as ObjectMoved;
      expect((move.x, move.y), (4.0, -5.0));
      expect(
        (parsePreviewEvent('{"type":"error","reason":"http","status":404}')!
                as PreviewFailed)
            .status,
        404,
      );
    });

    test('ignores what is not in the protocol', () {
      for (final odd in [
        '',
        'ready',
        '[]',
        '{}',
        '{"type":"loading"}',
        '{"type":"select"}',
        '{"type":"rotate","index":1,"x":"1","y":2,"z":3}',
        '{"type":"move","index":1,"x":4}',
        '{"type":"objects","objects":1}',
      ]) {
        expect(parsePreviewEvent(odd), isNull, reason: odd);
      }
    });
  });

  test('the page is told turns and moves under each object', () {
    final json = previewStateJson((
      plate: null,
      selected: 1,
      moving: true,
      lockRotate: false,
      lockMove: true,
      edits: const {1: ObjectTransform(z: 90, moveX: 3)},
    ));

    expect(json['mode'], 'move');
    expect(json['rotations'], {
      '1': {'x': 0.0, 'y': 0.0, 'z': 90.0},
    });
    expect(json['positions'], {
      '1': {'x': 3.0, 'y': 0.0},
    });
  });

  testWidgets('a preview with no server says so, after its first build', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [noServerProfileOverride],
        child: plApp(
          ObjectEditorScreen(
            source: (path: '/x', isStl: true, colours: const []),
            plate: null,
            edits: const {},
            onChanged: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text(pl.sliceModelError), findsOneWidget);
  });

  test('the demo model is a solid STL', () {
    final data = Uri.parse(demoModelUrl()).data!;
    final text = String.fromCharCodes(data.contentAsBytes());
    expect(text, startsWith('solid bar'));
    expect('facet normal'.allMatches(text), hasLength(12));
  });
}
