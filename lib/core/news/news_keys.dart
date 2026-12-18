import 'package:app_news_core/app_news_core.dart';

/// The public keys a news feed is accepted under: the main one, and a spare kept
/// offline for the day the main one has to be replaced. Each is a pair (Ed25519
/// and ML-DSA-87) and a feed counts only when **both** signatures verify.
///
/// The spare is here from the first release because the application trusts only
/// the keys it was built with: a key introduced after a leak would reach nobody.
/// Public halves only; the private ones are in the publisher's keeping.
final newsTrustedKeys = <TrustedKey>[
  // main, key_id 709b54533350f0ad
  TrustedKey.fromBase64(
    ed25519: 'ELXrMTozYSL1q3Uab7bkFHCxiBATzYrHEb/JeOJXr7w=',
    mlDsa87Key:
        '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',
  ),
  // spare, key_id b5fbd8f22018b9e4
  TrustedKey.fromBase64(
    ed25519: 'lP+uRg2IfUwY+Kt0ov2zK+jFLWkachB2BGm2/iK9MQU=',
    mlDsa87Key:
        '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',
  ),
];
