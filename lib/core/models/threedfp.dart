import 'package:app_util/app_util.dart';

import 'value_equality.dart';

/// The shapes of `/threedfp/*` (3D Filament Profiles, server #2981).

String? _text(Object? value) =>
    value is String && value.isNotEmpty ? value : null;

/// What the server has stored for this user, without asking 3DFP.
class ThreeDfpStatus with ValueEquality {
  const ThreeDfpStatus({required this.connected, this.email});

  factory ThreeDfpStatus.fromJson(Map<String, dynamic> json) => ThreeDfpStatus(
    connected: json['connected'] == true,
    email: _text(json['email']),
  );

  final bool connected;
  final String? email;

  @override
  List<Object?> get props => [connected, email];
}

/// The live account (`/threedfp/account`).
class ThreeDfpAccount {
  const ThreeDfpAccount({
    this.email,
    this.plan,
    this.activeScopes = const [],
    this.quotaLimit,
    this.quotaRemaining,
    this.upgradeUrl,
  });

  factory ThreeDfpAccount.fromJson(Map<String, dynamic> json) {
    final quota = json['quota'];
    final scopes = json['active_scopes'];
    return ThreeDfpAccount(
      email: _text(json['email']),
      plan: _text(json['plan']),
      activeScopes: scopes is List ? scopes.whereType<String>().toList() : [],
      quotaLimit: quota is Map ? toIntOrNull(quota['limit']) : null,
      quotaRemaining: quota is Map ? toIntOrNull(quota['remaining']) : null,
      upgradeUrl: _text(json['upgrade_url']),
    );
  }

  final String? email;

  /// `free` or `api`.
  final String? plan;
  final List<String> activeScopes;

  /// Lookups a month, and how many are left. Null where the plan has no limit.
  final int? quotaLimit;
  final int? quotaRemaining;
  final String? upgradeUrl;

  /// Whether the plan syncs spools, which the web says when it does not.
  bool get canSync => activeScopes.contains('spools:read');
}

/// A code to approve on 3dfilamentprofiles.com (RFC 8628). The device code
/// itself stays on the server.
class ThreeDfpDeviceCode {
  const ThreeDfpDeviceCode({
    required this.userCode,
    required this.verificationUrl,
    required this.interval,
    required this.expiresIn,
  });

  factory ThreeDfpDeviceCode.fromJson(Map<String, dynamic> json) =>
      ThreeDfpDeviceCode(
        userCode: _text(json['user_code']) ?? '',
        verificationUrl:
            _text(json['verification_uri_complete']) ??
            _text(json['verification_uri']) ??
            '',
        interval: Duration(seconds: toIntOrNull(json['interval']) ?? 5),
        expiresIn: Duration(seconds: toIntOrNull(json['expires_in']) ?? 600),
      );

  final String userCode;
  final String verificationUrl;

  /// How often to poll.
  final Duration interval;
  final Duration expiresIn;
}

/// One poll of a pairing.
enum ThreeDfpPoll {
  pending,

  /// Poll again, 5 s less often (RFC 8628).
  slowDown,
  denied,
  expired,
  complete;

  static ThreeDfpPoll fromWire(Object? status) => switch (status) {
    'complete' => complete,
    'slow_down' => slowDown,
    'access_denied' => denied,
    'expired_token' => expired,
    _ => pending,
  };
}

/// A shop's offer. [url] is https, the server drops any other.
class ThreeDfpStore with ValueEquality {
  const ThreeDfpStore({
    required this.url,
    this.region,
    this.price,
    this.currency,
    this.inStock,
  });

  static ThreeDfpStore? fromJson(Map<String, dynamic> json) {
    final url = _text(json['url']);
    if (url == null) return null;
    return ThreeDfpStore(
      url: url,
      region: _text(json['region']),
      price: toDoubleOrNull(json['price']),
      currency: _text(json['currency']),
      inStock: switch (json['availability']) {
        'in_stock' => true,
        'out_of_stock' => false,
        _ => null,
      },
    );
  }

  final String url;
  final String? region;
  final double? price;
  final String? currency;

  /// Null where the shop does not say.
  final bool? inStock;

  @override
  List<Object?> get props => [url, region, price, currency, inStock];
}

/// A filament of the catalogue. A barcode lookup answers summaries, without
/// the weights, temperatures and stores ([isSummary]).
class ThreeDfpFilament with ValueEquality {
  const ThreeDfpFilament({
    required this.id,
    this.brand,
    this.material,
    this.materialType,
    this.colorName,
    this.rgb,
    this.bambuFilamentId,
    this.discontinued = false,
    this.url,
    this.nominalWeight,
    this.spoolWeight,
    this.stores = const [],
  });

  static ThreeDfpFilament? fromJson(Map<String, dynamic> json) {
    final id = toIntOrNull(json['id']);
    if (id == null) return null;
    final stores = json['stores'];
    return ThreeDfpFilament(
      id: id,
      brand: _text(json['brand_name']),
      material: _text(json['material']),
      materialType: _text(json['material_type']),
      colorName: _text(json['color']),
      rgb: _text(json['rgb']),
      bambuFilamentId: _text(json['bambu_filament_id']),
      discontinued: json['discontinued'] == true,
      url: _text(json['url']),
      nominalWeight: toDoubleOrNull(json['nominal_weight']),
      spoolWeight: toDoubleOrNull(json['spool_weight']),
      stores: [
        if (stores is List)
          for (final store in stores.whereType<Map<String, dynamic>>())
            ?ThreeDfpStore.fromJson(store),
      ],
    );
  }

  final int id;
  final String? brand;
  final String? material;

  /// The variant, our spool's subtype.
  final String? materialType;
  final String? colorName;

  /// `#RRGGBB`.
  final String? rgb;
  final String? bambuFilamentId;
  final bool discontinued;

  /// Its page on 3dfilamentprofiles.com.
  final String? url;
  final double? nominalWeight;

  /// The empty spool's tare.
  final double? spoolWeight;
  final List<ThreeDfpStore> stores;

  /// As the web tells a barcode's summary from a full record.
  bool get isSummary => stores.isEmpty && nominalWeight == null;

  /// "Prusament PLA Basic Galaxy Black".
  String get title =>
      [brand, material, materialType, colorName].nonNulls.join(' ');

  @override
  List<Object?> get props => [
    id,
    brand,
    material,
    materialType,
    colorName,
    rgb,
    bambuFilamentId,
    discontinued,
    url,
    nominalWeight,
    spoolWeight,
    ...stores,
  ];
}

/// The page of a filament known by its id alone.
String threeDfpFilamentPage(int id) =>
    'https://3dfilamentprofiles.com/filament/details/$id';
