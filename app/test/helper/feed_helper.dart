import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';

import 'package:meowlog/db/app_database.dart';

import 'package:meowlog/models/feed.dart';

// 日期以 yyyy-MM-dd 字串表示，因為 DateTime 無法放進 const
typedef FeedSeed = ({String foodName, String? startDate, String? endDate});

abstract final class FeedHelper {
  static const List<FeedSeed> defaultFeeds = [
      (foodName: 'food1', startDate: '2026-03-01', endDate: '2026-05-31'),
      (foodName: 'food2', startDate: null, endDate: null),
      (foodName: 'food3', startDate: '2026-06-01', endDate: null),
      (foodName: 'food4', startDate: '2026-03-01', endDate: '2026-04-30'),
      (foodName: 'food5', startDate: '2026-01-15', endDate: '2026-02-28'),
      (foodName: 'food6', startDate: null, endDate: null),
      (foodName: 'food7', startDate: '2026-06-01', endDate: null),
      (foodName: 'food8', startDate: '2026-08-01', endDate: null),
    ];

  static DateTime? toDate(String? date) {
    return date == null ? null : DateTime.parse(date);
  }

  static Future<Feed?> queryFeed(AppDatabase db, int feedID) {
    return (db.select(db.feeds)..where((row) => row.feedID.equals(feedID))).getSingleOrNull();
  }

  static Future<int> insertFeed(AppDatabase db, {required String foodName, DateTime? startDate, DateTime? endDate, String? feedGranuleOptText, String? note}) {
    FeedsCompanion data = FeedsCompanion.insert(
                              foodName: foodName,
                              startDate: Value.absentIfNull(startDate),
                              endDate: Value.absentIfNull(endDate),
                              feedGranuleOptText: Value.absentIfNull(feedGranuleOptText),
                              note: Value.absentIfNull(note)
                            );

    return db.into(db.feeds).insert(data);
  }

  static Future<void> updateFeed(AppDatabase db, int feedID, {String? foodName, DateTime? startDate, DateTime? endDate, String? feedGranuleOptText, String? note}) {
    FeedsCompanion data = FeedsCompanion(
                              foodName: Value.absentIfNull(foodName),
                              startDate: Value.absentIfNull(startDate),
                              endDate: Value.absentIfNull(endDate),
                              feedGranuleOptText: Value.absentIfNull(feedGranuleOptText),
                              note: Value.absentIfNull(note)
                            );

    return (db.update(db.feeds)..where((row) => row.feedID.equals(feedID))).write(data);
  }

  static Future<void> deleteFeed(AppDatabase db, int feedID) {
    return (db.delete(db.feeds)..where((row) => row.feedID.equals(feedID))).go();
  }

  static Future<List<int>> setDefaultData(AppDatabase db) async {
    List<int> ids = [];

    for (final FeedSeed data in defaultFeeds) {
      int id = await insertFeed(db, foodName: data.foodName, startDate: toDate(data.startDate), endDate: toDate(data.endDate));
      ids.add(id);
    }

    return ids;
  }

  static void expectAFeed(Feed? res, {
    int? feedID,
    String? foodName,
    DateTime? startDate, bool? nullStartDate,
    DateTime? endDate, bool? nullEndDate,
    String? feedGranuleOptText, bool? nullFeedGranuleOptText,
    String? note, bool? nullNote,
  }) {
    expect(res, isNotNull);

    if (res != null) {
      if (feedID != null) {
        expect(res.feedID, equals(feedID));
      }

      if (foodName != null) {
        expect(res.foodName, equals(foodName));
      }

      if (startDate != null) {
        expect(res.startDate, equals(startDate));
      }
      else if (nullStartDate != null && nullStartDate) {
        expect(res.startDate, isNull);
      }

      if (endDate != null) {
        expect(res.endDate, equals(endDate));
      }
      else if (nullEndDate != null && nullEndDate) {
        expect(res.endDate, isNull);
      }

      if (feedGranuleOptText != null) {
        expect(res.feedGranuleOptText, equals(feedGranuleOptText));
      }
      else if (nullFeedGranuleOptText != null && nullFeedGranuleOptText) {
        expect(res.feedGranuleOptText, isNull);
      }

      if (note != null) {
        expect(res.note, equals(note));
      }
      else if (nullNote != null && nullNote) {
        expect(res.note, isNull);
      }
    }
  }

  static void expectFeeds(List<Feed> results, List<int> ids, List<int> expectedIndexes) {
    expect(results.length, equals(expectedIndexes.length));

    for (final (index, res) in results.indexed) {
      final int targetIdx = expectedIndexes[index];
      final FeedSeed target = defaultFeeds[targetIdx];

      FeedHelper.expectAFeed(res,
        feedID: ids[targetIdx],
        foodName: target.foodName,
        startDate: toDate(target.startDate), nullStartDate: target.startDate == null,
        endDate: toDate(target.endDate), nullEndDate: target.endDate == null
      );
    }
  }
}
