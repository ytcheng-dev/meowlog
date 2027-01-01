import 'package:async/async.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helper/feed_helper.dart';
import '../helper/feed_acceptance_helper.dart';

import 'package:meowlog/db/app_database.dart';

import 'package:meowlog/entity/cat_entity.dart';
import 'package:meowlog/entity/feed_entity.dart';
import 'package:meowlog/entity/feed_acceptance_entity.dart';

import 'package:meowlog/api/feed_acceptance_api.dart';

import 'package:meowlog/models/feed_acceptance.dart';

void main() {
  group('api/feed_acceptance_api', () {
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

    // 各測試使用的預設資料（FeedAcceptanceHelper.setDefaultData）：飼料 3～7 沒有接受度，飼料 1 是囤糧（沒有開始日），貓 0 已封存
    testWatchList(getDB);
    testSetAcceptance(getDB);
    testClearAcceptance(getDB);
    testSetNote(getDB);
  });
}

FeedAcceptanceApi createFeedAcceptanceApi(AppDatabase db) {
  return FeedAcceptanceApi(FeedAcceptanceEntity(db), FeedEntity(db), CatEntity(db));
}

void testWatchList(AppDatabase Function() getDB) {
  group('watchList', () {
    test('feedID <= 0', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceApi api = createFeedAcceptanceApi(db);

      await expectLater(
        api.watchList(feedID: 0),
        emitsError(isA<ApiException>().having((e) => e.code, 'code', FeedAcceptanceErrorCode.invalidFeedID))
      );
    });

    test('feedID 不存在', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceApi api = createFeedAcceptanceApi(db);

      await expectLater(
        api.watchList(feedID: 123444),
        emitsError(isA<ApiException>().having((e) => e.code, 'code', FeedAcceptanceErrorCode.invalidFeedID))
      );
    });

    test('沒給 feedID', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceApi api = createFeedAcceptanceApi(db);
      final FeedAcceptanceDefaultIDs data = await FeedAcceptanceHelper.setDefaultData(db);

      final List<FeedAcceptance> results = await api.watchList().first;

      FeedAcceptanceHelper.expectFeedAcceptances(results, data, [4, 6, 1, 3, 5, 2, 0]);
    });

    test('feedID', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceApi api = createFeedAcceptanceApi(db);
      final FeedAcceptanceDefaultIDs data = await FeedAcceptanceHelper.setDefaultData(db);

      final List<FeedAcceptance> results = await api.watchList(feedID: data.feedIDs[0]).first;

      FeedAcceptanceHelper.expectFeedAcceptances(results, data, [4, 6, 1]);
    });

    test('沒有接受度的飼料', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceApi api = createFeedAcceptanceApi(db);
      final FeedAcceptanceDefaultIDs data = await FeedAcceptanceHelper.setDefaultData(db);

      final List<FeedAcceptance> results = await api.watchList(feedID: data.feedIDs[3]).first;

      expect(results, isEmpty);
    });

    test('監看中修改', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceApi api = createFeedAcceptanceApi(db);
      final FeedAcceptanceDefaultIDs data = await FeedAcceptanceHelper.setDefaultData(db);

      final queue = StreamQueue(api.watchList(feedID: data.feedIDs[0]));
      addTearDown(queue.cancel);
      FeedAcceptanceHelper.expectFeedAcceptances(await queue.next, data, [4, 6, 1]);

      await FeedAcceptanceHelper.updateFeedAcceptance(db, data.ids[6], acceptanceOptText: 'opt3');

      final List<FeedAcceptance> secondList = await queue.next;
      expect(secondList.map((a) => a.feedAcptID).toList(), equals([4, 6, 1].map((i) => data.ids[i]).toList()));
      FeedAcceptanceHelper.expectAFeedAcceptance(secondList[1], acceptanceOptText: 'opt3');
    });

    test('監看中新增', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceApi api = createFeedAcceptanceApi(db);
      final FeedAcceptanceDefaultIDs data = await FeedAcceptanceHelper.setDefaultData(db);

      final queue = StreamQueue(api.watchList(feedID: data.feedIDs[0]));
      addTearDown(queue.cancel);
      FeedAcceptanceHelper.expectFeedAcceptances(await queue.next, data, [4, 6, 1]);

      final int newID = await FeedAcceptanceHelper.insertFeedAcceptance(db, feedID: data.feedIDs[0], catID: data.catIDs[3], acceptanceOptText: 'opt1');

      // 貓 3 的 catID 最大，排在最後
      final List<FeedAcceptance> secondList = await queue.next;
      expect(secondList.map((a) => a.feedAcptID).toList(), equals([...[4, 6, 1].map((i) => data.ids[i]), newID]));
    });

    test('監看中刪除飼料', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceApi api = createFeedAcceptanceApi(db);
      final FeedAcceptanceDefaultIDs data = await FeedAcceptanceHelper.setDefaultData(db);

      final queue = StreamQueue(api.watchList(feedID: data.feedIDs[0]));
      addTearDown(queue.cancel);
      FeedAcceptanceHelper.expectFeedAcceptances(await queue.next, data, [4, 6, 1]);

      await FeedHelper.deleteFeed(db, data.feedIDs[0]);

      // 是否送出由 drift 依外鍵連鎖刪除的通知決定，加上 timeout
      await expectLater(
        queue.next.timeout(const Duration(seconds: 2)),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', FeedAcceptanceErrorCode.invalidFeedID))
      );
    });

    test('監看中刪除沒有接受度的飼料', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceApi api = createFeedAcceptanceApi(db);
      final FeedAcceptanceDefaultIDs data = await FeedAcceptanceHelper.setDefaultData(db);

      final queue = StreamQueue(api.watchList(feedID: data.feedIDs[3]));
      addTearDown(queue.cancel);
      expect(await queue.next, isEmpty);

      await FeedHelper.deleteFeed(db, data.feedIDs[3]);

      // 沒有接受度被連鎖刪除，drift 仍會通知監看 feedAcceptances 的查詢
      await expectLater(
        queue.next.timeout(const Duration(seconds: 2)),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', FeedAcceptanceErrorCode.invalidFeedID))
      );
    });
  });
}

void testSetAcceptance(AppDatabase Function() getDB) {
  group('setAcceptance', () {
    test('feedID <= 0', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceApi api = createFeedAcceptanceApi(db);
      final FeedAcceptanceDefaultIDs data = await FeedAcceptanceHelper.setDefaultData(db);

      await expectLater(
        () => api.setAcceptance(feedID: 0, catID: data.catIDs[3], acceptanceOptText: 'opt1'),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', FeedAcceptanceErrorCode.invalidFeedID))
      );
    });

    test('feedID 不存在', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceApi api = createFeedAcceptanceApi(db);
      final FeedAcceptanceDefaultIDs data = await FeedAcceptanceHelper.setDefaultData(db);

      await expectLater(
        () => api.setAcceptance(feedID: 123444, catID: data.catIDs[3], acceptanceOptText: 'opt1'),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', FeedAcceptanceErrorCode.invalidFeedID))
      );
    });

    test('catID <= 0', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceApi api = createFeedAcceptanceApi(db);
      final FeedAcceptanceDefaultIDs data = await FeedAcceptanceHelper.setDefaultData(db);

      await expectLater(
        () => api.setAcceptance(feedID: data.feedIDs[3], catID: 0, acceptanceOptText: 'opt1'),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', FeedAcceptanceErrorCode.invalidCatID))
      );
    });

    test('catID 不存在', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceApi api = createFeedAcceptanceApi(db);
      final FeedAcceptanceDefaultIDs data = await FeedAcceptanceHelper.setDefaultData(db);

      await expectLater(
        () => api.setAcceptance(feedID: data.feedIDs[3], catID: 123444, acceptanceOptText: 'opt1'),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', FeedAcceptanceErrorCode.invalidCatID))
      );
    });

    test('acceptanceOptText 是空白字串', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceApi api = createFeedAcceptanceApi(db);
      final FeedAcceptanceDefaultIDs data = await FeedAcceptanceHelper.setDefaultData(db);

      await expectLater(
        () => api.setAcceptance(feedID: data.feedIDs[3], catID: data.catIDs[3], acceptanceOptText: '  '),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', FeedAcceptanceErrorCode.invalidAcceptanceOptText))
      );
    });

    test('沒有資料時新增', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceApi api = createFeedAcceptanceApi(db);
      final FeedAcceptanceDefaultIDs data = await FeedAcceptanceHelper.setDefaultData(db);

      await api.setAcceptance(feedID: data.feedIDs[3], catID: data.catIDs[3], acceptanceOptText: 'opt1');

      FeedAcceptanceHelper.expectAFeedAcceptance(await FeedAcceptanceHelper.findFeedAcceptance(db, feedID: data.feedIDs[3], catID: data.catIDs[3]),
        acceptanceOptText: 'opt1', nullNote: true
      );
    });

    test('前後有空白', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceApi api = createFeedAcceptanceApi(db);
      final FeedAcceptanceDefaultIDs data = await FeedAcceptanceHelper.setDefaultData(db);

      await api.setAcceptance(feedID: data.feedIDs[3], catID: data.catIDs[3], acceptanceOptText: ' opt1 ');

      FeedAcceptanceHelper.expectAFeedAcceptance(await FeedAcceptanceHelper.findFeedAcceptance(db, feedID: data.feedIDs[3], catID: data.catIDs[3]),
        acceptanceOptText: 'opt1'
      );
    });

    test('已有評價時覆蓋', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceApi api = createFeedAcceptanceApi(db);
      final FeedAcceptanceDefaultIDs data = await FeedAcceptanceHelper.setDefaultData(db);

      // #1：飼料 0、貓 2、opt2、note1
      await api.setAcceptance(feedID: data.feedIDs[0], catID: data.catIDs[2], acceptanceOptText: 'opt3');

      FeedAcceptanceHelper.expectAFeedAcceptance(await FeedAcceptanceHelper.queryFeedAcceptance(db, data.ids[1]),
        acceptanceOptText: 'opt3', note: 'note1'
      );

      // 同一款飼料的其他貓不變
      FeedAcceptanceHelper.expectAFeedAcceptance(await FeedAcceptanceHelper.queryFeedAcceptance(db, data.ids[4]),
        acceptanceOptText: 'opt1', nullNote: true
      );
      FeedAcceptanceHelper.expectAFeedAcceptance(await FeedAcceptanceHelper.queryFeedAcceptance(db, data.ids[6]),
        acceptanceOptText: 'opt2', nullNote: true
      );
    });

    test('未評價但有備註時寫入同一筆', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceApi api = createFeedAcceptanceApi(db);
      final FeedAcceptanceDefaultIDs data = await FeedAcceptanceHelper.setDefaultData(db);

      // #2：飼料 2、貓 0、沒有接受度、note2
      await api.setAcceptance(feedID: data.feedIDs[2], catID: data.catIDs[0], acceptanceOptText: 'opt1');

      FeedAcceptanceHelper.expectAFeedAcceptance(await FeedAcceptanceHelper.queryFeedAcceptance(db, data.ids[2]),
        acceptanceOptText: 'opt1', note: 'note2'
      );
    });

    test('已封存的貓、囤糧的飼料', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceApi api = createFeedAcceptanceApi(db);
      final FeedAcceptanceDefaultIDs data = await FeedAcceptanceHelper.setDefaultData(db);

      await api.setAcceptance(feedID: data.feedIDs[1], catID: data.catIDs[0], acceptanceOptText: 'opt1');

      FeedAcceptanceHelper.expectAFeedAcceptance(await FeedAcceptanceHelper.findFeedAcceptance(db, feedID: data.feedIDs[1], catID: data.catIDs[0]),
        acceptanceOptText: 'opt1'
      );
    });
  });
}

void testClearAcceptance(AppDatabase Function() getDB) {
  group('clearAcceptance', () {
    test('feedID <= 0', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceApi api = createFeedAcceptanceApi(db);
      final FeedAcceptanceDefaultIDs data = await FeedAcceptanceHelper.setDefaultData(db);

      await expectLater(
        () => api.clearAcceptance(feedID: 0, catID: data.catIDs[2]),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', FeedAcceptanceErrorCode.invalidFeedID))
      );
    });

    test('feedID 不存在', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceApi api = createFeedAcceptanceApi(db);
      final FeedAcceptanceDefaultIDs data = await FeedAcceptanceHelper.setDefaultData(db);

      await expectLater(
        () => api.clearAcceptance(feedID: 123444, catID: data.catIDs[2]),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', FeedAcceptanceErrorCode.invalidFeedID))
      );
    });

    test('catID <= 0', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceApi api = createFeedAcceptanceApi(db);
      final FeedAcceptanceDefaultIDs data = await FeedAcceptanceHelper.setDefaultData(db);

      await expectLater(
        () => api.clearAcceptance(feedID: data.feedIDs[0], catID: 0),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', FeedAcceptanceErrorCode.invalidCatID))
      );
    });

    test('catID 不存在', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceApi api = createFeedAcceptanceApi(db);
      final FeedAcceptanceDefaultIDs data = await FeedAcceptanceHelper.setDefaultData(db);

      await expectLater(
        () => api.clearAcceptance(feedID: data.feedIDs[0], catID: 123444),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', FeedAcceptanceErrorCode.invalidCatID))
      );
    });

    test('沒有資料', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceApi api = createFeedAcceptanceApi(db);
      final FeedAcceptanceDefaultIDs data = await FeedAcceptanceHelper.setDefaultData(db);

      await expectLater(
        () => api.clearAcceptance(feedID: data.feedIDs[3], catID: data.catIDs[3]),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', FeedAcceptanceErrorCode.notRated))
      );
    });

    test('有資料但未評價', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceApi api = createFeedAcceptanceApi(db);
      final FeedAcceptanceDefaultIDs data = await FeedAcceptanceHelper.setDefaultData(db);

      // #2：飼料 2、貓 0、沒有接受度、note2
      await expectLater(
        () => api.clearAcceptance(feedID: data.feedIDs[2], catID: data.catIDs[0]),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', FeedAcceptanceErrorCode.notRated))
      );
    });

    test('清除', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceApi api = createFeedAcceptanceApi(db);
      final FeedAcceptanceDefaultIDs data = await FeedAcceptanceHelper.setDefaultData(db);

      // #1：飼料 0、貓 2、opt2、note1
      await api.clearAcceptance(feedID: data.feedIDs[0], catID: data.catIDs[2]);

      FeedAcceptanceHelper.expectAFeedAcceptance(await FeedAcceptanceHelper.queryFeedAcceptance(db, data.ids[1]),
        nullAcceptanceOptText: true, note: 'note1'
      );
    });

    test('清除後兩個欄位都是空的，資料保留', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceApi api = createFeedAcceptanceApi(db);
      final FeedAcceptanceDefaultIDs data = await FeedAcceptanceHelper.setDefaultData(db);

      // #0：飼料 2、貓 1、opt1、沒有備註
      await api.clearAcceptance(feedID: data.feedIDs[2], catID: data.catIDs[1]);

      FeedAcceptanceHelper.expectAFeedAcceptance(await FeedAcceptanceHelper.queryFeedAcceptance(db, data.ids[0]),
        nullAcceptanceOptText: true, nullNote: true
      );
    });
  });
}

void testSetNote(AppDatabase Function() getDB) {
  group('setNote', () {
    test('feedID <= 0', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceApi api = createFeedAcceptanceApi(db);
      final FeedAcceptanceDefaultIDs data = await FeedAcceptanceHelper.setDefaultData(db);

      await expectLater(
        () => api.setNote(feedID: 0, catID: data.catIDs[3], note: 'note'),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', FeedAcceptanceErrorCode.invalidFeedID))
      );
    });

    test('feedID 不存在', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceApi api = createFeedAcceptanceApi(db);
      final FeedAcceptanceDefaultIDs data = await FeedAcceptanceHelper.setDefaultData(db);

      await expectLater(
        () => api.setNote(feedID: 123444, catID: data.catIDs[3], note: 'note'),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', FeedAcceptanceErrorCode.invalidFeedID))
      );
    });

    test('catID <= 0', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceApi api = createFeedAcceptanceApi(db);
      final FeedAcceptanceDefaultIDs data = await FeedAcceptanceHelper.setDefaultData(db);

      await expectLater(
        () => api.setNote(feedID: data.feedIDs[3], catID: 0, note: 'note'),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', FeedAcceptanceErrorCode.invalidCatID))
      );
    });

    test('catID 不存在', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceApi api = createFeedAcceptanceApi(db);
      final FeedAcceptanceDefaultIDs data = await FeedAcceptanceHelper.setDefaultData(db);

      await expectLater(
        () => api.setNote(feedID: data.feedIDs[3], catID: 123444, note: 'note'),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', FeedAcceptanceErrorCode.invalidCatID))
      );
    });

    test('沒有資料時新增', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceApi api = createFeedAcceptanceApi(db);
      final FeedAcceptanceDefaultIDs data = await FeedAcceptanceHelper.setDefaultData(db);

      await api.setNote(feedID: data.feedIDs[3], catID: data.catIDs[3], note: 'note');

      FeedAcceptanceHelper.expectAFeedAcceptance(await FeedAcceptanceHelper.findFeedAcceptance(db, feedID: data.feedIDs[3], catID: data.catIDs[3]),
        nullAcceptanceOptText: true, note: 'note'
      );
    });

    test('已有備註時覆蓋，前後有空白', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceApi api = createFeedAcceptanceApi(db);
      final FeedAcceptanceDefaultIDs data = await FeedAcceptanceHelper.setDefaultData(db);

      // #1：飼料 0、貓 2、opt2、note1
      await api.setNote(feedID: data.feedIDs[0], catID: data.catIDs[2], note: ' upd ');

      FeedAcceptanceHelper.expectAFeedAcceptance(await FeedAcceptanceHelper.queryFeedAcceptance(db, data.ids[1]),
        acceptanceOptText: 'opt2', note: 'upd'
      );
    });

    test('空白字串時刪除備註', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceApi api = createFeedAcceptanceApi(db);
      final FeedAcceptanceDefaultIDs data = await FeedAcceptanceHelper.setDefaultData(db);

      // #1：飼料 0、貓 2、opt2、note1
      await api.setNote(feedID: data.feedIDs[0], catID: data.catIDs[2], note: '  ');

      FeedAcceptanceHelper.expectAFeedAcceptance(await FeedAcceptanceHelper.queryFeedAcceptance(db, data.ids[1]),
        acceptanceOptText: 'opt2', nullNote: true
      );
    });

    test('空白字串，兩個欄位都變成空的，資料保留', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceApi api = createFeedAcceptanceApi(db);
      final FeedAcceptanceDefaultIDs data = await FeedAcceptanceHelper.setDefaultData(db);

      // #2：飼料 2、貓 0、沒有接受度、note2
      await api.setNote(feedID: data.feedIDs[2], catID: data.catIDs[0], note: '  ');

      FeedAcceptanceHelper.expectAFeedAcceptance(await FeedAcceptanceHelper.queryFeedAcceptance(db, data.ids[2]),
        nullAcceptanceOptText: true, nullNote: true
      );
    });

    test('空白字串，沒有資料', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceApi api = createFeedAcceptanceApi(db);
      final FeedAcceptanceDefaultIDs data = await FeedAcceptanceHelper.setDefaultData(db);

      await api.setNote(feedID: data.feedIDs[3], catID: data.catIDs[3], note: '  ');

      expect(await FeedAcceptanceHelper.findFeedAcceptance(db, feedID: data.feedIDs[3], catID: data.catIDs[3]), isNull);
    });

    test('已封存的貓', () async {
      final AppDatabase db = getDB();
      final FeedAcceptanceApi api = createFeedAcceptanceApi(db);
      final FeedAcceptanceDefaultIDs data = await FeedAcceptanceHelper.setDefaultData(db);

      await api.setNote(feedID: data.feedIDs[3], catID: data.catIDs[0], note: 'note');

      FeedAcceptanceHelper.expectAFeedAcceptance(await FeedAcceptanceHelper.findFeedAcceptance(db, feedID: data.feedIDs[3], catID: data.catIDs[0]),
        note: 'note'
      );
    });
  });
}
