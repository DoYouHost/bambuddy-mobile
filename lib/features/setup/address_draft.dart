import 'package:app_gateway/app_gateway.dart';
import 'package:app_util/app_util.dart' show CustomCa;
import 'package:flutter/foundation.dart';

import '../../core/api/client_cert.dart';
import '../../core/api/tls_overrides.dart' show TlsIdentity;
import '../../core/settings/server_profile.dart' show AuthMode;

/// The certificates and gateway credential of an address that is being edited:
/// stored together with the address, or dropped with it.
class AddressDraft extends ValueNotifier<TlsIdentity> {
  AddressDraft(this.saved, {this.authMode}) : super(saved);

  /// How the server the address is of is signed in to.
  final AuthMode? authMode;

  /// As they are stored now.
  final TlsIdentity saved;

  /// Also true for the same credential given again, which is what a person does
  /// once the gateway was fixed.
  bool edgeGiven = false;

  bool get certificatesChanged =>
      value.ca != saved.ca || value.cert != saved.cert;

  void setCa(CustomCa? ca) =>
      value = (ca: ca, cert: value.cert, edge: value.edge);

  void setCert(ClientCert? cert) =>
      value = (ca: value.ca, cert: cert, edge: value.edge);

  void setEdge(GatewayCredential? edge) {
    edgeGiven = true;
    value = (ca: value.ca, cert: value.cert, edge: edge);
  }
}
