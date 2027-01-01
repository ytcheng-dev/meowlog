import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../db/app_database.dart';
import '../db/database_paths.dart';

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final AppDatabase db = AppDatabase(
    driftDatabase(
        name: 'meowlog',
        native: const DriftNativeOptions(databasePath: localDatabasePath)
      )
    );

  ref.onDispose(db.close);
  return db;
});
