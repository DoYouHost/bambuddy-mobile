import 'package:bambuddy_mobile/features/controller/controller_controls.dart';
import 'package:bambuddy_mobile/features/controller/controller_print_parts.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers.dart';

const _long = 'Vererbungsstufenwahl';

Widget _segments(
  double scale,
  ValueChanged<String> onChanged, {
  String first = _long,
}) => plApp(
  Scaffold(
    body: SizedBox(
      width: 300,
      child: PrintSegments<String>(
        id: 'test.segments',
        selected: 'a',
        segments: [
          (value: 'a', label: first, icon: null),
          (value: 'b', label: 'Eins', icon: null),
          (value: 'c', label: 'Zwei', icon: null),
        ],
        onChanged: onChanged,
      ),
    ),
  ),
  builder: textScaled(scale),
);

Widget _section(double scale, {required bool wrap, double width = 300}) =>
    plApp(
      Scaffold(
        body: SizedBox(
          width: width,
          child: ControllerCard.single(
            title: 'Mapeamento de filamentos',
            wrapAtLargeText: wrap,
            trailing: TextButton(
              onPressed: () {},
              child: const Text('Zuruecksetzen'),
            ),
            shrink: true,
            child: const SizedBox(height: 10),
          ),
        ),
      ),
      builder: textScaled(scale),
    );

void main() {
  group('PrintSegments', () {
    testWidgets('keeps one row at the normal text size', (tester) async {
      await tester.pumpWidget(_segments(1, (_) {}, first: 'Null'));
      final tops = {
        for (final label in ['Null', 'Eins', 'Zwei'])
          tester.getTopLeft(find.text(label)).dy.round(),
      };
      expect(tops, hasLength(1));
    });

    for (final scale in testTextScales) {
      testWidgets('stacks the choices at text x$scale, whole and tappable', (
        tester,
      ) async {
        final picked = <String>[];
        await tester.pumpWidget(_segments(scale, picked.add));

        final rects = [
          for (final label in [_long, 'Eins', 'Zwei'])
            tester.getRect(
              find
                  .ancestor(
                    of: find.text(label),
                    matching: find.byType(Container),
                  )
                  .first,
            ),
        ];
        for (final (i, r) in rects.indexed) {
          expect(r.height, greaterThanOrEqualTo(48));
          expect(r.width, 300);
          if (i > 0) expect(r.top, greaterThanOrEqualTo(rects[i - 1].bottom));
        }
        final word = tester.renderObject<RenderParagraph>(
          find.descendant(
            of: find.text(_long),
            matching: find.byType(RichText),
          ),
        );
        expect(word.didExceedMaxLines, isFalse);

        await tester.tap(find.text('Zwei'));
        expect(picked, ['c']);
      });
    }
  });

  group('ControllerSection.wrapAtLargeText', () {
    testWidgets('puts the control under a two-line title at text x2.0', (
      tester,
    ) async {
      await tester.pumpWidget(_section(2, wrap: true));
      final title = tester.renderObject<RenderParagraph>(
        find.descendant(
          of: find.text('Mapeamento de filamentos'),
          matching: find.byType(RichText),
        ),
      );
      expect(title.didExceedMaxLines, isFalse);
      expect(
        tester.getTopLeft(find.text('Zuruecksetzen')).dy,
        greaterThanOrEqualTo(
          tester.getBottomLeft(find.text('Mapeamento de filamentos')).dy,
        ),
      );
    });

    testWidgets('leaves the control beside the title at the normal size', (
      tester,
    ) async {
      await tester.pumpWidget(_section(1, wrap: true));
      expect(
        tester.getCenter(find.text('Zuruecksetzen')).dy,
        closeTo(tester.getCenter(find.text('Mapeamento de filamentos')).dy, 1),
      );
    });

    testWidgets('is off by default: a header that did not ask keeps one line', (
      tester,
    ) async {
      await tester.pumpWidget(_section(2, wrap: false, width: 800));
      expect(
        tester.getCenter(find.text('Zuruecksetzen')).dy,
        closeTo(tester.getCenter(find.text('Mapeamento de filamentos')).dy, 1),
      );
    });
  });
}
