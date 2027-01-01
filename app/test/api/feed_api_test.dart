import 'package:async/async.dart';
import 'package:clock/clock.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helper/feed_helper.dart';

import 'package:meowlog/db/app_database.dart';

import 'package:meowlog/entity/feed_entity.dart';
import 'package:meowlog/entity/trans/feed_trans.dart';

import 'package:meowlog/api/feed_api.dart';

import 'package:meowlog/constants/feed_status.dart';
import 'package:meowlog/models/feed.dart';

void main() {
  group('api/feed_api', () {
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

    testWatchView(getDB);
    testWatchList(getDB);
    testList(getDB);
    testCreate(getDB);
    testUpdate(getDB);
    testDelete(getDB);
    testEndCurrentFeeds(getDB);
  });
}

// 固定的「今天」：不放在午夜，而且晚於 defaultFeeds 最晚的開始日（2026-08-01）
final DateTime fixedNow = DateTime(2026, 8, 15, 15, 30);

// FeedApi 和 FeedTrans 共用同一個 FeedEntity
FeedApi createFeedApi(AppDatabase db) {
  final FeedEntity feedEntity = FeedEntity(db);
  return FeedApi(feedEntity, FeedTrans(db, feedEntity));
}

void testWatchView(AppDatabase Function() getDB) {
  group('watchView', () {
    test('feedID <= 0', () async {
      final AppDatabase db = getDB();
      final FeedApi api = createFeedApi(db);

      await expectLater(
        api.watchView(0),
        emitsError(isA<ApiException>().having((e) => e.code, 'code', FeedErrorCode.invalidID))
      );
    });

    test('feedID 不存在', () async {
      final AppDatabase db = getDB();
      final FeedApi api = createFeedApi(db);

      await expectLater(
        api.watchView(123444),
        emitsError(isA<ApiException>().having((e) => e.code, 'code', FeedErrorCode.invalidID))
      );
    });

    test('一般監看', () async {
      final AppDatabase db = getDB();
      final FeedApi api = createFeedApi(db);
      const String foodName = 'test', feedGranuleOptText = '小顆粒', note = 'note';
      final DateTime startDate = DateTime.parse('2026-06-01');
      final DateTime endDate = DateTime.parse('2026-06-30');

      int feedID = await FeedHelper.insertFeed(db,
        foodName: foodName,
        startDate: startDate,
        endDate: endDate,
        feedGranuleOptText: feedGranuleOptText,
        note: note
      );

      final Feed res = await api.watchView(feedID).first;

      FeedHelper.expectAFeed(res,
        feedID: feedID,
        foodName: foodName,
        startDate: startDate,
        endDate: endDate,
        feedGranuleOptText: feedGranuleOptText,
        note: note
      );
    });

    test('監看中修改', () async {
      final AppDatabase db = getDB();
      final FeedApi api = createFeedApi(db);
      const String foodName = 'test', updFoodName = 'updateTest';

      int feedID = await FeedHelper.insertFeed(db, foodName: foodName);

      final queue = StreamQueue(api.watchView(feedID));
      addTearDown(queue.cancel);
      FeedHelper.expectAFeed(await queue.next, foodName: foodName);
      await FeedHelper.updateFeed(db, feedID, foodName: updFoodName);
      FeedHelper.expectAFeed(await queue.next, foodName: updFoodName);
    });

    test('監看中刪除', () async {
      final AppDatabase db = getDB();
      final FeedApi api = createFeedApi(db);
      const String foodName = 'test';

      int feedID = await FeedHelper.insertFeed(db, foodName: foodName);

      final queue = StreamQueue(api.watchView(feedID));
      addTearDown(queue.cancel);
      FeedHelper.expectAFeed(await queue.next, foodName: foodName);
      await FeedHelper.deleteFeed(db, feedID);
      await expectLater(
        queue.next,
        throwsA(isA<ApiException>().having((e) => e.code, 'code', FeedErrorCode.invalidID))
      );
    });
  });
}

void testWatchList(AppDatabase Function() getDB) {
  group('watchList', () {
    test('沒有符合的飼料', () async {
      final AppDatabase db = getDB();
      final FeedApi api = createFeedApi(db);

      final List<Feed> results = await api.watchList(status: FeedStatus.stock).first;

      expect(results, isEmpty);
    });

    test('監看 status = stock', () async {
      final AppDatabase db = getDB();
      final FeedApi api = createFeedApi(db);

      final List<int> ids = await FeedHelper.setDefaultData(db);

      final queue = StreamQueue(api.watchList(status: FeedStatus.stock));
      addTearDown(queue.cancel);

      // 變動前：囤糧是第 5、1 筆（feedID 由大到小）
      FeedHelper.expectFeeds(await queue.next, ids, [5, 1]);

      // 第 1 筆填上開始日，離開囤糧
      await FeedHelper.updateFeed(db, ids[1], startDate: DateTime.parse('2026-07-01'));

      // 變動後：少了第 1 筆
      final List<Feed> secondList = await queue.next;
      expect(secondList.map((f) => f.feedID).toList(), equals([5].map((i) => ids[i]).toList()));
    });

    test('監看 status = current', () async {
      final AppDatabase db = getDB();
      final FeedApi api = createFeedApi(db);

      final List<int> ids = await FeedHelper.setDefaultData(db);

      final queue = StreamQueue(api.watchList(status: FeedStatus.current));
      addTearDown(queue.cancel);

      // 變動前：正在食用是第 7、6、2 筆（6、2 同一天，feedID 大的在前）
      FeedHelper.expectFeeds(await queue.next, ids, [7, 6, 2]);

      // 第 2 筆填上結束日，離開正在食用
      await FeedHelper.updateFeed(db, ids[2], endDate: DateTime.parse('2026-07-01'));

      // 變動後：少了第 2 筆
      final List<Feed> secondList = await queue.next;
      expect(secondList.map((f) => f.feedID).toList(), equals([7, 6].map((i) => ids[i]).toList()));
    });

    test('監看 status = history', () async {
      final AppDatabase db = getDB();
      final FeedApi api = createFeedApi(db);

      final List<int> ids = await FeedHelper.setDefaultData(db);

      final queue = StreamQueue(api.watchList(status: FeedStatus.history));
      addTearDown(queue.cancel);

      // 變動前：歷史是第 3、0、4 筆（3、0 同一天，feedID 大的在前）
      FeedHelper.expectFeeds(await queue.next, ids, [3, 0, 4]);

      // 第 6 筆（正在食用，開始日 2026-06-01）填上結束日，進入歷史
      await FeedHelper.updateFeed(db, ids[6], endDate: DateTime.parse('2026-07-01'));

      // 變動後：第 6 筆的開始日最新，排在最前面
      final List<Feed> secondList = await queue.next;
      expect(secondList.map((f) => f.feedID).toList(), equals([6, 3, 0, 4].map((i) => ids[i]).toList()));
    });
  });
}

void testList(AppDatabase Function() getDB) {
  group('list', () {
    test('status = stock', () async {
      final AppDatabase db = getDB();
      final FeedApi api = createFeedApi(db);

      final List<int> ids = await FeedHelper.setDefaultData(db);

      final List<Feed> results = await api.list(status: FeedStatus.stock);

      FeedHelper.expectFeeds(results, ids, [5, 1]);
    });

    test('status = current', () async {
      final AppDatabase db = getDB();
      final FeedApi api = createFeedApi(db);

      final List<int> ids = await FeedHelper.setDefaultData(db);

      final List<Feed> results = await api.list(status: FeedStatus.current);

      FeedHelper.expectFeeds(results, ids, [7, 6, 2]);
    });

    test('status = history', () async {
      final AppDatabase db = getDB();
      final FeedApi api = createFeedApi(db);

      final List<int> ids = await FeedHelper.setDefaultData(db);

      final List<Feed> results = await api.list(status: FeedStatus.history);

      FeedHelper.expectFeeds(results, ids, [3, 0, 4]);
    });

    test('沒有符合的飼料', () async {
      final AppDatabase db = getDB();
      final FeedApi api = createFeedApi(db);

      final List<Feed> results = await api.list(status: FeedStatus.stock);

      expect(results, isEmpty);
    });

    test('分頁：只給 pageSize', () async {
      final AppDatabase db = getDB();
      final FeedApi api = createFeedApi(db);

      final List<int> ids = await FeedHelper.setDefaultData(db);

      final List<Feed> results = await api.list(status: FeedStatus.history, pageSize: 2);

      FeedHelper.expectFeeds(results, ids, [3, 0]);
    });

    test('分頁：pageSize 與 pageNo', () async {
      final AppDatabase db = getDB();
      final FeedApi api = createFeedApi(db);

      final List<int> ids = await FeedHelper.setDefaultData(db);

      final List<Feed> results = await api.list(status: FeedStatus.history, pageSize: 2, pageNo: 2);

      FeedHelper.expectFeeds(results, ids, [4]);
    });

    test('pageSize <= 0', () async {
      final AppDatabase db = getDB();
      final FeedApi api = createFeedApi(db);

      await expectLater(
        () => api.list(status: FeedStatus.history, pageSize: 0),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', CommonErrorCode.invalidPagination))
      );
    });

    test('pageNo <= 0', () async {
      final AppDatabase db = getDB();
      final FeedApi api = createFeedApi(db);

      await expectLater(
        () => api.list(status: FeedStatus.history, pageSize: 2, pageNo: 0),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', CommonErrorCode.invalidPagination))
      );
    });

    test('只給 pageNo', () async {
      final AppDatabase db = getDB();
      final FeedApi api = createFeedApi(db);

      await expectLater(
        () => api.list(status: FeedStatus.history, pageNo: 1),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', CommonErrorCode.invalidPagination))
      );
    });
  });
}

void testCreate(AppDatabase Function() getDB) {
  group('create', () {
    test('所有欄位', () async {
      final AppDatabase db = getDB();
      final FeedApi api = createFeedApi(db);
      const String foodName = 'test', feedGranuleOptText = '小顆粒', note = 'note';
      final DateTime startDate = DateTime.parse('2026-08-01');
      final DateTime endDate = DateTime.parse('2026-08-10');

      int feedID = await withClock(Clock.fixed(fixedNow), () => api.create(
        foodName: foodName,
        startDate: startDate,
        endDate: endDate,
        feedGranuleOptText: feedGranuleOptText,
        note: note
      ));

      FeedHelper.expectAFeed(await FeedHelper.queryFeed(db, feedID),
        foodName: foodName,
        startDate: startDate,
        endDate: endDate,
        feedGranuleOptText: feedGranuleOptText,
        note: note
      );
    });

    test('只給 foodName', () async {
      final AppDatabase db = getDB();
      final FeedApi api = createFeedApi(db);
      const String foodName = 'test';

      int feedID = await withClock(Clock.fixed(fixedNow), () => api.create(foodName: foodName));

      FeedHelper.expectAFeed(await FeedHelper.queryFeed(db, feedID),
        foodName: foodName,
        nullStartDate: true,
        nullEndDate: true,
        nullFeedGranuleOptText: true,
        nullNote: true
      );
    });

    test('文字前後有空白', () async {
      final AppDatabase db = getDB();
      final FeedApi api = createFeedApi(db);

      int feedID = await withClock(Clock.fixed(fixedNow), () => api.create(
        foodName: ' test ',
        feedGranuleOptText: ' 小顆粒 ',
        note: ' note '
      ));

      FeedHelper.expectAFeed(await FeedHelper.queryFeed(db, feedID),
        foodName: 'test',
        feedGranuleOptText: '小顆粒',
        note: 'note'
      );
    });

    test('選填文字是空白字串', () async {
      final AppDatabase db = getDB();
      final FeedApi api = createFeedApi(db);

      int feedID = await withClock(Clock.fixed(fixedNow), () => api.create(
        foodName: 'test',
        feedGranuleOptText: '  ',
        note: '  '
      ));

      FeedHelper.expectAFeed(await FeedHelper.queryFeed(db, feedID),
        foodName: 'test',
        nullFeedGranuleOptText: true,
        nullNote: true
      );
    });

    test('foodName 是空白字串', () async {
      final AppDatabase db = getDB();
      final FeedApi api = createFeedApi(db);

      await expectLater(
        () => withClock(Clock.fixed(fixedNow), () => api.create(foodName: '  ')),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', FeedErrorCode.invalidFoodName))
      );
    });

    test('startDate、endDate 是今天（時間較晚）', () async {
      final AppDatabase db = getDB();
      final FeedApi api = createFeedApi(db);
      final DateTime lateToday = DateTime.parse('2026-08-15 23:59');

      int feedID = await withClock(Clock.fixed(fixedNow), () => api.create(foodName: 'test', startDate: lateToday, endDate: lateToday));

      FeedHelper.expectAFeed(await FeedHelper.queryFeed(db, feedID),
        startDate: DateTime.parse('2026-08-15'),
        endDate: DateTime.parse('2026-08-15')
      );
    });

    test('startDate 是明天', () async {
      final AppDatabase db = getDB();
      final FeedApi api = createFeedApi(db);

      await expectLater(
        () => withClock(Clock.fixed(fixedNow), () => api.create(foodName: 'test', startDate: DateTime.parse('2026-08-16'))),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', FeedErrorCode.invalidStartDate))
      );
    });

    test('endDate 是明天', () async {
      final AppDatabase db = getDB();
      final FeedApi api = createFeedApi(db);

      await expectLater(
        () => withClock(Clock.fixed(fixedNow), () => api.create(foodName: 'test', startDate: DateTime.parse('2026-08-01'), endDate: DateTime.parse('2026-08-16'))),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', FeedErrorCode.invalidEndDate))
      );
    });

    test('有 endDate 沒有 startDate', () async {
      final AppDatabase db = getDB();
      final FeedApi api = createFeedApi(db);

      await expectLater(
        () => withClock(Clock.fixed(fixedNow), () => api.create(foodName: 'test', endDate: DateTime.parse('2026-08-10'))),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', FeedErrorCode.invalidEndDate))
      );
    });

    test('endDate 早於 startDate', () async {
      final AppDatabase db = getDB();
      final FeedApi api = createFeedApi(db);

      await expectLater(
        () => withClock(Clock.fixed(fixedNow), () => api.create(foodName: 'test', startDate: DateTime.parse('2026-08-10'), endDate: DateTime.parse('2026-08-09'))),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', FeedErrorCode.invalidEndDate))
      );
    });

    test('endDate 和 startDate 同一天，時間較早', () async {
      final AppDatabase db = getDB();
      final FeedApi api = createFeedApi(db);

      int feedID = await withClock(Clock.fixed(fixedNow), () => api.create(
        foodName: 'test',
        startDate: DateTime.parse('2026-08-10 20:00'),
        endDate: DateTime.parse('2026-08-10 08:00')
      ));

      FeedHelper.expectAFeed(await FeedHelper.queryFeed(db, feedID),
        startDate: DateTime.parse('2026-08-10'),
        endDate: DateTime.parse('2026-08-10')
      );
    });
  });
}

void testUpdate(AppDatabase Function() getDB) {
  group('update', () {
    // 基本資料
    const String foodName = 'test', feedGranuleOptText = '小顆粒', note = 'note';
    final DateTime startDate = DateTime.parse('2026-08-01');
    final DateTime endDate = DateTime.parse('2026-08-10');

    // withEndDate 為 true 時，另外給結束日 2026-08-10
    Future<int> insertBase(AppDatabase db, {bool withEndDate = false}) {
      return FeedHelper.insertFeed(db,
        foodName: foodName,
        startDate: startDate,
        endDate: withEndDate ? endDate : null,
        feedGranuleOptText: feedGranuleOptText,
        note: note
      );
    }

    test('feedID <= 0', () async {
      final AppDatabase db = getDB();
      final FeedApi api = createFeedApi(db);

      await expectLater(
        () => withClock(Clock.fixed(fixedNow), () => api.update(0, foodName: 'upd')),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', FeedErrorCode.invalidID))
      );
    });

    test('feedID 不存在', () async {
      final AppDatabase db = getDB();
      final FeedApi api = createFeedApi(db);

      await expectLater(
        () => withClock(Clock.fixed(fixedNow), () => api.update(123444, foodName: 'upd')),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', FeedErrorCode.invalidID))
      );
    });

    test('foodName 前後有空白', () async {
      final AppDatabase db = getDB();
      final FeedApi api = createFeedApi(db);
      int feedID = await insertBase(db);

      await withClock(Clock.fixed(fixedNow), () => api.update(feedID, foodName: ' upd '));

      FeedHelper.expectAFeed(await FeedHelper.queryFeed(db, feedID),
        foodName: 'upd', startDate: startDate, nullEndDate: true, feedGranuleOptText: feedGranuleOptText, note: note
      );
    });

    test('foodName 是空白字串', () async {
      final AppDatabase db = getDB();
      final FeedApi api = createFeedApi(db);
      int feedID = await insertBase(db);

      await expectLater(
        () => withClock(Clock.fixed(fixedNow), () => api.update(feedID, foodName: '  ')),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', FeedErrorCode.invalidFoodName))
      );
    });

    test('startDate', () async {
      final AppDatabase db = getDB();
      final FeedApi api = createFeedApi(db);
      int feedID = await insertBase(db);
      final DateTime updStartDate = DateTime.parse('2026-07-01');

      await withClock(Clock.fixed(fixedNow), () => api.update(feedID, startDate: updStartDate));

      FeedHelper.expectAFeed(await FeedHelper.queryFeed(db, feedID),
        foodName: foodName, startDate: updStartDate, nullEndDate: true, feedGranuleOptText: feedGranuleOptText, note: note
      );
    });

    test('clearStartDate', () async {
      final AppDatabase db = getDB();
      final FeedApi api = createFeedApi(db);
      int feedID = await insertBase(db);

      await withClock(Clock.fixed(fixedNow), () => api.update(feedID, clearStartDate: true));

      FeedHelper.expectAFeed(await FeedHelper.queryFeed(db, feedID),
        foodName: foodName, nullStartDate: true, nullEndDate: true, feedGranuleOptText: feedGranuleOptText, note: note
      );
    });

    test('endDate', () async {
      final AppDatabase db = getDB();
      final FeedApi api = createFeedApi(db);
      int feedID = await insertBase(db);

      await withClock(Clock.fixed(fixedNow), () => api.update(feedID, endDate: endDate));

      FeedHelper.expectAFeed(await FeedHelper.queryFeed(db, feedID),
        foodName: foodName, startDate: startDate, endDate: endDate, feedGranuleOptText: feedGranuleOptText, note: note
      );
    });

    test('clearEndDate', () async {
      final AppDatabase db = getDB();
      final FeedApi api = createFeedApi(db);
      int feedID = await insertBase(db, withEndDate: true);

      await withClock(Clock.fixed(fixedNow), () => api.update(feedID, clearEndDate: true));

      FeedHelper.expectAFeed(await FeedHelper.queryFeed(db, feedID),
        foodName: foodName, startDate: startDate, nullEndDate: true, feedGranuleOptText: feedGranuleOptText, note: note
      );
    });

    test('feedGranuleOptText 前後有空白', () async {
      final AppDatabase db = getDB();
      final FeedApi api = createFeedApi(db);
      int feedID = await insertBase(db);

      await withClock(Clock.fixed(fixedNow), () => api.update(feedID, feedGranuleOptText: ' 大顆粒 '));

      FeedHelper.expectAFeed(await FeedHelper.queryFeed(db, feedID),
        foodName: foodName, startDate: startDate, nullEndDate: true, feedGranuleOptText: '大顆粒', note: note
      );
    });

    test('feedGranuleOptText 是空白字串', () async {
      final AppDatabase db = getDB();
      final FeedApi api = createFeedApi(db);
      int feedID = await insertBase(db);

      await withClock(Clock.fixed(fixedNow), () => api.update(feedID, feedGranuleOptText: '  '));

      FeedHelper.expectAFeed(await FeedHelper.queryFeed(db, feedID),
        foodName: foodName, startDate: startDate, nullEndDate: true, nullFeedGranuleOptText: true, note: note
      );
    });

    test('clearFeedGranuleOptText', () async {
      final AppDatabase db = getDB();
      final FeedApi api = createFeedApi(db);
      int feedID = await insertBase(db);

      await withClock(Clock.fixed(fixedNow), () => api.update(feedID, clearFeedGranuleOptText: true));

      FeedHelper.expectAFeed(await FeedHelper.queryFeed(db, feedID),
        foodName: foodName, startDate: startDate, nullEndDate: true, nullFeedGranuleOptText: true, note: note
      );
    });

    test('note 前後有空白', () async {
      final AppDatabase db = getDB();
      final FeedApi api = createFeedApi(db);
      int feedID = await insertBase(db);

      await withClock(Clock.fixed(fixedNow), () => api.update(feedID, note: ' upd '));

      FeedHelper.expectAFeed(await FeedHelper.queryFeed(db, feedID),
        foodName: foodName, startDate: startDate, nullEndDate: true, feedGranuleOptText: feedGranuleOptText, note: 'upd'
      );
    });

    test('note 是空白字串', () async {
      final AppDatabase db = getDB();
      final FeedApi api = createFeedApi(db);
      int feedID = await insertBase(db);

      await withClock(Clock.fixed(fixedNow), () => api.update(feedID, note: '  '));

      FeedHelper.expectAFeed(await FeedHelper.queryFeed(db, feedID),
        foodName: foodName, startDate: startDate, nullEndDate: true, feedGranuleOptText: feedGranuleOptText, nullNote: true
      );
    });

    test('clearNote', () async {
      final AppDatabase db = getDB();
      final FeedApi api = createFeedApi(db);
      int feedID = await insertBase(db);

      await withClock(Clock.fixed(fixedNow), () => api.update(feedID, clearNote: true));

      FeedHelper.expectAFeed(await FeedHelper.queryFeed(db, feedID),
        foodName: foodName, startDate: startDate, nullEndDate: true, feedGranuleOptText: feedGranuleOptText, nullNote: true
      );
    });

    test('startDate 是明天', () async {
      final AppDatabase db = getDB();
      final FeedApi api = createFeedApi(db);
      int feedID = await insertBase(db);

      await expectLater(
        () => withClock(Clock.fixed(fixedNow), () => api.update(feedID, startDate: DateTime.parse('2026-08-16'))),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', FeedErrorCode.invalidStartDate))
      );
    });

    test('endDate 是明天', () async {
      final AppDatabase db = getDB();
      final FeedApi api = createFeedApi(db);
      int feedID = await insertBase(db);

      await expectLater(
        () => withClock(Clock.fixed(fixedNow), () => api.update(feedID, endDate: DateTime.parse('2026-08-16'))),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', FeedErrorCode.invalidEndDate))
      );
    });

    test('同時輸入 startDate, clearStartDate', () async {
      final AppDatabase db = getDB();
      final FeedApi api = createFeedApi(db);
      int feedID = await insertBase(db);

      await expectLater(
        () => withClock(Clock.fixed(fixedNow), () => api.update(feedID, startDate: DateTime.parse('2026-07-01'), clearStartDate: true)),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', FeedErrorCode.startDateConflict))
      );
    });

    test('同時輸入 endDate, clearEndDate', () async {
      final AppDatabase db = getDB();
      final FeedApi api = createFeedApi(db);
      int feedID = await insertBase(db);

      await expectLater(
        () => withClock(Clock.fixed(fixedNow), () => api.update(feedID, endDate: endDate, clearEndDate: true)),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', FeedErrorCode.endDateConflict))
      );
    });

    test('同時輸入 feedGranuleOptText, clearFeedGranuleOptText', () async {
      final AppDatabase db = getDB();
      final FeedApi api = createFeedApi(db);
      int feedID = await insertBase(db);

      await expectLater(
        () => withClock(Clock.fixed(fixedNow), () => api.update(feedID, feedGranuleOptText: '大顆粒', clearFeedGranuleOptText: true)),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', FeedErrorCode.feedGranuleOptTextConflict))
      );
    });

    test('同時輸入 note, clearNote', () async {
      final AppDatabase db = getDB();
      final FeedApi api = createFeedApi(db);
      int feedID = await insertBase(db);

      await expectLater(
        () => withClock(Clock.fixed(fixedNow), () => api.update(feedID, note: 'upd', clearNote: true)),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', FeedErrorCode.noteConflict))
      );
    });

    test('沒有輸入欄位', () async {
      final AppDatabase db = getDB();
      final FeedApi api = createFeedApi(db);
      int feedID = await insertBase(db);

      await expectLater(
        () => withClock(Clock.fixed(fixedNow), () => api.update(feedID)),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', CommonErrorCode.noFieldToUpdate))
      );
    });

    test('只清除開始日，已儲存的結束日還在', () async {
      final AppDatabase db = getDB();
      final FeedApi api = createFeedApi(db);
      int feedID = await insertBase(db, withEndDate: true);

      await expectLater(
        () => withClock(Clock.fixed(fixedNow), () => api.update(feedID, clearStartDate: true)),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', FeedErrorCode.invalidEndDate))
      );
    });

    test('只給 endDate，早於已儲存的 startDate', () async {
      final AppDatabase db = getDB();
      final FeedApi api = createFeedApi(db);
      int feedID = await insertBase(db);

      await expectLater(
        () => withClock(Clock.fixed(fixedNow), () => api.update(feedID, endDate: DateTime.parse('2026-07-31'))),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', FeedErrorCode.invalidEndDate))
      );
    });

    test('只給 startDate，晚於已儲存的 endDate', () async {
      final AppDatabase db = getDB();
      final FeedApi api = createFeedApi(db);
      int feedID = await insertBase(db, withEndDate: true);

      await expectLater(
        () => withClock(Clock.fixed(fixedNow), () => api.update(feedID, startDate: DateTime.parse('2026-08-11'))),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', FeedErrorCode.invalidEndDate))
      );
    });

    test('同時清除開始日與結束日', () async {
      final AppDatabase db = getDB();
      final FeedApi api = createFeedApi(db);
      int feedID = await insertBase(db, withEndDate: true);

      await withClock(Clock.fixed(fixedNow), () => api.update(feedID, clearStartDate: true, clearEndDate: true));

      FeedHelper.expectAFeed(await FeedHelper.queryFeed(db, feedID),
        foodName: foodName, nullStartDate: true, nullEndDate: true, feedGranuleOptText: feedGranuleOptText, note: note
      );
    });
  });
}

void testDelete(AppDatabase Function() getDB) {
  group('delete', () {
    test('feedID <= 0', () async {
      final AppDatabase db = getDB();
      final FeedApi api = createFeedApi(db);

      await expectLater(
        () => api.delete(0),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', FeedErrorCode.invalidID))
      );
    });

    test('feedID 不存在', () async {
      final AppDatabase db = getDB();
      final FeedApi api = createFeedApi(db);

      await expectLater(
        () => api.delete(123444),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', FeedErrorCode.invalidID))
      );
    });

    test('刪除', () async {
      final AppDatabase db = getDB();
      final FeedApi api = createFeedApi(db);

      final List<int> ids = await FeedHelper.setDefaultData(db);

      await api.delete(ids[0]);

      expect(await FeedHelper.queryFeed(db, ids[0]), isNull);

      // 只刪除指定的那一筆
      for (final int i in [1, 2, 3, 4, 5, 6, 7]) {
        expect(await FeedHelper.queryFeed(db, ids[i]), isNotNull);
      }
    });
  });
}

void testEndCurrentFeeds(AppDatabase Function() getDB) {
  group('endCurrentFeeds', () {
    // 依 index 0～7 比對預設資料的 endDate，預期值直接寫出
    Future<void> expectEndDates(AppDatabase db, List<int> ids, List<String?> endDates) async {
      expect(ids.length, equals(endDates.length));

      for (final (index, id) in ids.indexed) {
        FeedHelper.expectAFeed(await FeedHelper.queryFeed(db, id),
          endDate: FeedHelper.toDate(endDates[index]), nullEndDate: endDates[index] == null
        );
      }
    }

    test('endDate 是明天', () async {
      final AppDatabase db = getDB();
      final FeedApi api = createFeedApi(db);
      final List<int> ids = await FeedHelper.setDefaultData(db);

      await expectLater(
        () => withClock(Clock.fixed(fixedNow), () => api.endCurrentFeeds(endDate: DateTime.parse('2026-08-16'))),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', FeedErrorCode.invalidEndDate))
      );

      // 資料不變
      await expectEndDates(db, ids, ['2026-05-31', null, null, '2026-04-30', '2026-02-28', null, null, null]);
    });

    test('只結束開始日不晚於 endDate 的飼料', () async {
      final AppDatabase db = getDB();
      final FeedApi api = createFeedApi(db);
      final List<int> ids = await FeedHelper.setDefaultData(db);

      await withClock(Clock.fixed(fixedNow), () => api.endCurrentFeeds(endDate: DateTime.parse('2026-07-15')));

      // 第 2、6 筆（開始日 06-01）結束；第 7 筆（開始日 08-01）晚於 endDate，不結束
      await expectEndDates(db, ids, ['2026-05-31', null, '2026-07-15', '2026-04-30', '2026-02-28', null, '2026-07-15', null]);
    });

    test('開始日和 endDate 同一天也結束', () async {
      final AppDatabase db = getDB();
      final FeedApi api = createFeedApi(db);
      final List<int> ids = await FeedHelper.setDefaultData(db);

      await withClock(Clock.fixed(fixedNow), () => api.endCurrentFeeds(endDate: DateTime.parse('2026-08-01')));

      // 第 7 筆的開始日 08-01 和 endDate 同一天，也結束
      await expectEndDates(db, ids, ['2026-05-31', null, '2026-08-01', '2026-04-30', '2026-02-28', null, '2026-08-01', '2026-08-01']);
    });

    test('沒有符合的飼料', () async {
      final AppDatabase db = getDB();
      final FeedApi api = createFeedApi(db);
      final List<int> ids = await FeedHelper.setDefaultData(db);

      await withClock(Clock.fixed(fixedNow), () => api.endCurrentFeeds(endDate: DateTime.parse('2026-05-01')));

      // 正在食用的飼料開始日都晚於 05-01，資料不變
      await expectEndDates(db, ids, ['2026-05-31', null, null, '2026-04-30', '2026-02-28', null, null, null]);
    });
  });
}
