class SyncMeta {
  final int syncMetaID;
  final String? googleAccountEmail;
  final DateTime? lastSyncedAt;
  final DateTime? localModifiedAt;
  final String? lastBackupID;

  SyncMeta({required this.syncMetaID, this.googleAccountEmail, this.lastSyncedAt, this.localModifiedAt, this.lastBackupID});
}