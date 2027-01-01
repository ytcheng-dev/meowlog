import '../../db/app_database.dart';
import '../feed_entity.dart';

class FeedTrans {
  FeedTrans(this._db, this._feedEntity);

  final AppDatabase _db;
  final FeedEntity _feedEntity;

  Future<void> endFeeds(List<int> feedIDs, {required DateTime endDate}) {
    return _db.transaction(() async {
      for (final int feedID in feedIDs) {
        await _feedEntity.update(feedID, endDate: endDate);
      }
    });
  }
}
