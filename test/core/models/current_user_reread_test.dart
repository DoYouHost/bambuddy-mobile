import 'package:bambuddy_mobile/core/ams/filament_scope.dart';
import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/core/models/current_user.dart';
import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/data/account_repository.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers.dart';

/// `/auth/me` answering the next of [answers]; null is a read that fails.
class _Account extends AccountRepository {
  _Account(this.answers) : super(Dio());

  final List<CurrentUser?> answers;
  int reads = 0;

  @override
  Future<CurrentUser> me() async =>
      answers[reads++] ??
      (throw const NetworkException(AppErrorCode.connectionError));
}

CurrentUser _user({bool limited = true}) => CurrentUser(
  id: 5,
  username: 'u',
  isAdmin: false,
  filamentPolicies: limited ? const [FilamentPolicy(mode: 'allow')] : null,
);

void main() {
  Future<(ProviderContainer, _Account)> signedIn(
    List<CurrentUser?> answers,
  ) async {
    final account = _Account(answers);
    final container = ProviderContainer(
      retry: neverRetry,
      overrides: [
        fakeServerProfileOverride(authMode: AuthMode.jwt),
        accountRepositoryProvider.overrideWithValue(account),
      ],
    );
    addTearDown(container.dispose);
    await container.read(currentUserProvider.future);
    return (container, account);
  }

  Future<void> reread(ProviderContainer c) =>
      c.read(currentUserProvider.notifier).rereadFilamentRules();

  test('a rule lifted on the server is lifted here', () async {
    final (c, _) = await signedIn([_user(), _user(limited: false)]);
    expect(c.read(filamentPoliciesProvider), isNotNull);

    await reread(c);

    expect(c.read(filamentPoliciesProvider), isNull);
  });

  test('a read that fails keeps the rules', () async {
    final (c, _) = await signedIn([_user(), null]);

    await reread(c);

    expect(c.read(filamentPoliciesProvider), isNotNull);
    expect(c.read(currentUserProvider).hasError, isFalse);
  });

  test('a limit set since the app started is picked up', () async {
    final (c, _) = await signedIn([_user(limited: false), _user()]);

    await reread(c);

    expect(c.read(filamentPoliciesProvider), isNotNull);
  });
}
