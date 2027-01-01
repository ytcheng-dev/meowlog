import 'package:drift/drift.dart';

import './cats.dart';
import './care_dimensions.dart';
import './care_dimension_options.dart';
import './feeds.dart';
import './feed_acceptances.dart';
import './symptom_records.dart';
import './water_observations.dart';
import './weight_records.dart';
import './medical_records.dart';
import './excretion_records.dart';
import './sync_metas.dart';

import './seeds/care_dimension_seeds.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [Cats, CareDimensions, CareDimensionOptions, Feeds, FeedAcceptances, SymptomRecords, WaterObservations, WeightRecords, MedicalRecords, ExcretionRecords, SyncMetas])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      beforeOpen: (details) async {
        await customStatement('PRAGMA foreign_keys = ON');

        if (details.wasCreated) {
          // init data
          await _initCareDimensionSeed(this);
          await _initSyncMeta(this);
        }

        await _rebuildTrigger(this);
      }
    );
  }
}

Future<void> _initCareDimensionSeed(AppDatabase db) async {
  await db.transaction(() async {
    for (final seed in careDimensionSeeds) {
      final careDimID = await db.into(db.careDimensions).insert(
        CareDimensionsCompanion.insert(category: seed.category, code: seed.code, label: seed.label)
      );

      await db.batch((b) {
        b.insertAll(db.careDimensionOptions, [
          for (final (index, optText) in seed.options.indexed)
            CareDimensionOptionsCompanion.insert(careDimID: careDimID, optText: optText, sortOrder: index)
        ]);
      });
    }
  });
}

Future<void> _initSyncMeta(AppDatabase db) {
  return db.into(db.syncMetas).insert(
    SyncMetasCompanion.insert()
  );
}

Future<void> _rebuildTrigger(AppDatabase db) async {
  const String localModifiedTag = 'localModified';

  await db.transaction(() async {
    // 先刪除
    List<QueryRow> triggerList = await db.customSelect('SELECT name FROM sqlite_schema WHERE type = \'trigger\' AND name GLOB \'${localModifiedTag}_*\'').get();
    for (QueryRow row in triggerList) {
      await db.customStatement('DROP TRIGGER ${row.read<String>('name')}');
    }

    // 重新建立
    const String triggerTaskSQL = 'UPDATE syncMetas SET localModifiedAt = strftime(\'%Y-%m-%dT%H:%M:%fZ\', \'now\') WHERE syncMetaID = 1;';
    for (TableInfo table in db.allTables) {
      if (table.actualTableName == db.syncMetas.actualTableName) continue;

      final String tableName = table.actualTableName;
      
      final String istTrigger = '${localModifiedTag}_${tableName}_insert',
                  updTrigger = '${localModifiedTag}_${tableName}_update',
                  delTrigger = '${localModifiedTag}_${tableName}_delete';

      await db.customStatement('CREATE TRIGGER $istTrigger AFTER INSERT ON $tableName BEGIN $triggerTaskSQL END');
      await db.customStatement('CREATE TRIGGER $updTrigger AFTER UPDATE ON $tableName BEGIN $triggerTaskSQL END');
      await db.customStatement('CREATE TRIGGER $delTrigger AFTER DELETE ON $tableName BEGIN $triggerTaskSQL END');
    }
  });
}