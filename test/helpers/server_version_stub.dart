import 'package:http_mock_adapter/http_mock_adapter.dart';

/// Answers `GET /updates/version` with [version]. [repo] names the server's
/// flavor, which decides whether the version number is trusted at all: the
/// default is a Bambuddy, because most files here want its version table.
void stubServerVersion(
  DioAdapter adapter,
  String version, {
  String repo = 'maziggy/bambuddy',
}) => adapter.onGet(
  '/api/v1/updates/version',
  (s) => s.reply(200, {'version': version, 'repo': repo}),
);
