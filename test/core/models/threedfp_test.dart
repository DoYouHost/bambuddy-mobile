import 'package:bambuddy_mobile/core/models/threedfp.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a filament without an id is none', () {
    expect(ThreeDfpFilament.fromJson({'brand_name': 'X'}), isNull);
  });

  test('missing and odd fields are left out, not thrown on', () {
    final filament = ThreeDfpFilament.fromJson({
      'id': '7',
      'brand_name': '',
      'material': 'PLA',
      'nominal_weight': 'a lot',
      'stores': [
        {'url': 'https://shop', 'availability': 'soon', 'price': null},
        {'region': 'eu'},
        'nonsense',
      ],
    })!;

    expect(filament.id, 7);
    expect(filament.title, 'PLA');
    expect(filament.nominalWeight, isNull);
    expect(filament.stores.single.inStock, isNull);
    expect(filament.isSummary, isFalse, reason: 'it has a shop');
  });

  test('a poll answer this app does not know keeps the pairing waiting', () {
    expect(ThreeDfpPoll.fromWire('later'), ThreeDfpPoll.pending);
    expect(ThreeDfpPoll.fromWire(null), ThreeDfpPoll.pending);
    expect(ThreeDfpPoll.fromWire('slow_down'), ThreeDfpPoll.slowDown);
    expect(ThreeDfpPoll.fromWire('access_denied'), ThreeDfpPoll.denied);
    expect(ThreeDfpPoll.fromWire('expired_token'), ThreeDfpPoll.expired);
  });

  test('an account without a quota has no numbers to show', () {
    final account = ThreeDfpAccount.fromJson({
      'plan': 'api',
      'active_scopes': ['spools:read', 3],
      'quota': null,
    });

    expect(account.quotaLimit, isNull);
    expect(account.canSync, isTrue);
  });
}
