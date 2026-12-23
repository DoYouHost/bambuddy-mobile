import 'package:bambuddy_mobile/core/models/label_template.dart';
import 'package:bambuddy_mobile/core/models/spool_label.dart';
import 'package:bambuddy_mobile/core/settings/label_print_prefs.dart';
import 'package:bambuddy_mobile/core/settings/settings_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('the last custom sheet', () {
    test('survives a round trip, and the lines kept for it with it', () {
      final prefs = LabelPrintPrefs(
        customLayout: SheetLayout.starting,
        fields: {
          SpoolLabelTemplate.custom: {SpoolLabelField.qr},
        },
      );

      final back = LabelPrintPrefs.fromJson(prefs.toJson());

      expect(back.customLayout, SheetLayout.starting);
      expect(back.fieldsFor(SpoolLabelTemplate.custom), {SpoolLabelField.qr});
    });

    test('is absent from what an earlier version stored', () {
      // No `custom_layout` key: an install from before the feature.
      final back = LabelPrintPrefs.fromJson(const {'monochrome': true});

      expect(back.customLayout, isNull);
      expect(back.monochrome, isTrue);
    });

    test('is dropped when it cannot be read, not the whole blob', () {
      for (final junk in <Object?>[
        'a4',
        42,
        {'page': 'a5'},
        <String, dynamic>{},
      ]) {
        final back = LabelPrintPrefs.fromJson({
          'monochrome': true,
          'custom_layout': junk,
        });
        expect(back.customLayout, isNull, reason: '$junk');
        expect(back.monochrome, isTrue);
      }
    });

    test('is not on the wire until one has been used', () {
      expect(
        const LabelPrintPrefs().toJson().containsKey('custom_layout'),
        isFalse,
      );
    });
  });

  test('everything survives a round trip', () {
    final prefs = LabelPrintPrefs(
      monochrome: true,
      destination: LabelDestination.labelPrinter,
      format: SpoolLabelFormat.png,
      dpi: 203,
      fields: {
        SpoolLabelTemplate.box62x29: {
          SpoolLabelField.qr,
          SpoolLabelField.materialNumber,
        },
        SpoolLabelTemplate.box40x30: const {},
      },
      copies: 3,
      cutAtEnd: false,
      cutEvery: 10,
    );

    final back = LabelPrintPrefs.fromJson(prefs.toJson());

    expect(back.monochrome, isTrue);
    expect(back.destination, LabelDestination.labelPrinter);
    expect(back.format, SpoolLabelFormat.png);
    expect(back.dpi, 203);
    expect(back.fieldsFor(SpoolLabelTemplate.box62x29), {
      SpoolLabelField.qr,
      SpoolLabelField.materialNumber,
    });
    // Empty is a choice (no lines at all), not a missing entry.
    expect(back.fieldsFor(SpoolLabelTemplate.box40x30), isEmpty);
    expect(back.copies, 3);
    expect(back.cutAtEnd, isFalse);
    expect(back.cutEvery, 10);
  });

  test('a template never touched prints the default lines', () {
    expect(
      const LabelPrintPrefs().fieldsFor(SpoolLabelTemplate.avery5160),
      SpoolLabelField.defaults,
    );
  });

  test('nothing stored means no destination chosen yet', () {
    expect(LabelPrintPrefs.fromJson(const {}).destination, isNull);
  });

  test('a damaged blob costs one setting, not the sheet', () {
    final back = LabelPrintPrefs.fromJson({
      'monochrome': 'yes',
      'destination': 'carrier-pigeon',
      'format': 'gif',
      'dpi': 72,
      'fields': {
        'box_62x29': ['qr', 'not_a_field', 7],
        'unknown_template': ['qr'],
      },
      'copies': 0,
      'cut_every': -1,
    });

    expect(back.monochrome, isFalse);
    expect(back.destination, isNull);
    expect(back.format, SpoolLabelFormat.pdf);
    expect(back.dpi, 300);
    expect(back.fieldsFor(SpoolLabelTemplate.box62x29), {SpoolLabelField.qr});
    expect(back.copies, 1);
    expect(back.cutEvery, 0);
    expect(back.cutAtEnd, isTrue);
  });

  test('copies above what the server takes fall back to one', () {
    expect(
      LabelPrintPrefs.fromJson({'copies': labelPrinterMaxCopies + 1}).copies,
      1,
    );
    expect(
      LabelPrintPrefs.fromJson({'copies': labelPrinterMaxCopies}).copies,
      labelPrinterMaxCopies,
    );
  });

  group('resolveDestination', () {
    LabelDestination resolve(
      LabelDestination? chosen, {
      bool printerSet = true,
      bool printerFits = true,
      bool png = false,
    }) => LabelPrintPrefs(destination: chosen).resolveDestination(
      printerSet: printerSet,
      printerFits: printerFits,
      png: png,
    );

    test(
      'an unchosen destination is the printer only when it is set up and fits',
      () {
        expect(resolve(null), LabelDestination.labelPrinter);
        expect(resolve(null, printerSet: false), LabelDestination.system);
        expect(resolve(null, printerFits: false), LabelDestination.system);
      },
    );

    test('a choice is kept, also a printer that does not fit', () {
      for (final d in [
        LabelDestination.system,
        LabelDestination.share,
        LabelDestination.save,
      ]) {
        expect(resolve(d), d);
      }
      expect(
        resolve(LabelDestination.labelPrinter, printerFits: false),
        LabelDestination.labelPrinter,
      );
    });

    test('a removed label printer falls back to the print dialog', () {
      expect(
        resolve(LabelDestination.labelPrinter, printerSet: false),
        LabelDestination.system,
      );
    });

    test('a PNG is shared unless saving was chosen', () {
      expect(resolve(null, png: true), LabelDestination.share);
      expect(
        resolve(LabelDestination.system, png: true),
        LabelDestination.share,
      );
      expect(
        resolve(LabelDestination.labelPrinter, png: true),
        LabelDestination.share,
      );
      expect(resolve(LabelDestination.save, png: true), LabelDestination.save);
    });
  });

  group('SettingsRepository', () {
    Future<SettingsRepository> open([
      Map<String, Object> stored = const {},
    ]) async {
      SharedPreferences.setMockInitialValues(stored);
      return SettingsRepository(await SharedPreferences.getInstance());
    }

    test('nothing stored reads as the defaults', () async {
      final prefs = (await open()).loadLabelPrintPrefs();
      expect(prefs.destination, isNull);
      expect(prefs.cutAtEnd, isTrue);
    });

    test('what was saved is read back', () async {
      final repo = await open();
      await repo.saveLabelPrintPrefs(
        const LabelPrintPrefs(monochrome: true, copies: 4, cutEvery: 3),
      );
      final back = repo.loadLabelPrintPrefs();
      expect(back.monochrome, isTrue);
      expect(back.copies, 4);
      expect(back.cutEvery, 3);
    });

    test('a corrupt blob reads as the defaults', () async {
      final repo = await open({'label_print_prefs': '{not json'});
      expect(repo.loadLabelPrintPrefs().copies, 1);
    });
  });

  group('the roll and the server\'s printer (#3612)', () {
    test('survive a round trip, and junk costs one setting', () {
      final back = LabelPrintPrefs.fromJson(
        const LabelPrintPrefs(
          rollTape: '29x90',
          rollLength: 62.5,
          printAfterSave: true,
          destination: LabelDestination.serverPrinter,
        ).toJson(),
      );
      expect(back.rollTape, '29x90');
      expect(back.rollLength, 62.5);
      expect(back.printAfterSave, isTrue);
      expect(back.destination, LabelDestination.serverPrinter);

      final junk = LabelPrintPrefs.fromJson({
        'roll_tape': 99,
        'roll_length': 'long',
        'print_after_save': 'yes',
      });
      expect(junk.rollTape, isNull);
      expect(junk.rollLength, isNull);
      expect(junk.printAfterSave, isFalse);
      expect(
        LabelPrintPrefs.fromJson({'roll_length': 5000}).rollLength,
        isNull,
      );
    });

    LabelDestination go(
      LabelDestination? chosen, {
      required bool offered,
      bool png = false,
    }) => LabelPrintPrefs(destination: chosen).resolveDestination(
      printerSet: false,
      printerFits: false,
      png: png,
      serverOffered: offered,
    );

    test('is the default for a roll, and keeps a choice made by hand', () {
      expect(go(null, offered: true), LabelDestination.serverPrinter);
      expect(go(LabelDestination.share, offered: true), LabelDestination.share);
      expect(
        go(LabelDestination.serverPrinter, offered: true, png: true),
        LabelDestination.serverPrinter,
      );
    });

    test('a remembered server printer falls back where it is not offered', () {
      expect(
        go(LabelDestination.serverPrinter, offered: false),
        LabelDestination.system,
      );
      expect(
        go(LabelDestination.serverPrinter, offered: false, png: true),
        LabelDestination.share,
      );
    });
  });

  test("a server with its own printer keeps the LAN one from being picked", () {
    LabelDestination first({required bool serverConfigured}) =>
        const LabelPrintPrefs().resolveDestination(
          printerSet: true,
          printerFits: true,
          png: false,
          serverConfigured: serverConfigured,
        );

    expect(first(serverConfigured: false), LabelDestination.labelPrinter);
    expect(first(serverConfigured: true), LabelDestination.system);
    // Picked by hand: kept.
    expect(
      const LabelPrintPrefs(
        destination: LabelDestination.labelPrinter,
      ).resolveDestination(
        printerSet: true,
        printerFits: true,
        png: false,
        serverConfigured: true,
      ),
      LabelDestination.labelPrinter,
    );
  });
}
