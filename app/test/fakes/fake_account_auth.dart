import 'package:meowlog/interfaces/account_auth.dart';

// 測試用的假 AccountAuth（從 GoogleDriveBackupStorage 等類別的建構子注入）
// 每個方法：記錄參數；xxxError 不是 null 時拋出，否則回傳 xxxResult
class FakeAccountAuth implements AccountAuth {
  // signIn：沒有參數，記錄呼叫次數
  int signInCalls = 0;
  String signInResult = 'cat@example.com';
  Object? signInError;

  // signOut：記錄呼叫次數
  int signOutCalls = 0;
  Object? signOutError;

  // getDriveAccessToken：記錄 email
  final List<String> getDriveAccessTokenCalls = [];
  String getDriveAccessTokenResult = 'fake-drive-token';
  Object? getDriveAccessTokenError;

  // clearDriveAccessToken：記錄 accessToken
  final List<String> clearDriveAccessTokenCalls = [];
  Object? clearDriveAccessTokenError;

  @override
  Future<String> signIn() async {
    signInCalls++;

    final Object? error = signInError;
    if (error != null) throw error;

    return signInResult;
  }

  @override
  Future<void> signOut() async {
    signOutCalls++;

    final Object? error = signOutError;
    if (error != null) throw error;
  }

  @override
  Future<String> getDriveAccessToken({required String email}) async {
    getDriveAccessTokenCalls.add(email);

    final Object? error = getDriveAccessTokenError;
    if (error != null) throw error;

    return getDriveAccessTokenResult;
  }

  @override
  Future<void> clearDriveAccessToken({required String accessToken}) async {
    clearDriveAccessTokenCalls.add(accessToken);

    final Object? error = clearDriveAccessTokenError;
    if (error != null) throw error;
  }
}
