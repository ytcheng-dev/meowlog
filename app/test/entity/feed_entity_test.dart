import 'package:async/async.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helper/cat_helper.dart';
import '../helper/feed_helper.dart';

import 'package:meowlog/db/app_database.dart';

import 'package:meowlog/entity/feed_entity.dart';

import 'package:meowlog/models/feed.dart';

void main() {
  group('entity/feed_entity', () {
    late AppDatabase db;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
    });

    tearDown(() async {
      await db.close();
    });

    AppDatabase getDB() {
      return db;
    }

    testQuery(getDB);
    testWatchQuery(getDB);
    testList(getDB);
    testWatchList(getDB);
    testCreate(getDB);
    testUpdate(getDB);
    testDelete(getDB);
  });
}



// update、delete 測試用的一筆完整資料
final ({String foodName, DateTime startDate, DateTime endDate, String feedGranuleOptText, String note}) fullSeed = (
  foodName: 'testA',
  startDate: DateTime.parse('2026-01-01'),
  endDate: DateTime.parse('2026-02-01'),
  feedGranuleOptText: 'granuleA',
  note: 'noteA'
);

Future<int> insertFullSeed(AppDatabase db) {
  return FeedHelper.insertFeed(db,
    foodName: fullSeed.foodName,
    startDate: fullSeed.startDate,
    endDate: fullSeed.endDate,
    feedGranuleOptText: fullSeed.feedGranuleOptText,
    note: fullSeed.note
  );
}

void testQuery(AppDatabase Function() getDB) {
  group('query', () {
    test('不存在的 id', () async {
      final AppDatabase db = getDB();
      final FeedEntity entity = FeedEntity(db);

      final Feed? feed = await entity.query(99999);

      expect(feed, isNull);
    });

    test('一般查詢', () async {
      final AppDatabase db = getDB();
      final FeedEntity entity = FeedEntity(db);

      int feedID = await insertFullSeed(db);

      final Feed? feed = await entity.query(feedID);

      FeedHelper.expectAFeed(feed,
        feedID: feedID,
        foodName: fullSeed.foodName,
        startDate: fullSeed.startDate,
        endDate: fullSeed.endDate,
        feedGranuleOptText: fullSeed.feedGranuleOptText,
        note: fullSeed.note
      );
    });
  });
}

void testWatchQuery(AppDatabase Function() getDB) {
  group('watchQuery', () {
    test('不存在的 id', () async {
      final AppDatabase db = getDB();
      final FeedEntity entity = FeedEntity(db);

      await expectLater(entity.watchQuery(999999), emits(isNull));
    });

    test('一般監聽', () async {
      final AppDatabase db = getDB();
      final FeedEntity entity = FeedEntity(db);

      const String foodName1 = 'foodA';

      int feedID = await FeedHelper.insertFeed(db, foodName: foodName1);

      await expectLater(
        entity.watchQuery(feedID),
        emits(isA<Feed>().having((f) => f.foodName, 'foodName', foodName1))
      );
    });

    test('監聽變更資料', () async {
      final AppDatabase db = getDB();
      final FeedEntity entity = FeedEntity(db);

      const String foodName1 = 'foodA',
                   foodName2 = 'foodB';

      int feedID = await FeedHelper.insertFeed(db, foodName: foodName1);

      final queue = StreamQueue(entity.watchQuery(feedID));
      addTearDown(queue.cancel);
      FeedHelper.expectAFeed(await queue.next, foodName: foodName1);
      await FeedHelper.updateFeed(db, feedID, foodName: foodName2);
      FeedHelper.expectAFeed(await queue.next, foodName: foodName2);
    });

    test('監聽刪除資料', () async {
      final AppDatabase db = getDB();
      final FeedEntity entity = FeedEntity(db);

      const String foodName1 = 'foodA';

      int feedID = await FeedHelper.insertFeed(db, foodName: foodName1);

      final queue = StreamQueue(entity.watchQuery(feedID));
      addTearDown(queue.cancel);
      FeedHelper.expectAFeed(await queue.next, foodName: foodName1);
      await FeedHelper.deleteFeed(db, feedID);
      expect(await queue.next, isNull);
    });
  });
}

void testList(AppDatabase Function() getDB) {
  group('list', () {
    test('無輸入參數（排序）', () async {
      final AppDatabase db = getDB();
      final FeedEntity entity = FeedEntity(db);

      final List<int> ids = await FeedHelper.setDefaultData(db);

      final List<Feed> results = await entity.list();

      // startDate 由新到舊：第 7 筆（08-01）、第 6、2 筆（06-01）、第 3、0 筆（03-01）、第 4 筆（01-15）
      // startDate 相同時 feedID 大的在前：6 在 2 前面、3 在 0 前面
      // startDate 是 null 的排最後，同樣 feedID 大的在前：5 在 1 前面
      FeedHelper.expectFeeds(results, ids, [7, 6, 2, 3, 0, 4, 5, 1]);
    });

    test('hasStartDate = true', () async {
      final AppDatabase db = getDB();
      final FeedEntity entity = FeedEntity(db);

      final List<int> ids = await FeedHelper.setDefaultData(db);

      final List<Feed> results = await entity.list(hasStartDate: true);

      FeedHelper.expectFeeds(results, ids, [7, 6, 2, 3, 0, 4]);
    });

    test('hasStartDate = false', () async {
      final AppDatabase db = getDB();
      final FeedEntity entity = FeedEntity(db);

      final List<int> ids = await FeedHelper.setDefaultData(db);

      final List<Feed> results = await entity.list(hasStartDate: false);

      FeedHelper.expectFeeds(results, ids, [5, 1]);
    });

    test('hasEndDate = true', () async {
      final AppDatabase db = getDB();
      final FeedEntity entity = FeedEntity(db);

      final List<int> ids = await FeedHelper.setDefaultData(db);

      final List<Feed> results = await entity.list(hasEndDate: true);

      FeedHelper.expectFeeds(results, ids, [3, 0, 4]);
    });

    test('hasEndDate = false', () async {
      final AppDatabase db = getDB();
      final FeedEntity entity = FeedEntity(db);

      final List<int> ids = await FeedHelper.setDefaultData(db);

      final List<Feed> results = await entity.list(hasEndDate: false);

      FeedHelper.expectFeeds(results, ids, [7, 6, 2, 5, 1]);
    });

    test('startDateTo 等於某一筆的 startDate', () async {
      final AppDatabase db = getDB();
      final FeedEntity entity = FeedEntity(db);

      final List<int> ids = await FeedHelper.setDefaultData(db);

      final List<Feed> results = await entity.list(startDateTo: DateTime(2026, 3, 1));

      // startDate 是 03-01 的第 3、0 筆也包含在內
      FeedHelper.expectFeeds(results, ids, [3, 0, 4]);
    });

    test('startDateTo 帶時間，只比較日期部分', () async {
      final AppDatabase db = getDB();
      final FeedEntity entity = FeedEntity(db);

      final List<int> ids = await FeedHelper.setDefaultData(db);

      final List<Feed> results = await entity.list(startDateTo: DateTime(2026, 3, 1, 23, 59));

      FeedHelper.expectFeeds(results, ids, [3, 0, 4]);
    });

    test('startDateTo，startDate 是 null 的不符合', () async {
      final AppDatabase db = getDB();
      final FeedEntity entity = FeedEntity(db);

      final List<int> ids = await FeedHelper.setDefaultData(db);

      final List<Feed> results = await entity.list(startDateTo: DateTime(2026, 12, 31));

      // 有 startDate 的全部符合，startDate 是 null 的第 5、1 筆不在結果裡
      FeedHelper.expectFeeds(results, ids, [7, 6, 2, 3, 0, 4]);
    });

    test('條件組合', () async {
      final AppDatabase db = getDB();
      final FeedEntity entity = FeedEntity(db);

      final List<int> ids = await FeedHelper.setDefaultData(db);

      final List<Feed> results = await entity.list(hasStartDate: true, hasEndDate: false, startDateTo: DateTime(2026, 6, 1));

      // 三個條件都成立的只有第 6、2 筆
      FeedHelper.expectFeeds(results, ids, [6, 2]);
    });

    test('pageSize 有值, pageNo = null', () async {
      final AppDatabase db = getDB();
      final FeedEntity entity = FeedEntity(db);
      final int pageSize = 3;

      final List<int> ids = await FeedHelper.setDefaultData(db);

      final List<Feed> results = await entity.list(pageSize: pageSize);

      FeedHelper.expectFeeds(results, ids, [7, 6, 2]);
    });

    test('pageSize, pageNo 都有值', () async {
      final AppDatabase db = getDB();
      final FeedEntity entity = FeedEntity(db);
      final int pageSize = 3, pageNo = 2;

      final List<int> ids = await FeedHelper.setDefaultData(db);

      final List<Feed> results = await entity.list(pageSize: pageSize, pageNo: pageNo);

      FeedHelper.expectFeeds(results, ids, [3, 0, 4]);
    });
  });
}

void testWatchList(AppDatabase Function() getDB) {
  group('watchList', () {
    test('沒有參數', () async {
      final AppDatabase db = getDB();
      final FeedEntity entity = FeedEntity(db);

      final List<int> ids = await FeedHelper.setDefaultData(db);

      final List<Feed> results = await entity.watchList().first;

      FeedHelper.expectFeeds(results, ids, [7, 6, 2, 3, 0, 4, 5, 1]);
    });

    test('監聽中新增飼料', () async {
      final AppDatabase db = getDB();
      final FeedEntity entity = FeedEntity(db);

      final List<int> ids = await FeedHelper.setDefaultData(db);

      final queue = StreamQueue(entity.watchList());
      addTearDown(queue.cancel);

      FeedHelper.expectFeeds(await queue.next, ids, [7, 6, 2, 3, 0, 4, 5, 1]);

      // startDate 比預設資料都新，排在最前面
      final int newID = await FeedHelper.insertFeed(db, foodName: 'testA', startDate: DateTime.parse('2026-09-01'));

      final List<Feed> secondList = await queue.next;
      expect(secondList.map((f) => f.feedID).toList(), equals([newID, ...[7, 6, 2, 3, 0, 4, 5, 1].map((i) => ids[i])]));
    });

    test('監聽中刪除飼料', () async {
      final AppDatabase db = getDB();
      final FeedEntity entity = FeedEntity(db);

      final List<int> ids = await FeedHelper.setDefaultData(db);

      final queue = StreamQueue(entity.watchList());
      addTearDown(queue.cancel);

      FeedHelper.expectFeeds(await queue.next, ids, [7, 6, 2, 3, 0, 4, 5, 1]);

      await FeedHelper.deleteFeed(db, ids[7]);

      FeedHelper.expectFeeds(await queue.next, ids, [6, 2, 3, 0, 4, 5, 1]);
    });

    test('監聽 hasStartDate = true', () async {
      final AppDatabase db = getDB();
      final FeedEntity entity = FeedEntity(db);

      final List<int> ids = await FeedHelper.setDefaultData(db);

      final queue = StreamQueue(entity.watchList(hasStartDate: true));
      addTearDown(queue.cancel);

      FeedHelper.expectFeeds(await queue.next, ids, [7, 6, 2, 3, 0, 4]);

      // 第 1 筆（startDate 是 null）補上 startDate，進入範圍
      await FeedHelper.updateFeed(db, ids[1], startDate: DateTime.parse('2026-07-01'));

      // 第 1 筆的 startDate 已和 defaultFeeds 不同，所以只比對 feedID
      final List<Feed> secondList = await queue.next;
      expect(secondList.map((f) => f.feedID).toList(), equals([7, 1, 6, 2, 3, 0, 4].map((i) => ids[i]).toList()));
    });

    test('監聽 hasStartDate = false', () async {
      final AppDatabase db = getDB();
      final FeedEntity entity = FeedEntity(db);

      final List<int> ids = await FeedHelper.setDefaultData(db);

      final queue = StreamQueue(entity.watchList(hasStartDate: false));
      addTearDown(queue.cancel);

      FeedHelper.expectFeeds(await queue.next, ids, [5, 1]);

      // 第 1 筆補上 startDate，離開範圍
      await FeedHelper.updateFeed(db, ids[1], startDate: DateTime.parse('2026-07-01'));

      FeedHelper.expectFeeds(await queue.next, ids, [5]);
    });

    test('監聽 hasEndDate = true', () async {
      final AppDatabase db = getDB();
      final FeedEntity entity = FeedEntity(db);

      final List<int> ids = await FeedHelper.setDefaultData(db);

      final queue = StreamQueue(entity.watchList(hasEndDate: true));
      addTearDown(queue.cancel);

      FeedHelper.expectFeeds(await queue.next, ids, [3, 0, 4]);

      // 第 2 筆（endDate 是 null）補上 endDate，進入範圍
      await FeedHelper.updateFeed(db, ids[2], endDate: DateTime.parse('2026-07-31'));

      // 第 2 筆的 endDate 已和 defaultFeeds 不同，所以只比對 feedID
      final List<Feed> secondList = await queue.next;
      expect(secondList.map((f) => f.feedID).toList(), equals([2, 3, 0, 4].map((i) => ids[i]).toList()));
    });

    test('監聽 hasEndDate = false', () async {
      final AppDatabase db = getDB();
      final FeedEntity entity = FeedEntity(db);

      final List<int> ids = await FeedHelper.setDefaultData(db);

      final queue = StreamQueue(entity.watchList(hasEndDate: false));
      addTearDown(queue.cancel);

      FeedHelper.expectFeeds(await queue.next, ids, [7, 6, 2, 5, 1]);

      // 第 2 筆補上 endDate，離開範圍
      await FeedHelper.updateFeed(db, ids[2], endDate: DateTime.parse('2026-07-31'));

      FeedHelper.expectFeeds(await queue.next, ids, [7, 6, 5, 1]);
    });

    test('監聽 startDateTo', () async {
      final AppDatabase db = getDB();
      final FeedEntity entity = FeedEntity(db);

      final List<int> ids = await FeedHelper.setDefaultData(db);

      final queue = StreamQueue(entity.watchList(startDateTo: DateTime(2026, 3, 1)));
      addTearDown(queue.cancel);

      FeedHelper.expectFeeds(await queue.next, ids, [3, 0, 4]);

      // 第 2 筆（06-01）改成 02-01，進入範圍
      await FeedHelper.updateFeed(db, ids[2], startDate: DateTime.parse('2026-02-01'));

      // 第 2 筆的 startDate 已和 defaultFeeds 不同，所以只比對 feedID
      final List<Feed> secondList = await queue.next;
      expect(secondList.map((f) => f.feedID).toList(), equals([3, 0, 2, 4].map((i) => ids[i]).toList()));
    });
  });
}

void testCreate(AppDatabase Function() getDB) {
  group('create', () {
    test('給所有欄位', () async {
      final AppDatabase db = getDB();
      final FeedEntity entity = FeedEntity(db);

      int feedID = await entity.create(
        foodName: fullSeed.foodName,
        startDate: fullSeed.startDate,
        endDate: fullSeed.endDate,
        feedGranuleOptText: fullSeed.feedGranuleOptText,
        note: fullSeed.note
      );

      Feed? feed = await FeedHelper.queryFeed(db, feedID);

      FeedHelper.expectAFeed(feed,
        feedID: feedID,
        foodName: fullSeed.foodName,
        startDate: fullSeed.startDate,
        endDate: fullSeed.endDate,
        feedGranuleOptText: fullSeed.feedGranuleOptText,
        note: fullSeed.note
      );
    });

    test('只給必填欄位', () async {
      final AppDatabase db = getDB();
      final FeedEntity entity = FeedEntity(db);
      const String foodName = 'testA';

      int feedID = await entity.create(foodName: foodName);

      Feed? feed = await FeedHelper.queryFeed(db, feedID);

      FeedHelper.expectAFeed(feed,
        feedID: feedID,
        foodName: foodName,
        nullStartDate: true,
        nullEndDate: true,
        nullFeedGranuleOptText: true,
        nullNote: true
      );
    });
  });
}

void testUpdate(AppDatabase Function() getDB) {
  group('update', () {
    test('不存在的 id', () async {
      final AppDatabase db = getDB();
      final FeedEntity entity = FeedEntity(db);

      int count = await entity.update(9999, foodName: 'AAAA');

      expect(count, equals(0));
    });

    test('無任何更新內容', () async {
      final AppDatabase db = getDB();
      final FeedEntity entity = FeedEntity(db);

      int feedID = await insertFullSeed(db);

      int count = await entity.update(feedID);

      expect(count, equals(0));
    });

    test('確認只更新一筆資料', () async {
      final AppDatabase db = getDB();
      final FeedEntity entity = FeedEntity(db);

      const String updateFoodName = 'updateA';

      int feedID0 = await insertFullSeed(db);
      int feedID1 = await insertFullSeed(db);

      int count = await entity.update(feedID0, foodName: updateFoodName);

      expect(count, equals(1));

      FeedHelper.expectAFeed(await FeedHelper.queryFeed(db, feedID0), foodName: updateFoodName);
      FeedHelper.expectAFeed(await FeedHelper.queryFeed(db, feedID1), foodName: fullSeed.foodName);
    });

    test('foodName', () async {
      final AppDatabase db = getDB();
      final FeedEntity entity = FeedEntity(db);

      const String updateFoodName = 'updateA';

      int feedID = await insertFullSeed(db);

      final int count = await entity.update(feedID, foodName: updateFoodName);

      expect(count, equals(1));

      FeedHelper.expectAFeed(await FeedHelper.queryFeed(db, feedID),
        foodName: updateFoodName,
        startDate: fullSeed.startDate,
        endDate: fullSeed.endDate,
        feedGranuleOptText: fullSeed.feedGranuleOptText,
        note: fullSeed.note
      );
    });

    test('startDate', () async {
      final AppDatabase db = getDB();
      final FeedEntity entity = FeedEntity(db);

      final DateTime updStartDate = DateTime.parse('2026-10-21');

      int feedID = await insertFullSeed(db);

      final int count = await entity.update(feedID, startDate: updStartDate);

      expect(count, equals(1));

      FeedHelper.expectAFeed(await FeedHelper.queryFeed(db, feedID),
        foodName: fullSeed.foodName,
        startDate: updStartDate,
        endDate: fullSeed.endDate,
        feedGranuleOptText: fullSeed.feedGranuleOptText,
        note: fullSeed.note
      );
    });

    test('clearStartDate', () async {
      final AppDatabase db = getDB();
      final FeedEntity entity = FeedEntity(db);

      int feedID = await insertFullSeed(db);

      final int count = await entity.update(feedID, clearStartDate: true);

      expect(count, equals(1));

      FeedHelper.expectAFeed(await FeedHelper.queryFeed(db, feedID),
        foodName: fullSeed.foodName,
        nullStartDate: true,
        endDate: fullSeed.endDate,
        feedGranuleOptText: fullSeed.feedGranuleOptText,
        note: fullSeed.note
      );
    });

    test('startDate vs clearStartDate', () async {
      final AppDatabase db = getDB();
      final FeedEntity entity = FeedEntity(db);

      final DateTime updStartDate = DateTime.parse('2026-10-21');

      int feedID = await insertFullSeed(db);

      final int count = await entity.update(feedID, startDate: updStartDate, clearStartDate: true);

      expect(count, equals(1));

      FeedHelper.expectAFeed(await FeedHelper.queryFeed(db, feedID), startDate: updStartDate);
    });

    test('endDate', () async {
      final AppDatabase db = getDB();
      final FeedEntity entity = FeedEntity(db);

      final DateTime updEndDate = DateTime.parse('2026-10-21');

      int feedID = await insertFullSeed(db);

      final int count = await entity.update(feedID, endDate: updEndDate);

      expect(count, equals(1));

      FeedHelper.expectAFeed(await FeedHelper.queryFeed(db, feedID),
        foodName: fullSeed.foodName,
        startDate: fullSeed.startDate,
        endDate: updEndDate,
        feedGranuleOptText: fullSeed.feedGranuleOptText,
        note: fullSeed.note
      );
    });

    test('clearEndDate', () async {
      final AppDatabase db = getDB();
      final FeedEntity entity = FeedEntity(db);

      int feedID = await insertFullSeed(db);

      final int count = await entity.update(feedID, clearEndDate: true);

      expect(count, equals(1));

      FeedHelper.expectAFeed(await FeedHelper.queryFeed(db, feedID),
        foodName: fullSeed.foodName,
        startDate: fullSeed.startDate,
        nullEndDate: true,
        feedGranuleOptText: fullSeed.feedGranuleOptText,
        note: fullSeed.note
      );
    });

    test('endDate vs clearEndDate', () async {
      final AppDatabase db = getDB();
      final FeedEntity entity = FeedEntity(db);

      final DateTime updEndDate = DateTime.parse('2026-10-21');

      int feedID = await insertFullSeed(db);

      final int count = await entity.update(feedID, endDate: updEndDate, clearEndDate: true);

      expect(count, equals(1));

      FeedHelper.expectAFeed(await FeedHelper.queryFeed(db, feedID), endDate: updEndDate);
    });

    test('feedGranuleOptText', () async {
      final AppDatabase db = getDB();
      final FeedEntity entity = FeedEntity(db);

      const String updGranule = 'granuleB';

      int feedID = await insertFullSeed(db);

      final int count = await entity.update(feedID, feedGranuleOptText: updGranule);

      expect(count, equals(1));

      FeedHelper.expectAFeed(await FeedHelper.queryFeed(db, feedID),
        foodName: fullSeed.foodName,
        startDate: fullSeed.startDate,
        endDate: fullSeed.endDate,
        feedGranuleOptText: updGranule,
        note: fullSeed.note
      );
    });

    test('clearFeedGranuleOptText', () async {
      final AppDatabase db = getDB();
      final FeedEntity entity = FeedEntity(db);

      int feedID = await insertFullSeed(db);

      final int count = await entity.update(feedID, clearFeedGranuleOptText: true);

      expect(count, equals(1));

      FeedHelper.expectAFeed(await FeedHelper.queryFeed(db, feedID),
        foodName: fullSeed.foodName,
        startDate: fullSeed.startDate,
        endDate: fullSeed.endDate,
        nullFeedGranuleOptText: true,
        note: fullSeed.note
      );
    });

    test('feedGranuleOptText vs clearFeedGranuleOptText', () async {
      final AppDatabase db = getDB();
      final FeedEntity entity = FeedEntity(db);

      const String updGranule = 'granuleB';

      int feedID = await insertFullSeed(db);

      final int count = await entity.update(feedID, feedGranuleOptText: updGranule, clearFeedGranuleOptText: true);

      expect(count, equals(1));

      FeedHelper.expectAFeed(await FeedHelper.queryFeed(db, feedID), feedGranuleOptText: updGranule);
    });

    test('note', () async {
      final AppDatabase db = getDB();
      final FeedEntity entity = FeedEntity(db);

      const String updNote = 'noteB';

      int feedID = await insertFullSeed(db);

      final int count = await entity.update(feedID, note: updNote);

      expect(count, equals(1));

      FeedHelper.expectAFeed(await FeedHelper.queryFeed(db, feedID),
        foodName: fullSeed.foodName,
        startDate: fullSeed.startDate,
        endDate: fullSeed.endDate,
        feedGranuleOptText: fullSeed.feedGranuleOptText,
        note: updNote
      );
    });

    test('clearNote', () async {
      final AppDatabase db = getDB();
      final FeedEntity entity = FeedEntity(db);

      int feedID = await insertFullSeed(db);

      final int count = await entity.update(feedID, clearNote: true);

      expect(count, equals(1));

      FeedHelper.expectAFeed(await FeedHelper.queryFeed(db, feedID),
        foodName: fullSeed.foodName,
        startDate: fullSeed.startDate,
        endDate: fullSeed.endDate,
        feedGranuleOptText: fullSeed.feedGranuleOptText,
        nullNote: true
      );
    });

    test('note vs clearNote', () async {
      final AppDatabase db = getDB();
      final FeedEntity entity = FeedEntity(db);

      const String updNote = 'noteB';

      int feedID = await insertFullSeed(db);

      final int count = await entity.update(feedID, note: updNote, clearNote: true);

      expect(count, equals(1));

      FeedHelper.expectAFeed(await FeedHelper.queryFeed(db, feedID), note: updNote);
    });
  });
}

void testDelete(AppDatabase Function() getDB) {
  group('delete', () {
    test('刪除存在的資料', () async {
      final AppDatabase db = getDB();
      final FeedEntity entity = FeedEntity(db);

      int feedID = await insertFullSeed(db);

      final int count = await entity.delete(feedID);
      expect(count, equals(1));

      expect(await FeedHelper.queryFeed(db, feedID), isNull);
    });

    test('刪除不存在的資料', () async {
      final AppDatabase db = getDB();
      final FeedEntity entity = FeedEntity(db);

      int count = await entity.delete(99999999);

      expect(count, equals(0));
    });

    test('確認只刪除一筆資料', () async {
      final AppDatabase db = getDB();
      final FeedEntity entity = FeedEntity(db);

      int feedID0 = await insertFullSeed(db);
      int feedID1 = await insertFullSeed(db);

      final int count = await entity.delete(feedID0);
      expect(count, equals(1));

      expect(await FeedHelper.queryFeed(db, feedID0), isNull);
      expect(await FeedHelper.queryFeed(db, feedID1), isNotNull);
    });

    test('有接受度時，回傳值只計算 feeds 表', () async {
      final AppDatabase db = getDB();
      final FeedEntity entity = FeedEntity(db);

      int feedID = await insertFullSeed(db);
      int catID = await CatHelper.insertCat(db, name: 'catA');
      await db.into(db.feedAcceptances).insert(FeedAcceptancesCompanion.insert(feedID: feedID, catID: catID));

      final int count = await entity.delete(feedID);

      // 接受度由 cascade 一併刪除，但不計入回傳值（cascade 本身由 db 測試驗證）
      expect(count, equals(1));
    });
  });
}
