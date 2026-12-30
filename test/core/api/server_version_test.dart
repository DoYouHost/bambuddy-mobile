import 'package:bambuddy_mobile/core/api/server_version.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  ServerVersion parse(String s) {
    final v = ServerVersion.tryParse(s);
    expect(v, isNotNull, reason: 'did not parse: $s');
    return v!;
  }

  group('parsing', () {
    test('three components', () {
      final v = parse('1.2.5');
      expect([v.major, v.minor, v.patch, v.micro], [1, 2, 5, 0]);
      expect(v.isPrerelease, isFalse);
    });

    test('four components — the old 0.2.x numbering', () {
      final v = parse('0.2.4.9');
      expect([v.major, v.minor, v.patch, v.micro], [0, 2, 4, 9]);
      expect(v.isPrerelease, isFalse);
    });

    test('a v prefix', () {
      expect(parse('v1.2.5.1').micro, 1);
    });

    test('beta', () {
      final v = parse('1.2.6b1');
      expect([v.major, v.minor, v.patch], [1, 2, 6]);
      expect(v.isPrerelease, isTrue);
      expect(v.prereleaseNum, 1);
    });

    test('a daily build — the suffix is stripped as the server strips it', () {
      final v = parse('1.2.6b1-daily.20260729');
      expect([v.major, v.minor, v.patch], [1, 2, 6]);
      expect(v.prereleaseNum, 1);
      expect(v.isPrerelease, isTrue);
      expect(
        v.raw,
        '1.2.6b1-daily.20260729',
        reason: 'the log has to carry what the server actually said',
      );
    });

    test('rc and alpha count too', () {
      expect(parse('1.3.0rc2').prereleaseNum, 2);
      expect(parse('1.3.0alpha1').isPrerelease, isTrue);
    });

    test('a non-version → null, not an exception', () {
      for (final junk in [null, '', '   ', 'unknown', '1', '1.2', '<html>']) {
        expect(ServerVersion.tryParse(junk), isNull, reason: 'input: $junk');
      }
    });
  });

  group('comparison', () {
    test('component order', () {
      expect(parse('1.2.5') < parse('1.2.6'), isTrue);
      expect(parse('0.2.4.9') < parse('1.2.5'), isTrue);
      expect(parse('1.2.5') < parse('1.2.5.1'), isTrue);
    });

    test('a release beats its own beta', () {
      expect(parse('1.2.5') >= parse('1.2.5b7'), isTrue);
      expect(parse('1.2.5b7') < parse('1.2.5'), isTrue);
    });

    test('a later beta beats an earlier one', () {
      expect(parse('1.2.5b10') >= parse('1.2.5b7'), isTrue);
    });

    test("the next version's beta beats the current release", () {
      expect(parse('1.2.6b1') >= parse('1.2.5'), isTrue);
    });
  });

  group('tri-state calibrations', () {
    test('from 1.2.5 upward', () {
      for (final v in ['1.2.5', '1.2.5.1', '1.2.6', '2.0.0']) {
        expect(
          parse(v).supports(ServerFeature.triStateCalibration),
          isTrue,
          reason: v,
        );
      }
    });

    test('the whole 0.2.x line, not yet', () {
      for (final v in ['0.2.4.9', '0.2.4.8', '0.2.3', '0.1.5']) {
        expect(
          parse(v).supports(ServerFeature.triStateCalibration),
          isFalse,
          reason: v,
        );
      }
    });

    test('a 1.2.5 beta counts as supporting', () {
      // The change landed in that cycle; reading a beta as the older shape
      // would send a boolean where the user asked for auto.
      expect(
        parse('1.2.5b1').supports(ServerFeature.triStateCalibration),
        isTrue,
      );
    });

    test('0.2.5bN comes out as "not supported" — and that is this method\'s limit', () {
      // bambuddy renumbered the 0.2.5 cycle to 1.2.5 partway through, so
      // `0.2.5b2` (the version our own server reports) is a beta of EXACTLY the
      // release that introduced the tri-state — and still sorts below 1.2.5 in
      // every sensible ordering. No comparison of those two strings can say
      // whether this particular beta is before the change or after it.
      //
      // What is left is a careful "no": sending a string to a server that does
      // not know it is a 422, while a missing auto option is only a missing
      // feature. The real answer comes from observing what the server replies —
      // see QueueRepository.supports(ServerFeature.triStateCalibration) and its tests.
      expect(
        parse('0.2.5b2').supports(ServerFeature.triStateCalibration),
        isFalse,
      );
      expect(parse('0.2.5b2') < parse('1.2.5'), isTrue);
    });
  });

  group('version → capability map', () {
    test('every capability has a row — a missing one silently disables it', () {
      // supports() answers false for an unmapped feature, so a forgotten row
      // does not fail to compile — it quietly takes the feature away from
      // everybody. This test is the only thing that catches it.
      for (final f in ServerFeature.values) {
        expect(
          ServerVersion.introducedIn[f],
          isNotNull,
          reason: 'no version threshold for $f',
        );
      }
    });

    test('the heater-history row stays in the old numbering', () {
      // It shipped in v0.2.4.8, two releases before the scheme changed to
      // 1.2.5, and every 1.x outranks that — so the one row covers both
      // schemes. Written as (1, 2, 4, 8) it would hide the chart on exactly
      // the 0.2.4.x servers that serve the route.
      for (final has in ['0.2.4.8', '0.2.4.9', '1.2.5', '1.2.6b1']) {
        expect(
          parse(has).supports(ServerFeature.printerSensorHistory),
          isTrue,
          reason: has,
        );
      }
      expect(
        parse('0.2.4.7').supports(ServerFeature.printerSensorHistory),
        isFalse,
      );
    });

    test(
      'supports() reads the threshold from the map, not a separate compare',
      () {
        // The rows of each release, checked on both sides of it.
        for (final (below, from, features) in const [
          (
            '1.2.5.6',
            '1.2.5.7',
            [
              ServerFeature.chamberTemp65,
              ServerFeature.crossModelVariants,
              ServerFeature.sliceLayoutOptions,
              ServerFeature.processOverrides,
              ServerFeature.usersSlimListing,
              ServerFeature.printLogCostEnergy,
              ServerFeature.labelStartingPosition,
              ServerFeature.printerFilesDownloadJob,
              ServerFeature.scheduledDryings,
              ServerFeature.archivePrinterMedia,
              ServerFeature.locationHaSensors,
              ServerFeature.spoolModelPresets,
              ServerFeature.libraryFileExtras,
              ServerFeature.printOutcome,
              ServerFeature.apiKeyNotificationScope,
              ServerFeature.spoolSuppliers,
            ],
          ),
          (
            '1.2.5.7',
            '1.2.6',
            [ServerFeature.printerLocations, ServerFeature.profileDefaults],
          ),
        ]) {
          for (final f in features) {
            expect(parse(below).supports(f), isFalse, reason: '$f at $below');
            expect(parse(from).supports(f), isTrue, reason: '$f at $from');
          }
        }
      },
    );
  });

  test('an AMS-HT loads from 1.3.0, as measured on the images', () {
    expect(parse('1.2.5.7').supports(ServerFeature.amsHtLoad), isFalse);
    expect(parse('1.3.0').supports(ServerFeature.amsHtLoad), isTrue);
    expect(parse('1.3.1').supports(ServerFeature.amsHtLoad), isTrue);
  });

  test('Unload All of an AMS 3H is offered from 1.3.3, not before', () {
    expect(parse('1.3.2').supports(ServerFeature.ams3hUnloadAll), isFalse);
    expect(parse('1.3.3b1').supports(ServerFeature.ams3hUnloadAll), isTrue);
    expect(parse('1.3.3').supports(ServerFeature.ams3hUnloadAll), isTrue);
  });

  test('the maintenance log is offered from 1.3.2, not before', () {
    expect(parse('1.3.1').supports(ServerFeature.maintenanceLog), isFalse);
    expect(parse('1.3.2b1').supports(ServerFeature.maintenanceLog), isTrue);
    expect(parse('1.3.2').supports(ServerFeature.maintenanceLog), isTrue);
  });

  test('intervals in prints and grams start with 1.3.3', () {
    const feature = ServerFeature.maintenanceCountedIntervals;
    expect(parse('1.3.2').supports(feature), isFalse);
    expect(parse('1.3.3b1').supports(feature), isTrue);
  });

  test('duplicating queue jobs is offered from 1.3.3, not before', () {
    expect(parse('1.3.2').supports(ServerFeature.queueDuplicate), isFalse);
    expect(parse('1.3.3b1').supports(ServerFeature.queueDuplicate), isTrue);
    expect(parse('1.3.3').supports(ServerFeature.queueDuplicate), isTrue);
  });

  test('the external slot names are read from 1.3.3, not before', () {
    expect(parse('1.3.2').supports(ServerFeature.externalSlots), isFalse);
    expect(parse('1.3.3b1').supports(ServerFeature.externalSlots), isTrue);
    expect(parse('1.4.0').supports(ServerFeature.externalSlots), isTrue);
  });

  test('the per-slot filament settings are offered from 1.3.3, not before', () {
    expect(
      parse('1.3.2').supports(ServerFeature.sliceFilamentSettings),
      isFalse,
    );
    expect(
      parse('1.3.3b1').supports(ServerFeature.sliceFilamentSettings),
      isTrue,
    );
    expect(
      parse('1.4.0').supports(ServerFeature.sliceFilamentSettings),
      isTrue,
    );
  });

  test('the AMS drying plan is read from 1.3.3, not before', () {
    expect(parse('1.3.2').supports(ServerFeature.dryingPlan), isFalse);
    expect(parse('1.3.3b1').supports(ServerFeature.dryingPlan), isTrue);
    expect(parse('1.4.0').supports(ServerFeature.dryingPlan), isTrue);
  });

  // The release has `move`; a 1.3.0 beta without it is told yes too.
  test('an assignment takes `move` from 1.3.0, not before', () {
    expect(parse('1.2.6').supports(ServerFeature.assignmentMove), isFalse);
    expect(parse('1.2.5.7').supports(ServerFeature.assignmentMove), isFalse);
    expect(parse('1.3.0b1').supports(ServerFeature.assignmentMove), isTrue);
    expect(parse('1.3.0').supports(ServerFeature.assignmentMove), isTrue);
  });

  // The archive redesign landed on 1.3.1b1 dailies and shipped in the 1.3.0
  // release; a 1.3.0b1 daily is told yes and corrected by what it answers.
  for (final (feature, what) in const [
    (ServerFeature.archiveCalendar, 'the archive calendar reads prints'),
    (ServerFeature.archiveMerge, 'duplicate archives merge'),
    (ServerFeature.archiveRuns, 'each print keeps its own note and verdict'),
    (ServerFeature.labelTemplates, 'a label sheet is saved under a name'),
  ]) {
    test('$what from the 1.3.0 release', () {
      expect(parse('1.2.5.7').supports(feature), isFalse);
      expect(parse('1.2.6b1').supports(feature), isFalse);
      expect(parse('1.3.0b1').supports(feature), isTrue);
      expect(parse('1.3.0').supports(feature), isTrue);
      expect(parse('1.3.1b1').supports(feature), isTrue);
    });
  }

  // Measured on the images: 1.3.0 has no WLED routes, 1.3.1 has them. A
  // 1.3.1b1 daily from before the commit is told yes and corrected by the
  // first printer row it sends without `wled_config`.
  test('WLED from 1.3.1, not 1.3.0', () {
    expect(parse('1.3.0').supports(ServerFeature.wled), isFalse);
    expect(parse('1.3.1b1').supports(ServerFeature.wled), isTrue);
    expect(parse('1.3.1').supports(ServerFeature.wled), isTrue);
    expect(parse('1.3.2b1').supports(ServerFeature.wled), isTrue);
  });

  test('the material number arrives in 1.2.5.7, the last 1.2.5 release', () {
    expect(
      parse('1.2.5.6').supports(ServerFeature.spoolMaterialNumber),
      isFalse,
    );
    expect(
      parse('1.2.5.7').supports(ServerFeature.spoolMaterialNumber),
      isTrue,
    );
    expect(
      parse('1.2.6b1').supports(ServerFeature.spoolMaterialNumber),
      isTrue,
    );
  });

  test('the last-dried date arrives with the 1.2.6 dailies (#2863)', () {
    expect(parse('1.2.5.7').supports(ServerFeature.spoolLastDried), isFalse);
    expect(parse('1.2.6b1').supports(ServerFeature.spoolLastDried), isTrue);
  });

  test('label lines, PNG and dpi arrive in 1.2.5.7 (#2981)', () {
    expect(parse('1.2.5.6').supports(ServerFeature.labelFields), isFalse);
    expect(parse('1.2.5.7').supports(ServerFeature.labelFields), isTrue);
    expect(parse('1.2.6b1').supports(ServerFeature.labelFields), isTrue);
  });

  test('grouping by hand arrives in 0.2.4.8, in the old numbering', () {
    expect(parse('0.2.4.7').supports(ServerFeature.batchGrouping), isFalse);
    expect(parse('0.2.4.8').supports(ServerFeature.batchGrouping), isTrue);
    expect(parse('1.2.5').supports(ServerFeature.batchGrouping), isTrue);
  });

  test('orders with per-plate targets arrive in 1.2.5.3 (#342)', () {
    expect(parse('1.2.5.2').supports(ServerFeature.batchOrders), isFalse);
    expect(parse('1.2.5.3').supports(ServerFeature.batchOrders), isTrue);
    expect(parse('0.2.4.9').supports(ServerFeature.batchOrders), isFalse);
  });

  test('a bulk add may name its target from 1.2.5.6 (#3112)', () {
    expect(
      parse('1.2.5.5').supports(ServerFeature.libraryQueueTarget),
      isFalse,
    );
    expect(parse('1.2.5.6').supports(ServerFeature.libraryQueueTarget), isTrue);
    expect(parse('1.2.6b1').supports(ServerFeature.libraryQueueTarget), isTrue);
  });

  group('1.2.6 gates', () {
    test('chamber ceiling: 60 up to 1.2.5.x, 65 from 1.2.6', () {
      // The server raised MAX_CHAMBER_TEMP_C from 60 to 65 (commit b04664c6),
      // and the bound is a Query(le=…) — an older server answers 422 rather
      // than clamping.
      expect(parse('1.2.5.2').chamberMaxTargetC, 60);
      expect(parse('1.2.6').chamberMaxTargetC, 65);
    });

    test(
      'a 1.2.6 beta counts as supporting — the features landed in that cycle',
      () {
        // 1.2.6b1 is the release these changes actually shipped in (#671 and the
        // raised ceiling both live there), so reading a beta as the older
        // contract would take features away from a server that has them.
        final beta = parse('1.2.6b1');
        expect(beta.chamberMaxTargetC, 65);
        expect(beta.supports(ServerFeature.crossModelVariants), isTrue);
        expect(beta.supports(ServerFeature.sliceLayoutOptions), isTrue);
        expect(beta.supports(ServerFeature.processOverrides), isTrue);
      },
    );

    test('a daily build of the beta counts too', () {
      expect(parse('1.2.6b1-daily.20260809').chamberMaxTargetC, 65);
    });

    test('an older server gets none of the gates', () {
      final old = parse('1.2.5.2');
      expect(old.supports(ServerFeature.crossModelVariants), isFalse);
      expect(old.supports(ServerFeature.sliceLayoutOptions), isFalse);
      expect(old.supports(ServerFeature.processOverrides), isFalse);
    });
  });

  test('tryParse never throws on a number past 64 bits', () {
    // `\d+` has no ceiling and `int.parse` throws past one: a server that
    // reports such a version must read as an unknown one.
    expect(ServerVersion.tryParse('99999999999999999999.1.1'), isNull);
    expect(ServerVersion.tryParse('1.99999999999999999999.1'), isNull);
    expect(ServerVersion.tryParse('1.1.99999999999999999999'), isNull);
    expect(ServerVersion.tryParse('1.2.5')?.patch, 5);
  });
}
