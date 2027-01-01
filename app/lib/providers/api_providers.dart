import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/cat_api.dart';
import '../api/care_dimension_api.dart';
import '../api/feed_api.dart';
import '../api/feed_acceptance_api.dart';
import '../api/sync_api.dart';
import '../api/symptom_record_api.dart';
import '../api/weight_record_api.dart';
import './entity_providers.dart';
import './trans_providers.dart';
import './account_auth_provider.dart';
import './backup_storage_provider.dart';
import './local_database_file_provider.dart';

final catApiProvider = Provider<CatApi>((ref) {
  return CatApi(ref.watch(catEntityProvider));
});

final careDimensionApiProvider = Provider<CareDimensionApi>((ref) {
  return CareDimensionApi(ref.watch(careDimensionEntityProvider), ref.watch(careDimensionOptionEntityProvider));
});

final feedApiProvider = Provider<FeedApi>((ref) {
  return FeedApi(ref.watch(feedEntityProvider), ref.watch(feedTransProvider));
});

final feedAcceptanceApiProvider = Provider<FeedAcceptanceApi>((ref) {
  return FeedAcceptanceApi(ref.watch(feedAcceptanceEntityProvider), ref.watch(feedEntityProvider), ref.watch(catEntityProvider));
});

final symptomRecordApiProvider = Provider<SymptomRecordApi>((ref) {
  return SymptomRecordApi(ref.watch(symptomRecordEntityProvider), ref.watch(catEntityProvider));
});

final weightRecordApiProvider = Provider<WeightRecordApi>((ref) {
  return WeightRecordApi(ref.watch(weightRecordEntityProvider), ref.watch(catEntityProvider));
});

final syncApiProvider = Provider<SyncApi>((ref) {
  return SyncApi(
    syncMetaEntity: ref.watch(syncMetaEntityProvider),
    catEntity: ref.watch(catEntityProvider),
    databaseInfoEntity: ref.watch(databaseInfoEntityProvider),
    accountAuth: ref.watch(accountAuthProvider),
    backupStorage: ref.watch(backupStorageProvider),
    localDatabaseFile: ref.watch(localDatabaseFileProvider),
  );
});
