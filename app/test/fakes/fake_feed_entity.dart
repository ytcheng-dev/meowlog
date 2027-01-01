import 'package:meowlog/entity/feed_entity.dart';

// trans 還原測試用的假 FeedEntity（entity 與 api 規範第 6 段的「trans」）
// 繼承真的 FeedEntity，只有指定的那一次呼叫拋出例外，其他次照常寫入資料庫
class FakeFeedEntity extends FeedEntity {
  FakeFeedEntity(super.db, {required this.updateThrowAt});

  // update：第 updateThrowAt 次呼叫（從 1 開始）時拋出 updateError；
  // 其他次呼叫真的 update，並把回傳的影響筆數記在 updateCounts
  final int updateThrowAt;
  final Exception updateError = Exception('FakeFeedEntity.update() 指定拋出的例外');
  int updateCallCount = 0;
  final List<int> updateCounts = [];

  @override
  Future<int> update(int feedID, {
    String? foodName,
    DateTime? startDate, bool clearStartDate = false,
    DateTime? endDate, bool clearEndDate = false,
    String? feedGranuleOptText, bool clearFeedGranuleOptText = false,
    String? note, bool clearNote = false,
  }) async {
    updateCallCount++;

    if (updateCallCount == updateThrowAt) throw updateError;

    final int count = await super.update(feedID,
      foodName: foodName,
      startDate: startDate, clearStartDate: clearStartDate,
      endDate: endDate, clearEndDate: clearEndDate,
      feedGranuleOptText: feedGranuleOptText, clearFeedGranuleOptText: clearFeedGranuleOptText,
      note: note, clearNote: clearNote
    );
    updateCounts.add(count);

    return count;
  }
}
