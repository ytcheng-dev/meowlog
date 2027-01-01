import 'package:async/async.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helper/cat_helper.dart';
import '../helper/feed_helper.dart';
import '../helper/feed_acceptance_helper.dart';

import 'package:meowlog/db/app_database.dart';

import 'package:meowlog/entity/feed_acceptance_entity.dart';

import 'package:meowlog/models/feed_acceptance.dart';

void main() {
  group('entity/feed_acceptance_entity', () {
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
const ({String acceptanceOptText, String note}) fullSeed = (
  acceptanceOptText: 'optA',
  note: 'noteA'
);

// 寫入一款飼料和一隻貓，作為接受度的外鍵
Future<({int feedID, int catID})> insertFeedAndCat(AppDatabase db) async {
  final int feedID = await FeedHelper.insertFeed(db, foodName: 'foodA');
  final int catID = await CatHelper.insertCat(db, name: 'catA');

  return (feedID: feedID, catID: catID);
}

Future<int> insertFullSeed(AppDatabase db, {required int feedID, required int catID}) {
  return FeedAcceptanceHelper.insertFeedAcceptance(db,
    feedID: feedID,
    catID: catID,
    acceptanceOptText: fullSeed.acceptanceOptText,
    note: fullSeed.note
  );
}

void testQuery(AppDatabase Function() getDB) {
  group('query', () {
    test('不存在的 id', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceEntity entity = FeedAcceptanceEntity(db);

      final FeedAcceptance? acceptance = await entity.query(99999);

      expect(acceptance, isNull);
    });

    test('一般查詢', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceEntity entity = FeedAcceptanceEntity(db);

      final parent = await insertFeedAndCat(db);
      int feedAcptID = await insertFullSeed(db, feedID: parent.feedID, catID: parent.catID);

      final FeedAcceptance? acceptance = await entity.query(feedAcptID);

      FeedAcceptanceHelper.expectAFeedAcceptance(acceptance,
        feedAcptID: feedAcptID,
        feedID: parent.feedID,
        catID: parent.catID,
        acceptanceOptText: fullSeed.acceptanceOptText,
        note: fullSeed.note
      );
    });
  });
}

void testWatchQuery(AppDatabase Function() getDB) {
  group('watchQuery', () {
    test('不存在的 id', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceEntity entity = FeedAcceptanceEntity(db);

      await expectLater(entity.watchQuery(999999), emits(isNull));
    });

    test('一般監聽', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceEntity entity = FeedAcceptanceEntity(db);

      final parent = await insertFeedAndCat(db);
      int feedAcptID = await insertFullSeed(db, feedID: parent.feedID, catID: parent.catID);

      await expectLater(
        entity.watchQuery(feedAcptID),
        emits(isA<FeedAcceptance>().having((a) => a.acceptanceOptText, 'acceptanceOptText', fullSeed.acceptanceOptText))
      );
    });

    test('監聽變更資料', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceEntity entity = FeedAcceptanceEntity(db);

      const String updOptText = 'optB';

      final parent = await insertFeedAndCat(db);
      int feedAcptID = await insertFullSeed(db, feedID: parent.feedID, catID: parent.catID);

      final queue = StreamQueue(entity.watchQuery(feedAcptID));
      addTearDown(queue.cancel);
      FeedAcceptanceHelper.expectAFeedAcceptance(await queue.next, acceptanceOptText: fullSeed.acceptanceOptText);
      await FeedAcceptanceHelper.updateFeedAcceptance(db, feedAcptID, acceptanceOptText: updOptText);
      FeedAcceptanceHelper.expectAFeedAcceptance(await queue.next, acceptanceOptText: updOptText);
    });

    test('監聽刪除資料', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceEntity entity = FeedAcceptanceEntity(db);

      final parent = await insertFeedAndCat(db);
      int feedAcptID = await insertFullSeed(db, feedID: parent.feedID, catID: parent.catID);

      final queue = StreamQueue(entity.watchQuery(feedAcptID));
      addTearDown(queue.cancel);
      FeedAcceptanceHelper.expectAFeedAcceptance(await queue.next, feedAcptID: feedAcptID);
      await FeedAcceptanceHelper.deleteFeedAcceptance(db, feedAcptID);
      expect(await queue.next, isNull);
    });
  });
}

void testList(AppDatabase Function() getDB) {
  group('list', () {
    test('無輸入參數（排序）', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceEntity entity = FeedAcceptanceEntity(db);

      final FeedAcceptanceDefaultIDs data = await FeedAcceptanceHelper.setDefaultData(db);

      final List<FeedAcceptance> results = await entity.list();

      // feedID 由小到大：飼料 0 的第 4、6、1 筆，飼料 1 的第 3、5 筆，飼料 2 的第 2、0 筆
      // feedID 相同時 catID 由小到大，和寫入順序不同
      FeedAcceptanceHelper.expectFeedAcceptances(results, data, [4, 6, 1, 3, 5, 2, 0]);
    });

    test('feedID', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceEntity entity = FeedAcceptanceEntity(db);

      final FeedAcceptanceDefaultIDs data = await FeedAcceptanceHelper.setDefaultData(db);

      final List<FeedAcceptance> results = await entity.list(feedID: data.feedIDs[0]);

      FeedAcceptanceHelper.expectFeedAcceptances(results, data, [4, 6, 1]);
    });

    test('catID', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceEntity entity = FeedAcceptanceEntity(db);

      final FeedAcceptanceDefaultIDs data = await FeedAcceptanceHelper.setDefaultData(db);

      final List<FeedAcceptance> results = await entity.list(catID: data.catIDs[1]);

      // 寫入順序是第 0、3、6 筆，依 feedID 排序後剛好相反
      FeedAcceptanceHelper.expectFeedAcceptances(results, data, [6, 3, 0]);
    });

    test('feedID 與 catID，有符合的資料', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceEntity entity = FeedAcceptanceEntity(db);

      final FeedAcceptanceDefaultIDs data = await FeedAcceptanceHelper.setDefaultData(db);

      final List<FeedAcceptance> results = await entity.list(feedID: data.feedIDs[1], catID: data.catIDs[2]);

      FeedAcceptanceHelper.expectFeedAcceptances(results, data, [5]);
    });

    test('feedID 與 catID，沒有符合的資料', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceEntity entity = FeedAcceptanceEntity(db);

      final FeedAcceptanceDefaultIDs data = await FeedAcceptanceHelper.setDefaultData(db);

      // 飼料 1 有接受度、貓 0 也有接受度，但這一組沒有
      final List<FeedAcceptance> results = await entity.list(feedID: data.feedIDs[1], catID: data.catIDs[0]);

      FeedAcceptanceHelper.expectFeedAcceptances(results, data, []);
    });

    test('pageSize 有值, pageNo = null', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceEntity entity = FeedAcceptanceEntity(db);
      final int pageSize = 2;

      final FeedAcceptanceDefaultIDs data = await FeedAcceptanceHelper.setDefaultData(db);

      final List<FeedAcceptance> results = await entity.list(pageSize: pageSize);

      FeedAcceptanceHelper.expectFeedAcceptances(results, data, [4, 6]);
    });

    test('pageSize, pageNo 都有值', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceEntity entity = FeedAcceptanceEntity(db);
      final int pageSize = 2, pageNo = 2;

      final FeedAcceptanceDefaultIDs data = await FeedAcceptanceHelper.setDefaultData(db);

      final List<FeedAcceptance> results = await entity.list(pageSize: pageSize, pageNo: pageNo);

      FeedAcceptanceHelper.expectFeedAcceptances(results, data, [1, 3]);
    });
  });
}

void testWatchList(AppDatabase Function() getDB) {
  group('watchList', () {
    test('沒有參數', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceEntity entity = FeedAcceptanceEntity(db);

      final FeedAcceptanceDefaultIDs data = await FeedAcceptanceHelper.setDefaultData(db);

      final List<FeedAcceptance> results = await entity.watchList().first;

      FeedAcceptanceHelper.expectFeedAcceptances(results, data, [4, 6, 1, 3, 5, 2, 0]);
    });

    test('監聽中新增接受度', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceEntity entity = FeedAcceptanceEntity(db);

      final FeedAcceptanceDefaultIDs data = await FeedAcceptanceHelper.setDefaultData(db);

      final queue = StreamQueue(entity.watchList());
      addTearDown(queue.cancel);

      FeedAcceptanceHelper.expectFeedAcceptances(await queue.next, data, [4, 6, 1, 3, 5, 2, 0]);

      // 飼料 1 的貓 0，排在飼料 1 的最前面
      final int newID = await FeedAcceptanceHelper.insertFeedAcceptance(db, feedID: data.feedIDs[1], catID: data.catIDs[0]);

      final List<FeedAcceptance> secondList = await queue.next;
      expect(secondList.map((a) => a.feedAcptID).toList(), equals([...[4, 6, 1].map((i) => data.ids[i]), newID, ...[3, 5, 2, 0].map((i) => data.ids[i])]));
    });

    test('監聽中刪除接受度', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceEntity entity = FeedAcceptanceEntity(db);

      final FeedAcceptanceDefaultIDs data = await FeedAcceptanceHelper.setDefaultData(db);

      final queue = StreamQueue(entity.watchList());
      addTearDown(queue.cancel);

      FeedAcceptanceHelper.expectFeedAcceptances(await queue.next, data, [4, 6, 1, 3, 5, 2, 0]);

      await FeedAcceptanceHelper.deleteFeedAcceptance(db, data.ids[6]);

      FeedAcceptanceHelper.expectFeedAcceptances(await queue.next, data, [4, 1, 3, 5, 2, 0]);
    });

    test('監聽 feedID，新增的資料進入範圍', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceEntity entity = FeedAcceptanceEntity(db);

      final FeedAcceptanceDefaultIDs data = await FeedAcceptanceHelper.setDefaultData(db);

      final queue = StreamQueue(entity.watchList(feedID: data.feedIDs[0]));
      addTearDown(queue.cancel);

      FeedAcceptanceHelper.expectFeedAcceptances(await queue.next, data, [4, 6, 1]);

      // 飼料 0 的貓 3，catID 最大，排在最後
      final int newID = await FeedAcceptanceHelper.insertFeedAcceptance(db, feedID: data.feedIDs[0], catID: data.catIDs[3]);

      final List<FeedAcceptance> secondList = await queue.next;
      expect(secondList.map((a) => a.feedAcptID).toList(), equals([...[4, 6, 1].map((i) => data.ids[i]), newID]));
    });

    test('監聽 feedID，刪除的資料離開範圍', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceEntity entity = FeedAcceptanceEntity(db);

      final FeedAcceptanceDefaultIDs data = await FeedAcceptanceHelper.setDefaultData(db);

      final queue = StreamQueue(entity.watchList(feedID: data.feedIDs[0]));
      addTearDown(queue.cancel);

      FeedAcceptanceHelper.expectFeedAcceptances(await queue.next, data, [4, 6, 1]);

      await FeedAcceptanceHelper.deleteFeedAcceptance(db, data.ids[6]);

      FeedAcceptanceHelper.expectFeedAcceptances(await queue.next, data, [4, 1]);
    });

    test('監聽 catID，新增的資料進入範圍', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceEntity entity = FeedAcceptanceEntity(db);

      final FeedAcceptanceDefaultIDs data = await FeedAcceptanceHelper.setDefaultData(db);

      final queue = StreamQueue(entity.watchList(catID: data.catIDs[1]));
      addTearDown(queue.cancel);

      FeedAcceptanceHelper.expectFeedAcceptances(await queue.next, data, [6, 3, 0]);

      // 飼料 3 的貓 1，feedID 最大，排在最後
      final int newID = await FeedAcceptanceHelper.insertFeedAcceptance(db, feedID: data.feedIDs[3], catID: data.catIDs[1]);

      final List<FeedAcceptance> secondList = await queue.next;
      expect(secondList.map((a) => a.feedAcptID).toList(), equals([...[6, 3, 0].map((i) => data.ids[i]), newID]));
    });

    test('監聽 catID，刪除的資料離開範圍', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceEntity entity = FeedAcceptanceEntity(db);

      final FeedAcceptanceDefaultIDs data = await FeedAcceptanceHelper.setDefaultData(db);

      final queue = StreamQueue(entity.watchList(catID: data.catIDs[1]));
      addTearDown(queue.cancel);

      FeedAcceptanceHelper.expectFeedAcceptances(await queue.next, data, [6, 3, 0]);

      await FeedAcceptanceHelper.deleteFeedAcceptance(db, data.ids[3]);

      FeedAcceptanceHelper.expectFeedAcceptances(await queue.next, data, [6, 0]);
    });

    test('監聽 feedID 與 catID，0 筆變 1 筆', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceEntity entity = FeedAcceptanceEntity(db);

      final FeedAcceptanceDefaultIDs data = await FeedAcceptanceHelper.setDefaultData(db);

      final queue = StreamQueue(entity.watchList(feedID: data.feedIDs[1], catID: data.catIDs[0]));
      addTearDown(queue.cancel);

      FeedAcceptanceHelper.expectFeedAcceptances(await queue.next, data, []);

      final int newID = await FeedAcceptanceHelper.insertFeedAcceptance(db, feedID: data.feedIDs[1], catID: data.catIDs[0]);

      final List<FeedAcceptance> secondList = await queue.next;
      expect(secondList.map((a) => a.feedAcptID).toList(), equals([newID]));
    });

    test('監聽 feedID 與 catID，1 筆變 0 筆', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceEntity entity = FeedAcceptanceEntity(db);

      final FeedAcceptanceDefaultIDs data = await FeedAcceptanceHelper.setDefaultData(db);

      final queue = StreamQueue(entity.watchList(feedID: data.feedIDs[1], catID: data.catIDs[2]));
      addTearDown(queue.cancel);

      FeedAcceptanceHelper.expectFeedAcceptances(await queue.next, data, [5]);

      await FeedAcceptanceHelper.deleteFeedAcceptance(db, data.ids[5]);

      FeedAcceptanceHelper.expectFeedAcceptances(await queue.next, data, []);
    });

    test('監聽中刪除飼料', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceEntity entity = FeedAcceptanceEntity(db);

      final FeedAcceptanceDefaultIDs data = await FeedAcceptanceHelper.setDefaultData(db);

      final queue = StreamQueue(entity.watchList());
      addTearDown(queue.cancel);

      FeedAcceptanceHelper.expectFeedAcceptances(await queue.next, data, [4, 6, 1, 3, 5, 2, 0]);

      // 飼料 0 的接受度（第 4、6、1 筆）由外鍵連鎖刪除
      await FeedHelper.deleteFeed(db, data.feedIDs[0]);

      FeedAcceptanceHelper.expectFeedAcceptances(await queue.next, data, [3, 5, 2, 0]);
    });

    test('監聽中刪除貓', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceEntity entity = FeedAcceptanceEntity(db);

      final FeedAcceptanceDefaultIDs data = await FeedAcceptanceHelper.setDefaultData(db);

      final queue = StreamQueue(entity.watchList());
      addTearDown(queue.cancel);

      FeedAcceptanceHelper.expectFeedAcceptances(await queue.next, data, [4, 6, 1, 3, 5, 2, 0]);

      // 貓 1 的接受度（第 6、3、0 筆）由外鍵連鎖刪除
      await CatHelper.deleteCat(db, data.catIDs[1]);

      FeedAcceptanceHelper.expectFeedAcceptances(await queue.next, data, [4, 1, 5, 2]);
    });

    test('監聽沒有接受度的飼料，刪除這款飼料', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceEntity entity = FeedAcceptanceEntity(db);

      final FeedAcceptanceDefaultIDs data = await FeedAcceptanceHelper.setDefaultData(db);

      final queue = StreamQueue(entity.watchList(feedID: data.feedIDs[3]));
      addTearDown(queue.cancel);

      FeedAcceptanceHelper.expectFeedAcceptances(await queue.next, data, []);

      await FeedHelper.deleteFeed(db, data.feedIDs[3]);

      // 沒有連鎖刪除任何接受度，仍然要送出新的結果（api 的 watchList 依賴這個行為確認飼料被刪除）
      // 沒有送出時，不等到測試逾時，2 秒後就失敗
      FeedAcceptanceHelper.expectFeedAcceptances(await queue.next.timeout(const Duration(seconds: 2)), data, []);
    });
  });
}

void testCreate(AppDatabase Function() getDB) {
  group('create', () {
    test('給所有欄位', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceEntity entity = FeedAcceptanceEntity(db);

      final parent = await insertFeedAndCat(db);

      int feedAcptID = await entity.create(
        feedID: parent.feedID,
        catID: parent.catID,
        acceptanceOptText: fullSeed.acceptanceOptText,
        note: fullSeed.note
      );

      FeedAcceptance? acceptance = await FeedAcceptanceHelper.queryFeedAcceptance(db, feedAcptID);

      FeedAcceptanceHelper.expectAFeedAcceptance(acceptance,
        feedAcptID: feedAcptID,
        feedID: parent.feedID,
        catID: parent.catID,
        acceptanceOptText: fullSeed.acceptanceOptText,
        note: fullSeed.note
      );
    });

    test('只給必填欄位', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceEntity entity = FeedAcceptanceEntity(db);

      final parent = await insertFeedAndCat(db);

      int feedAcptID = await entity.create(feedID: parent.feedID, catID: parent.catID);

      FeedAcceptance? acceptance = await FeedAcceptanceHelper.queryFeedAcceptance(db, feedAcptID);

      FeedAcceptanceHelper.expectAFeedAcceptance(acceptance,
        feedAcptID: feedAcptID,
        feedID: parent.feedID,
        catID: parent.catID,
        nullAcceptanceOptText: true,
        nullNote: true
      );
    });
  });
}

void testUpdate(AppDatabase Function() getDB) {
  group('update', () {
    test('不存在的 id', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceEntity entity = FeedAcceptanceEntity(db);

      int count = await entity.update(9999, acceptanceOptText: 'AAAA');

      expect(count, equals(0));
    });

    test('無任何更新內容', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceEntity entity = FeedAcceptanceEntity(db);

      final parent = await insertFeedAndCat(db);
      int feedAcptID = await insertFullSeed(db, feedID: parent.feedID, catID: parent.catID);

      int count = await entity.update(feedAcptID);

      expect(count, equals(0));
    });

    test('確認只更新一筆資料', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceEntity entity = FeedAcceptanceEntity(db);

      const String updOptText = 'optB';

      // 同一款飼料、不同的貓，避開 unique 限制
      final parent = await insertFeedAndCat(db);
      final int catID1 = await CatHelper.insertCat(db, name: 'catB');
      int feedAcptID0 = await insertFullSeed(db, feedID: parent.feedID, catID: parent.catID);
      int feedAcptID1 = await insertFullSeed(db, feedID: parent.feedID, catID: catID1);

      int count = await entity.update(feedAcptID0, acceptanceOptText: updOptText);

      expect(count, equals(1));

      FeedAcceptanceHelper.expectAFeedAcceptance(await FeedAcceptanceHelper.queryFeedAcceptance(db, feedAcptID0), acceptanceOptText: updOptText);
      FeedAcceptanceHelper.expectAFeedAcceptance(await FeedAcceptanceHelper.queryFeedAcceptance(db, feedAcptID1), acceptanceOptText: fullSeed.acceptanceOptText);
    });

    test('acceptanceOptText', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceEntity entity = FeedAcceptanceEntity(db);

      const String updOptText = 'optB';

      final parent = await insertFeedAndCat(db);
      int feedAcptID = await insertFullSeed(db, feedID: parent.feedID, catID: parent.catID);

      final int count = await entity.update(feedAcptID, acceptanceOptText: updOptText);

      expect(count, equals(1));

      FeedAcceptanceHelper.expectAFeedAcceptance(await FeedAcceptanceHelper.queryFeedAcceptance(db, feedAcptID),
        feedID: parent.feedID,
        catID: parent.catID,
        acceptanceOptText: updOptText,
        note: fullSeed.note
      );
    });

    test('clearAcceptanceOptText', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceEntity entity = FeedAcceptanceEntity(db);

      final parent = await insertFeedAndCat(db);
      int feedAcptID = await insertFullSeed(db, feedID: parent.feedID, catID: parent.catID);

      final int count = await entity.update(feedAcptID, clearAcceptanceOptText: true);

      expect(count, equals(1));

      FeedAcceptanceHelper.expectAFeedAcceptance(await FeedAcceptanceHelper.queryFeedAcceptance(db, feedAcptID),
        feedID: parent.feedID,
        catID: parent.catID,
        nullAcceptanceOptText: true,
        note: fullSeed.note
      );
    });

    test('acceptanceOptText vs clearAcceptanceOptText', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceEntity entity = FeedAcceptanceEntity(db);

      const String updOptText = 'optB';

      final parent = await insertFeedAndCat(db);
      int feedAcptID = await insertFullSeed(db, feedID: parent.feedID, catID: parent.catID);

      final int count = await entity.update(feedAcptID, acceptanceOptText: updOptText, clearAcceptanceOptText: true);

      expect(count, equals(1));

      FeedAcceptanceHelper.expectAFeedAcceptance(await FeedAcceptanceHelper.queryFeedAcceptance(db, feedAcptID),
        feedID: parent.feedID,
        catID: parent.catID,
        acceptanceOptText: updOptText
      );
    });

    test('note', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceEntity entity = FeedAcceptanceEntity(db);

      const String updNote = 'noteB';

      final parent = await insertFeedAndCat(db);
      int feedAcptID = await insertFullSeed(db, feedID: parent.feedID, catID: parent.catID);

      final int count = await entity.update(feedAcptID, note: updNote);

      expect(count, equals(1));

      FeedAcceptanceHelper.expectAFeedAcceptance(await FeedAcceptanceHelper.queryFeedAcceptance(db, feedAcptID),
        feedID: parent.feedID,
        catID: parent.catID,
        acceptanceOptText: fullSeed.acceptanceOptText,
        note: updNote
      );
    });

    test('clearNote', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceEntity entity = FeedAcceptanceEntity(db);

      final parent = await insertFeedAndCat(db);
      int feedAcptID = await insertFullSeed(db, feedID: parent.feedID, catID: parent.catID);

      final int count = await entity.update(feedAcptID, clearNote: true);

      expect(count, equals(1));

      FeedAcceptanceHelper.expectAFeedAcceptance(await FeedAcceptanceHelper.queryFeedAcceptance(db, feedAcptID),
        feedID: parent.feedID,
        catID: parent.catID,
        acceptanceOptText: fullSeed.acceptanceOptText,
        nullNote: true
      );
    });

    test('note vs clearNote', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceEntity entity = FeedAcceptanceEntity(db);

      const String updNote = 'noteB';

      final parent = await insertFeedAndCat(db);
      int feedAcptID = await insertFullSeed(db, feedID: parent.feedID, catID: parent.catID);

      final int count = await entity.update(feedAcptID, note: updNote, clearNote: true);

      expect(count, equals(1));

      FeedAcceptanceHelper.expectAFeedAcceptance(await FeedAcceptanceHelper.queryFeedAcceptance(db, feedAcptID),
        feedID: parent.feedID,
        catID: parent.catID,
        note: updNote
      );
    });
  });
}

void testDelete(AppDatabase Function() getDB) {
  group('delete', () {
    test('刪除存在的資料', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceEntity entity = FeedAcceptanceEntity(db);

      final parent = await insertFeedAndCat(db);
      int feedAcptID = await insertFullSeed(db, feedID: parent.feedID, catID: parent.catID);

      final int count = await entity.delete(feedAcptID);
      expect(count, equals(1));

      expect(await FeedAcceptanceHelper.queryFeedAcceptance(db, feedAcptID), isNull);
    });

    test('刪除不存在的資料', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceEntity entity = FeedAcceptanceEntity(db);

      int count = await entity.delete(99999999);

      expect(count, equals(0));
    });

    test('確認只刪除一筆資料', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceEntity entity = FeedAcceptanceEntity(db);

      // 同一款飼料、不同的貓，避開 unique 限制
      final parent = await insertFeedAndCat(db);
      final int catID1 = await CatHelper.insertCat(db, name: 'catB');
      int feedAcptID0 = await insertFullSeed(db, feedID: parent.feedID, catID: parent.catID);
      int feedAcptID1 = await insertFullSeed(db, feedID: parent.feedID, catID: catID1);

      final int count = await entity.delete(feedAcptID0);
      expect(count, equals(1));

      expect(await FeedAcceptanceHelper.queryFeedAcceptance(db, feedAcptID0), isNull);
      expect(await FeedAcceptanceHelper.queryFeedAcceptance(db, feedAcptID1), isNotNull);
    });
  });
}
