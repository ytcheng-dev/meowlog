import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../entity/cat_entity.dart';
import '../entity/care_dimension_entity.dart';
import '../entity/care_dimension_option_entity.dart';
import '../entity/feed_entity.dart';
import '../entity/feed_acceptance_entity.dart';
import '../entity/symptom_record_entity.dart';
import '../entity/weight_record_entity.dart';
import '../entity/sync_meta_entity.dart';
import '../entity/database_info_entity.dart';
import './app_database_provider.dart';

final catEntityProvider = Provider<CatEntity>((ref) {
  return CatEntity(ref.watch(appDatabaseProvider));
});

final careDimensionEntityProvider = Provider<CareDimensionEntity>((ref) {
  return CareDimensionEntity(ref.watch(appDatabaseProvider));
});

final careDimensionOptionEntityProvider = Provider<CareDimensionOptionEntity>((ref) {
  return CareDimensionOptionEntity(ref.watch(appDatabaseProvider));
});

final feedEntityProvider = Provider<FeedEntity>((ref) {
  return FeedEntity(ref.watch(appDatabaseProvider));
});

final feedAcceptanceEntityProvider = Provider<FeedAcceptanceEntity>((ref) {
  return FeedAcceptanceEntity(ref.watch(appDatabaseProvider));
});

final symptomRecordEntityProvider = Provider<SymptomRecordEntity>((ref) {
  return SymptomRecordEntity(ref.watch(appDatabaseProvider));
});

final weightRecordEntityProvider = Provider<WeightRecordEntity>((ref) {
  return WeightRecordEntity(ref.watch(appDatabaseProvider));
});

final syncMetaEntityProvider = Provider<SyncMetaEntity>((ref) {
  return SyncMetaEntity(ref.watch(appDatabaseProvider));
});

final databaseInfoEntityProvider = Provider<DatabaseInfoEntity>((ref) {
  return DatabaseInfoEntity(ref.watch(appDatabaseProvider));
});
