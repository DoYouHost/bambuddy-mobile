import 'package:bambuddy_mobile/core/api/endpoints.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';

/// Answers the edit form's two writes for printer 1 of these tests: the check
/// (no access code, since none was typed) and the save, which must send [body].
void expectPrinterSave(DioAdapter server, Map<String, Object?> body) => server
  ..onPost(
    Endpoints.printersDiagnostic,
    (s) => s.reply(200, {
      'overall': 'ok',
      'checks': [
        {'id': 'port_mqtt', 'status': 'pass'},
      ],
    }),
    data: {'ip_address': '192.168.4.21', 'serial_number': '01P00A390800000'},
  )
  ..onPatch(
    Endpoints.printer(1),
    (s) => s.reply(200, {'id': 1, 'name': 'X1 Carbon'}),
    data: body,
  );
