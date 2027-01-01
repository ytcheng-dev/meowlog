import 'package:clock/clock.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes/fake_account_auth.dart';
import '../fakes/fake_backup_storage.dart';
import '../fakes/fake_local_database_file.dart';
import '../helper/cat_helper.dart';
import '../helper/sync_meta_helper.dart';

import 'package:meowlog/db/app_database.dart';

import 'package:meowlog/entity/cat_entity.dart';
import 'package:meowlog/entity/database_info_entity.dart';
import 'package:meowlog/entity/sync_meta_entity.dart';

import 'package:meowlog/interfaces/account_auth.dart';
import 'package:meowlog/interfaces/backup_storage.dart';
import 'package:meowlog/interfaces/local_database_file.dart';

import 'package:meowlog/api/errors/api_error_code.dart';
import 'package:meowlog/api/errors/api_exception.dart';

import 'package:meowlog/api/sync_api.dart';

import 'package:meowlog/models/sync_meta.dart';

void main() {
  group('api/sync_api', () {
    late AppDatabase db;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
    });

    tearDown(() async {
      await db.close();
    });

    AppDatabase getDB() {
      return db;
    }

    testView(getDB);
    testSignIn(getDB);
    testCompareWithCloud(getDB);
    testUpload(getDB);
    testRestore(getDB);
    testMarkSynced(getDB);
    testHasUnsyncedChanges(getDB);
    testSignOut(getDB);
  });
}

const int syncMetaID = 1;
// 和 FakeAccountAuth.signInResult 的預設值相同
const String email = 'cat@example.com';
const String backupID = 'backupA';
const String otherBackupID = 'backupB';
final DateTime earlier = DateTime.utc(2026, 10, 1, 8, 30);
final DateTime later = DateTime.utc(2026, 10, 2, 9, 45);

typedef SyncApiFixture = ({SyncApi api, FakeAccountAuth accountAuth, FakeBackupStorage backupStorage, FakeLocalDatabaseFile localDatabaseFile});

// 真的 entity 加上三個假實作；測試再設定假實作的欄位
SyncApiFixture createSyncApi(AppDatabase db) {
  final FakeAccountAuth accountAuth = FakeAccountAuth();
  final FakeBackupStorage backupStorage = FakeBackupStorage();
  final FakeLocalDatabaseFile localDatabaseFile = FakeLocalDatabaseFile();

  final SyncApi api = SyncApi(
    syncMetaEntity: SyncMetaEntity(db),
    catEntity: CatEntity(db),
    databaseInfoEntity: DatabaseInfoEntity(db),
    accountAuth: accountAuth,
    backupStorage: backupStorage,
    localDatabaseFile: localDatabaseFile,
  );

  return (api: api, accountAuth: accountAuth, backupStorage: backupStorage, localDatabaseFile: localDatabaseFile);
}

// 雲端備份的屬性；schemaVersion 預設和 App 相同（1）
BackupProperties cloudBackup({required String backupID, int schemaVersion = 1, DateTime? uploadedAt, int catCount = 3}) {
  return BackupProperties(
    formatVersion: 1,
    schemaVersion: schemaVersion,
    backupID: backupID,
    uploadedAt: uploadedAt ?? DateTime.utc(2026, 10, 3, 10, 15),
    catCount: catCount,
  );
}

// 固定的現在時間；用當地時間，少了 toUtc() 時寫入的值就不是 UTC
final DateTime fixedNow = DateTime.utc(2026, 10, 21, 12, 30).toLocal();
final DateTime fixedNowUtc = DateTime.utc(2026, 10, 21, 12, 30);

// 「不成立時」的錯誤：沒有任何傳輸
void expectNoTransfer(SyncApiFixture f) {
  expect(f.backupStorage.uploadCalls, isEmpty);
  expect(f.backupStorage.downloadCalls, isEmpty);
  expect(f.localDatabaseFile.withSnapshotCalls, equals(0));
  expect(f.localDatabaseFile.restoreCalls, isEmpty);
}

// syncMetas 維持 SyncMetaHelper.setSeedData() 寫入的值
Future<void> expectSyncMetaIsSeed(AppDatabase db) async {
  SyncMetaHelper.expectASyncMeta(await SyncMetaHelper.querySyncMeta(db, syncMetaID),
                                 googleAccountEmail: SyncMetaHelper.seed.googleAccountEmail,
                                 lastSyncedAt: SyncMetaHelper.seed.lastSyncedAt,
                                 localModifiedAt: SyncMetaHelper.seed.localModifiedAt,
                                 lastBackupID: SyncMetaHelper.seed.lastBackupID);
}

void testView(AppDatabase Function() getDB) {
  group('view', () {
    test('回傳那一筆', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      await SyncMetaHelper.setSeedData(db, syncMetaID);

      final SyncMeta res = await f.api.view();

      SyncMetaHelper.expectASyncMeta(res,
                                     syncMetaID: syncMetaID,
                                     googleAccountEmail: SyncMetaHelper.seed.googleAccountEmail,
                                     lastSyncedAt: SyncMetaHelper.seed.lastSyncedAt,
                                     localModifiedAt: SyncMetaHelper.seed.localModifiedAt,
                                     lastBackupID: SyncMetaHelper.seed.lastBackupID);
    });

    test('那一筆不存在', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      await SyncMetaHelper.deleteSyncMeta(db, syncMetaID);

      await expectLater(
        () => f.api.view(),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', CommonErrorCode.internal))
      );
    });
  });
}

void testSignIn(AppDatabase Function() getDB) {
  group('signIn', () {
    test('登入成功', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      final String res = await f.api.signIn();

      expect(res, equals(email));
      expect(f.accountAuth.signInCalls, equals(1));

      SyncMetaHelper.expectASyncMeta(await SyncMetaHelper.querySyncMeta(db, syncMetaID),
                                     googleAccountEmail: email, lastSyncedAt: null, localModifiedAt: null, lastBackupID: null);
    });

    test('已登入', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);
      const String oldEmail = 'old@example.com';

      await SyncMetaHelper.updateSyncMeta(db, syncMetaID, googleAccountEmail: oldEmail);

      await expectLater(
        () => f.api.signIn(),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', SyncErrorCode.alreadySignedIn))
      );

      expect(f.accountAuth.signInCalls, equals(0));
      final SyncMeta? res = await SyncMetaHelper.querySyncMeta(db, syncMetaID);
      expect(res!.googleAccountEmail, equals(oldEmail));
    });

    test('AccountAuth 拋出 canceled', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      f.accountAuth.signInError = const AccountAuthException(AccountAuthErrorCode.canceled);

      await expectLater(
        () => f.api.signIn(),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', SyncErrorCode.signInCanceled))
      );

      final SyncMeta? res = await SyncMetaHelper.querySyncMeta(db, syncMetaID);
      expect(res!.googleAccountEmail, isNull);
    });

    test('AccountAuth 拋出 failed', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      f.accountAuth.signInError = const AccountAuthException(AccountAuthErrorCode.failed);

      await expectLater(
        () => f.api.signIn(),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', CommonErrorCode.internal))
      );

      final SyncMeta? res = await SyncMetaHelper.querySyncMeta(db, syncMetaID);
      expect(res!.googleAccountEmail, isNull);
    });
  });
}

void testCompareWithCloud(AppDatabase Function() getDB) {
  group('compareWithCloud', () {
    // 建議的動作表（sync.md 的「同步的判斷」），由上往下

    test('雲端沒有備份，還沒同步過 → upload', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      await SyncMetaHelper.updateSyncMeta(db, syncMetaID, googleAccountEmail: email);

      final SyncComparison res = await f.api.compareWithCloud();

      expect(res.suggestedAction, equals(SuggestedSyncAction.upload));
    });

    test('雲端沒有備份，已同步過、本機沒有變動 → upload', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      await SyncMetaHelper.updateSyncMeta(db, syncMetaID, googleAccountEmail: email, lastBackupID: backupID, lastSyncedAt: later, localModifiedAt: earlier);

      final SyncComparison res = await f.api.compareWithCloud();

      expect(res.suggestedAction, equals(SuggestedSyncAction.upload));
    });

    test('雲端有備份，還沒同步過、localModifiedAt 是 null → choose', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      await SyncMetaHelper.updateSyncMeta(db, syncMetaID, googleAccountEmail: email);
      f.backupStorage.findResult = cloudBackup(backupID: backupID);

      final SyncComparison res = await f.api.compareWithCloud();

      expect(res.suggestedAction, equals(SuggestedSyncAction.choose));
    });

    test('雲端有備份，還沒同步過、本機有變動 → choose', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      await SyncMetaHelper.updateSyncMeta(db, syncMetaID, googleAccountEmail: email, localModifiedAt: later);
      f.backupStorage.findResult = cloudBackup(backupID: backupID);

      final SyncComparison res = await f.api.compareWithCloud();

      expect(res.suggestedAction, equals(SuggestedSyncAction.choose));
    });

    test('已同步過，localModifiedAt 是 null、雲端沒有變動 → none', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      await SyncMetaHelper.updateSyncMeta(db, syncMetaID, googleAccountEmail: email, lastBackupID: backupID, lastSyncedAt: earlier);
      f.backupStorage.findResult = cloudBackup(backupID: backupID);

      final SyncComparison res = await f.api.compareWithCloud();

      expect(res.suggestedAction, equals(SuggestedSyncAction.none));
    });

    test('已同步過，localModifiedAt 和 lastSyncedAt 相同、雲端沒有變動 → none', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      await SyncMetaHelper.updateSyncMeta(db, syncMetaID, googleAccountEmail: email, lastBackupID: backupID, lastSyncedAt: earlier, localModifiedAt: earlier);
      f.backupStorage.findResult = cloudBackup(backupID: backupID);

      final SyncComparison res = await f.api.compareWithCloud();

      expect(res.suggestedAction, equals(SuggestedSyncAction.none));
    });

    test('已同步過，lastSyncedAt 比 localModifiedAt 晚、雲端沒有變動 → none', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      await SyncMetaHelper.updateSyncMeta(db, syncMetaID, googleAccountEmail: email, lastBackupID: backupID, lastSyncedAt: later, localModifiedAt: earlier);
      f.backupStorage.findResult = cloudBackup(backupID: backupID);

      final SyncComparison res = await f.api.compareWithCloud();

      expect(res.suggestedAction, equals(SuggestedSyncAction.none));
    });

    test('已同步過，lastSyncedAt 比 localModifiedAt 早、雲端沒有變動 → upload', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      await SyncMetaHelper.updateSyncMeta(db, syncMetaID, googleAccountEmail: email, lastBackupID: backupID, lastSyncedAt: earlier, localModifiedAt: later);
      f.backupStorage.findResult = cloudBackup(backupID: backupID);

      final SyncComparison res = await f.api.compareWithCloud();

      expect(res.suggestedAction, equals(SuggestedSyncAction.upload));
    });

    test('已同步過，lastSyncedAt 是 null、localModifiedAt 有值、雲端沒有變動 → upload', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      await SyncMetaHelper.updateSyncMeta(db, syncMetaID, googleAccountEmail: email, lastBackupID: backupID, localModifiedAt: later);
      f.backupStorage.findResult = cloudBackup(backupID: backupID);

      final SyncComparison res = await f.api.compareWithCloud();

      expect(res.suggestedAction, equals(SuggestedSyncAction.upload));
    });

    test('已同步過，本機沒有變動、雲端有變動 → restore', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      await SyncMetaHelper.updateSyncMeta(db, syncMetaID, googleAccountEmail: email, lastBackupID: backupID, lastSyncedAt: later, localModifiedAt: earlier);
      f.backupStorage.findResult = cloudBackup(backupID: otherBackupID);

      final SyncComparison res = await f.api.compareWithCloud();

      expect(res.suggestedAction, equals(SuggestedSyncAction.restore));
    });

    test('已同步過，本機有變動、雲端有變動 → choose', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      await SyncMetaHelper.updateSyncMeta(db, syncMetaID, googleAccountEmail: email, lastBackupID: backupID, lastSyncedAt: earlier, localModifiedAt: later);
      f.backupStorage.findResult = cloudBackup(backupID: otherBackupID);

      final SyncComparison res = await f.api.compareWithCloud();

      expect(res.suggestedAction, equals(SuggestedSyncAction.choose));
    });

    // 回傳的摘要

    test('本機與雲端的摘要', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);
      final DateTime uploadedAt = DateTime.utc(2026, 10, 3, 10, 15);

      // 10 隻貓，其中 5 隻已封存；先新增貓，再設定 syncMetas，避免時間被 trigger 蓋掉
      await CatHelper.setDefaultData(db);
      await SyncMetaHelper.updateSyncMeta(db, syncMetaID, googleAccountEmail: email, lastBackupID: backupID, lastSyncedAt: earlier, localModifiedAt: later);
      f.backupStorage.findResult = cloudBackup(backupID: otherBackupID, uploadedAt: uploadedAt, catCount: 7);

      final SyncComparison res = await f.api.compareWithCloud();

      expect(res.local.localModifiedAt, equals(later));
      expect(res.local.catCount, equals(10));
      expect(res.cloud, isNotNull);
      expect(res.cloud!.backupID, equals(otherBackupID));
      expect(res.cloud!.uploadedAt, equals(uploadedAt));
      expect(res.cloud!.catCount, equals(7));
    });

    test('雲端沒有備份時 cloud 是 null', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      await SyncMetaHelper.updateSyncMeta(db, syncMetaID, googleAccountEmail: email, localModifiedAt: later);

      final SyncComparison res = await f.api.compareWithCloud();

      expect(res.cloud, isNull);
      expect(res.local.localModifiedAt, equals(later));
      expect(res.local.catCount, equals(0));
    });

    // 只比較、不執行

    test('不寫入任何資料', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      await SyncMetaHelper.setSeedData(db, syncMetaID);
      f.backupStorage.findResult = cloudBackup(backupID: otherBackupID);

      await f.api.compareWithCloud();

      SyncMetaHelper.expectASyncMeta(await SyncMetaHelper.querySyncMeta(db, syncMetaID),
                                     googleAccountEmail: SyncMetaHelper.seed.googleAccountEmail,
                                     lastSyncedAt: SyncMetaHelper.seed.lastSyncedAt,
                                     localModifiedAt: SyncMetaHelper.seed.localModifiedAt,
                                     lastBackupID: SyncMetaHelper.seed.lastBackupID);
      expect(f.backupStorage.uploadCalls, isEmpty);
      expect(f.backupStorage.downloadCalls, isEmpty);
      expect(f.localDatabaseFile.withSnapshotCalls, equals(0));
      expect(f.localDatabaseFile.restoreCalls, isEmpty);
    });

    test('用登入的帳號查詢雲端備份', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      await SyncMetaHelper.updateSyncMeta(db, syncMetaID, googleAccountEmail: email);

      await f.api.compareWithCloud();

      expect(f.backupStorage.findCalls, equals([email]));
    });

    // 錯誤

    test('未登入', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      f.backupStorage.findResult = cloudBackup(backupID: backupID);

      await expectLater(
        () => f.api.compareWithCloud(),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', SyncErrorCode.notSignedIn))
      );

      expect(f.backupStorage.findCalls, isEmpty);
    });

    test('雲端備份是較新版本的 App 建立的', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      // 其他條件和「本機有變動、雲端有變動 → choose」相同，確認版本的檢查在建議的動作之前
      await SyncMetaHelper.updateSyncMeta(db, syncMetaID, googleAccountEmail: email, lastBackupID: backupID, lastSyncedAt: earlier, localModifiedAt: later);
      f.backupStorage.findResult = cloudBackup(backupID: otherBackupID, schemaVersion: 2);

      await expectLater(
        () => f.api.compareWithCloud(),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', SyncErrorCode.newerVersion))
      );
    });

    test('BackupStorage 拋出 network', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      await SyncMetaHelper.updateSyncMeta(db, syncMetaID, googleAccountEmail: email);
      f.backupStorage.findError = const BackupStorageException(BackupStorageErrorCode.network);

      await expectLater(
        () => f.api.compareWithCloud(),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', SyncErrorCode.network))
      );
    });

    test('BackupStorage 拋出 reauthRequired', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      await SyncMetaHelper.updateSyncMeta(db, syncMetaID, googleAccountEmail: email);
      f.backupStorage.findError = const BackupStorageException(BackupStorageErrorCode.reauthRequired);

      await expectLater(
        () => f.api.compareWithCloud(),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', SyncErrorCode.reauthRequired))
      );
    });

    test('BackupStorage 拋出 failed', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      await SyncMetaHelper.updateSyncMeta(db, syncMetaID, googleAccountEmail: email);
      f.backupStorage.findError = const BackupStorageException(BackupStorageErrorCode.failed);

      await expectLater(
        () => f.api.compareWithCloud(),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', CommonErrorCode.internal))
      );
    });
  });
}

void testUpload(AppDatabase Function() getDB) {
  group('upload', () {
    test('雲端沒有備份時上傳', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      // 10 隻貓，其中 5 隻已封存；先新增貓，再設定 syncMetas，避免時間被 trigger 蓋掉
      await CatHelper.setDefaultData(db);
      await SyncMetaHelper.updateSyncMeta(db, syncMetaID, googleAccountEmail: email, localModifiedAt: later);

      await withClock(Clock.fixed(fixedNow), () => f.api.upload(expectedCloudBackupID: null));

      expect(f.localDatabaseFile.withSnapshotCalls, equals(1));
      expect(f.backupStorage.uploadCalls, hasLength(1));
      expect(f.backupStorage.uploadCalls[0].email, equals(email));
      // 上傳的是 withSnapshot() 交給 action 的快照
      expect(f.backupStorage.uploadCalls[0].file, same(f.localDatabaseFile.snapshotFile));

      final BackupProperties properties = f.backupStorage.uploadCalls[0].properties;
      expect(properties.formatVersion, equals(1));
      expect(properties.schemaVersion, equals(1));
      expect(properties.uploadedAt, equals(fixedNowUtc));
      expect(properties.uploadedAt.isUtc, isTrue);
      expect(properties.catCount, equals(10));

      // lastSyncedAt 和 uploadedAt 相同、lastBackupID 是上傳的 backupID、localModifiedAt 不變
      SyncMetaHelper.expectASyncMeta(await SyncMetaHelper.querySyncMeta(db, syncMetaID),
                                     googleAccountEmail: email,
                                     lastSyncedAt: fixedNowUtc,
                                     localModifiedAt: later,
                                     lastBackupID: properties.backupID);
    });

    test('雲端有備份，backupID 相符時覆蓋', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      await SyncMetaHelper.updateSyncMeta(db, syncMetaID, googleAccountEmail: email, lastBackupID: backupID, lastSyncedAt: earlier, localModifiedAt: later);
      f.backupStorage.findResult = cloudBackup(backupID: backupID);

      await withClock(Clock.fixed(fixedNow), () => f.api.upload(expectedCloudBackupID: backupID));

      expect(f.backupStorage.uploadCalls, hasLength(1));
      SyncMetaHelper.expectASyncMeta(await SyncMetaHelper.querySyncMeta(db, syncMetaID),
                                     googleAccountEmail: email,
                                     lastSyncedAt: fixedNowUtc,
                                     localModifiedAt: later,
                                     lastBackupID: f.backupStorage.uploadCalls[0].properties.backupID);
    });

    test('兩次上傳的 backupID 不同', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      await SyncMetaHelper.updateSyncMeta(db, syncMetaID, googleAccountEmail: email);

      await f.api.upload(expectedCloudBackupID: null);
      final String firstBackupID = f.backupStorage.uploadCalls[0].properties.backupID;

      // 雲端換成第一次上傳的備份
      f.backupStorage.findResult = f.backupStorage.uploadCalls[0].properties;
      await f.api.upload(expectedCloudBackupID: firstBackupID);

      expect(f.backupStorage.uploadCalls, hasLength(2));
      final String secondBackupID = f.backupStorage.uploadCalls[1].properties.backupID;
      expect(secondBackupID, isNot(equals(firstBackupID)));

      final SyncMeta? res = await SyncMetaHelper.querySyncMeta(db, syncMetaID);
      expect(res!.lastBackupID, equals(secondBackupID));
    });

    test('schemaVersion 是 App 的 schemaVersion', () async {
      final AppDatabase db = getDB();
      final FakeBackupStorage backupStorage = FakeBackupStorage();

      // App 的 schemaVersion 和 formatVersion 都是 1，對調了也測不出來，所以換成其他值
      final SyncApi api = SyncApi(
        syncMetaEntity: SyncMetaEntity(db),
        catEntity: CatEntity(db),
        databaseInfoEntity: _SchemaVersionDatabaseInfoEntity(db, 7),
        accountAuth: FakeAccountAuth(),
        backupStorage: backupStorage,
        localDatabaseFile: FakeLocalDatabaseFile(),
      );

      await SyncMetaHelper.updateSyncMeta(db, syncMetaID, googleAccountEmail: email);

      await api.upload(expectedCloudBackupID: null);

      expect(backupStorage.uploadCalls, hasLength(1));
      expect(backupStorage.uploadCalls[0].properties.formatVersion, equals(1));
      expect(backupStorage.uploadCalls[0].properties.schemaVersion, equals(7));
    });

    // 錯誤：不成立時

    test('雲端有備份，但 backupID 不同', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      await SyncMetaHelper.setSeedData(db, syncMetaID);
      f.backupStorage.findResult = cloudBackup(backupID: otherBackupID);

      await expectLater(
        () => f.api.upload(expectedCloudBackupID: backupID),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', SyncErrorCode.comparisonOutdated))
      );

      expectNoTransfer(f);
      await expectSyncMetaIsSeed(db);
    });

    test('雲端沒有備份，但參數不是 null', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      await SyncMetaHelper.setSeedData(db, syncMetaID);

      await expectLater(
        () => f.api.upload(expectedCloudBackupID: backupID),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', SyncErrorCode.comparisonOutdated))
      );

      expectNoTransfer(f);
      await expectSyncMetaIsSeed(db);
    });

    test('雲端有備份，但參數是 null', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      await SyncMetaHelper.setSeedData(db, syncMetaID);
      f.backupStorage.findResult = cloudBackup(backupID: backupID);

      await expectLater(
        () => f.api.upload(expectedCloudBackupID: null),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', SyncErrorCode.comparisonOutdated))
      );

      expectNoTransfer(f);
      await expectSyncMetaIsSeed(db);
    });

    test('未登入', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      await SyncMetaHelper.updateSyncMeta(db, syncMetaID, lastBackupID: backupID, lastSyncedAt: earlier, localModifiedAt: later);
      f.backupStorage.findResult = cloudBackup(backupID: backupID);

      await expectLater(
        () => f.api.upload(expectedCloudBackupID: backupID),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', SyncErrorCode.notSignedIn))
      );

      expect(f.backupStorage.findCalls, isEmpty);
      expectNoTransfer(f);
      SyncMetaHelper.expectASyncMeta(await SyncMetaHelper.querySyncMeta(db, syncMetaID),
                                     googleAccountEmail: null, lastSyncedAt: earlier, localModifiedAt: later, lastBackupID: backupID);
    });

    test('雲端備份是較新版本的 App 建立的', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      await SyncMetaHelper.setSeedData(db, syncMetaID);
      f.backupStorage.findResult = cloudBackup(backupID: backupID, schemaVersion: 2);

      await expectLater(
        () => f.api.upload(expectedCloudBackupID: backupID),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', SyncErrorCode.newerVersion))
      );

      expectNoTransfer(f);
      await expectSyncMetaIsSeed(db);
    });

    test('backupID 不符，而且雲端備份是較新版本時，先拋 comparisonOutdated', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      await SyncMetaHelper.setSeedData(db, syncMetaID);
      f.backupStorage.findResult = cloudBackup(backupID: otherBackupID, schemaVersion: 2);

      await expectLater(
        () => f.api.upload(expectedCloudBackupID: backupID),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', SyncErrorCode.comparisonOutdated))
      );

      expectNoTransfer(f);
      await expectSyncMetaIsSeed(db);
    });

    test('BackupStorage.find() 拋出 network', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      await SyncMetaHelper.setSeedData(db, syncMetaID);
      f.backupStorage.findError = const BackupStorageException(BackupStorageErrorCode.network);

      await expectLater(
        () => f.api.upload(expectedCloudBackupID: backupID),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', SyncErrorCode.network))
      );

      expectNoTransfer(f);
      await expectSyncMetaIsSeed(db);
    });

    // 錯誤：傳輸之中

    test('BackupStorage.upload() 拋出 network', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      await SyncMetaHelper.setSeedData(db, syncMetaID);
      f.backupStorage.findResult = cloudBackup(backupID: backupID);
      f.backupStorage.uploadError = const BackupStorageException(BackupStorageErrorCode.network);

      await expectLater(
        () => f.api.upload(expectedCloudBackupID: backupID),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', SyncErrorCode.network))
      );

      expect(f.backupStorage.uploadCalls, hasLength(1));
      await expectSyncMetaIsSeed(db);
    });

    test('BackupStorage.upload() 拋出 reauthRequired', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      await SyncMetaHelper.setSeedData(db, syncMetaID);
      f.backupStorage.findResult = cloudBackup(backupID: backupID);
      f.backupStorage.uploadError = const BackupStorageException(BackupStorageErrorCode.reauthRequired);

      await expectLater(
        () => f.api.upload(expectedCloudBackupID: backupID),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', SyncErrorCode.reauthRequired))
      );

      expect(f.backupStorage.uploadCalls, hasLength(1));
      await expectSyncMetaIsSeed(db);
    });

    test('BackupStorage.upload() 拋出 failed', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      await SyncMetaHelper.setSeedData(db, syncMetaID);
      f.backupStorage.findResult = cloudBackup(backupID: backupID);
      f.backupStorage.uploadError = const BackupStorageException(BackupStorageErrorCode.failed);

      await expectLater(
        () => f.api.upload(expectedCloudBackupID: backupID),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', CommonErrorCode.internal))
      );

      expect(f.backupStorage.uploadCalls, hasLength(1));
      await expectSyncMetaIsSeed(db);
    });

    test('LocalDatabaseFile.withSnapshot() 拋出 failed', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      await SyncMetaHelper.setSeedData(db, syncMetaID);
      f.backupStorage.findResult = cloudBackup(backupID: backupID);
      f.localDatabaseFile.withSnapshotError = const LocalDatabaseFileException(LocalDatabaseFileErrorCode.failed);

      await expectLater(
        () => f.api.upload(expectedCloudBackupID: backupID),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', CommonErrorCode.internal))
      );

      expect(f.backupStorage.uploadCalls, isEmpty);
      await expectSyncMetaIsSeed(db);
    });
  });
}

void testRestore(AppDatabase Function() getDB) {
  group('restore', () {
    // 還原成功的測試：已同步過、本機沒有變動、雲端有變動（otherBackupID）

    test('傳給 LocalDatabaseFile.restore() 的參數', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      await SyncMetaHelper.updateSyncMeta(db, syncMetaID, googleAccountEmail: email, lastBackupID: backupID, lastSyncedAt: later, localModifiedAt: earlier);
      f.backupStorage.findResult = cloudBackup(backupID: otherBackupID);

      await withClock(Clock.fixed(fixedNow), () => f.api.restore(expectedCloudBackupID: otherBackupID));

      expect(f.localDatabaseFile.restoreCalls, hasLength(1));
      expect(f.localDatabaseFile.restoreCalls[0].googleAccountEmail, equals(email));
      expect(f.localDatabaseFile.restoreCalls[0].backupID, equals(otherBackupID));
      expect(f.localDatabaseFile.restoreCalls[0].restoredAt, equals(fixedNowUtc));
      expect(f.localDatabaseFile.restoreCalls[0].restoredAt.isUtc, isTrue);
    });

    test('download 用目前的帳號呼叫 BackupStorage.download()', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      await SyncMetaHelper.updateSyncMeta(db, syncMetaID, googleAccountEmail: email, lastBackupID: backupID, lastSyncedAt: later, localModifiedAt: earlier);
      f.backupStorage.findResult = cloudBackup(backupID: otherBackupID);

      await f.api.restore(expectedCloudBackupID: otherBackupID);

      expect(f.backupStorage.downloadCalls, hasLength(1));
      expect(f.backupStorage.downloadCalls[0].email, equals(email));
      // 下載到 LocalDatabaseFile 交給 download 的檔案
      expect(f.backupStorage.downloadCalls[0].destination, same(f.localDatabaseFile.restoreDestination));
    });

    test('SyncApi 自己不寫入 syncMetas', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      await SyncMetaHelper.updateSyncMeta(db, syncMetaID, googleAccountEmail: email, lastBackupID: backupID, lastSyncedAt: later, localModifiedAt: earlier);
      f.backupStorage.findResult = cloudBackup(backupID: otherBackupID);

      await withClock(Clock.fixed(fixedNow), () => f.api.restore(expectedCloudBackupID: otherBackupID));

      // syncMetas 由 LocalDatabaseFile.restore() 改寫；FakeLocalDatabaseFile 不改寫，所以 4 個欄位都維持原狀
      SyncMetaHelper.expectASyncMeta(await SyncMetaHelper.querySyncMeta(db, syncMetaID),
                                     googleAccountEmail: email, lastSyncedAt: later, localModifiedAt: earlier, lastBackupID: backupID);
    });

    test('還原之後不再使用 entity', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      // 資料庫在這裡已經開啟過，close() 才會生效
      await SyncMetaHelper.updateSyncMeta(db, syncMetaID, googleAccountEmail: email, lastBackupID: backupID, lastSyncedAt: later, localModifiedAt: earlier);
      f.backupStorage.findResult = cloudBackup(backupID: otherBackupID);

      // 模擬還原會作廢 appDatabaseProvider：手上的 entity 綁定的資料庫被關閉
      f.localDatabaseFile.onRestored = () => db.close();

      // 還原之後又使用 entity 的話，會拋出 StateError，被轉成 internal
      await f.api.restore(expectedCloudBackupID: otherBackupID);

      // 前提：關閉的資料庫再查詢時拋出 StateError，不會重新開啟成新的空資料庫
      await expectLater(
        () => SyncMetaHelper.querySyncMeta(db, syncMetaID),
        throwsStateError
      );
    });

    // 錯誤：不成立時

    test('雲端沒有備份', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      await SyncMetaHelper.setSeedData(db, syncMetaID);

      await expectLater(
        () => f.api.restore(expectedCloudBackupID: backupID),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', SyncErrorCode.comparisonOutdated))
      );

      expectNoTransfer(f);
      await expectSyncMetaIsSeed(db);
    });

    test('backupID 不符', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      await SyncMetaHelper.setSeedData(db, syncMetaID);
      f.backupStorage.findResult = cloudBackup(backupID: otherBackupID);

      await expectLater(
        () => f.api.restore(expectedCloudBackupID: backupID),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', SyncErrorCode.comparisonOutdated))
      );

      expectNoTransfer(f);
      await expectSyncMetaIsSeed(db);
    });

    test('未登入', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      await SyncMetaHelper.updateSyncMeta(db, syncMetaID, lastBackupID: backupID, lastSyncedAt: later, localModifiedAt: earlier);
      f.backupStorage.findResult = cloudBackup(backupID: backupID);

      await expectLater(
        () => f.api.restore(expectedCloudBackupID: backupID),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', SyncErrorCode.notSignedIn))
      );

      expect(f.backupStorage.findCalls, isEmpty);
      expectNoTransfer(f);
      SyncMetaHelper.expectASyncMeta(await SyncMetaHelper.querySyncMeta(db, syncMetaID),
                                     googleAccountEmail: null, lastSyncedAt: later, localModifiedAt: earlier, lastBackupID: backupID);
    });

    test('雲端備份是較新版本的 App 建立的', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      await SyncMetaHelper.setSeedData(db, syncMetaID);
      f.backupStorage.findResult = cloudBackup(backupID: backupID, schemaVersion: 2);

      await expectLater(
        () => f.api.restore(expectedCloudBackupID: backupID),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', SyncErrorCode.newerVersion))
      );

      expectNoTransfer(f);
      await expectSyncMetaIsSeed(db);
    });

    test('backupID 不符，而且雲端備份是較新版本時，先拋 comparisonOutdated', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      await SyncMetaHelper.setSeedData(db, syncMetaID);
      f.backupStorage.findResult = cloudBackup(backupID: otherBackupID, schemaVersion: 2);

      await expectLater(
        () => f.api.restore(expectedCloudBackupID: backupID),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', SyncErrorCode.comparisonOutdated))
      );

      expectNoTransfer(f);
      await expectSyncMetaIsSeed(db);
    });

    test('BackupStorage.find() 拋出 network', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      await SyncMetaHelper.setSeedData(db, syncMetaID);
      f.backupStorage.findError = const BackupStorageException(BackupStorageErrorCode.network);

      await expectLater(
        () => f.api.restore(expectedCloudBackupID: backupID),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', SyncErrorCode.network))
      );

      expectNoTransfer(f);
      await expectSyncMetaIsSeed(db);
    });

    // 錯誤：傳輸之中

    test('BackupStorage.download() 拋出 network', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      await SyncMetaHelper.setSeedData(db, syncMetaID);
      f.backupStorage.findResult = cloudBackup(backupID: backupID);
      f.backupStorage.downloadError = const BackupStorageException(BackupStorageErrorCode.network);

      await expectLater(
        () => f.api.restore(expectedCloudBackupID: backupID),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', SyncErrorCode.network))
      );

      expect(f.backupStorage.downloadCalls, hasLength(1));
    });

    test('BackupStorage.download() 拋出 reauthRequired', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      await SyncMetaHelper.setSeedData(db, syncMetaID);
      f.backupStorage.findResult = cloudBackup(backupID: backupID);
      f.backupStorage.downloadError = const BackupStorageException(BackupStorageErrorCode.reauthRequired);

      await expectLater(
        () => f.api.restore(expectedCloudBackupID: backupID),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', SyncErrorCode.reauthRequired))
      );

      expect(f.backupStorage.downloadCalls, hasLength(1));
    });

    test('BackupStorage.download() 拋出 failed', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      await SyncMetaHelper.setSeedData(db, syncMetaID);
      f.backupStorage.findResult = cloudBackup(backupID: backupID);
      f.backupStorage.downloadError = const BackupStorageException(BackupStorageErrorCode.failed);

      await expectLater(
        () => f.api.restore(expectedCloudBackupID: backupID),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', CommonErrorCode.internal))
      );

      expect(f.backupStorage.downloadCalls, hasLength(1));
    });

    test('LocalDatabaseFile.restore() 拋出 newerVersion', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      await SyncMetaHelper.setSeedData(db, syncMetaID);
      f.backupStorage.findResult = cloudBackup(backupID: backupID);
      f.localDatabaseFile.restoreError = const LocalDatabaseFileException(LocalDatabaseFileErrorCode.newerVersion);

      await expectLater(
        () => f.api.restore(expectedCloudBackupID: backupID),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', SyncErrorCode.newerVersion))
      );
    });

    test('LocalDatabaseFile.restore() 拋出 failed', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      await SyncMetaHelper.setSeedData(db, syncMetaID);
      f.backupStorage.findResult = cloudBackup(backupID: backupID);
      f.localDatabaseFile.restoreError = const LocalDatabaseFileException(LocalDatabaseFileErrorCode.failed);

      await expectLater(
        () => f.api.restore(expectedCloudBackupID: backupID),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', CommonErrorCode.internal))
      );
    });
  });
}

void testMarkSynced(AppDatabase Function() getDB) {
  group('markSynced', () {
    // 兩邊都沒有變動的狀態：已同步過（backupID）、lastSyncedAt 和 localModifiedAt 相同，雲端是 backupID

    test('只寫入 lastSyncedAt', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      await SyncMetaHelper.updateSyncMeta(db, syncMetaID, googleAccountEmail: email, lastBackupID: backupID, lastSyncedAt: earlier, localModifiedAt: earlier);
      f.backupStorage.findResult = cloudBackup(backupID: backupID);

      await withClock(Clock.fixed(fixedNow), () => f.api.markSynced(expectedCloudBackupID: backupID));

      final SyncMeta? res = await SyncMetaHelper.querySyncMeta(db, syncMetaID);
      SyncMetaHelper.expectASyncMeta(res, googleAccountEmail: email, lastSyncedAt: fixedNowUtc, localModifiedAt: earlier, lastBackupID: backupID);
      expect(res!.lastSyncedAt!.isUtc, isTrue);
    });

    test('不傳輸', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      await SyncMetaHelper.updateSyncMeta(db, syncMetaID, googleAccountEmail: email, lastBackupID: backupID, lastSyncedAt: earlier, localModifiedAt: earlier);
      f.backupStorage.findResult = cloudBackup(backupID: backupID);

      await f.api.markSynced(expectedCloudBackupID: backupID);

      expectNoTransfer(f);
    });

    // 錯誤

    test('雲端沒有備份', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      await SyncMetaHelper.updateSyncMeta(db, syncMetaID, googleAccountEmail: email, lastBackupID: backupID, lastSyncedAt: earlier, localModifiedAt: earlier);

      await expectLater(
        () => f.api.markSynced(expectedCloudBackupID: backupID),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', SyncErrorCode.comparisonOutdated))
      );

      expectNoTransfer(f);
      SyncMetaHelper.expectASyncMeta(await SyncMetaHelper.querySyncMeta(db, syncMetaID),
                                     googleAccountEmail: email, lastSyncedAt: earlier, localModifiedAt: earlier, lastBackupID: backupID);
    });

    test('參數不符', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      await SyncMetaHelper.updateSyncMeta(db, syncMetaID, googleAccountEmail: email, lastBackupID: backupID, lastSyncedAt: earlier, localModifiedAt: earlier);
      f.backupStorage.findResult = cloudBackup(backupID: backupID);

      await expectLater(
        () => f.api.markSynced(expectedCloudBackupID: otherBackupID),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', SyncErrorCode.comparisonOutdated))
      );

      expectNoTransfer(f);
      SyncMetaHelper.expectASyncMeta(await SyncMetaHelper.querySyncMeta(db, syncMetaID),
                                     googleAccountEmail: email, lastSyncedAt: earlier, localModifiedAt: earlier, lastBackupID: backupID);
    });

    test('本機有變動', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      await SyncMetaHelper.updateSyncMeta(db, syncMetaID, googleAccountEmail: email, lastBackupID: backupID, lastSyncedAt: earlier, localModifiedAt: later);
      f.backupStorage.findResult = cloudBackup(backupID: backupID);

      await expectLater(
        () => f.api.markSynced(expectedCloudBackupID: backupID),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', SyncErrorCode.comparisonOutdated))
      );

      expectNoTransfer(f);
      SyncMetaHelper.expectASyncMeta(await SyncMetaHelper.querySyncMeta(db, syncMetaID),
                                     googleAccountEmail: email, lastSyncedAt: earlier, localModifiedAt: later, lastBackupID: backupID);
    });

    test('參數和雲端相同，但和 lastBackupID 不同（雲端有變動）', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      await SyncMetaHelper.updateSyncMeta(db, syncMetaID, googleAccountEmail: email, lastBackupID: backupID, lastSyncedAt: earlier, localModifiedAt: earlier);
      f.backupStorage.findResult = cloudBackup(backupID: otherBackupID);

      await expectLater(
        () => f.api.markSynced(expectedCloudBackupID: otherBackupID),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', SyncErrorCode.comparisonOutdated))
      );

      expectNoTransfer(f);
      SyncMetaHelper.expectASyncMeta(await SyncMetaHelper.querySyncMeta(db, syncMetaID),
                                     googleAccountEmail: email, lastSyncedAt: earlier, localModifiedAt: earlier, lastBackupID: backupID);
    });

    test('還沒同步過', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      // lastBackupID 是 null，建議的動作是 choose
      await SyncMetaHelper.updateSyncMeta(db, syncMetaID, googleAccountEmail: email);
      f.backupStorage.findResult = cloudBackup(backupID: backupID);

      await expectLater(
        () => f.api.markSynced(expectedCloudBackupID: backupID),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', SyncErrorCode.comparisonOutdated))
      );

      expectNoTransfer(f);
      SyncMetaHelper.expectASyncMeta(await SyncMetaHelper.querySyncMeta(db, syncMetaID),
                                     googleAccountEmail: email, lastSyncedAt: null, localModifiedAt: null, lastBackupID: null);
    });

    test('未登入', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      await SyncMetaHelper.updateSyncMeta(db, syncMetaID, lastBackupID: backupID, lastSyncedAt: earlier, localModifiedAt: earlier);
      f.backupStorage.findResult = cloudBackup(backupID: backupID);

      await expectLater(
        () => f.api.markSynced(expectedCloudBackupID: backupID),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', SyncErrorCode.notSignedIn))
      );

      expect(f.backupStorage.findCalls, isEmpty);
      expectNoTransfer(f);
      SyncMetaHelper.expectASyncMeta(await SyncMetaHelper.querySyncMeta(db, syncMetaID),
                                     googleAccountEmail: null, lastSyncedAt: earlier, localModifiedAt: earlier, lastBackupID: backupID);
    });

    test('BackupStorage.find() 拋出 network', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      await SyncMetaHelper.updateSyncMeta(db, syncMetaID, googleAccountEmail: email, lastBackupID: backupID, lastSyncedAt: earlier, localModifiedAt: earlier);
      f.backupStorage.findError = const BackupStorageException(BackupStorageErrorCode.network);

      await expectLater(
        () => f.api.markSynced(expectedCloudBackupID: backupID),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', SyncErrorCode.network))
      );

      expectNoTransfer(f);
      SyncMetaHelper.expectASyncMeta(await SyncMetaHelper.querySyncMeta(db, syncMetaID),
                                     googleAccountEmail: email, lastSyncedAt: earlier, localModifiedAt: earlier, lastBackupID: backupID);
    });
  });
}

void testHasUnsyncedChanges(AppDatabase Function() getDB) {
  group('hasUnsyncedChanges', () {
    test('初始狀態（兩個時間都是 null）→ false', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      expect(await f.api.hasUnsyncedChanges(), isFalse);
    });

    test('未登入時新增貓 → true', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      // trigger 寫入 localModifiedAt；lastSyncedAt 仍是 null
      await CatHelper.insertCat(db, name: 'test');

      expect(await f.api.hasUnsyncedChanges(), isTrue);
    });

    test('lastSyncedAt 比 localModifiedAt 早 → true', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      await SyncMetaHelper.updateSyncMeta(db, syncMetaID, lastSyncedAt: earlier, localModifiedAt: later);

      expect(await f.api.hasUnsyncedChanges(), isTrue);
    });

    test('lastSyncedAt 和 localModifiedAt 相同 → false', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      await SyncMetaHelper.updateSyncMeta(db, syncMetaID, lastSyncedAt: earlier, localModifiedAt: earlier);

      expect(await f.api.hasUnsyncedChanges(), isFalse);
    });

    test('lastSyncedAt 比 localModifiedAt 晚 → false', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      await SyncMetaHelper.updateSyncMeta(db, syncMetaID, lastSyncedAt: later, localModifiedAt: earlier);

      expect(await f.api.hasUnsyncedChanges(), isFalse);
    });

    test('localModifiedAt 是 null、lastSyncedAt 有值 → false', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      await SyncMetaHelper.updateSyncMeta(db, syncMetaID, lastSyncedAt: earlier);

      expect(await f.api.hasUnsyncedChanges(), isFalse);
    });

    test('不查詢雲端', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      await SyncMetaHelper.setSeedData(db, syncMetaID);

      await f.api.hasUnsyncedChanges();

      expect(f.backupStorage.findCalls, isEmpty);
    });
  });
}

void testSignOut(AppDatabase Function() getDB) {
  group('signOut', () {
    test('登出成功', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      await SyncMetaHelper.setSeedData(db, syncMetaID);

      await f.api.signOut();

      SyncMetaHelper.expectASyncMeta(await SyncMetaHelper.querySyncMeta(db, syncMetaID),
                                     googleAccountEmail: null,
                                     lastSyncedAt: null,
                                     localModifiedAt: SyncMetaHelper.seed.localModifiedAt,
                                     lastBackupID: null);
      expect(f.accountAuth.signOutCalls, equals(1));
    });

    test('AccountAuth.signOut() 失敗時仍然登出成功', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      await SyncMetaHelper.setSeedData(db, syncMetaID);
      f.accountAuth.signOutError = const AccountAuthException(AccountAuthErrorCode.failed);

      await f.api.signOut();

      SyncMetaHelper.expectASyncMeta(await SyncMetaHelper.querySyncMeta(db, syncMetaID),
                                     googleAccountEmail: null,
                                     lastSyncedAt: null,
                                     localModifiedAt: SyncMetaHelper.seed.localModifiedAt,
                                     lastBackupID: null);
      expect(f.accountAuth.signOutCalls, equals(1));
    });

    test('未登入', () async {
      final AppDatabase db = getDB();
      final SyncApiFixture f = createSyncApi(db);

      await expectLater(
        () => f.api.signOut(),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', SyncErrorCode.notSignedIn))
      );

      expect(f.accountAuth.signOutCalls, equals(0));
    });
  });
}

// 讓 App 的 schemaVersion 換成其他值，用來分辨 schemaVersion 和 formatVersion
class _SchemaVersionDatabaseInfoEntity extends DatabaseInfoEntity {
  _SchemaVersionDatabaseInfoEntity(super.db, this._schemaVersion);

  final int _schemaVersion;

  @override
  int get schemaVersion => _schemaVersion;
}
