import 'dart:async';

import 'package:google_sign_in/google_sign_in.dart';

// api/google/google_account_auth 測試用的假 GoogleSignIn（從 GoogleAccountAuth 的建構子注入）
// 每個方法：記錄參數；xxxError 不是 null 時拋出，否則回傳 xxxResult
// 測試用不到的成員一律拋 UnimplementedError
class FakeGoogleSignIn implements GoogleSignIn {
  // initialize：記錄參數；initializeGate 不是 null 時，等它完成才回應（測試初始化尚未完成時的呼叫）
  final List<({String? clientId, String? serverClientId, String? nonce, String? hostedDomain})> initializeCalls = [];
  Object? initializeError;
  Completer<void>? initializeGate;

  // authenticate：記錄 scopeHint；測試在 setUp 指定 authenticateResult
  final List<List<String>> authenticateCalls = [];
  late GoogleSignInAccount authenticateResult;
  Object? authenticateError;

  // attemptLightweightAuthentication：記錄 reportAllExceptions；回傳值可以是 null（無法恢復帳號）
  final List<bool> attemptLightweightAuthenticationCalls = [];
  GoogleSignInAccount? attemptLightweightAuthenticationResult;
  Object? attemptLightweightAuthenticationError;

  // signOut：記錄呼叫次數
  int signOutCalls = 0;
  Object? signOutError;

  // authorizationClient：測試在建立時指定（clearDriveAccessToken 透過它清 token）
  @override
  late GoogleSignInAuthorizationClient authorizationClient;

  @override
  Future<void> initialize({String? clientId, String? serverClientId, String? nonce, String? hostedDomain}) async {
    initializeCalls.add((clientId: clientId, serverClientId: serverClientId, nonce: nonce, hostedDomain: hostedDomain));

    final Completer<void>? gate = initializeGate;
    if (gate != null) await gate.future;

    final Object? error = initializeError;
    if (error != null) throw error;
  }

  @override
  Future<GoogleSignInAccount> authenticate({List<String> scopeHint = const <String>[]}) async {
    authenticateCalls.add(scopeHint);

    final Object? error = authenticateError;
    if (error != null) throw error;

    return authenticateResult;
  }

  @override
  Future<GoogleSignInAccount?>? attemptLightweightAuthentication({bool reportAllExceptions = false}) async {
    attemptLightweightAuthenticationCalls.add(reportAllExceptions);

    final Object? error = attemptLightweightAuthenticationError;
    if (error != null) throw error;

    return attemptLightweightAuthenticationResult;
  }

  @override
  Future<void> signOut() async {
    signOutCalls++;

    final Object? error = signOutError;
    if (error != null) throw error;
  }

  @override
  Stream<GoogleSignInAuthenticationEvent> get authenticationEvents => throw UnimplementedError();

  @override
  bool supportsAuthenticate() => throw UnimplementedError();

  @override
  bool authorizationRequiresUserInteraction() => throw UnimplementedError();

  @override
  Future<void> disconnect() => throw UnimplementedError();
}

// 假的帳號：GoogleSignInAccount 標了 @immutable，欄位都要是 final
class FakeGoogleSignInAccount implements GoogleSignInAccount {
  const FakeGoogleSignInAccount({
    required this.email,
    required this.authorizationClient,
    this.id = 'fake-id',
    this.displayName,
    this.photoUrl,
  });

  @override
  final String email;

  @override
  final GoogleSignInAuthorizationClient authorizationClient;

  @override
  final String id;

  @override
  final String? displayName;

  @override
  final String? photoUrl;

  @override
  GoogleSignInAuthentication get authentication => throw UnimplementedError();
}

// 假的授權 client：由 FakeGoogleSignInAccount 與 FakeGoogleSignIn 的 authorizationClient 提供
class FakeGoogleSignInAuthorizationClient implements GoogleSignInAuthorizationClient {
  // authorizeScopes：記錄 scopes
  final List<List<String>> authorizeScopesCalls = [];
  GoogleSignInClientAuthorization authorizeScopesResult = const GoogleSignInClientAuthorization(accessToken: 'fake-access-token');
  Object? authorizeScopesError;

  // authorizationForScopes：記錄 scopes；回傳值可以是 null（授權已失效）
  final List<List<String>> authorizationForScopesCalls = [];
  GoogleSignInClientAuthorization? authorizationForScopesResult = const GoogleSignInClientAuthorization(accessToken: 'fake-access-token');
  Object? authorizationForScopesError;

  // clearAuthorizationToken：記錄 accessToken
  final List<String> clearAuthorizationTokenCalls = [];
  Object? clearAuthorizationTokenError;

  @override
  Future<GoogleSignInClientAuthorization> authorizeScopes(List<String> scopes) async {
    authorizeScopesCalls.add(scopes);

    final Object? error = authorizeScopesError;
    if (error != null) throw error;

    return authorizeScopesResult;
  }

  @override
  Future<GoogleSignInClientAuthorization?> authorizationForScopes(List<String> scopes) async {
    authorizationForScopesCalls.add(scopes);

    final Object? error = authorizationForScopesError;
    if (error != null) throw error;

    return authorizationForScopesResult;
  }

  @override
  Future<void> clearAuthorizationToken({required String accessToken}) async {
    clearAuthorizationTokenCalls.add(accessToken);

    final Object? error = clearAuthorizationTokenError;
    if (error != null) throw error;
  }

  @override
  Future<Map<String, String>?> authorizationHeaders(List<String> scopes, {bool promptIfNecessary = false}) => throw UnimplementedError();

  @override
  Future<GoogleSignInServerAuthorization?> authorizeServer(List<String> scopes) => throw UnimplementedError();
}
