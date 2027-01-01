import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../fakes/fake_google_sign_in.dart';

import 'package:meowlog/interfaces/account_auth.dart';

import 'package:meowlog/api/google/google_account_auth.dart';

const String _serverClientId = 'test-server-client-id';
const String _email = 'cat@example.com';
const List<String> _driveScopes = ['https://www.googleapis.com/auth/drive.appdata'];

typedef _Fixture = ({
  GoogleAccountAuth auth,
  FakeGoogleSignIn googleSignIn,
  FakeGoogleSignInAuthorizationClient client,
  FakeGoogleSignInAuthorizationClient signInClient,
});

// 建立被測的 GoogleAccountAuth 與注入的假實作；authenticate、attemptLightweightAuthentication 都回傳 email 為 _email 的帳號
// client 是帳號上的授權 client；signInClient 是 GoogleSignIn 上的授權 client，兩者分開，用來確認實作用的是哪一個
_Fixture _create() {
  final FakeGoogleSignInAuthorizationClient client = FakeGoogleSignInAuthorizationClient();
  final FakeGoogleSignInAuthorizationClient signInClient = FakeGoogleSignInAuthorizationClient();
  final FakeGoogleSignInAccount account = FakeGoogleSignInAccount(email: _email, authorizationClient: client);
  final FakeGoogleSignIn googleSignIn = FakeGoogleSignIn()
    ..authenticateResult = account
    ..attemptLightweightAuthenticationResult = account
    ..authorizationClient = signInClient;

  return (
    auth: GoogleAccountAuth(serverClientId: _serverClientId, googleSignIn: googleSignIn),
    googleSignIn: googleSignIn,
    client: client,
    signInClient: signInClient,
  );
}

// 拋出 code 的 AccountAuthException；有指定 detail 時一併比對（可以是值或 Matcher）
Matcher _throwsAuth(AccountAuthErrorCode code, {Object? detail}) {
  return throwsA(isA<AccountAuthException>()
    .having((e) => e.code, 'code', code)
    .having((e) => e.detail, 'detail', detail ?? anything));
}

void main() {
  group('api/google/google_account_auth', () {
    testInitialize();
    testSignIn();
    testSignOut();
    testGetDriveAccessToken();
    testClearDriveAccessToken();
  });
}

void testInitialize() {
  group('initialize', () {
    test('第一次呼叫 signIn()：以 serverClientId 呼叫 initialize()', () async {
      final _Fixture f = _create();

      await f.auth.signIn();

      expect(f.googleSignIn.initializeCalls.length, 1);
      expect(f.googleSignIn.initializeCalls.single.serverClientId, _serverClientId);
    });

    test('第一次呼叫 signOut()：以 serverClientId 呼叫 initialize()', () async {
      final _Fixture f = _create();

      await f.auth.signOut();

      expect(f.googleSignIn.initializeCalls.length, 1);
      expect(f.googleSignIn.initializeCalls.single.serverClientId, _serverClientId);
    });

    test('第一次呼叫 getDriveAccessToken()：以 serverClientId 呼叫 initialize()', () async {
      final _Fixture f = _create();

      await f.auth.getDriveAccessToken(email: _email);

      expect(f.googleSignIn.initializeCalls.length, 1);
      expect(f.googleSignIn.initializeCalls.single.serverClientId, _serverClientId);
    });

    test('第一次呼叫 clearDriveAccessToken()：以 serverClientId 呼叫 initialize()', () async {
      final _Fixture f = _create();

      await f.auth.clearDriveAccessToken(accessToken: 'drive-token');

      expect(f.googleSignIn.initializeCalls.length, 1);
      expect(f.googleSignIn.initializeCalls.single.serverClientId, _serverClientId);
    });

    test('依序多次呼叫：只呼叫一次 initialize()', () async {
      final _Fixture f = _create();

      await f.auth.signIn();
      await f.auth.getDriveAccessToken(email: _email);
      await f.auth.signOut();

      expect(f.googleSignIn.initializeCalls.length, 1);
    });

    test('initialize() 尚未完成時同時呼叫兩個方法：只呼叫一次 initialize()，完成後才繼續', () async {
      final _Fixture f = _create();
      final Completer<void> gate = Completer<void>();
      f.googleSignIn.initializeGate = gate;

      final Future<String> signIn = f.auth.signIn();
      final Future<String> token = f.auth.getDriveAccessToken(email: _email);
      await Future<void>.delayed(Duration.zero);

      expect(f.googleSignIn.initializeCalls.length, 1);
      expect(f.googleSignIn.authenticateCalls, isEmpty);
      expect(f.googleSignIn.attemptLightweightAuthenticationCalls, isEmpty);

      gate.complete();
      await signIn;
      await token;

      expect(f.googleSignIn.initializeCalls.length, 1);
      expect(f.googleSignIn.authenticateCalls.length, 1);
      expect(f.googleSignIn.attemptLightweightAuthenticationCalls.length, 1);
    });

    test('initialize() 失敗：拋 failed，下一次呼叫重新 initialize()', () async {
      final _Fixture f = _create();
      f.googleSignIn.initializeError = const GoogleSignInException(code: GoogleSignInExceptionCode.clientConfigurationError);

      await expectLater(f.auth.signOut(), _throwsAuth(AccountAuthErrorCode.failed));
      expect(f.googleSignIn.initializeCalls.length, 1);
      expect(f.googleSignIn.signOutCalls, 0);

      f.googleSignIn.initializeError = null;
      await f.auth.signOut();

      expect(f.googleSignIn.initializeCalls.length, 2);
      expect(f.googleSignIn.signOutCalls, 1);
    });
  });
}

void testSignIn() {
  group('signIn', () {
    test('成功：authenticate() 後以 drive.appdata 呼叫 authorizeScopes()，回傳 email', () async {
      final _Fixture f = _create();

      final String email = await f.auth.signIn();

      expect(email, _email);
      expect(f.googleSignIn.authenticateCalls.length, 1);
      expect(f.client.authorizeScopesCalls, [_driveScopes]);
      expect(f.googleSignIn.signOutCalls, 0);
    });

    test('authenticate() 拋 canceled：拋 canceled，不呼叫 authorizeScopes()', () async {
      final _Fixture f = _create();
      f.googleSignIn.authenticateError = const GoogleSignInException(code: GoogleSignInExceptionCode.canceled);

      await expectLater(f.auth.signIn(), _throwsAuth(AccountAuthErrorCode.canceled));
      expect(f.client.authorizeScopesCalls, isEmpty);
    });

    for (final GoogleSignInExceptionCode code in GoogleSignInExceptionCode.values) {
      if (code == GoogleSignInExceptionCode.canceled) continue;

      test('authenticate() 拋 ${code.name}：拋 failed，detail 包含 ${code.name}', () async {
        final _Fixture f = _create();
        f.googleSignIn.authenticateError = GoogleSignInException(code: code);

        await expectLater(f.auth.signIn(), _throwsAuth(AccountAuthErrorCode.failed, detail: contains(code.name)));
        expect(f.client.authorizeScopesCalls, isEmpty);
      });
    }

    test('authenticate() 拋非 GoogleSignInException 的例外：拋 failed', () async {
      final _Fixture f = _create();
      f.googleSignIn.authenticateError = StateError('boom');

      await expectLater(f.auth.signIn(), _throwsAuth(AccountAuthErrorCode.failed));
      expect(f.client.authorizeScopesCalls, isEmpty);
    });

    test('authorizeScopes() 拋 canceled：呼叫 signOut()，拋 canceled', () async {
      final _Fixture f = _create();
      f.client.authorizeScopesError = const GoogleSignInException(code: GoogleSignInExceptionCode.canceled);

      await expectLater(f.auth.signIn(), _throwsAuth(AccountAuthErrorCode.canceled));
      expect(f.googleSignIn.signOutCalls, 1);
    });

    test('authorizeScopes() 拋 interrupted：呼叫 signOut()，拋 failed', () async {
      final _Fixture f = _create();
      f.client.authorizeScopesError = const GoogleSignInException(code: GoogleSignInExceptionCode.interrupted);

      await expectLater(f.auth.signIn(), _throwsAuth(AccountAuthErrorCode.failed, detail: contains('interrupted')));
      expect(f.googleSignIn.signOutCalls, 1);
    });

    test('authorizeScopes() 失敗而且 signOut() 也失敗：拋 authorizeScopes() 失敗的原因', () async {
      final _Fixture f = _create();
      f.client.authorizeScopesError = const GoogleSignInException(code: GoogleSignInExceptionCode.canceled);
      f.googleSignIn.signOutError = const GoogleSignInException(code: GoogleSignInExceptionCode.unknownError);

      await expectLater(f.auth.signIn(), _throwsAuth(AccountAuthErrorCode.canceled, detail: contains('canceled')));
      expect(f.googleSignIn.signOutCalls, 1);
    });
  });
}

void testSignOut() {
  group('signOut', () {
    test('成功：呼叫套件的 signOut()', () async {
      final _Fixture f = _create();

      await f.auth.signOut();

      expect(f.googleSignIn.signOutCalls, 1);
    });

    test('套件拋例外：拋 failed', () async {
      final _Fixture f = _create();
      f.googleSignIn.signOutError = const GoogleSignInException(code: GoogleSignInExceptionCode.unknownError);

      await expectLater(f.auth.signOut(), _throwsAuth(AccountAuthErrorCode.failed));
      expect(f.googleSignIn.signOutCalls, 1);
    });

    test('套件拋 canceled（非互動操作）：拋 failed', () async {
      final _Fixture f = _create();
      f.googleSignIn.signOutError = const GoogleSignInException(code: GoogleSignInExceptionCode.canceled);

      await expectLater(f.auth.signOut(), _throwsAuth(AccountAuthErrorCode.failed, detail: contains('canceled')));
      expect(f.googleSignIn.signOutCalls, 1);
    });
  });
}

void testGetDriveAccessToken() {
  group('getDriveAccessToken', () {
    test('成功：以 drive.appdata 呼叫 authorizationForScopes()，回傳 accessToken', () async {
      final _Fixture f = _create();
      f.client.authorizationForScopesResult = const GoogleSignInClientAuthorization(accessToken: 'drive-token');

      final String token = await f.auth.getDriveAccessToken(email: _email);

      expect(token, 'drive-token');
      expect(f.client.authorizationForScopesCalls, [_driveScopes]);
      expect(f.client.authorizeScopesCalls, isEmpty);
    });

    test('attemptLightweightAuthentication() 回傳 null：拋 reauthRequired（無法恢復帳號）', () async {
      final _Fixture f = _create();
      f.googleSignIn.attemptLightweightAuthenticationResult = null;

      await expectLater(f.auth.getDriveAccessToken(email: _email), _throwsAuth(AccountAuthErrorCode.reauthRequired, detail: '無法恢復帳號'));
      expect(f.client.authorizationForScopesCalls, isEmpty);
    });

    test('帳號 email 與參數不一致：拋 reauthRequired（帳號不一致），不呼叫 authorizationForScopes()', () async {
      final _Fixture f = _create();

      await expectLater(f.auth.getDriveAccessToken(email: 'other@example.com'), _throwsAuth(AccountAuthErrorCode.reauthRequired, detail: '帳號不一致'));
      expect(f.client.authorizationForScopesCalls, isEmpty);
    });

    test('authorizationForScopes() 回傳 null：拋 reauthRequired（授權已失效）', () async {
      final _Fixture f = _create();
      f.client.authorizationForScopesResult = null;

      await expectLater(f.auth.getDriveAccessToken(email: _email), _throwsAuth(AccountAuthErrorCode.reauthRequired, detail: '授權已失效'));
    });

    test('attemptLightweightAuthentication() 拋 GoogleSignInException：拋 failed', () async {
      final _Fixture f = _create();
      f.googleSignIn.attemptLightweightAuthenticationError = const GoogleSignInException(code: GoogleSignInExceptionCode.clientConfigurationError);

      await expectLater(f.auth.getDriveAccessToken(email: _email), _throwsAuth(AccountAuthErrorCode.failed));
      expect(f.client.authorizationForScopesCalls, isEmpty);
    });

    test('authorizationForScopes() 拋 GoogleSignInException：拋 failed', () async {
      final _Fixture f = _create();
      f.client.authorizationForScopesError = const GoogleSignInException(code: GoogleSignInExceptionCode.unknownError);

      await expectLater(f.auth.getDriveAccessToken(email: _email), _throwsAuth(AccountAuthErrorCode.failed));
    });

    test('attemptLightweightAuthentication() 拋 canceled（非互動操作）：拋 failed', () async {
      final _Fixture f = _create();
      f.googleSignIn.attemptLightweightAuthenticationError = const GoogleSignInException(code: GoogleSignInExceptionCode.canceled);

      await expectLater(f.auth.getDriveAccessToken(email: _email), _throwsAuth(AccountAuthErrorCode.failed, detail: contains('canceled')));
      expect(f.client.authorizationForScopesCalls, isEmpty);
    });

    test('authorizationForScopes() 拋 canceled（非互動操作）：拋 failed', () async {
      final _Fixture f = _create();
      f.client.authorizationForScopesError = const GoogleSignInException(code: GoogleSignInExceptionCode.canceled);

      await expectLater(f.auth.getDriveAccessToken(email: _email), _throwsAuth(AccountAuthErrorCode.failed, detail: contains('canceled')));
    });
  });
}

void testClearDriveAccessToken() {
  group('clearDriveAccessToken', () {
    test('成功：用傳入的 token 呼叫 clearAuthorizationToken()；不呼叫 attemptLightweightAuthentication()', () async {
      final _Fixture f = _create();

      await f.auth.clearDriveAccessToken(accessToken: 'drive-token');

      expect(f.signInClient.clearAuthorizationTokenCalls, ['drive-token']);
      expect(f.client.clearAuthorizationTokenCalls, isEmpty);
      expect(f.googleSignIn.attemptLightweightAuthenticationCalls, isEmpty);
    });

    test('套件拋 GoogleSignInException：拋 failed', () async {
      final _Fixture f = _create();
      f.signInClient.clearAuthorizationTokenError = const GoogleSignInException(code: GoogleSignInExceptionCode.unknownError);

      await expectLater(f.auth.clearDriveAccessToken(accessToken: 'drive-token'), _throwsAuth(AccountAuthErrorCode.failed));
      expect(f.signInClient.clearAuthorizationTokenCalls.length, 1);
    });

    test('套件拋 canceled（非互動操作）：拋 failed', () async {
      final _Fixture f = _create();
      f.signInClient.clearAuthorizationTokenError = const GoogleSignInException(code: GoogleSignInExceptionCode.canceled);

      await expectLater(f.auth.clearDriveAccessToken(accessToken: 'drive-token'), _throwsAuth(AccountAuthErrorCode.failed, detail: contains('canceled')));
      expect(f.signInClient.clearAuthorizationTokenCalls.length, 1);
    });

    test('套件拋非 GoogleSignInException 的例外：拋 failed', () async {
      final _Fixture f = _create();
      f.signInClient.clearAuthorizationTokenError = StateError('boom');

      await expectLater(f.auth.clearDriveAccessToken(accessToken: 'drive-token'), _throwsAuth(AccountAuthErrorCode.failed));
      expect(f.signInClient.clearAuthorizationTokenCalls.length, 1);
    });
  });
}
