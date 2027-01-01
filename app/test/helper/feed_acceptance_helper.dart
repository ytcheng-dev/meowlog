import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';

import './cat_helper.dart';
import './feed_helper.dart';

import 'package:meowlog/db/app_database.dart';

import 'package:meowlog/models/feed_acceptance.dart';

// 所屬的飼料與貓以 FeedHelper.defaultFeeds、CatHelper.defaultCats 的 index 指定
typedef FeedAcceptanceSeed = ({int feedIndex, int catIndex, String? acceptanceOptText, String? note});

// setDefaultData 寫入的飼料、貓與接受度的識別碼
typedef FeedAcceptanceDefaultIDs = ({List<int> feedIDs, List<int> catIDs, List<int> ids});

abstract final class FeedAcceptanceHelper {
  // 寫入順序和排序結果（feedID、catID 由小到大）不同，排序結果是 [4, 6, 1, 3, 5, 2, 0]
  static const List<FeedAcceptanceSeed> defaultFeedAcceptances = [
      (feedIndex: 2, catIndex: 1, acceptanceOptText: 'opt1', note: null),
      (feedIndex: 0, catIndex: 2, acceptanceOptText: 'opt2', note: 'note1'),
      (feedIndex: 2, catIndex: 0, acceptanceOptText: null, note: 'note2'),
      (feedIndex: 1, catIndex: 1, acceptanceOptText: 'opt3', note: null),
      (feedIndex: 0, catIndex: 0, acceptanceOptText: 'opt1', note: null),
      (feedIndex: 1, catIndex: 2, acceptanceOptText: null, note: null),
      (feedIndex: 0, catIndex: 1, acceptanceOptText: 'opt2', note: null),
    ];

  static Future<FeedAcceptance?> queryFeedAcceptance(AppDatabase db, int feedAcptID) {
    return (db.select(db.feedAcceptances)..where((row) => row.feedAcptID.equals(feedAcptID))).getSingleOrNull();
  }

  // 以飼料與貓讀出那一筆，因為 api 的寫入方法不回傳 feedAcptID
  static Future<FeedAcceptance?> findFeedAcceptance(AppDatabase db, {required int feedID, required int catID}) {
    return (db.select(db.feedAcceptances)..where((row) => row.feedID.equals(feedID) & row.catID.equals(catID))).getSingleOrNull();
  }

  static Future<int> insertFeedAcceptance(AppDatabase db, {required int feedID, required int catID, String? acceptanceOptText, String? note}) {
    FeedAcceptancesCompanion data = FeedAcceptancesCompanion.insert(
                                      feedID: feedID,
                                      catID: catID,
                                      acceptanceOptText: Value.absentIfNull(acceptanceOptText),
                                      note: Value.absentIfNull(note)
                                    );

    return db.into(db.feedAcceptances).insert(data);
  }

  static Future<void> updateFeedAcceptance(AppDatabase db, int feedAcptID, {String? acceptanceOptText, String? note}) {
    FeedAcceptancesCompanion data = FeedAcceptancesCompanion(
                                      acceptanceOptText: Value.absentIfNull(acceptanceOptText),
                                      note: Value.absentIfNull(note)
                                    );

    return (db.update(db.feedAcceptances)..where((row) => row.feedAcptID.equals(feedAcptID))).write(data);
  }

  static Future<void> deleteFeedAcceptance(AppDatabase db, int feedAcptID) {
    return (db.delete(db.feedAcceptances)..where((row) => row.feedAcptID.equals(feedAcptID))).go();
  }

  static Future<FeedAcceptanceDefaultIDs> setDefaultData(AppDatabase db) async {
    final List<int> feedIDs = await FeedHelper.setDefaultData(db);
    final List<int> catIDs = await CatHelper.setDefaultData(db);
    List<int> ids = [];

    for (final FeedAcceptanceSeed data in defaultFeedAcceptances) {
      int id = await insertFeedAcceptance(db,
        feedID: feedIDs[data.feedIndex],
        catID: catIDs[data.catIndex],
        acceptanceOptText: data.acceptanceOptText,
        note: data.note
      );
      ids.add(id);
    }

    return (feedIDs: feedIDs, catIDs: catIDs, ids: ids);
  }

  static void expectAFeedAcceptance(FeedAcceptance? res, {
    int? feedAcptID,
    int? feedID,
    int? catID,
    String? acceptanceOptText, bool? nullAcceptanceOptText,
    String? note, bool? nullNote,
  }) {
    expect(res, isNotNull);

    if (res != null) {
      if (feedAcptID != null) {
        expect(res.feedAcptID, equals(feedAcptID));
      }

      if (feedID != null) {
        expect(res.feedID, equals(feedID));
      }

      if (catID != null) {
        expect(res.catID, equals(catID));
      }

      if (acceptanceOptText != null) {
        expect(res.acceptanceOptText, equals(acceptanceOptText));
      }
      else if (nullAcceptanceOptText != null && nullAcceptanceOptText) {
        expect(res.acceptanceOptText, isNull);
      }

      if (note != null) {
        expect(res.note, equals(note));
      }
      else if (nullNote != null && nullNote) {
        expect(res.note, isNull);
      }
    }
  }

  static void expectFeedAcceptances(List<FeedAcceptance> results, FeedAcceptanceDefaultIDs data, List<int> expectedIndexes) {
    expect(results.length, equals(expectedIndexes.length));

    for (final (index, res) in results.indexed) {
      final int targetIdx = expectedIndexes[index];
      final FeedAcceptanceSeed target = defaultFeedAcceptances[targetIdx];

      FeedAcceptanceHelper.expectAFeedAcceptance(res,
        feedAcptID: data.ids[targetIdx],
        feedID: data.feedIDs[target.feedIndex],
        catID: data.catIDs[target.catIndex],
        acceptanceOptText: target.acceptanceOptText, nullAcceptanceOptText: target.acceptanceOptText == null,
        note: target.note, nullNote: target.note == null
      );
    }
  }
}
