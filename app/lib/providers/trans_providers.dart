import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../entity/trans/feed_trans.dart';
import './app_database_provider.dart';
import './entity_providers.dart';

final feedTransProvider = Provider<FeedTrans>((ref) {
  return FeedTrans(ref.watch(appDatabaseProvider), ref.watch(feedEntityProvider));
});
