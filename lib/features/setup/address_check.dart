import 'package:app_server_ui/app_server_ui.dart';

import '../../core/api/gateway_check.dart';
import '../../core/api/tls_overrides.dart' show TlsIdentity;
import '../../core/app_context.dart';
import '../../core/settings/server_profile.dart';

typedef AddressProbe =
    Future<({AddressAnswer answer, String url})> Function(
      String url,
      TlsIdentity identity,
    );

/// One address sheet's tries, and what each address turned out to be: the one
/// reached is kept instead of the one typed.
class AddressCheck {
  AddressCheck(this._probe);

  final AddressProbe _probe;
  final _reached = <String, String>{};

  Future<AddressCheckProblem?> call(String typed, TlsIdentity identity) async {
    final url = ServerProfile.normalizeBaseUrl(typed);
    // Saved, it would turn a real server into the demo.
    if (DemoConfig.isDemoUrl(url)) return AddressCheckProblem.notServer;
    final (:answer, url: reached) = await _probe(url, identity);
    // Kept as typed after all when a later try fails.
    _reached.remove(typed);
    if (answer == AddressAnswer.server) _reached[typed] = reached;
    return switch (answer) {
      AddressAnswer.server => null,
      AddressAnswer.gateway => AddressCheckProblem.gateway,
      AddressAnswer.somethingElse => AddressCheckProblem.notServer,
      AddressAnswer.certificate => AddressCheckProblem.certificate,
      AddressAnswer.none => AddressCheckProblem.noAnswer,
    };
  }

  String toSave(String typed) =>
      _reached[typed] ?? ServerProfile.normalizeBaseUrl(typed);
}
