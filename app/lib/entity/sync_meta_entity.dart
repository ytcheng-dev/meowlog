import 'package:drift/drift.dart';

import '../db/app_database.dart';
import '../models/sync_meta.dart';

class SyncMetaEntity {
  SyncMetaEntity(this._db) :
    _table = _db.syncMetas;

  final AppDatabase _db;
  final $SyncMetasTable _table;

  Future<SyncMeta?> query(int syncMetaID) {
    return _getQueryExpr(syncMetaID).getSingleOrNull();
  }

  Stream<SyncMeta?> watchQuery(int syncMetaID) {
    return _getQueryExpr(syncMetaID).watchSingleOrNull();
  }

  SimpleSelectStatement<$SyncMetasTable, SyncMeta> _getQueryExpr(int syncMetaID) {
    return _db.select(_table)
              ..where((row) => row.syncMetaID.equals(syncMetaID));
  }

  Future<int> update(int syncMetaID, {
    String? googleAccountEmail, bool clearGoogleAccountEmail = false,
    DateTime? lastSyncedAt, bool clearLastSyncedAt = false,
    DateTime? localModifiedAt, bool clearLocalModifiedAt = false,
    String? lastBackupID, bool clearLastBackupID = false
  }) {
    SyncMetasCompanion data = SyncMetasCompanion(
      googleAccountEmail: googleAccountEmail == null ? (clearGoogleAccountEmail ? const Value(null) : const Value.absent()) : Value(googleAccountEmail),
      lastSyncedAt: lastSyncedAt == null ? (clearLastSyncedAt ? const Value(null) : const Value.absent()) : Value(lastSyncedAt),
      localModifiedAt: localModifiedAt == null ? (clearLocalModifiedAt ? const Value(null) : const Value.absent()) : Value(localModifiedAt),
      lastBackupID: lastBackupID == null ? (clearLastBackupID ? const Value(null) : const Value.absent()) : Value(lastBackupID)
    );

    return (_db.update(_table)..where((row) => row.syncMetaID.equals(syncMetaID))).write(data);
  }
}
