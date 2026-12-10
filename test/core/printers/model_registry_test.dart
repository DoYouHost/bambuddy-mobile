import 'package:bambuddy_mobile/core/printers/model_registry.dart';
import 'package:bambuddy_mobile/features/dashboard/add_printer_screen.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // The lookup is a map, so a second row with the same spelling would silently
  // take the first one's place.
  test('no spelling names two models', () {
    final owners = <String, Set<String>>{};
    for (final spec in printerModels) {
      for (final spelling in [spec.name, ...spec.codes, ...spec.aliases]) {
        owners.putIfAbsent(printerModelKey(spelling), () => {}).add(spec.name);
      }
    }
    expect({
      for (final entry in owners.entries)
        if (entry.value.length > 1) entry.key: entry.value,
    }, isEmpty);
  });

  test('every model is found by its name, its codes and its aliases', () {
    for (final spec in printerModels) {
      for (final spelling in [spec.name, ...spec.codes, ...spec.aliases]) {
        expect(printerModelOf(spelling), same(spec), reason: spelling);
        expect(
          printerModelOf(' ${spelling.toLowerCase()} '),
          same(spec),
          reason: spelling,
        );
      }
    }
  });

  test('a name is told apart from its spaces and dashes, a code is not', () {
    expect(printerModelOf('H2D-Pro')?.name, 'H2D Pro');
    expect(printerModelOf('h2dpro')?.name, 'H2D Pro');
    expect(printerModelOf('BLP001'), isNull);
    expect(printerModelOf('N-10'), isNull);
  });

  test('an unknown, empty or missing model is nothing', () {
    for (final model in ['Z99', 'N100', 'H2', '', '  ', null]) {
      expect(printerModelOf(model), isNull, reason: '$model');
    }
  });

  test('the add form offers exactly the models of the table', () {
    expect(
      {
        for (final (_, models) in addPrinterModelGroups)
          for (final (value, _) in models) value,
      },
      {for (final spec in printerModels) spec.name},
    );
  });
}
