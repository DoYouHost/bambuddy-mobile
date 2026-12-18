import 'package:bambuddy_mobile/core/news/news_config.dart';
import 'package:bambuddy_mobile/core/news/news_keys.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the application trusts exactly the main key and the spare', () {
    // The ids `keygen` printed for the two pairs; a copy that lost a character
    // would have another id.
    expect(newsTrustedKeys.map((k) => k.id), [
      '709b54533350f0ad',
      'b5fbd8f22018b9e4',
    ]);
  });

  test('the two are different keys, not one twice', () {
    expect(newsTrustedKeys[0].ed25519, isNot(newsTrustedKeys[1].ed25519));
    expect(newsTrustedKeys[0].mlDsa87Key, isNot(newsTrustedKeys[1].mlDsa87Key));
  });

  test('the host is https and the links allowed are plain host names', () {
    expect(newsBase.scheme, 'https');
    expect(newsBase.host, 'news.doyouhost.dev');
    for (final h in newsLinkHosts) {
      expect(h, isNot(contains('/')));
      expect(h, isNot(contains(':')));
      expect(h, h.toLowerCase());
    }
  });
}
