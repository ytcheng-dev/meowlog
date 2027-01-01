import 'package:clock/clock.dart';
import 'package:uuid/uuid.dart';

import './errors/api_error_code.dart';
import './errors/api_exception.dart';
import './util/guard.dart';

import '../entity/sync_meta_entity.dart';
import '../entity/cat_entity.dart';
import '../entity/database_info_entity.dart';
import '../interfaces/account_auth.dart';
import '../interfaces/backup_storage.dart';
import '../interfaces/local_database_file.dart';
import '../models/sync_meta.dart';

export './errors/api_exception.dart' show ApiException;
export './errors/api_error_code.dart' show ApiErrorCode, CommonErrorCode, SyncErrorCode;

class SyncApi {
  SyncApi({
    required this._syncMetaEntity,
    required this._catEntity,
    required this._databaseInfoEntity,
    required this._accountAuth,
    required this._backupStorage,
    required this._localDatabaseFile,
  });

  // syncMetas 只有一筆，syncMetaID 固定是 1
  static const int _syncMetaID = 1;

  // 備份檔格式版本（BackupProperties.formatVersion）
  static const int _backupFormatVersion = 1;

  final SyncMetaEntity _syncMetaEntity;
  final CatEntity _catEntity;
  final DatabaseInfoEntity _databaseInfoEntity;
  final AccountAuth _accountAuth;
  final BackupStorage _backupStorage;
  final LocalDatabaseFile _localDatabaseFile;

  Future<SyncMeta> view() {
    return guardApiCall(() => _view());
  }

  Future<String> signIn() {
    return guardApiCall(() => _signIn());
  }

  Future<SyncComparison> compareWithCloud() {
    return guardApiCall(() => _compareWithCloud());
  }

  Future<void> upload({required String? expectedCloudBackupID}) {
    return guardApiCall(() => _upload(expectedCloudBackupID: expectedCloudBackupID));
  }

  Future<void> restore({required String expectedCloudBackupID}) {
    return guardApiCall(() => _restore(expectedCloudBackupID: expectedCloudBackupID));
  }

  Future<void> markSynced({required String expectedCloudBackupID}) {
    return guardApiCall(() => _markSynced(expectedCloudBackupID: expectedCloudBackupID));
  }

  Future<bool> hasUnsyncedChanges() {
    return guardApiCall(() => _hasUnsyncedChanges());
  }

  Future<void> signOut() {
    return guardApiCall(() => _signOut());
  }

  Future<SyncMeta> _view() async {
    // checkIn
    // checkArguments

    // checkPermission
    final SyncMeta syncMeta = await _requireSyncMeta();

    // run
    return syncMeta;
  }

  Future<String> _signIn() async {
    // checkIn
    // checkArguments

    // checkPermission
    final SyncMeta syncMeta = await _requireSyncMeta();

    if (syncMeta.googleAccountEmail != null) {
      throw const ApiException(SyncErrorCode.alreadySignedIn);
    }

    // run
    final String email = await _callInterface(_accountAuth.signIn);

    // 寫入失敗時，回復 Google 那一邊的登入狀態
    final int count;
    try {
      count = await _syncMetaEntity.update(_syncMetaID, googleAccountEmail: email);
    }
    catch (_) {
      await _signOutIgnoringError();
      rethrow;  // 由 guardApiCall 轉成 internal，並在開發模式下印出原始錯誤
    }

    if (count != 1) {
      await _signOutIgnoringError();
      throw const ApiException(CommonErrorCode.internal);
    }

    return email;
  }

  Future<SyncComparison> _compareWithCloud() async {
    // checkIn
    // checkArguments

    // checkPermission
    final SyncMeta syncMeta = await _requireSyncMeta();
    final String email = _requireSignedIn(syncMeta);

    final BackupProperties? cloud = await _callInterface(() => _backupStorage.find(email: email));
    _checkNotNewerVersion(cloud);

    // run
    final int catCount = (await _catEntity.list()).length;

    return SyncComparison(
      suggestedAction: _suggestAction(syncMeta, cloud),
      local: LocalSyncSummary(localModifiedAt: syncMeta.localModifiedAt, catCount: catCount),
      cloud: cloud == null ? null : CloudBackupSummary(backupID: cloud.backupID, uploadedAt: cloud.uploadedAt, catCount: cloud.catCount),
    );
  }

  Future<void> _upload({required String? expectedCloudBackupID}) async {
    // checkIn
    // checkArguments

    // checkPermission
    final SyncMeta syncMeta = await _requireSyncMeta();
    final String email = _requireSignedIn(syncMeta);

    final BackupProperties? cloud = await _callInterface(() => _backupStorage.find(email: email));
    _checkCloudBackupID(cloud, expectedCloudBackupID);
    _checkNotNewerVersion(cloud);

    // run
    // 貓的數量在快照之前算
    final int catCount = (await _catEntity.list()).length;

    // uploadedAt 和 lastSyncedAt 用同一個時間
    final DateTime now = clock.now().toUtc();
    final String backupID = const Uuid().v4();

    final BackupProperties properties = BackupProperties(
      formatVersion: _backupFormatVersion,
      schemaVersion: _databaseInfoEntity.schemaVersion,
      backupID: backupID,
      uploadedAt: now,
      catCount: catCount,
    );

    // action 拋出的 BackupStorageException 原樣拋出，所以整個包起來，一次轉換兩種介面的例外
    await _callInterface(() => _localDatabaseFile.withSnapshot(
      (snapshot) => _backupStorage.upload(email: email, file: snapshot, properties: properties)
    ));

    // localModifiedAt 不變
    final int count = await _syncMetaEntity.update(_syncMetaID, lastSyncedAt: now, lastBackupID: backupID);
    if (count != 1) throw const ApiException(CommonErrorCode.internal);
  }

  Future<void> _restore({required String expectedCloudBackupID}) async {
    // checkIn
    // checkArguments

    // checkPermission
    final SyncMeta syncMeta = await _requireSyncMeta();
    final String email = _requireSignedIn(syncMeta);

    final BackupProperties? cloud = await _callInterface(() => _backupStorage.find(email: email));
    _checkCloudBackupID(cloud, expectedCloudBackupID);
    _checkNotNewerVersion(cloud);

    // run
    final DateTime restoredAt = clock.now().toUtc();

    // syncMetas 由 LocalDatabaseFile.restore() 在暫存檔上改寫，不另外更新
    // download 拋出的 BackupStorageException 原樣拋出，所以整個包起來，一次轉換兩種介面的例外
    await _callInterface(() => _localDatabaseFile.restore(
      download: (destination) => _backupStorage.download(email: email, destination: destination),
      googleAccountEmail: email,
      backupID: expectedCloudBackupID,
      restoredAt: restoredAt,
    ));

    // 還原會作廢 appDatabaseProvider，手上的 entity 綁定的是已關閉的舊本機資料庫，之後不可以再使用
  }

  Future<void> _markSynced({required String expectedCloudBackupID}) async {
    // checkIn
    // checkArguments

    // checkPermission
    final SyncMeta syncMeta = await _requireSyncMeta();
    final String email = _requireSignedIn(syncMeta);

    final BackupProperties? cloud = await _callInterface(() => _backupStorage.find(email: email));
    _checkCloudBackupID(cloud, expectedCloudBackupID);

    // 寫入最後同步時間等於宣告兩邊一致，所以重新確認建議的動作
    // 不檢查版本，因為建議的動作是 none 時，雲端那一份就是這支手機上傳或還原的
    if (_suggestAction(syncMeta, cloud) != SuggestedSyncAction.none) {
      throw const ApiException(SyncErrorCode.comparisonOutdated);
    }

    // run
    final int count = await _syncMetaEntity.update(_syncMetaID, lastSyncedAt: clock.now().toUtc());
    if (count != 1) throw const ApiException(CommonErrorCode.internal);
  }

  Future<bool> _hasUnsyncedChanges() async {
    // checkIn
    // checkArguments

    // checkPermission
    final SyncMeta syncMeta = await _requireSyncMeta();

    // run
    return _hasLocalChanges(syncMeta);
  }

  Future<void> _signOut() async {
    // checkIn
    // checkArguments

    // checkPermission
    final SyncMeta syncMeta = await _requireSyncMeta();
    _requireSignedIn(syncMeta);

    // run
    // 只清除這 3 個欄位，localModifiedAt 保留
    final int count = await _syncMetaEntity.update(_syncMetaID,
                                                   clearGoogleAccountEmail: true,
                                                   clearLastSyncedAt: true,
                                                   clearLastBackupID: true);
    if (count != 1) throw const ApiException(CommonErrorCode.internal);

    // App 是否登入以 syncMetas.googleAccountEmail 為準，Google 那一邊登出失敗時忽略
    await _signOutIgnoringError();
  }

  // 使用：final SyncMeta syncMeta = await _requireSyncMeta();
  // 那一筆在建立資料庫時就寫入，查不到代表資料庫有問題
  Future<SyncMeta> _requireSyncMeta() async {
    final SyncMeta? syncMeta = await _syncMetaEntity.query(_syncMetaID);
    if (syncMeta == null) throw const ApiException(CommonErrorCode.internal);
    return syncMeta;
  }

  // 已登入時回傳登入的 email
  String _requireSignedIn(SyncMeta syncMeta) {
    final String? email = syncMeta.googleAccountEmail;
    if (email == null) throw const ApiException(SyncErrorCode.notSignedIn);
    return email;
  }

  // 確認比較之後雲端沒有被換掉；雲端沒有備份時，雲端的 backupID 視為 null
  void _checkCloudBackupID(BackupProperties? cloud, String? expectedCloudBackupID) {
    if (cloud?.backupID != expectedCloudBackupID) {
      throw const ApiException(SyncErrorCode.comparisonOutdated);
    }
  }

  // 雲端備份是較新版本的 App 建立的時候拋出 newerVersion；雲端沒有備份時不檢查
  void _checkNotNewerVersion(BackupProperties? cloud) {
    if (cloud != null && cloud.schemaVersion > _databaseInfoEntity.schemaVersion) {
      throw const ApiException(SyncErrorCode.newerVersion);
    }
  }

  // 「同步的判斷」的「本機有變動」
  bool _hasLocalChanges(SyncMeta syncMeta) {
    final DateTime? localModifiedAt = syncMeta.localModifiedAt;
    final DateTime? lastSyncedAt = syncMeta.lastSyncedAt;

    if (localModifiedAt == null) return false;
    return lastSyncedAt == null || lastSyncedAt.isBefore(localModifiedAt);
  }

  // 「同步的判斷」的建議的動作：依表格由上往下，符合的第一列就是結果
  SuggestedSyncAction _suggestAction(SyncMeta syncMeta, BackupProperties? cloud) {
    if (cloud == null) return SuggestedSyncAction.upload;
    if (syncMeta.lastBackupID == null) return SuggestedSyncAction.choose;

    final bool localChanged = _hasLocalChanges(syncMeta);
    final bool cloudChanged = cloud.backupID != syncMeta.lastBackupID;

    return switch ((localChanged, cloudChanged)) {
      (false, false) => SuggestedSyncAction.none,
      (true, false) => SuggestedSyncAction.upload,
      (false, true) => SuggestedSyncAction.restore,
      (true, true) => SuggestedSyncAction.choose,
    };
  }

  // 呼叫介面，把介面的例外轉成 ApiException（sync.md 的「錯誤的轉換」）
  // 表格以外的錯誤原樣拋出，由 guardApiCall 轉成 internal
  Future<T> _callInterface<T>(Future<T> Function() call) async {
    try {
      return await call();
    }
    on AccountAuthException catch (e) {
      throw ApiException(switch (e.code) {
        AccountAuthErrorCode.canceled => SyncErrorCode.signInCanceled,
        AccountAuthErrorCode.failed => CommonErrorCode.internal,
        // 只由 getDriveAccessToken 拋出，SyncApi 不會直接收到；不在表格裡，視為 internal
        AccountAuthErrorCode.reauthRequired => CommonErrorCode.internal,
      });
    }
    on BackupStorageException catch (e) {
      throw ApiException(switch (e.code) {
        BackupStorageErrorCode.network => SyncErrorCode.network,
        BackupStorageErrorCode.reauthRequired => SyncErrorCode.reauthRequired,
        BackupStorageErrorCode.failed => CommonErrorCode.internal,
      });
    }
    on LocalDatabaseFileException catch (e) {
      throw ApiException(switch (e.code) {
        LocalDatabaseFileErrorCode.newerVersion => SyncErrorCode.newerVersion,
        LocalDatabaseFileErrorCode.failed => CommonErrorCode.internal,
      });
    }
  }

  // 呼叫 AccountAuth.signOut()，失敗時忽略
  Future<void> _signOutIgnoringError() async {
    try {
      await _accountAuth.signOut();
    }
    catch (_) {
      // 忽略
    }
  }
}

// SyncApi.compareWithCloud() 的回傳值（docs/design/api/sync.md 的「回傳值的類別」）
class SyncComparison {
  const SyncComparison({
    required this.suggestedAction,
    required this.local,
    required this.cloud,
  });

  // 建議的動作
  final SuggestedSyncAction suggestedAction;
  // 本機摘要
  final LocalSyncSummary local;
  // 雲端備份摘要；雲端沒有備份時是 null
  final CloudBackupSummary? cloud;
}

// 建議的動作
enum SuggestedSyncAction {
  // 上傳：接著呼叫 SyncApi.upload()
  upload,
  // 還原：接著呼叫 SyncApi.restore()
  restore,
  // 兩邊都沒有變動，不傳輸：接著呼叫 SyncApi.markSynced()
  none,
  // 請使用者選擇要保留哪一份：依使用者的選擇，呼叫 SyncApi.upload() 或 SyncApi.restore()
  choose,
}

class LocalSyncSummary {
  const LocalSyncSummary({
    required this.localModifiedAt,
    required this.catCount,
  });

  // 本機最後修改時間，UTC；null 表示安裝後還沒有任何變動
  final DateTime? localModifiedAt;
  // 貓的數量，包括已封存的貓
  final int catCount;
}

// 不直接回傳 BackupProperties，因為它是 api 和備份介面之間的型別
class CloudBackupSummary {
  const CloudBackupSummary({
    required this.backupID,
    required this.uploadedAt,
    required this.catCount,
  });

  // 雲端的 backupID；呼叫 upload、restore、markSynced 時當成參數 expectedCloudBackupID 傳回
  final String backupID;
  // 上傳時間，UTC；是上傳那台裝置的時鐘，只用來顯示，不用來比較先後
  final DateTime uploadedAt;
  // 上傳時貓的數量，包括已封存的貓
  final int catCount;
}
