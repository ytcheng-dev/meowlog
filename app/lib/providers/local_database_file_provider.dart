import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_database_provider.dart';
import '../interfaces/local_database_file.dart';
import '../db/app_database.dart';
import '../db/sqlite_local_database_file.dart';
import '../db/database_paths.dart';

final localDatabaseFileProvider = Provider<LocalDatabaseFile>((ref) {
  return SqliteLocalDatabaseFile(
    currentDatabase: () => ref.read(appDatabaseProvider),
    reopenDatabase: () async {
      ref.invalidate(appDatabaseProvider);
      AppDatabase db = ref.read(appDatabaseProvider);

      await db.customSelect('SELECT 1').get();
    },
    localDatabasePath: localDatabasePath,
    localDatabaseSidecarPaths: localDatabaseSidecarPaths,
    restoreTempPath: restoreTempPath,
    snapshotPath: snapshotPath
  );
});