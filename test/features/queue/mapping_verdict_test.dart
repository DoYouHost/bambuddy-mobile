import 'package:bambuddy_mobile/core/ams/filament_mapping.dart';
import 'package:bambuddy_mobile/core/models/filament_requirement.dart';
import 'package:bambuddy_mobile/features/queue/mapping_slot_options.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers.dart';

LoadedFilament _tray({bool blocked = false, String type = 'PLA'}) =>
    LoadedFilament(
      type: type,
      color: '#FF0000',
      amsId: 0,
      trayId: 0,
      isHt: false,
      isExternal: false,
      globalTrayId: 0,
      blocked: blocked,
    );

FilamentComparison _row(
  FilamentMatch status, {
  LoadedFilament? loaded,
  String type = 'PLA',
}) => FilamentComparison(
  requirement: FilamentRequirement(slotId: 1, type: type, color: '#FF0000'),
  loaded: loaded,
  status: status,
  isManual: false,
);

MappingVerdict _verdict(
  List<FilamentComparison> rows, {
  bool filamentBlocked = false,
  List<LoadedFilament> loaded = const [],
}) => mappingVerdict(
  rows,
  filamentBlocked: filamentBlocked,
  loaded: loaded,
  status: null,
);

void main() {
  group('mappingVerdict', () {
    test('every row matching is ready, with nothing to warn about', () {
      final verdict = _verdict([_row(FilamentMatch.match, loaded: _tray())]);

      expect(verdict, MappingVerdict.ready);
      expect(verdict.severity, isNull);
      expect(verdict.text(pl), pl.mappingStatusReady);
    });

    test('no rows at all is ready', () {
      expect(_verdict(const []), MappingVerdict.ready);
    });

    test('a colour off is a warning, not a stop', () {
      final verdict = _verdict([
        _row(FilamentMatch.match, loaded: _tray()),
        _row(FilamentMatch.typeOnly, loaded: _tray()),
      ]);

      expect(verdict, MappingVerdict.colorMismatch);
      expect(verdict.severity, MappingSeverity.warning);
    });

    test('a type nobody holds outranks a colour that is off', () {
      final verdict = _verdict([
        _row(FilamentMatch.typeOnly, loaded: _tray()),
        _row(FilamentMatch.mismatch),
      ]);

      expect(verdict, MappingVerdict.typeNotFound);
      expect(verdict.severity, MappingSeverity.danger);
    });

    test('a filament the rules refuse outranks everything', () {
      expect(
        _verdict([
          _row(FilamentMatch.match, loaded: _tray()),
        ], filamentBlocked: true),
        MappingVerdict.blocked,
      );
    });

    test('a slot only the rules keep out is blocked, not "type not found"', () {
      final verdict = _verdict(
        [_row(FilamentMatch.mismatch)],
        loaded: [_tray(blocked: true)],
      );

      expect(verdict, MappingVerdict.blocked);
      expect(verdict.text(pl), pl.mappingStatusBlocked);
    });

    test('a slot picked for a row and refused by the rules is blocked too', () {
      final blocked = _tray(blocked: true);

      expect(
        _verdict([_row(FilamentMatch.match, loaded: blocked)]),
        MappingVerdict.blocked,
        reason: 'the row says blocked, so the summary cannot say ready',
      );
      expect(
        _verdict([_row(FilamentMatch.mismatch, loaded: blocked)]),
        MappingVerdict.blocked,
      );
    });

    test('a blocked slot of another type does not hide the missing type', () {
      expect(
        _verdict(
          [_row(FilamentMatch.mismatch, type: 'PETG')],
          loaded: [_tray(blocked: true)],
        ),
        MappingVerdict.typeNotFound,
      );
    });
  });

  group('mappingRowNote', () {
    String? note(FilamentComparison row, {List<LoadedFilament>? loaded}) =>
        mappingRowNote(
          pl,
          row,
          loaded ?? const [],
          null,
          needs: 'Red',
          uses: 'Pink',
        )?.text;

    test('a match says nothing', () {
      expect(note(_row(FilamentMatch.match, loaded: _tray())), isNull);
    });

    test('the right type in another colour names both colours', () {
      final row = mappingRowNote(
        pl,
        _row(FilamentMatch.typeOnly, loaded: _tray()),
        const [],
        null,
        needs: 'Red',
        uses: 'Pink',
      );

      expect(row?.text, pl.mappingSameTypeOtherColor('Red', 'Pink'));
      expect(row?.severity, MappingSeverity.warning);
    });

    test('a type nowhere is a danger', () {
      final row = mappingRowNote(
        pl,
        _row(FilamentMatch.mismatch),
        const [],
        null,
        needs: 'Red',
        uses: 'Pink',
      );

      expect(row?.text, pl.mappingTypeNotLoaded);
      expect(row?.severity, MappingSeverity.danger);
    });

    test('a refused slot speaks before the match does', () {
      final blocked = _tray(blocked: true);
      final danger = mappingRowNote(
        pl,
        _row(FilamentMatch.match, loaded: blocked),
        [blocked],
        null,
        needs: 'Red',
        uses: 'Red',
      );

      expect(danger?.text, blockedSlotText(pl, blocked));
      expect(danger?.severity, MappingSeverity.danger);
    });

    test('with nothing picked, a refused slot of the type outranks "not '
        'loaded"', () {
      final blocked = _tray(blocked: true);
      final note = mappingRowNote(
        pl,
        _row(FilamentMatch.mismatch),
        [blocked],
        null,
        needs: 'Red',
        uses: 'Pink',
      );

      expect(note?.text, blockedSlotText(pl, blocked));
      expect(note?.text, isNot(pl.mappingTypeNotLoaded));
    });
  });
}
