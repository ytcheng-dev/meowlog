import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../interfaces/account_auth.dart';

import 'google_oauth_config.dart';

// 帳號的身分確認與 Drive 授權的 Google 實作（介面：interfaces/account_auth.dart）
// GoogleSignIn.instance 整個 App 只能 initialize 一次，所以 App 中只透過 accountAuthProvider 建立這個類別
class GoogleAccountAuth implements AccountAuth {
  GoogleAccountAuth({
    required this._serverClientId,
    GoogleSignIn? googleSignIn})
    : _googleSignIn = googleSignIn ?? GoogleSignIn.instance;

  final String _serverClientId;
  final GoogleSignIn _googleSignIn;

  Future<void>? _initialization;

  @override
  Future<String> signIn() async {
    final GoogleSignInAccount account;

    try{
      await _ensureInitialized();
      account = await _googleSignIn.authenticate(); // 展開選擇帳號畫面
    }
    catch(e) {
      throw _handleError(e, interactive: true);
    }
    
    try{
      await account.authorizationClient.authorizeScopes(googleDriveScopes);   // 展開請求 scope 畫面
    }
    catch(e) {
      // 請求失敗要清除登入狀態
      try{
        await signOut();
      }
      catch(signOutError) {
        // signOut 會處理錯誤，這裡不需要處理了
      }

      throw _handleError(e, interactive: true);
    }

    return account.email;
  }

  @override
  Future<void> signOut() async {
    try{
      await _ensureInitialized();
      await _googleSignIn.signOut();
    }
    catch(e) {
      throw _handleError(e);
    }
  }

  @override
  Future<String> getDriveAccessToken({required String email}) async {
    final GoogleSignInAccount? account;
    try{
      await _ensureInitialized();

      account = await _googleSignIn.attemptLightweightAuthentication();

      if (account == null) {
        throw const AccountAuthException(AccountAuthErrorCode.reauthRequired, detail: '無法恢復帳號');
      }
      if (account.email != email) {
        throw const AccountAuthException(AccountAuthErrorCode.reauthRequired, detail: '帳號不一致');
      }

      final auth = await account.authorizationClient.authorizationForScopes(googleDriveScopes);
      if (auth == null) {
        throw const AccountAuthException(AccountAuthErrorCode.reauthRequired, detail: '授權已失效');
      }

      return auth.accessToken;
    }
    on AccountAuthException {
      rethrow;
    }
    catch(e) {
      throw _handleError(e);
    }
  }

  @override
  Future<void> clearDriveAccessToken({required String accessToken}) async {
    try {
      await _ensureInitialized();

      await _googleSignIn.authorizationClient.clearAuthorizationToken(accessToken: accessToken);
    }
    catch(e) {
      throw _handleError(e);
    }
  }


  Future<void> _ensureInitialized() {
    return _initialization ??= _googleSignIn.initialize(serverClientId: _serverClientId)
      ..catchError((Object _) {
        _initialization = null;
      });
  }

  // GoogleSignInExceptionCode enum: https://pub.dev/documentation/google_sign_in/latest/google_sign_in/GoogleSignInExceptionCode.html
  // interactive：這次操作是否會跳出畫面讓使用者操作；只有會跳畫面時，canceled 才代表使用者取消，否則轉成 failed
  AccountAuthException _handleError(Object e, {bool interactive = false}) {
    if (kDebugMode) {
      debugPrint(e.toString());
    }
    
    if (e is GoogleSignInException) {
      AccountAuthErrorCode code;
      switch(e.code) {
        case GoogleSignInExceptionCode.unknownError :
        // A catch-all for implemenatations that need to return a code that does not have a corresponding known code.
        code = AccountAuthErrorCode.failed;
        break;
        case GoogleSignInExceptionCode.canceled:
        // The operation was canceled by the user.
        if (interactive) {
          code = AccountAuthErrorCode.canceled;
        }
        else {
          code = AccountAuthErrorCode.failed;
        }
        break;
        case GoogleSignInExceptionCode.interrupted:
        // The operation was interrupted for a reason other than being intentionally canceled by the user.
        code = AccountAuthErrorCode.failed;
        break;
        case GoogleSignInExceptionCode.clientConfigurationError:
        // The client is misconfigured.
        code = AccountAuthErrorCode.failed;
        break;
        case GoogleSignInExceptionCode.providerConfigurationError:
        code = AccountAuthErrorCode.failed;
        // The underlying auth SDK is unavailable or misconfigured.
        break;
        case GoogleSignInExceptionCode.uiUnavailable:
        code = AccountAuthErrorCode.failed;
        // UI needed to be displayed, but could not be.
        break;
        case GoogleSignInExceptionCode.userMismatch:
        code = AccountAuthErrorCode.failed;
        // An operation was attempted on a user who is not the current user, on a platform where the SDK only supports a single user being signed in at a time.
        break;
      }

      return AccountAuthException(code, detail: '${e.code.name}: ${e.description}');
    }
    else {
      return AccountAuthException(AccountAuthErrorCode.failed, detail: e.toString());
    }
  }
}