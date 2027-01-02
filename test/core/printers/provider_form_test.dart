import 'package:bambuddy_mobile/core/models/printer_provider.dart';
import 'package:bambuddy_mobile/core/printers/provider_form.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every provider has a form but a Bambu, whose form is the original', () {
    expect(formSpecOf(PrinterProvider.bambu), isNull);
    for (final p in PrinterProvider.registry.where((p) => !p.isBambu)) {
      expect(formSpecOf(p), isNotNull, reason: '$p');
    }
  });

  test('an unknown provider is offered nothing', () {
    expect(formSpecOf(PrinterProvider.fromWire('creality_cloud')), isNull);
  });

  test('what each provider keeps where (server schemas/printer.py)', () {
    final moon = formSpecOf(PrinterProvider.mainsail)!;
    expect(moon.address, ProviderAddress.host);
    expect(moon.secret, ProviderSecret.optionalToken);
    expect(moon.secretRequired, isFalse);
    expect(moon.urlOptional, isTrue);

    final octo = formSpecOf(PrinterProvider.octoprint)!;
    expect(octo.address, ProviderAddress.fromUrl);
    expect(octo.urlRequired, isTrue);
    expect(octo.secretRequired, isTrue);

    final link = formSpecOf(PrinterProvider.prusalink)!;
    expect(link.username, isTrue);
    expect(link.secret, ProviderSecret.password);
    expect(link.secretRequired, isFalse);

    final connect = formSpecOf(PrinterProvider.prusaconnect)!;
    expect(connect.address, ProviderAddress.uuid);
    expect(connect.secretRequired, isTrue);
    expect(connect.showsUrl, isFalse);

    final elegoo = formSpecOf(PrinterProvider.elegooSdcp)!;
    expect(elegoo.showsSecret, isFalse);
  });

  test(
    'the add form lists a Bambu first and every provider it has a form for',
    () {
      expect(offeredProviders.first, PrinterProvider.bambu);
      expect(offeredProviders, hasLength(PrinterProvider.registry.length));
    },
  );

  test('a provider shows under its product name, an unknown one as its id', () {
    expect(providerName(PrinterProvider.elegooSdcp), 'Elegoo SDCP');
    expect(providerName(PrinterProvider.fromWire('x_new')), 'x_new');
  });
}
