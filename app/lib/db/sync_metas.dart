import 'package:drift/drift.dart';

import '../models/sync_meta.dart';
export '../models/sync_meta.dart';

@UseRowClass(SyncMeta)
class SyncMetas extends Table {
  late final Column<int> syncMetaID = integer().withDefault(const Constant(1)).check(syncMetaID.equals(1))();   // 主鍵，固定只有 1 筆
  late final googleAccountEmail = text().nullable()();
  late final lastSyncedAt = dateTime().nullable()();
  late final localModifiedAt = dateTime().nullable()();
  late final lastBackupID = text().nullable()();

  @override
  Set<Column> get primaryKey => {syncMetaID};
}