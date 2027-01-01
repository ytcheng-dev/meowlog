// 帳號的身分確認與 Drive 授權（docs/design/interfaces/account_auth.md）
// 是 api 的依賴，畫面不直接使用；Google 的實作：api/google/google_account_auth.dart
abstract interface class AccountAuth {
  // 登入：先確認身分，再請求 Drive 授權，兩步都成功才回傳帳號的 email；
  // 第 2 步失敗時，清掉第 1 步的登入狀態
  // 失敗時拋出 AccountAuthException：canceled、failed
  Future<String> signIn();

  // 登出
  // 失敗時拋出 AccountAuthException：failed
  Future<void> signOut();

  // 取得 email 這個帳號的 Drive access token，不顯示任何畫面
  // 失敗時拋出 AccountAuthException：
  //   reauthRequired：無法恢復帳號、帳號與 email 不一致，或授權已失效
  //   failed：其他失敗
  Future<String> getDriveAccessToken({required String email});

  // 清掉手機上暫存的 accessToken，不顯示任何畫面
  // 用在 Drive 回報 token 已失效（401）時；手機上的暫存不會自己發現 token 被撤銷
  // 失敗時拋出 AccountAuthException：
  //   failed
  Future<void> clearDriveAccessToken({required String accessToken});
}

enum AccountAuthErrorCode {
  canceled('使用者關掉帳號選擇畫面，或拒絕 Drive 授權'),
  failed('登入、登出或取得授權失敗'),
  reauthRequired('需要重新登入：無法恢復帳號、帳號不一致，或授權已失效');

  const AccountAuthErrorCode(this.message);

  final String message;
}

class AccountAuthException implements Exception {
  const AccountAuthException(this.code, {this.detail});

  final AccountAuthErrorCode code;
  final String? detail;

  @override
  String toString() {
    String msg = 'AccountAuthException($code) ${code.message}';

    if (detail != null) {
      msg += ' ($detail)';
    }

    return msg;
  }
}
