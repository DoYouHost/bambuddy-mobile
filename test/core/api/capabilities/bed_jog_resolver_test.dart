import 'package:bambuddy_mobile/core/api/capabilities/bed_jog_resolver.dart';
import 'package:bambuddy_mobile/core/api/capabilities/server_flavor.dart';
import 'package:bambuddy_mobile/core/api/capabilities/server_identity.dart';
import 'package:bambuddy_mobile/core/api/server_version.dart';
import 'package:bambuddy_mobile/core/printers/bed_jog.dart';
import 'package:flutter_test/flutter_test.dart';

BedJogConvention byVersion(String v) =>
    bedJogConventionForBambuddy(ServerVersion.tryParse(v));

Map<String, Object?> openApiWith(String description) => {
  'paths': {
    '/api/v1/printers/{printer_id}/bed-jog': {
      'post': {
        'parameters': [
          {'name': 'distance', 'in': 'query', 'description': description},
        ],
      },
    },
  },
};

/// The description the flipping Bambuddy builds shipped (1.2.5, measured).
const flipping =
    'Signed nozzle-bed gap adjustment in mm. Negative = decrease gap '
    '("up" arrow in the UI: bed up on bed-on-Z models, toolhead down '
    'on A1 bed-slingers). Positive = increase gap. The backend '
    'translates this into the right G-code Z sign per printer model.';

/// Bambuddy 1.2.5.7 and Printbuddy, word for word
/// (`routes/printers.py`, the `bed_jog` handler).
const direct =
    'Signed nozzle-bed gap adjustment in mm, identical on every model: '
    'positive opens the gap (more clearance), negative closes it. Sent '
    'to the printer as the G-code Z value unchanged — G-code Z is the '
    'nozzle-to-bed distance whether the bed moves (X1 / P1 / H2) or the '
    'toolhead does (A1 / A2L), so no per-model sign translation exists '
    'or is needed.';

ServerIdentity identity(String repo, String version) =>
    ServerIdentity.tryParse({'repo': repo, 'version': version})!;

void main() {
  group('bedJogConventionForBambuddy', () {
    test('before the flip shipped (v0.2.4.1)', () {
      expect(byVersion('0.2.4'), BedJogConvention.direct);
      expect(byVersion('0.2.4.0'), BedJogConvention.direct);
    });

    test('the flipping generation, betas of 1.2.5 included', () {
      for (final v in ['0.2.4.1', '0.2.4.9', '0.2.5b3', '1.2.5', '1.2.5.5']) {
        expect(byVersion(v), BedJogConvention.flippedOnA1, reason: v);
      }
    });

    test('from the #1334 release on', () {
      for (final v in ['1.2.5.6', '1.2.5.7', '1.2.6', '1.2.6b2', '1.2.7b1']) {
        expect(byVersion(v), BedJogConvention.direct, reason: v);
      }
    });

    test('1.2.6b1 spans the fix, and an unknown version says nothing', () {
      expect(byVersion('1.2.6b1'), BedJogConvention.unknown);
      expect(byVersion('1.2.6b1-daily.20260919'), BedJogConvention.unknown);
      expect(bedJogConventionForBambuddy(null), BedJogConvention.unknown);
    });
  });

  group('bedJogConventionFromOpenApi on a Bambuddy', () {
    // Inside the lineage the absence of the flip sentence is the evidence: a
    // build that lists the route without it never had it.
    BedJogConvention read(Object? doc) =>
        bedJogConventionFromOpenApi(doc, flavor: ServerFlavor.bambuddy);

    test('the description every flipping server shipped', () {
      expect(read(openApiWith(flipping)), BedJogConvention.flippedOnA1);
    });

    test('the fixed description, and any later rewording of it', () {
      for (final d in [direct, 'Gap in mm.']) {
        expect(read(openApiWith(d)), BedJogConvention.direct, reason: d);
      }
    });

    test('the pre-v0.2.4.1 description', () {
      expect(
        read(
          openApiWith(
            'Relative Z distance in mm (positive = bed down / nozzle further '
            'away, negative = bed up)',
          ),
        ),
        BedJogConvention.direct,
      );
    });

    test('a document that does not list the route, or is not one', () {
      expect(read({'paths': <String, Object?>{}}), BedJogConvention.unknown);
      expect(read({}), BedJogConvention.unknown);
      expect(read('<html>proxy page</html>'), BedJogConvention.unknown);
      expect(read(null), BedJogConvention.unknown);
    });
  });

  group('bedJogConventionFromOpenApi on any other server', () {
    // Absence proves nothing here: a fork, or a Printbuddy from before it took
    // upstream's fix, may have reworded the route. Only a positive statement
    // opens the jog; otherwise no Z jog is offered on an A1.
    for (final flavor in [ServerFlavor.printbuddy, ServerFlavor.other]) {
      BedJogConvention read(Object? doc) =>
          bedJogConventionFromOpenApi(doc, flavor: flavor);

      test('${flavor.id}: the positive sentence opens it', () {
        expect(read(openApiWith(direct)), BedJogConvention.direct);
      });

      test('${flavor.id}: the flip sentence is still believed', () {
        expect(read(openApiWith(flipping)), BedJogConvention.flippedOnA1);
      });

      test('${flavor.id}: neither sentence is unknown, never direct', () {
        for (final d in [
          'Gap in mm.',
          // The fixed text without its closing clause: reworded, so unproven.
          'Signed nozzle-bed gap adjustment in mm, identical on every model: '
              'positive opens the gap (more clearance), negative closes it.',
        ]) {
          expect(read(openApiWith(d)), BedJogConvention.unknown, reason: d);
        }
      });

      test('${flavor.id}: both sentences contradict each other', () {
        expect(
          read(openApiWith('$flipping $direct')),
          BedJogConvention.unknown,
        );
      });

      test('${flavor.id}: no route, or no document, is unknown', () {
        expect(read({'paths': <String, Object?>{}}), BedJogConvention.unknown);
        expect(read(null), BedJogConvention.unknown);
      });
    }
  });

  group('resolveBedJogConvention', () {
    Future<BedJogConvention> resolve(
      ServerIdentity? id, {
      Object? doc,
      void Function()? onFetch,
    }) => resolveBedJogConvention(
      identity: id,
      fetchOpenApi: () async {
        onFetch?.call();
        return doc;
      },
    );

    test('a Bambuddy release number decides without a fetch', () async {
      var fetched = 0;
      expect(
        await resolve(
          identity('maziggy/bambuddy', '1.2.5.5'),
          onFetch: () => fetched++,
        ),
        BedJogConvention.flippedOnA1,
      );
      expect(fetched, 0);
    });

    test('a Printbuddy version number alone never opens or flips it', () async {
      // `0.2.5.7b1` read as a Bambuddy number is "before the flip", direct, and
      // `0.2.5b3` and its kin read as flipping. Neither may reach the result.
      for (final v in ['0.2.5.7b1', '0.2.5b3', '0.2.4.9', '1.2.5.5']) {
        var fetched = 0;
        final convention = await resolve(
          identity('vmhomelab/Printbuddy', v),
          doc: openApiWith('Gap in mm.'),
          onFetch: () => fetched++,
        );
        expect(convention, BedJogConvention.unknown, reason: v);
        expect(fetched, 1, reason: 'the document is the only evidence');
      }
    });

    test('a Printbuddy that states it in words is direct', () async {
      expect(
        await resolve(
          identity('vmhomelab/Printbuddy', '0.2.5.7b1'),
          doc: openApiWith(direct),
        ),
        BedJogConvention.direct,
      );
    });

    test('an unreadable identity is read like an unmeasured server', () async {
      // The fall-through this replaced answered `direct` for any document
      // without the flip sentence, whoever served it — and a failed read does
      // not say who that is.
      expect(
        await resolve(null, doc: openApiWith('Gap in mm.')),
        BedJogConvention.unknown,
      );
      expect(
        await resolve(null, doc: openApiWith(direct)),
        BedJogConvention.direct,
      );
      expect(
        await resolve(null, doc: openApiWith(flipping)),
        BedJogConvention.flippedOnA1,
        reason: 'a flipping Bambuddy says so in words, read or not',
      );
    });

    test('1.2.6b1 asks the Bambuddy schema', () async {
      expect(
        await resolve(
          identity('maziggy/bambuddy', '1.2.6b1'),
          doc: openApiWith(direct),
        ),
        BedJogConvention.direct,
      );
      expect(
        await resolve(
          identity('maziggy/bambuddy', '1.2.6b1'),
          doc: openApiWith(flipping),
        ),
        BedJogConvention.flippedOnA1,
      );
    });
  });
}
