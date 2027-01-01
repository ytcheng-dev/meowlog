import 'dart:async';

import 'package:meowlog/api/sync_api.dart';
import 'package:meowlog/models/sync_meta.dart';

// 畫面測試用的假 SyncApi（畫面實作規範第 5 段）
// 每個方法：記錄呼叫；xxxGate 不是 null 時，等它完成才回應（測試同步中的狀態）；
// xxxError 不是 null 時拋出，否則回傳 xxxResult
class FakeSyncApi implements SyncApi {
  // view：每次呼叫都回傳當下的 viewResult；
  // 測試在操作前換成操作後的資料，畫面重新讀取後版面才會更新
  int viewCalls = 0;
  SyncMeta viewResult = SyncMeta(syncMetaID: 1);
  ApiException? viewError;
  Completer<void>? viewGate;

  int signInCalls = 0;
  String signInResult = 'cat@example.com';
  ApiException? signInError;
  Completer<void>? signInGate;

  // compareWithCloud：會呼叫到的測試一定要設定 compareWithCloudResult
  int compareWithCloudCalls = 0;
  SyncComparison? compareWithCloudResult;
  ApiException? compareWithCloudError;
  Completer<void>? compareWithCloudGate;

  // upload、restore、markSynced：記錄參數 expectedCloudBackupID
  final List<String?> uploadCalls = [];
  ApiException? uploadError;
  Completer<void>? uploadGate;

  final List<String> restoreCalls = [];
  ApiException? restoreError;
  Completer<void>? restoreGate;

  final List<String> markSyncedCalls = [];
  ApiException? markSyncedError;
  Completer<void>? markSyncedGate;

  int hasUnsyncedChangesCalls = 0;
  bool hasUnsyncedChangesResult = false;
  ApiException? hasUnsyncedChangesError;

  int signOutCalls = 0;
  ApiException? signOutError;

  @override
  Future<SyncMeta> view() async {
    viewCalls++;
    await _respond(viewGate, viewError);
    return viewResult;
  }

  @override
  Future<String> signIn() async {
    signInCalls++;
    await _respond(signInGate, signInError);
    return signInResult;
  }

  @override
  Future<SyncComparison> compareWithCloud() async {
    compareWithCloudCalls++;
    await _respond(compareWithCloudGate, compareWithCloudError);
    return compareWithCloudResult!;
  }

  @override
  Future<void> upload({required String? expectedCloudBackupID}) async {
    uploadCalls.add(expectedCloudBackupID);
    await _respond(uploadGate, uploadError);
  }

  @override
  Future<void> restore({required String expectedCloudBackupID}) async {
    restoreCalls.add(expectedCloudBackupID);
    await _respond(restoreGate, restoreError);
  }

  @override
  Future<void> markSynced({required String expectedCloudBackupID}) async {
    markSyncedCalls.add(expectedCloudBackupID);
    await _respond(markSyncedGate, markSyncedError);
  }

  @override
  Future<bool> hasUnsyncedChanges() async {
    hasUnsyncedChangesCalls++;
    await _respond(null, hasUnsyncedChangesError);
    return hasUnsyncedChangesResult;
  }

  @override
  Future<void> signOut() async {
    signOutCalls++;
    await _respond(null, signOutError);
  }

  // gate 不是 null 時等它完成；error 不是 null 時拋出
  Future<void> _respond(Completer<void>? gate, ApiException? error) async {
    if (gate != null) await gate.future;
    if (error != null) throw error;
  }
}
