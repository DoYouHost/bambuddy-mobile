import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/core/api/tls_failure.dart';
import 'package:bambuddy_mobile/l10n/error_messages.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

// The one line a refused certificate gets wherever an error is shown (#90).
void main() {
  group('certFailureText', () {
    test('names the causes it can name', () {
      expect(
        certFailureText(pl, TlsFailure.wrongAddress),
        pl.certCauseWrongAddress,
      );
      expect(certFailureText(pl, TlsFailure.expired), pl.certCauseExpired);
      expect(
        certFailureText(pl, TlsFailure.notYetValid),
        pl.certCauseNotYetValid,
      );
    });

    test('keeps the original line where it can name nothing', () {
      expect(
        certFailureText(pl, TlsFailure.untrustedIssuer),
        pl.errBadCertificate,
      );
      expect(certFailureText(pl, TlsFailure.other), pl.errBadCertificate);
      expect(certFailureText(pl, null), pl.errBadCertificate);
    });
  });

  group('a bad-certificate error', () {
    test('says its cause wherever the error is shown', () {
      const error = NetworkException(
        AppErrorCode.badCertificate,
        tlsFailure: TlsFailure.expired,
      );
      expect(error.localized(pl), pl.certCauseExpired);
    });

    test('with no cause is the original line', () {
      const error = NetworkException(AppErrorCode.badCertificate);
      expect(error.localized(pl), pl.errBadCertificate);
    });

    test('a cause on another kind of error is ignored', () {
      const error = NetworkException(
        AppErrorCode.connectionError,
        tlsFailure: TlsFailure.expired,
      );
      expect(error.localized(pl), pl.errConnection);
    });
  });
}
